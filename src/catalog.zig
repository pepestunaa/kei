const std = @import("std");

pub fn verifyHash(data: []const u8, sidecar: []const u8) !u32 {
    const digits = if (std.mem.endsWith(u8, sidecar, "\r\n"))
        sidecar[0 .. sidecar.len - 2]
    else if (std.mem.endsWith(u8, sidecar, "\n"))
        sidecar[0 .. sidecar.len - 1]
    else
        sidecar;
    if (digits.len == 0) return error.InvalidHash;
    for (digits) |c| if (!std.ascii.isDigit(c)) return error.InvalidHash;
    const expected = std.fmt.parseUnsigned(u32, digits, 10) catch return error.InvalidHash;
    const actual = std.hash.XxHash32.hash(0, data);
    if (actual != expected) return error.HashMismatch;
    return actual;
}

pub const Table = struct {
    name: []const u8,
    preload: bool,
    crc: ?u32,
    includes: u32,
    members: Members = .{ .cursor = .{ .rest = "" } },
};

pub const Members = struct {
    cursor: Cursor,

    pub fn next(self: *Members) !?[]const u8 {
        if (self.cursor.rest.len == 0) return null;
        return try self.cursor.text();
    }
};

// K-01 hanya mencakup bentuk MemoryPack yang teramati di dua katalog ini.
const Cursor = struct {
    rest: []const u8,

    fn int(self: *Cursor, comptime T: type) !T {
        const size = @sizeOf(T);
        if (self.rest.len < size) return error.Truncated;
        const value = std.mem.readInt(T, self.rest[0..size], .little);
        self.rest = self.rest[size..];
        return value;
    }

    fn text(self: *Cursor) ![]const u8 {
        const len = ~try self.int(u32);
        if (len == 0 or len != try self.int(u32)) return error.InvalidLength;
        if (len > self.rest.len) return error.Truncated;
        const value = self.rest[0..len];
        for (value) |c| if (!std.ascii.isAscii(c)) return error.UnsupportedText;
        self.rest = self.rest[len..];
        return value;
    }

    fn header(self: *Cursor) !u32 {
        if (try self.int(u8) != 2) return error.UnsupportedCatalog;
        const count = try self.int(i32);
        if (count < 0) return error.InvalidCount;
        return @intCast(count);
    }

    fn finish(self: *Cursor) !void {
        if (try self.int(u32) != 0 or self.rest.len != 0) return error.UnexpectedTail;
    }
};

pub const Tables = struct {
    cursor: Cursor,
    remaining: u32,

    pub fn init(data: []const u8) !Tables {
        var cursor = Cursor{ .rest = data };
        const count = try cursor.header();
        return .{ .cursor = cursor, .remaining = count };
    }

    pub fn next(self: *Tables) !?Table {
        const c = &self.cursor;
        if (self.remaining == 0) {
            try c.finish();
            return null;
        }
        const key = try c.text();
        if (try c.int(u8) != 4) return error.UnsupportedTable;
        const name = try c.text();
        if (!std.mem.eql(u8, name, key)) return error.KeyMismatch;
        // Hanya nama tunggal boleh diteruskan ke sistem berkas.
        for (name) |ch| {
            if (!std.ascii.isAlphanumeric(ch) and ch != '_' and ch != '-' and ch != '.')
                return error.InvalidName;
        }
        const crc = try c.int(u64);
        const preload = switch (try c.int(u8)) {
            0 => false,
            1 => true,
            else => return error.InvalidFlag,
        };
        const n = try c.int(i32);
        const start = c.rest;
        if (std.mem.endsWith(u8, name, ".db")) {
            if (n != -1 or !preload or crc == 0 or crc > std.math.maxInt(u32))
                return error.InvalidDatabase;
        } else if (std.mem.endsWith(u8, name, ".zip")) {
            if (n < 0 or crc != 0) return error.InvalidArchive;
            for (0..@intCast(n)) |_| _ = try c.text();
        } else return error.InvalidName;
        self.remaining -= 1;
        return .{
            .name = name,
            .preload = preload,
            .crc = if (n == -1) @intCast(crc) else null,
            .includes = if (n == -1) 0 else @intCast(n),
            .members = .{ .cursor = .{ .rest = start[0 .. start.len - c.rest.len] } },
        };
    }
};

pub const Media = struct {
    key: []const u8,
    path: []const u8,
    storage: i32,
    kind: i32,
};

pub const MediaEntries = struct {
    cursor: Cursor,
    remaining: u32,

    pub fn init(data: []const u8) !MediaEntries {
        var cursor = Cursor{ .rest = data };
        const count = try cursor.header();
        return .{ .cursor = cursor, .remaining = count };
    }

    pub fn next(self: *MediaEntries) !?Media {
        const c = &self.cursor;
        if (self.remaining == 0) {
            try c.finish();
            return null;
        }
        const key = try c.text();
        if (try c.int(u8) != 3) return error.UnsupportedMedia;
        const path = try c.text();
        const storage = try c.int(i32);
        const kind = try c.int(i32);
        self.remaining -= 1;
        return .{ .key = key, .path = path, .storage = storage, .kind = kind };
    }
};

pub fn mediaCount(data: []const u8) !u32 {
    var it = try MediaEntries.init(data);
    const count = it.remaining;
    while (try it.next() != null) {}
    return count;
}

const expect = std.testing.expect;
const expectError = std.testing.expectError;
const one = "\x02\x01\x00\x00\x00";
const end = "\x00\x00\x00\x00";
const db = "\xfb\xff\xff\xff\x04\x00\x00\x00a.db";
const db_header = db ++ "\x04" ++ db;
const db_crc = "\x26\x39\xf4\xcb";
const no_list = "\xff\xff\xff\xff";
const db_entry = db_header ++ db_crc ++ end ++ "\x01" ++ no_list;
const zip = "\xfa\xff\xff\xff\x05\x00\x00\x00a.zip";
const zip_header = zip ++ "\x04" ++ zip;
const one_member = "\x01\x00\x00\x00" ++ db;
const zip_entry = zip_header ++ end ++ end ++ "\x00" ++ one_member;

test "checksum desimal dibandingkan dengan vektor XXH32 independen" {
    try expect(try verifyHash("123456789", "2474356071\r\n") == 2474356071);
    try expectError(error.HashMismatch, verifyHash("123456780", "2474356071\n"));
    for ([_][]const u8{ "", "\r\n", "1_2", "4294967296", "+0", "9\n\n" }) |bad|
        try expectError(error.InvalidHash, verifyHash("", bad));
}

test "basis data tanpa Includes diikuti arsip dengan satu anggota" {
    var it = try Tables.init("\x02\x02\x00\x00\x00" ++ db_entry ++ zip_entry ++ end);
    const database = (try it.next()).?;
    try expect(database.preload and database.crc == 0xcbf43926 and database.includes == 0);
    const archive = (try it.next()).?;
    try expect(!archive.preload and archive.crc == null and archive.includes == 1);
    try expect(try it.next() == null);
}

test "iterator anggota hanya membaca rentang satu entri meski katalog sudah maju" {
    var it = try Tables.init("\x02\x02\x00\x00\x00" ++ zip_entry ++ db_entry ++ end);
    var members = (try it.next()).?.members;
    var empty = (try it.next()).?.members;
    try expect(try it.next() == null);
    try expect(try empty.next() == null);
    try std.testing.expectEqualStrings("a.db", (try members.next()).?);
    try expect(try members.next() == null);
}

fn consume(data: []const u8) !void {
    var it = try Tables.init(data);
    while (try it.next() != null) {}
}

test "basis data mensyaratkan CRC u32 bukan nol, Preload dan tanpa daftar" {
    const prefix = one ++ db_header;
    const suffix = "\x01" ++ no_list ++ end;
    try expectError(error.InvalidDatabase, consume(prefix ++ end ++ end ++ suffix));
    try expectError(error.InvalidDatabase, consume(prefix ++ db_crc ++ "\x01\x00\x00\x00" ++ suffix));
    try expectError(error.InvalidDatabase, consume(prefix ++ db_crc ++ end ++ "\x00" ++ no_list ++ end));
    try expectError(error.InvalidDatabase, consume(prefix ++ db_crc ++ end ++ "\x01" ++ end ++ end));
}

test "ZIP Preload tetap memakai daftar anggota dan CRC nol" {
    const prefix = one ++ zip_header;
    var it = try Tables.init(prefix ++ end ++ end ++ "\x01" ++ one_member ++ end);
    const archive = (try it.next()).?;
    try expect(archive.preload and archive.crc == null and archive.includes == 1);
    try expect(try it.next() == null);
    try expectError(error.InvalidArchive, consume(prefix ++ db_crc ++ end ++ "\x01" ++ one_member ++ end));
    try expectError(error.InvalidArchive, consume(prefix ++ end ++ end ++ "\x01" ++ no_list ++ end));
}

test "setiap potongan awalan arsip ditolak dan ekor harus persis" {
    const valid = one ++ zip_entry ++ end;
    for (0..valid.len) |n| try expectError(error.Truncated, consume(valid[0..n]));
    try expectError(error.UnexpectedTail, consume(valid ++ "\x00"));
    try expectError(error.InvalidCount, consume("\x02\xff\xff\xff\xff"));
    try expectError(error.InvalidLength, consume(one ++ "\xfb\xff\xff\xff" ++ end));
}

test "tolak jalur, kunci berbeda dan flag yang tidak dikenal" {
    const path = "\xfa\xff\xff\xff\x05\x00\x00\x00/a.db";
    try expectError(error.InvalidName, consume(one ++ path ++ "\x04" ++ path));
    try expectError(error.KeyMismatch, consume(one ++ zip ++ "\x04" ++ db));
    try expectError(error.InvalidFlag, consume(one ++ db ++ "\x04" ++ db ++ end ++ end ++ "\x02"));
}

test "media mempunyai bentuk berbeda dari tabel" {
    const media = one ++ db ++ "\x03" ++ zip ++ "\x03\x00\x00\x00\x01\x00\x00\x00" ++ end;
    try expect(try mediaCount(media) == 1);
    var it = try MediaEntries.init(media);
    const row = (try it.next()).?;
    try expect(row.storage == 3 and row.kind == 1);
    try std.testing.expectEqualStrings("a.db", row.key);
    try std.testing.expectEqualStrings("a.zip", row.path);
    try expect(try it.next() == null);
    try expectError(error.UnsupportedMedia, mediaCount(one ++ db_entry ++ end));
    try expectError(error.UnsupportedTable, consume(media));
    try expectError(error.Truncated, mediaCount(media[0 .. media.len - 1]));
}
