const std = @import("std");
const bundles = @import("bundles.zig");
const Io = std.Io;
const Allocator = std.mem.Allocator;
const eql = std.mem.eql;

const Cursor = struct {
    data: []const u8,
    pos: usize = 0,

    fn take(c: *Cursor, n: usize) ![]const u8 {
        if (n > c.data.len - c.pos) return error.Truncated;
        const start = c.pos;
        c.pos += n;
        return c.data[start..c.pos];
    }

    fn byte(c: *Cursor) !u8 {
        return (try c.take(1))[0];
    }

    fn int(c: *Cursor) !i32 {
        return std.mem.readInt(i32, (try c.take(4))[0..4], .little);
    }

    fn natural(c: *Cursor) !u32 {
        const n = try c.int();
        if (n < 0) return error.NegativeValue;
        return @intCast(n);
    }

    fn index(c: *Cursor, size: u32) !u32 {
        const i = try c.natural();
        if (i >= size) return error.InvalidIndex;
        return i;
    }

    fn block(c: *Cursor) !Cursor {
        const n = try c.natural();
        return .{ .data = try c.take(n) };
    }

    fn finish(c: Cursor) !void {
        if (c.pos != c.data.len) return error.UnexpectedTail;
    }

    fn text(c: *Cursor) ![]const u8 {
        var n: u32 = 0;
        for (0..5) |i| {
            const b = try c.byte();
            if (i == 4 and b > 7) return error.InvalidLength;
            n |= @as(u32, b & 0x7f) << @intCast(i * 7);
            if (b < 128) {
                // Semua teks luar K-04 tidak kosong dan panjangnya ditulis sesingkat mungkin.
                if (b == 0) return error.InvalidLength;
                const s = try c.take(n);
                if (!std.unicode.utf8ValidateSlice(s)) return error.InvalidText;
                return s;
            }
        }
        return error.InvalidLength;
    }

    fn strings(c: *Cursor) !u32 {
        const n = try c.natural();
        if (n == 0) return error.EmptyList;
        for (0..n) |_| _ = try c.text();
        return n;
    }

    fn ascii(c: *Cursor, n: usize) ![]const u8 {
        if (n == 0) return error.InvalidLength;
        const s = try c.take(n);
        for (s) |b| if (!std.ascii.isAscii(b)) return error.InvalidText;
        return s;
    }

    fn wide(c: *Cursor) ![]const u8 {
        const n = try c.natural();
        if (n == 0 or n % 2 != 0) return error.InvalidLength;
        return c.take(n);
    }

    fn key(c: *Cursor) !void {
        switch (try c.byte()) {
            0 => _ = try c.ascii(try c.natural()),
            1 => _ = try c.wide(),
            4 => _ = try c.int(),
            else => return error.UnknownKey,
        }
    }

    fn extra(c: *Cursor) !bundles.Options {
        if (try c.byte() != 7) return error.UnknownExtra;
        const assembly = try c.ascii(try c.byte());
        const class = try c.ascii(try c.byte());
        return .{ .assembly = assembly, .class = class, .json = try c.wide() };
    }
};

const Location = struct {
    primary: u32,
    bundle: bool,
    found: bool = false,
    last_bucket: ?u32 = null,
};

const Summary = struct {
    ids: u32,
    types: u32,
    keys: u32,
    locations: u32,
    bundles: u32 = 0,
    links: usize = 0,

    fn print(s: Summary, out: *Io.Writer, source: []const u8, size: usize) !void {
        try out.print("{s}: byte={d}, id={d}, tipe={d}, kunci={d}, lokasi={d}, bundle={d}, rujukan={d}\n", .{
            source, size, s.ids, s.types, s.keys, s.locations, s.bundles, s.links,
        });
    }
};

fn parse(allocator: Allocator, data: []const u8) !Summary {
    return parseCatalog(allocator, data, null);
}

fn parseCatalog(allocator: Allocator, data: []const u8, inventory: ?*bundles.Inventory) !Summary {
    var c = Cursor{ .data = data };
    if (!eql(u8, try c.take(5), "CCDB\x01")) return error.UnsupportedCatalog;
    if (!eql(u8, try c.text(), "AddressablesMainContentCatalog")) return error.InvalidLocator;
    _ = try c.text();
    _ = try c.text();
    _ = try c.strings();
    const prefix = "UnityEngine.ResourceManagement.ResourceProviders.";
    if (try c.int() != 2 or
        !eql(u8, try c.text(), prefix ++ "AssetBundleProvider") or
        !eql(u8, try c.text(), prefix ++ "BundledAssetProvider")) return error.UnsupportedProviders;
    const ids = try c.natural();
    if (ids == 0) return error.EmptyList;
    // Setiap ID membutuhkan setidaknya satu byte panjang dan satu byte teks.
    if (ids > (c.data.len - c.pos) / 2) return error.Truncated;
    const offsets = if (inventory != null) try allocator.alloc(u32, ids) else null;
    defer if (offsets) |list| allocator.free(list);
    for (0..ids) |i| {
        if (offsets) |list| list[i] = @intCast(c.pos);
        _ = try c.text();
    }
    var keys = try c.block();
    var buckets = try c.block();
    var rows = try c.block();
    var extra = try c.block();
    const types = try c.strings();
    if (try c.int() != 0) return error.UnsupportedPrefixes;
    try c.finish();

    const count = try keys.natural();
    const total = try rows.natural();
    // Batasi alokasi dari ukuran fisik blok, sebelum memakai hitungan masukan.
    if (count == 0 or count != try buckets.natural() or count > (buckets.data.len - 4) / 12)
        return error.InvalidBucketCount;
    if (total == 0 or @as(u64, total) * 28 != rows.data.len - 4) return error.InvalidLocationCount;

    var summary = Summary{ .ids = ids, .types = types, .keys = count, .locations = total };
    const locations = try allocator.alloc(Location, total);
    defer allocator.free(locations);
    const dependencies = try allocator.alloc(bool, count);
    defer allocator.free(dependencies);
    @memset(dependencies, false);

    for (locations) |*loc| {
        const id = try rows.index(ids);
        const provider = try rows.index(2);
        const dependency = try rows.int();
        _ = try rows.int();
        const offset = try rows.int();
        loc.* = .{ .primary = try rows.index(count), .bundle = provider == 0 };
        _ = try rows.index(types);
        if (loc.bundle) {
            if (dependency != -1 or offset != extra.pos) return error.InvalidBundle;
            const options = try extra.extra();
            if (inventory) |inv| {
                var item = Cursor{ .data = data, .pos = offsets.?[id] };
                try inv.add(try item.text(), options);
            }
            summary.bundles += 1;
        } else {
            if (dependency < 0 or dependency >= count or offset != -1) return error.InvalidDependency;
            dependencies[@intCast(dependency)] = true;
        }
    }
    try extra.finish();

    // Daftar kunci dibaca sekali, termasuk jika banyak lokasi berbagi dependensi.
    for (dependencies, 0..) |is_dependency, number| {
        const i: u32 = @intCast(number);
        if (try buckets.natural() != keys.pos) return error.InvalidKeyOffset;
        try keys.key();
        const n = try buckets.natural();
        if (n == 0 or n > total) return error.InvalidBucketSize;
        for (0..n) |_| {
            const loc = &locations[try buckets.index(total)];
            if (loc.last_bucket == i) return error.DuplicateLocation;
            loc.last_bucket = i;
            if (loc.primary == i) loc.found = true;
            if (is_dependency and !loc.bundle) return error.InvalidDependency;
        }
        summary.links += n;
    }
    try keys.finish();
    try buckets.finish();
    for (locations) |loc| if (!loc.found) return error.MissingPrimary;
    return summary;
}

fn marker(raw: []const u8) ![]const u8 {
    if (raw.len < 32) return error.InvalidMarker;
    const tail = raw[32..];
    if (tail.len != 0 and !eql(u8, tail, "\n") and !eql(u8, tail, "\r\n")) return error.InvalidMarker;
    for (raw[0..32]) |b| if (!std.ascii.isHex(b) or std.ascii.isUpper(b)) return error.InvalidMarker;
    return raw[0..32];
}

const Pair = struct {
    data: []const u8,
    raw: []const u8,
    text: []const u8,

    fn read(io: Io, arena: Allocator, path: []const u8, comptime stem: []const u8) !Pair {
        const dir = try Io.Dir.cwd().openDir(io, path, .{});
        defer dir.close(io);
        const raw = try readFile(dir, io, arena, stem ++ ".hash", 34);
        const text = try marker(raw);
        const data = try readFile(dir, io, arena, stem ++ ".bytes", 96 * 1024 * 1024);
        return .{ .data = data, .raw = raw, .text = text };
    }

    fn readFile(dir: Io.Dir, io: Io, arena: Allocator, name: []const u8, limit: usize) ![]const u8 {
        const stat = try dir.statFile(io, name, .{ .follow_symlinks = false });
        if (stat.kind != .file) return error.NotRegularFile;
        if (stat.size > limit) return error.StreamTooLong;
        const file = try dir.openFile(io, name, .{});
        defer file.close(io);
        // Satu byte tambahan mendeteksi pertumbuhan berkas sejak stat.
        const buf = try arena.alloc(u8, @as(usize, @intCast(stat.size)) + 1);
        const n = try file.readPositionalAll(io, buf, 0);
        if (n != stat.size) return error.SizeChanged;
        return buf[0..n];
    }
};

fn comparison(same: bool) []const u8 {
    return if (same) "sama" else "berbeda";
}

fn inspect(init: std.process.Init, resource: []const u8, profile: []const u8) !void {
    const arena = init.arena.allocator();
    const a = try Pair.read(init.io, arena, resource, "Catalog/Windows/catalog_Windows");
    const b = try Pair.read(init.io, arena, profile, "catalog_Remote");
    const same = eql(u8, a.data, b.data);
    const win = try parse(init.gpa, a.data);
    const cache = if (same) win else try parse(init.gpa, b.data);
    var buf: [1024]u8 = undefined;
    var out: Io.File.Writer = .init(.stdout(), init.io, &buf);
    try win.print(&out.interface, "Windows", a.data.len);
    try cache.print(&out.interface, "Profil", b.data.len);
    try out.interface.print("Perbandingan: katalog={s}, hash-mentah={s}, hash-teks={s}\n", .{
        comparison(same), comparison(eql(u8, a.raw, b.raw)), comparison(eql(u8, a.text, b.text)),
    });
    try out.interface.flush();
}

fn inspectBundles(init: std.process.Init, resource: []const u8) !void {
    const pair = try Pair.read(init.io, init.arena.allocator(), resource, "Catalog/Windows/catalog_Windows");
    var inv = bundles.Inventory.init(init.gpa);
    defer inv.deinit();
    _ = try parseCatalog(init.gpa, pair.data, &inv);
    const root = try Io.Dir.cwd().openDir(init.io, resource, .{});
    defer root.close(init.io);
    try inv.compare(root, init.io);
}

pub fn main(init: std.process.Init) !u8 {
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    if (args.len != 3) {
        std.debug.print(
            \\Penggunaan: kei-ccdb <direktori Resource> <direktori profil Unity>
            \\            kei-ccdb bundle <direktori Resource>
            \\
        , .{});
        return 2;
    }
    const result = if (eql(u8, args[1], "bundle")) inspectBundles(init, args[2]) else inspect(init, args[1], args[2]);
    result catch |err| {
        std.log.err("Pemeriksaan CCDB gagal: {t}", .{err});
        return 1;
    };
    return 0;
}

const expectError = std.testing.expectError;

test "K-07 menolak opsi yang hanya lolos pemeriksaan struktur K-04" {
    var c = Cursor{ .data = "\x07\x01x\x01y\x04\x00\x00\x00{\x00}\x00" };
    const opt = try c.extra();
    try c.finish();
    var inv = bundles.Inventory.init(std.testing.allocator);
    defer inv.deinit();
    try expectError(error.InvalidOptionsType, inv.add("{PlatformUtils.AddressableLoadPath}\\a.bundle", opt));
}

test "penanda membedakan perubahan nilai, akhir baris dan sisipan" {
    const sample = "0123456789abcdef0123456789abcdef";
    inline for (.{ "", "\n", "\r\n" }) |tail|
        try std.testing.expectEqualStrings(sample, try marker(sample ++ tail));
    inline for (.{ sample ++ "\r", sample ++ "\n\n", sample[0..12] ++ "\n" ++ sample[12..], "F" ++ sample[1..], sample[1..] }) |bad|
        try expectError(error.InvalidMarker, marker(bad));
}

test "panjang teks 7 bit menghitung byte, menolak limpahan dan UTF-8 rusak" {
    const value = @as([281]u8, @splat('a')) ++ "é";
    var c = Cursor{ .data = "\x9b\x02" ++ value };
    try std.testing.expectEqualStrings(value, try c.text());
    try c.finish();
    inline for (.{ "\x81\x00a", "\x80\x80\x80\x80\x08", "\xff\xff\xff\xff\xff" }) |s| {
        var bad = Cursor{ .data = s };
        try expectError(error.InvalidLength, bad.text());
    }
    var bad = Cursor{ .data = "\x01\xff" };
    try expectError(error.InvalidText, bad.text());
    var short = Cursor{ .data = "\x9b" };
    try expectError(error.Truncated, short.text());
}

test "blok tidak dapat meminjam byte dari blok sesudahnya" {
    var c = Cursor{ .data = "\x05\x00\x00\x00\x00\x01\x00\x00\x00a" };
    var keys = try c.block();
    try expectError(error.Truncated, keys.key());
    try std.testing.expectEqual(@as(u8, 'a'), try c.byte());
}

test "tag kunci menyimpan panjang byte atau empat byte tetap" {
    var c = Cursor{ .data = "\x01\x02\x00\x00\x00X\x00\x04\xff\xff\xff\xff" };
    try c.key();
    try c.key();
    try c.finish();
    var odd = Cursor{ .data = "\x01\x01\x00\x00\x00X" };
    try expectError(error.InvalidLength, odd.key());
    var invalid = Cursor{ .data = "\x00\x01\x00\x00\x00\x80" };
    try expectError(error.InvalidText, invalid.key());
}

test "satu lokasi tanpa dependensi valid hanya jika semua blok lengkap" {
    const zero = "\x00\x00\x00\x00";
    const one = "\x01\x00\x00\x00";
    const first = "UnityEngine.ResourceManagement.ResourceProviders.AssetBundleProvider";
    const second = "UnityEngine.ResourceManagement.ResourceProviders.BundledAssetProvider";
    const data = "CCDB\x01\x1eAddressablesMainContentCatalog\x02{}\x02{}" ++ one ++ "\x02{}" ++
        "\x02\x00\x00\x00" ++ [_]u8{first.len} ++ first ++ [_]u8{second.len} ++ second ++ one ++ "\x01a" ++
        "\x09\x00\x00\x00" ++ one ++ "\x04" ++ zero ++
        "\x10\x00\x00\x00" ++ one ++ "\x04\x00\x00\x00" ++ one ++ zero ++
        "\x20\x00\x00\x00" ++ one ++ zero ++ zero ++ "\xff\xff\xff\xff" ++ zero ++ zero ++ zero ++ zero ++
        "\x0d\x00\x00\x00\x07\x01x\x01y\x04\x00\x00\x00{\x00}\x00" ++ one ++ "\x02{}" ++ zero;
    const s = try parse(std.testing.allocator, data);
    try std.testing.expect(s.bundles == 1 and s.links == 1);
    for (0..data.len) |n| {
        if (parse(std.testing.allocator, data[0..n])) |_| return error.AcceptedTruncation else |_| {}
    }
}
