const std = @import("std");
const eql = std.mem.eql;

const prefix = "\x02\x01\x00\x00\x00";
const zero = "\x00\x00\x00\x00";
const name = "\xfb\xff\xff\xff\x04\x00\x00\x00a.db";
const table = prefix ++ name ++ "\x04" ++ name ++
    "\x26\x39\xf4\xcb" ++ zero ++ "\x01\xff\xff\xff\xff" ++ zero;
const media = prefix ++ "\xf8\xff\xff\xff\x07\x00\x00\x00video/a" ++
    "\x03\xf4\xff\xff\xff\x0b\x00\x00\x00Video/a.mp4" ++
    "\x01\x00\x00\x00\x02\x00\x00\x00" ++ zero;
const db_bytes = "123456789";

fn verifyHash(data: []const u8, marker: []const u8) !u32 {
    const integer = std.mem.cutSuffix(u8, marker, "\r\n") orelse
        std.mem.cutSuffix(u8, marker, "\n") orelse marker;
    if (integer.len == 0) return error.InvalidHash;
    for (integer) |c| if (!std.ascii.isDigit(c)) return error.InvalidHash;
    const expected = std.fmt.parseUnsigned(u32, integer, 10) catch return error.InvalidHash;
    const actual = std.hash.XxHash32.hash(0, data);
    if (actual != expected) return error.HashMismatch;
    return actual;
}

const Reader = struct {
    remaining: []const u8,

    fn integer(self: *Reader, comptime T: type) !T {
        const n = @sizeOf(T);
        if (self.remaining.len < n) return error.Truncated;
        const value = std.mem.readInt(T, self.remaining[0..n], .little);
        self.remaining = self.remaining[n..];
        return value;
    }

    fn text(self: *Reader) ![]const u8 {
        const n = ~try self.integer(u32);
        if (n == 0 or n != try self.integer(u32)) return error.InvalidLength;
        if (n > self.remaining.len) return error.Truncated;
        const slice = self.remaining[0..n];
        for (slice) |c| if (!std.ascii.isAscii(c)) return error.UnsupportedText;
        self.remaining = self.remaining[n..];
        return slice;
    }

    fn count(self: *Reader) !i32 {
        if (try self.integer(u8) != 2) return error.UnsupportedCatalog;
        const n = try self.integer(i32);
        if (n < 0) return error.InvalidCount;
        return n;
    }

    fn finish(self: *Reader) !void {
        if (try self.integer(u32) != 0 or self.remaining.len != 0) return error.UnexpectedTail;
    }
};

fn readDatabase(data: []const u8, contents: []const u8) !u32 {
    var p = Reader{ .remaining = data };
    if (try p.count() != 1) return error.ExpectedOneTable;
    const key = try p.text();
    if (try p.integer(u8) != 4) return error.UnsupportedTable;
    const file = try p.text();
    if (!eql(u8, key, file)) return error.KeyMismatch;
    if (!eql(u8, file, "a.db")) return error.UnknownFile;
    const expected = try p.integer(u64);
    if (expected == 0 or expected > std.math.maxInt(u32)) return error.InvalidCrc;
    if (try p.integer(u8) != 1 or try p.integer(i32) != -1) return error.InvalidDatabase;
    try p.finish();
    const crc = std.hash.Crc32.hash(contents);
    if (crc != expected) return error.CrcMismatch;
    return crc;
}

fn countMedia(data: []const u8) !i32 {
    var p = Reader{ .remaining = data };
    const n = try p.count();
    var i: i32 = 0;
    while (i < n) : (i += 1) {
        _ = try p.text();
        if (try p.integer(u8) != 3) return error.UnsupportedMedia;
        _ = try p.text();
        _ = try p.integer(i32);
        _ = try p.integer(i32);
    }
    try p.finish();
    return n;
}

pub fn main() !void {
    const ht = try verifyHash(table, "725546267\r\n");
    const hm = try verifyHash(media, "4033022361\r\n");
    const n = try countMedia(media);
    const crc = try readDatabase(table, db_bytes);
    std.debug.print("Tabel: XXH32={d}, a.db CRC-32={d}\n", .{ ht, crc });
    std.debug.print("Media: XXH32={d}, entri={d}\n", .{ hm, n });
}

test "dua byte menjadi satu angka" {
    var p = Reader{ .remaining = "\x02\x01!" };
    try std.testing.expect(try p.integer(u16) == 258);
    try std.testing.expectEqualStrings("!", p.remaining);
}

test "dua katalog dan satu basis data cocok" {
    _ = try verifyHash(table, "725546267\r\n");
    _ = try verifyHash(media, "4033022361\n");
    try std.testing.expect(try readDatabase(table, db_bytes) == 3421780262);
    try std.testing.expect(try countMedia(media) == 1);
    try std.testing.expect(try countMedia("\x02" ++ zero ++ zero) == 0);
}

test "penanda rusak, katalog berubah, isi berubah" {
    try std.testing.expectError(error.InvalidHash, verifyHash(table, "725546267 "));
    try std.testing.expectError(error.HashMismatch, verifyHash(table ++ "!", "725546267"));
    try std.testing.expectError(error.CrcMismatch, readDatabase(table, "123456780"));
}

test "potongan, panjang palsu dan ekor tambahan" {
    for (0..table.len) |i| {
        try std.testing.expectError(error.Truncated, readDatabase(table[0..i], db_bytes));
    }
    var p = Reader{ .remaining = "\xfb\xff\xff\xff\x03\x00\x00\x00a.db" };
    try std.testing.expectError(error.InvalidLength, p.text());
    try std.testing.expectError(error.UnexpectedTail, countMedia(media ++ "!"));
}
