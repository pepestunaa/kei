const std = @import("std");
const Io = std.Io;
const catalog = @import("catalog.zig");
const members = @import("members.zig");

const Pair = struct {
    data: []const u8,
    hash: u32,

    fn read(dir: Io.Dir, io: Io, arena: std.mem.Allocator, comptime stem: []const u8) !Pair {
        const data = try dir.readFileAlloc(io, stem ++ ".bytes", arena, .limited(16 * 1024 * 1024 + 1));
        const sidecar = try dir.readFileAlloc(io, stem ++ ".hash", arena, .limited(33));
        return .{ .data = data, .hash = try catalog.verifyHash(data, sidecar) };
    }
};

fn checkFile(dir: Io.Dir, io: Io, table: catalog.Table) !void {
    const stat = try dir.statFile(io, table.name, .{ .follow_symlinks = false });
    if (stat.kind != .file) return error.NotRegularFile;
    const expected = table.crc orelse return;
    const file = try dir.openFile(io, table.name, .{});
    defer file.close(io);
    var crc = std.hash.Crc32.init();
    var buffer: [64 * 1024]u8 = undefined;
    var offset: u64 = 0;
    while (true) {
        const n = try file.readPositionalAll(io, &buffer, offset);
        crc.update(buffer[0..n]);
        offset += n;
        if (n < buffer.len) break;
    }
    if (offset != stat.size or crc.final() != expected) return error.CrcMismatch;
}

fn inspect(init: std.process.Init, path: []const u8, check_members: bool) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const root = try Io.Dir.cwd().openDir(io, path, .{});
    defer root.close(io);
    const tables = try Pair.read(root, io, arena, "Catalog/TableBundles/TableCatalog");
    if (check_members) return members.inspect(root, io, arena, tables.data);
    const media = try Pair.read(root, io, arena, "Catalog/MediaResources/MediaCatalog");
    const media_count = try catalog.mediaCount(media.data);
    var it = try catalog.Tables.init(tables.data);
    const count = it.remaining;
    const preload = try root.openDir(io, "Preload/TableBundles", .{});
    defer preload.close(io);
    const game_data = try root.openDir(io, "GameData/TableBundles", .{});
    defer game_data.close(io);

    var preloaded: usize = 0;
    var databases: usize = 0;
    var includes: usize = 0;
    while (try it.next()) |table| {
        checkFile(if (table.preload) preload else game_data, io, table) catch |err| {
            std.log.err("Berkas tabel: {s}", .{table.name});
            return err;
        };
        if (table.preload) preloaded += 1;
        if (table.crc != null) databases += 1;
        includes += table.includes;
    }

    var buffer: [512]u8 = undefined;
    var out: Io.File.Writer = .init(.stdout(), io, &buffer);
    try out.interface.print(
        \\TableCatalog: XXH32={d}, entri={d}, Preload={d}, GameData={d}
        \\Berkas: CRC basis data cocok={d}, ZIP ditemukan={d}, Includes={d}
        \\MediaCatalog: XXH32={d}, entri={d}
        \\
    , .{ tables.hash, count, preloaded, count - preloaded, databases, count - databases, includes, media.hash, media_count });
    try out.interface.flush();
}

pub fn main(init: std.process.Init) !u8 {
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    const check_members = args.len > 1 and std.mem.eql(u8, args[1], "anggota");
    const path_index: usize = if (check_members) 2 else 1;
    if (args.len != path_index + 1) {
        std.debug.print("Penggunaan: kei-katalog [anggota] <direktori Resource>\n", .{});
        return 2;
    }
    inspect(init, args[path_index], check_members) catch |err| {
        std.log.err("Pemeriksaan katalog gagal: {t}", .{err});
        return 1;
    };
    return 0;
}

test "mode anggota memeriksa ekor katalog sebelum menyimpulkan tidak ada ZIP" {
    const io = std.testing.io;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    try tmp.dir.createDirPath(io, "Preload/TableBundles");
    try tmp.dir.createDirPath(io, "GameData/TableBundles");
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const empty = "\x02\x00\x00\x00\x00\x00\x00\x00\x00";
    try std.testing.expectError(error.UnexpectedTail, members.inspect(tmp.dir, io, arena.allocator(), empty ++ "x"));
    try std.testing.expectError(error.NoArchives, members.inspect(tmp.dir, io, arena.allocator(), empty));
}

test "CRC membaca lebih dari satu blok, mendeteksi perubahan dan berkas hilang" {
    const io = std.testing.io;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    const data: [72_000]u8 = @splat('A');
    const table: catalog.Table = .{
        .name = "contoh.db",
        .preload = true,
        .crc = std.hash.Crc32.hash(&data),
        .includes = 0,
    };
    try std.testing.expectError(error.FileNotFound, checkFile(tmp.dir, io, table));
    try tmp.dir.writeFile(io, .{ .sub_path = table.name, .data = &data });
    try checkFile(tmp.dir, io, table);
    try tmp.dir.writeFile(io, .{ .sub_path = table.name, .data = data[0 .. data.len - 1] });
    try std.testing.expectError(error.CrcMismatch, checkFile(tmp.dir, io, table));
}
