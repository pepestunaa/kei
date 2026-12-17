const std = @import("std");
const Io = std.Io;
const json = std.json;
const Allocator = std.mem.Allocator;

const Table = json.ArrayHashMap(json.Value);
const Config = struct {
    StringTable: Table,
    NumberTable: Table,
    BoolTable: Table,

    fn parse(arena: Allocator, bytes: []const u8) !Config {
        const data = std.mem.cutPrefix(u8, bytes, "\xef\xbb\xbf") orelse bytes;
        // Parse the original number token to avoid rounding through f64.
        const cfg = try json.parseFromSliceLeaky(Config, arena, data, .{ .parse_numbers = false });
        for (cfg.StringTable.map.values()) |value| {
            if (value != .string) return error.ExpectedString;
        }
        for (cfg.NumberTable.map.values()) |*value| {
            if (value.* != .number_string) return error.ExpectedInteger;
            const n = std.fmt.parseInt(i64, value.number_string, 10) catch return error.ExpectedInteger;
            value.* = .{ .integer = n };
        }
        for (cfg.BoolTable.map.values()) |value| {
            if (value != .bool) return error.ExpectedBoolean;
        }
        return cfg;
    }

    fn read(dir: Io.Dir, io: Io, arena: Allocator, name: []const u8) !Config {
        const info = try dir.statFile(io, name, .{ .follow_symlinks = false });
        if (info.kind != .file) return error.NotRegularFile;
        const bytes = try dir.readFileAlloc(io, name, arena, .limited(64 * 1024 + 1));
        return parse(arena, bytes);
    }
};

const Merge = struct {
    values: json.ObjectMap,
    common: usize = 0,
    different: usize = 0,

    fn apply(arena: Allocator, global: Table, local: Table) !Merge {
        // Keep both inputs intact so the report can distinguish missing and empty values.
        var result = Merge{ .values = try global.map.clone(arena) };
        for (local.map.keys(), local.map.values()) |key, value| {
            const old = try result.values.fetchPut(arena, key, value) orelse continue;
            result.common += 1;
            const same = switch (value) {
                .string => |s| std.mem.eql(u8, old.value.string, s),
                .integer => |n| old.value.integer == n,
                .bool => |b| old.value.bool == b,
                else => unreachable,
            };
            if (!same) result.different += 1;
        }
        return result;
    }
};

fn state(value: ?json.Value) []const u8 {
    const v = value orelse return "absen";
    return if (v.string.len == 0) "kosong" else "terisi";
}

fn report(arena: Allocator, global: Config, local: Config, out: *Io.Writer) !void {
    var result: Config = undefined;
    inline for (@typeInfo(Config).@"struct".field_names) |name| {
        const a = @field(global, name);
        const b = @field(local, name);
        const merged = try Merge.apply(arena, a, b);
        @field(result, name) = .{ .map = merged.values };
        const g = a.map.count();
        const l = b.map.count();
        try out.print(
            "{s}: global={d}, lokal={d}, bersama={d}, berbeda={d}, hanya-global={d}, hanya-lokal={d}, hasil={d}\n",
            .{ name, g, l, merged.common, merged.different, g - merged.common, l - merged.common, merged.values.count() },
        );
    }
    for ([_][]const u8{ "LastServer", "LastRegion" }) |key| {
        const a = global.StringTable.map.get(key);
        const b = local.StringTable.map.get(key);
        const source = if (b != null) "lokal" else if (a != null) "global" else "absen";
        try out.print("{s}: global={s}, lokal={s}, sumber={s}, hasil={s}\n", .{
            key, state(a), state(b), source, state(result.StringTable.map.get(key)),
        });
    }
}

fn inspect(init: std.process.Init, path: []const u8) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const dir = try Io.Dir.cwd().openDir(io, path, .{});
    defer dir.close(io);
    const global = try Config.read(dir, io, arena, "GlobalConfig.json");
    const local = try Config.read(dir, io, arena, "LocalConfig.json");
    var buffer: [1024]u8 = undefined;
    var out: Io.File.Writer = .init(.stdout(), io, &buffer);
    try report(arena, global, local, &out.interface);
    try out.interface.flush();
}

pub fn main(init: std.process.Init) !u8 {
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    if (args.len != 2) {
        std.debug.print("Penggunaan: kei-konfig <direktori>\n", .{});
        return 2;
    }
    inspect(init, args[1]) catch |err| {
        std.log.err("Pemeriksaan konfigurasi gagal: {t}", .{err});
        return 1;
    };
    return 0;
}

const expect = std.testing.expect;
const expectError = std.testing.expectError;
const expectString = std.testing.expectEqualStrings;

test "nilai kosong, nol dan salah menimpa per kunci tanpa menghapus sumber" {
    var storage = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer storage.deinit();
    const arena = storage.allocator();
    const a = try Config.parse(arena,
        \\{"StringTable":{"k":"awal","K":"tetap"},"NumberTable":{"k":7},"BoolTable":{"k":true}}
    );
    const b = try Config.parse(arena,
        \\{"StringTable":{"k":"","baru":"lokal"},"NumberTable":{"k":0},"BoolTable":{"k":false}}
    );
    const strings = try Merge.apply(arena, a.StringTable, b.StringTable);
    const numbers = try Merge.apply(arena, a.NumberTable, b.NumberTable);
    const flags = try Merge.apply(arena, a.BoolTable, b.BoolTable);
    try expect(strings.values.count() == 3 and strings.common == 1 and strings.different == 1);
    try expectString("", strings.values.get("k").?.string);
    try expectString("tetap", strings.values.get("K").?.string);
    try expectString("lokal", strings.values.get("baru").?.string);
    try expect(numbers.values.get("k").?.integer == 0 and numbers.different == 1);
    try expect(!flags.values.get("k").?.bool and flags.different == 1);
    try expectString("awal", a.StringTable.map.get("k").?.string);
    try expect(!a.StringTable.map.contains("baru") and !b.StringTable.map.contains("K"));
}

test "angka Int64 tidak membulat dan perbandingan memakai nilai sesudah dekode" {
    var storage = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer storage.deinit();
    const arena = storage.allocator();
    const a = try Config.parse(arena,
        \\{"StringTable":{"a":"sama"},"NumberTable":{"x":9223372036854775806,"y":-9223372036854775808,"z":0},"BoolTable":{}}
    );
    const b = try Config.parse(arena,
        \\{"BoolTable":{},"StringTable":{"\u0061":"sam\u0061"},"NumberTable":{"x":9223372036854775807,"z":-0}}
    );
    const strings = try Merge.apply(arena, a.StringTable, b.StringTable);
    try expect(strings.common == 1 and strings.different == 0);
    const numbers = try Merge.apply(arena, a.NumberTable, b.NumberTable);
    try expect(numbers.common == 2 and numbers.different == 1);
    try expect(numbers.values.get("x").?.integer == std.math.maxInt(i64));
    try expect(numbers.values.get("y").?.integer == std.math.minInt(i64));
}

test "laporan membedakan sumber dan keadaan tanpa mencetak data profil" {
    var storage = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer storage.deinit();
    const arena = storage.allocator();
    const a = try Config.parse(arena,
        \\{"StringTable":{"LastServer":"rahasia","LastRegion":""},"NumberTable":{},"BoolTable":{}}
    );
    const b = try Config.parse(arena, "\xef\xbb\xbf" ++
        \\{"StringTable":{"LastServer":"","privat":"rahasia"},"NumberTable":{},"BoolTable":{}}
    );
    var buffer: [512]u8 = undefined;
    var out = Io.Writer.fixed(&buffer);
    try report(arena, a, b, &out);
    try expectString(
        \\StringTable: global=2, lokal=2, bersama=1, berbeda=1, hanya-global=1, hanya-lokal=1, hasil=3
        \\NumberTable: global=0, lokal=0, bersama=0, berbeda=0, hanya-global=0, hanya-lokal=0, hasil=0
        \\BoolTable: global=0, lokal=0, bersama=0, berbeda=0, hanya-global=0, hanya-lokal=0, hasil=0
        \\LastServer: global=terisi, lokal=kosong, sumber=lokal, hasil=kosong
        \\LastRegion: global=kosong, lokal=absen, sumber=global, hasil=kosong
        \\
    , out.buffered());
}

test "sumber absen bila kunci hilang, lokal bila kedua nilai sama" {
    var storage = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer storage.deinit();
    const arena = storage.allocator();
    const cfg = try Config.parse(arena,
        \\{"StringTable":{"LastRegion":"contoh"},"NumberTable":{},"BoolTable":{}}
    );
    var buffer: [512]u8 = undefined;
    var out = Io.Writer.fixed(&buffer);
    try report(arena, cfg, cfg, &out);
    try expect(std.mem.endsWith(u8, out.buffered(),
        \\LastServer: global=absen, lokal=absen, sumber=absen, hasil=absen
        \\LastRegion: global=terisi, lokal=terisi, sumber=lokal, hasil=terisi
        \\
    ));
}

test "tabel wajib, nama ganda dan tipe nilai diperiksa sebelum penggabungan" {
    var storage = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer storage.deinit();
    const arena = storage.allocator();
    try expectError(error.MissingField, Config.parse(arena, "{}"));
    try expectError(error.UnknownField, Config.parse(arena, "{\"lain\":{}}"));
    try expectError(error.DuplicateField, Config.parse(arena, "{\"BoolTable\":{},\"BoolTable\":{}}"));
    try expectError(error.DuplicateField, Config.parse(arena, "{\"NumberTable\":{\"x\":1,\"\\u0078\":2}}"));
    try expectError(error.UnexpectedToken, Config.parse(arena, "{\"StringTable\":null}"));
    try expectError(error.ExpectedString, Config.parse(arena,
        \\{"StringTable":{"x":[]},"NumberTable":{},"BoolTable":{}}
    ));
    try expectError(error.ExpectedBoolean, Config.parse(arena,
        \\{"StringTable":{},"NumberTable":{},"BoolTable":{"x":1}}
    ));
    inline for (.{ "true", "null", "\"7\"", "1.0", "1e2", "-9223372036854775809", "9223372036854775808" }) |n| {
        const data = "{\"StringTable\":{},\"NumberTable\":{\"x\":" ++ n ++ "},\"BoolTable\":{}}";
        try expectError(error.ExpectedInteger, Config.parse(arena, data));
    }
}
