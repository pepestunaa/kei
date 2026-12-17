const std = @import("std");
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

    fn natural(c: *Cursor) !usize {
        const bytes = try c.take(4);
        const n = std.mem.readInt(i32, bytes[0..4], .little);
        if (n < 0) return error.NegativeValue;
        return @intCast(n);
    }

    fn block(c: *Cursor) !Cursor {
        const n = try c.natural();
        return .{ .data = try c.take(n) };
    }

    fn finish(c: Cursor) !void {
        if (c.pos != c.data.len) return error.UnexpectedTail;
    }
};

const Summary = struct { keys: usize, links: usize = 0 };

// Stand in for two location rows. Each value is the primary key of that location.
const primary = [_]usize{ 0, 1 };

fn parse(data: []const u8) !Summary {
    var outer = Cursor{ .data = data };
    var keys = try outer.block();
    var buckets = try outer.block();
    try outer.finish();

    const count = try keys.natural();
    if (count == 0 or count != try buckets.natural()) return error.InvalidBucketCount;
    var result = Summary{ .keys = count };
    var found: [primary.len]bool = @splat(false);
    for (0..count) |i| {
        if (try buckets.natural() != keys.pos) return error.InvalidKeyOffset;
        if ((try keys.take(1))[0] != 0) return error.UnknownKey;
        const len = try keys.natural();
        if (len == 0) return error.InvalidLength;
        for (try keys.take(len)) |b| if (!std.ascii.isAscii(b)) return error.InvalidText;

        const n = try buckets.natural();
        if (n == 0 or n > primary.len) return error.InvalidBucketSize;
        var seen: [primary.len]bool = @splat(false);
        for (0..n) |_| {
            const loc = try buckets.natural();
            if (loc >= primary.len) return error.InvalidIndex;
            if (seen[loc]) return error.DuplicateLocation;
            seen[loc] = true;
            if (primary[loc] == i) found[loc] = true;
            result.links += 1;
        }
    }
    try keys.finish();
    try buckets.finish();
    for (found) |ok| if (!ok) return error.MissingPrimary;
    return result;
}

fn marker(raw: []const u8) ![]const u8 {
    if (raw.len < 32) return error.InvalidMarker;
    const tail = raw[32..];
    if (tail.len != 0 and !eql(u8, tail, "\n") and !eql(u8, tail, "\r\n")) return error.InvalidMarker;
    for (raw[0..32]) |b| if (!std.ascii.isHex(b) or std.ascii.isUpper(b)) return error.InvalidMarker;
    return raw[0..32];
}

const Pair = struct { data: []const u8, raw: []const u8 };
const Comparison = struct { first: Summary, same_data: bool, same_raw: bool, same_text: bool };

fn compare(a: Pair, b: Pair) !Comparison {
    const first = try parse(a.data);
    const same = eql(u8, a.data, b.data);
    if (!same) _ = try parse(b.data);
    return .{
        .first = first,
        .same_data = same,
        .same_raw = eql(u8, a.raw, b.raw),
        .same_text = eql(u8, try marker(a.raw), try marker(b.raw)),
    };
}

const zero = "\x00\x00\x00\x00";
const one = "\x01\x00\x00\x00";
const two = "\x02\x00\x00\x00";
const keys_block = "\x10\x00\x00\x00" ++ two ++ "\x00" ++ one ++ "a" ++ "\x00" ++ one ++ "b";
const buckets_block = "\x1c\x00\x00\x00" ++ two ++
    "\x04\x00\x00\x00" ++ one ++ zero ++
    "\x0a\x00\x00\x00" ++ one ++ one;
const sample = keys_block ++ buckets_block;
const digits = "0123456789abcdef0123456789abcdef";
const original = Pair{ .data = sample, .raw = digits };

fn label(same: bool) []const u8 {
    return if (same) "sama" else "berbeda";
}

pub fn main() !void {
    const copy = Pair{ .data = sample, .raw = digits ++ "\r\n" };
    const r = try compare(original, copy);
    std.debug.print("Indeks pertama: kunci={d}, rujukan={d}\n", .{ r.first.keys, r.first.links });
    std.debug.print("Perbandingan: indeks={s}, hash-mentah={s}, hash-teks={s}\n", .{
        label(r.same_data), label(r.same_raw), label(r.same_text),
    });
}

test "CRLF changes only the raw marker" {
    const r = try compare(original, .{ .data = sample, .raw = digits ++ "\r\n" });
    try std.testing.expect(r.first.keys == 2 and r.first.links == 2);
    try std.testing.expect(r.same_data and !r.same_raw and r.same_text);
}

test "different bytes can have the same counts and marker" {
    var copy = sample.*;
    copy[13] = 'x';
    const r = try compare(original, .{ .data = &copy, .raw = digits });
    try std.testing.expect(!r.same_data and r.same_raw and r.same_text);
    try std.testing.expectEqualDeep(r.first, try parse(&copy));
}

test "reject a bad copy at the first broken reference" {
    var copy = sample.*;
    copy[40] = 9;
    try std.testing.expectError(error.InvalidKeyOffset, compare(original, .{ .data = &copy, .raw = digits }));
    copy[40] = 10;
    copy[48] = 2;
    try std.testing.expectError(error.InvalidIndex, parse(&copy));
    copy[48] = 0;
    try std.testing.expectError(error.MissingPrimary, parse(&copy));
}

test "a location can appear in two lists but not twice in one" {
    const shared = keys_block ++ "\x20\x00\x00\x00" ++ two ++
        "\x04\x00\x00\x00" ++ one ++ zero ++
        "\x0a\x00\x00\x00" ++ two ++ zero ++ one;
    try std.testing.expect((try parse(shared)).links == 3);
    var copy = shared.*;
    copy[52] = 0;
    try std.testing.expectError(error.DuplicateLocation, parse(&copy));
}

test "reject a short block, trailing data and a lone CR" {
    var copy = sample.*;
    copy[15] = 2;
    try std.testing.expectError(error.Truncated, parse(&copy));
    try std.testing.expectError(error.UnexpectedTail, parse(sample ++ "x"));
    try std.testing.expectError(error.InvalidMarker, marker(digits ++ "\r"));
}
