const std = @import("std");
const Io = std.Io;
const zip = std.zip;
const catalog = @import("catalog.zig");
const eql = std.mem.eql;
const max_directory = 64 * 1024;

fn checkComponent(s: []const u8) !void {
    if (s.len == 0 or eql(u8, s, ".") or eql(u8, s, "..")) return error.InvalidMemberName;
    for (s) |b| {
        if (!std.ascii.isAlphanumeric(b) and b != '.' and b != '-' and b != '_') return error.InvalidMemberName;
    }
}

fn basename(path: []const u8) ![]const u8 {
    const relative = std.mem.cutPrefix(u8, path, "rawdata/") orelse return error.InvalidMemberName;
    var components = std.mem.splitScalar(u8, relative, '/');
    var last: []const u8 = "";
    while (components.next()) |part| {
        try checkComponent(part);
        for (part) |b| if (std.ascii.isUpper(b)) return error.InvalidMemberName;
        last = part;
    }
    if (last.len > 255) return error.InvalidMemberName;
    return last;
}

const Names = std.StringHashMapUnmanaged(bool);

fn checkEnd(end: zip.EndRecord, size: u64, count: u32) !void {
    if (!eql(u8, &end.signature, &zip.end_record_sig) or
        end.disk_number != 0 or end.central_directory_disk_number != 0 or
        end.comment_len != 0 or end.need_zip64()) return error.UnsupportedZip;
    if (count == 0 or count != end.record_count_disk or count != end.record_count_total)
        return error.MemberCountMismatch;
    const bytes = end.central_directory_size;
    if (bytes > max_directory or bytes < count * (@sizeOf(zip.CentralDirectoryFileHeader) + 1) or
        @as(u64, end.central_directory_offset) + bytes + @sizeOf(zip.EndRecord) != size)
        return error.InvalidDirectory;
}

fn checkDirectory(data: []const u8, end: zip.EndRecord, names: *Names) !void {
    const Header = zip.CentralDirectoryFileHeader;
    var rest = data;
    for (0..end.record_count_total) |_| {
        if (rest.len < @sizeOf(Header)) return error.InvalidDirectory;
        const item = std.mem.bytesToValue(Header, rest[0..@sizeOf(Header)]);
        rest = rest[@sizeOf(Header)..];
        const flags: u16 = @bitCast(item.flags);
        if (!eql(u8, &item.signature, &zip.central_file_header_sig) or
            item.compression_method != .deflate or (flags != 9 and flags != 0) or
            item.extra_len != 0 or item.comment_len != 0 or item.disk_number != 0 or
            item.uncompressed_size == std.math.maxInt(u32)) return error.UnsupportedMember;

        const n = item.filename_len;
        if (n > 255 or n > rest.len) return error.InvalidMemberName;
        const min_end = @as(u64, item.local_file_header_offset) + @sizeOf(zip.LocalFileHeader) + n + item.compressed_size;
        if (min_end > end.central_directory_offset) return error.InvalidMemberOffset;
        const name = rest[0..n];
        rest = rest[n..];
        try checkComponent(name);
        var lower: [255]u8 = undefined;
        const matched = names.getPtr(std.ascii.lowerString(&lower, name)) orelse return error.UnexpectedMember;
        if (matched.*) return error.DuplicateMember;
        matched.* = true;
    }
    if (rest.len != 0) return error.InvalidDirectory;
}

fn verify(dir: Io.Dir, io: Io, table: catalog.Table, names: *Names, buffer: []u8) !void {
    const stat = try dir.statFile(io, table.name, .{ .follow_symlinks = false });
    if (stat.kind != .file) return error.NotRegularFile;
    const file = try dir.openFile(io, table.name, .{});
    defer file.close(io);
    var tail: [@sizeOf(zip.EndRecord)]u8 = undefined;
    if (stat.size < tail.len or try file.readPositionalAll(io, &tail, stat.size - tail.len) != tail.len)
        return error.TruncatedZip;
    const end = std.mem.bytesToValue(zip.EndRecord, &tail);
    try checkEnd(end, stat.size, table.includes);
    const cd = buffer[0..end.central_directory_size];
    if (try file.readPositionalAll(io, cd, end.central_directory_offset) != cd.len) return error.TruncatedZip;
    try checkDirectory(cd, end, names);
}

pub fn inspect(root: Io.Dir, io: Io, arena: std.mem.Allocator, data: []const u8) !void {
    var tables = try catalog.Tables.init(data);
    const preload = try root.openDir(io, "Preload/TableBundles", .{});
    defer preload.close(io);
    const game_data = try root.openDir(io, "GameData/TableBundles", .{});
    defer game_data.close(io);
    const buffer = try arena.alloc(u8, max_directory);
    var archives: std.StringHashMapUnmanaged(void) = .empty;
    var names: Names = .empty;
    var preloaded: usize = 0;
    while (try tables.next()) |table| {
        if (table.crc != null) continue;
        const archive = try std.ascii.allocLowerString(arena, table.name);
        if ((try archives.getOrPut(arena, archive)).found_existing) return error.DuplicateArchive;
        // Setiap ZIP harus menghabiskan tepat nama yang baru didaftarkan.
        // Nama ZIP sebelumnya tetap ditandai agar tidak bisa dipakai kembali.
        var members = table.members;
        while (try members.next()) |path| {
            const entry = try names.getOrPut(arena, try basename(path));
            if (entry.found_existing) return error.AmbiguousMember;
            entry.value_ptr.* = false;
        }
        try verify(if (table.preload) preload else game_data, io, table, &names, buffer);
        if (table.preload) preloaded += table.includes;
    }
    if (archives.count() == 0) return error.NoArchives;
    var buf: [256]u8 = undefined;
    var out: Io.File.Writer = .init(.stdout(), io, &buf);
    try out.interface.print("Anggota: ZIP={d}, Includes cocok={d}, Preload={d}, GameData={d}\n", .{
        archives.count(), names.count(), preloaded, names.count() - preloaded,
    });
    try out.interface.flush();
}

test "nama akhir hanya diperoleh dari jalur relatif katalog" {
    try std.testing.expectEqualStrings("x.bytes", try basename("rawdata/table/excel/x.bytes"));
    for ([_][]const u8{
        "x.bytes",      "/rawdata/x",   "rawdata/",    "rawdata/a//x",    "rawdata/./a",
        "rawdata/../x", "rawdata/a\\x", "rawdata/x:y", "rawdata/X.bytes",
    }) |path| try std.testing.expectError(error.InvalidMemberName, basename(path));
}

test "direktori ZIP tidak boleh melampaui berkas atau kapasitas pembaca" {
    var end: zip.EndRecord = .{
        .signature = zip.end_record_sig,
        .disk_number = 0,
        .central_directory_disk_number = 0,
        .record_count_disk = 1,
        .record_count_total = 1,
        .central_directory_size = 47,
        .central_directory_offset = 80,
        .comment_len = 0,
    };
    try checkEnd(end, 149, 1);
    try std.testing.expectError(error.InvalidDirectory, checkEnd(end, 148, 1));
    try std.testing.expectError(error.MemberCountMismatch, checkEnd(end, 149, 2));
    end.central_directory_size = max_directory + 1;
    try std.testing.expectError(error.InvalidDirectory, checkEnd(end, 80 + max_directory + 1 + 22, 1));
    end.central_directory_offset = std.math.maxInt(u32);
    try std.testing.expectError(error.UnsupportedZip, checkEnd(end, 149, 1));
}
