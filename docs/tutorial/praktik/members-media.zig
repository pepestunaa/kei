const std = @import("std");
const eql = std.mem.eql;

// Python's zipfile produced this test archive with two empty Deflate members.
const zero = "\x00\x00\x00\x00";
const attributes = "\x14\x00\x00\x00\x08\x00\x00\x00\x21\x00" ++ zero ++ "\x02\x00\x00\x00" ++ zero;
const local_header = "PK\x03\x04" ++ attributes;
const central_header = "PK\x01\x02\x14\x00" ++ attributes;
const extra = zero ++ zero ++ "\x00\x00\x80\x01";
const archive = local_header ++ "\x06\x00\x00\x00Y.JSON\x03\x00" ++
    local_header ++ "\x07\x00\x00\x00x.bytes\x03\x00" ++
    central_header ++ "\x06\x00" ++ extra ++ zero ++ "Y.JSON" ++
    central_header ++ "\x07\x00" ++ extra ++ "\x26\x00\x00\x00x.bytes" ++
    "PK\x05\x06" ++ zero ++ "\x02\x00\x02\x00\x69\x00\x00\x00\x4d\x00\x00\x00\x00\x00";
const expected_names = [2][]const u8{ "rawdata/a/x.bytes", "rawdata/b/y.json" };

fn basename(path: []const u8) ![]const u8 {
    const relative = std.mem.cutPrefix(u8, path, "rawdata/") orelse return error.InvalidMemberName;
    var parts = std.mem.splitScalar(u8, relative, '/');
    var result: []const u8 = "";
    while (parts.next()) |s| {
        if (s.len == 0 or eql(u8, s, ".") or eql(u8, s, "..")) return error.InvalidMemberName;
        for (s) |c| {
            if (!std.ascii.isLower(c) and !std.ascii.isDigit(c) and
                c != '.' and c != '-' and c != '_') return error.InvalidMemberName;
        }
        result = s;
    }
    if (result.len > 255) return error.InvalidMemberName;
    return result;
}

fn directory(data: []const u8, count: usize) ![]const u8 {
    if (data.len < 22) return error.TruncatedZip;
    const limit = data.len - 22;
    const end = std.mem.bytesToValue(std.zip.EndRecord, data[limit..][0..22]);
    if (!eql(u8, &end.signature, "PK\x05\x06") or end.comment_len != 0 or
        end.disk_number != 0 or end.central_directory_disk_number != 0 or
        end.need_zip64()) return error.UnsupportedZip;
    if (end.record_count_total != count or end.record_count_disk != count)
        return error.MemberCountMismatch;
    const start = end.central_directory_offset;
    if (start > limit or limit - start != end.central_directory_size) return error.InvalidDirectory;
    return data[start..limit];
}

fn checkZip(data: []const u8, includes: [2][]const u8) !usize {
    const names = [_][]const u8{ try basename(includes[0]), try basename(includes[1]) };
    if (eql(u8, names[0], names[1])) return error.AmbiguousMember;
    var matched = [2]bool{ false, false };
    var remaining = try directory(data, names.len);
    for (0..names.len) |_| {
        if (remaining.len < 46) return error.InvalidDirectory;
        const h = std.mem.bytesToValue(std.zip.CentralDirectoryFileHeader, remaining[0..46]);
        remaining = remaining[46..];
        if (!eql(u8, &h.signature, "PK\x01\x02") or h.extra_len != 0 or h.comment_len != 0)
            return error.UnsupportedMember;
        const n = h.filename_len;
        if (n == 0 or n > remaining.len) return error.InvalidMemberName;
        const member = remaining[0..n];
        remaining = remaining[n..];
        for (names, 0..) |target, i| {
            if (!std.ascii.eqlIgnoreCase(member, target)) continue;
            if (matched[i]) return error.DuplicateMember;
            matched[i] = true;
            break;
        } else return error.UnexpectedMember;
    }
    if (remaining.len != 0) return error.InvalidDirectory;
    return names.len;
}

const Row = struct { key: []const u8, path: []const u8, location: i32, kind: i32 };
const File = struct { location: i32, path: []const u8 };
const entries = [_]Row{
    .{ .key = "video/a", .path = "Video/a.mp4", .location = 1, .kind = 2 },
    .{ .key = "audio/b/x", .path = "Audio/B/x.ogg", .location = 2, .kind = 1 },
    .{ .key = "audio/b/y", .path = "Audio/B/y.ogg", .location = 2, .kind = 1 },
    .{ .key = "uis/p", .path = "UIs/p.PNG", .location = 3, .kind = 3 },
    .{ .key = "video/hilang", .path = "Video/hilang.mp4", .location = 3, .kind = 2 },
};
const disk = [_]File{
    .{ .location = 1, .path = "Video/a.mp4" },
    .{ .location = 2, .path = "Audio/B.molru" },
    .{ .location = 3, .path = "UIs/p.PNG" },
    .{ .location = 3, .path = "UIs.molru" },
    .{ .location = 3, .path = "lain.bin" },
};

fn parent(b: Row) ![]const u8 {
    if (b.location < 1 or b.location > 3) return error.InvalidStorage;
    if (b.location == 1 and !std.mem.startsWith(u8, b.path, "Audio/") and
        !std.mem.startsWith(u8, b.path, "Video/")) return error.InvalidMediaPath;
    const dot = std.mem.findScalarLast(u8, b.path, '.') orelse return error.InvalidMediaPath;
    const stem = b.path[0..dot];
    const slash = std.mem.findScalarLast(u8, stem, '/') orelse return error.InvalidMediaPath;
    var parts = std.mem.splitScalar(u8, stem, '/');
    while (parts.next()) |s| {
        if (s.len == 0) return error.InvalidMediaPath;
        for (s) |c| if (!std.ascii.isAlphanumeric(c) and c != '-' and c != '_') return error.InvalidMediaPath;
    }
    const ext = b.path[dot + 1 ..];
    const equalIgnoreCase = std.ascii.eqlIgnoreCase;
    const valid = switch (b.kind) {
        1 => equalIgnoreCase(ext, "ogg"),
        2 => equalIgnoreCase(ext, "mp4"),
        3 => equalIgnoreCase(ext, "png") or equalIgnoreCase(ext, "jpg"),
        else => return error.InvalidMediaType,
    };
    if (!valid) return error.MediaTypeMismatch;
    if (stem.len != b.key.len) return error.KeyMismatch;
    for (stem, b.key) |c, k| if (std.ascii.toLower(c) != k) return error.KeyMismatch;
    return stem[0..slash];
}

const Summary = struct {
    direct: usize = 0,
    candidates: usize = 0,
    both: usize = 0,
    neither: usize = 0,
    unique: usize = 0,
    remaining: usize = disk.len,
};

fn measure(rows: []const Row) !Summary {
    if (rows.len == 0) return error.EmptyMedia;
    var used: [disk.len]bool = @splat(false);
    var result: Summary = .{};
    for (rows, 0..) |b, i| {
        const folder = try parent(b);
        for (rows[0..i]) |previous| if (eql(u8, previous.key, b.key)) return error.DuplicateMediaKey;
        var direct = false;
        var package = false;
        for (disk, 0..) |file, j| {
            if (file.location != b.location) continue;
            if (std.mem.cutSuffix(u8, file.path, ".molru")) |origin| {
                if (!eql(u8, origin, folder)) continue;
                package = true;
                if (!used[j]) result.unique += 1;
            } else {
                if (!eql(u8, file.path, b.path)) continue;
                direct = true;
            }
            if (!used[j]) result.remaining -= 1;
            used[j] = true;
        }
        if (direct and package) {
            result.both += 1;
        } else if (direct) {
            result.direct += 1;
        } else if (package) {
            result.candidates += 1;
        } else {
            result.neither += 1;
        }
    }
    return result;
}

pub fn main() !void {
    const n = try checkZip(archive, expected_names);
    const h = try measure(&entries);
    std.debug.print("ZIP: anggota cocok={d}\n", .{n});
    std.debug.print("Jalur: langsung={d}, kandidat={d}, keduanya={d}, tanpa={d}, molru-unik={d}, sisa={d}\n", .{
        h.direct, h.candidates, h.both, h.neither, h.unique, h.remaining,
    });
}

test "nama akhir dan urutan terbalik" {
    try std.testing.expectEqualStrings("x.bytes", try basename(expected_names[0]));
    try std.testing.expect(try checkZip(archive, expected_names) == 2);
}

test "dua nama belum tentu pasangan yang tepat" {
    try std.testing.expectError(error.UnexpectedMember, checkZip(archive, .{ expected_names[0], "rawdata/z.bin" }));
    try std.testing.expectError(error.AmbiguousMember, checkZip(archive, .{ expected_names[0], "rawdata/b/x.bytes" }));
    try std.testing.expectError(error.InvalidMemberName, basename("rawdata/../x.bytes"));
    try std.testing.expectError(error.TruncatedZip, checkZip(archive[0..21], expected_names));
}

test "satu paket untuk dua rujukan dan empat kategori" {
    const h = try measure(&entries);
    try std.testing.expect(h.direct == 1 and h.candidates == 2 and h.both == 1 and h.neither == 1);
    try std.testing.expect(h.unique == 2 and h.remaining == 1);
}

test "lokasi lain dan leluhur jauh tidak cocok" {
    var b = entries[1];
    b.location = 3;
    try std.testing.expect((try measure(&.{b})).neither == 1);
    b.location = 2;
    b.path = "Audio/B/C/x.ogg";
    b.key = "audio/b/c/x";
    try std.testing.expect((try measure(&.{b})).neither == 1);
}

test "jenis salah dan kunci ganda ditolak" {
    var b = entries[0];
    b.kind = 1;
    try std.testing.expectError(error.MediaTypeMismatch, measure(&.{b}));
    try std.testing.expectError(error.DuplicateMediaKey, measure(&.{ entries[0], entries[0] }));
}
