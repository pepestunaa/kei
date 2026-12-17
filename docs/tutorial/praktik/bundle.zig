const std = @import("std");
const Allocator = std.mem.Allocator;

const pre = "{PlatformUtils.AddressablePreLoadPath}\\";
const game = "{PlatformUtils.AddressableLoadPath}\\";
const Group = enum { preload, game_data };
const Key = struct { group: Group, name: []const u8 };
const Row = struct { id: usize, json: []const u8 };
const File = struct { group: Group, name: []const u8, bytes: u64 };

fn splitId(id: []const u8) !Key {
    const key: Key = if (std.mem.cutPrefix(u8, id, pre)) |rest|
        .{ .group = .preload, .name = rest }
    else if (std.mem.cutPrefix(u8, id, game)) |rest|
        .{ .group = .game_data, .name = rest }
    else
        return error.InvalidBundlePath;
    const stem = std.mem.cutSuffix(u8, key.name, ".bundle") orelse return error.InvalidBundleName;
    if (stem.len == 0 or !std.ascii.isAlphanumeric(stem[0])) return error.InvalidBundleName;
    for (stem) |ch| {
        if (!std.ascii.isAlphanumeric(ch) and std.mem.findScalar(u8, "._-'", ch) == null)
            return error.InvalidBundleName;
    }
    return key;
}

fn size(alloc: Allocator, json: []const u8) !u64 {
    const Fields = struct { m_BundleSize: std.json.Value };
    const parsed = try std.json.parseFromSlice(Fields, alloc, json, .{ .ignore_unknown_fields = true });
    defer parsed.deinit();
    const value = parsed.value.m_BundleSize;
    if (value != .integer or value.integer <= 0) return error.InvalidBundleSize;
    return @intCast(value.integer);
}

const Counts = struct {
    same: usize = 0,
    different: usize = 0,
    missing: usize = 0,
    unused: usize = 0,
};

const List = struct {
    expected: std.StringHashMapUnmanaged(u64) = .empty,
    bytes: u64 = 0,

    fn add(list: *List, alloc: Allocator, name: []const u8, n: u64) !void {
        const total = try std.math.add(u64, list.bytes, n);
        const slot = try list.expected.getOrPut(alloc, name);
        if (slot.found_existing) return error.DuplicateBundle;
        slot.value_ptr.* = n;
        list.bytes = total;
    }

    fn scan(list: *List, group: Group, files: []const File, counts: *Counts) void {
        for (files) |file| {
            if (file.group != group) continue;
            const pair = list.expected.fetchRemove(file.name) orelse {
                counts.unused += 1;
                continue;
            };
            if (file.bytes == pair.value) counts.same += 1 else counts.different += 1;
        }
        counts.missing += list.expected.count();
    }
};

const Summary = struct {
    pre_count: usize,
    game_count: usize,
    pre_bytes: u64,
    game_bytes: u64,
    counts: Counts = .{},
};

fn compare(alloc: Allocator, ids: []const []const u8, rows: []const Row, files: []const File) !Summary {
    if (rows.len == 0) return error.NoBundles;
    var preload = List{};
    defer preload.expected.deinit(alloc);
    var game_data = List{};
    defer game_data.expected.deinit(alloc);
    for (rows) |row| {
        if (row.id >= ids.len) return error.InvalidIndex;
        const key = try splitId(ids[row.id]);
        const list = if (key.group == .preload) &preload else &game_data;
        try list.add(alloc, key.name, try size(alloc, row.json));
    }
    // Save the initial counts before the scan removes matched names.
    var result = Summary{
        .pre_count = preload.expected.count(),
        .game_count = game_data.expected.count(),
        .pre_bytes = preload.bytes,
        .game_bytes = game_data.bytes,
    };
    preload.scan(.preload, files, &result.counts);
    game_data.scan(.game_data, files, &result.counts);
    return result;
}

const ids_demo = [_][]const u8{ game ++ "b.bundle", game ++ "a.bundle", pre ++ "a.bundle" };
const rows_demo = [_]Row{
    .{ .id = 2, .json = "{\"m_BundleSize\":3}" },
    .{ .id = 1, .json = "{\"m_BundleSize\":4}" },
    .{ .id = 0, .json = "{\"m_BundleSize\":5}" },
};
const files_demo = [_]File{
    .{ .group = .preload, .name = "a.bundle", .bytes = 2 },
    .{ .group = .game_data, .name = "a.bundle", .bytes = 4 },
    .{ .group = .game_data, .name = "extra.txt", .bytes = 1 },
};

pub fn main() !void {
    const r = try compare(std.heap.page_allocator, &ids_demo, &rows_demo, &files_demo);
    std.debug.print("Bundle: Preload={d}, GameData={d}, byte-Preload={d}, byte-GameData={d}\n", .{
        r.pre_count, r.game_count, r.pre_bytes, r.game_bytes,
    });
    const c = r.counts;
    std.debug.print("Berkas: cocok={d}, berbeda={d}, hilang={d}, sisa={d}\n", .{
        c.same, c.different, c.missing, c.unused,
    });
}

test "reversed IDs and all four outcomes" {
    const r = try compare(std.testing.allocator, &ids_demo, &rows_demo, &files_demo);
    try std.testing.expect(r.pre_count == 1 and r.game_count == 2);
    try std.testing.expect(r.pre_bytes == 3 and r.game_bytes == 9);
    try std.testing.expectEqualDeep(Counts{ .same = 1, .different = 1, .missing = 1, .unused = 1 }, r.counts);

    var files = files_demo;
    files[0].bytes = 3;
    const fixed = try compare(std.testing.allocator, &ids_demo, &rows_demo, &files);
    var expected = r;
    expected.counts = .{ .same = 2, .missing = 1, .unused = 1 };
    try std.testing.expectEqualDeep(expected, fixed);
}

test "a match in the wrong group is still an extra file" {
    const files = [_]File{
        files_demo[0],
        .{ .group = .game_data, .name = "a.bundle", .bytes = 3 },
    };
    const r = try compare(std.testing.allocator, &ids_demo, rows_demo[0..1], &files);
    try std.testing.expectEqualDeep(Counts{ .different = 1, .unused = 1 }, r.counts);
}

test "the size must be a positive integer" {
    const alloc = std.testing.allocator;
    try std.testing.expectEqual(@as(u64, 4294967296), try size(alloc, "{\"m_BundleSize\":4294967296}"));
    for ([_][]const u8{ "{\"m_BundleSize\":\"3\"}", "{\"m_BundleSize\":3.0}", "{\"m_BundleSize\":0}" }) |json|
        try std.testing.expectError(error.InvalidBundleSize, size(alloc, json));
}

test "reject bad names, invalid indexes and duplicate pairs before scanning" {
    const alloc = std.testing.allocator;
    try std.testing.expectError(error.InvalidBundleName, splitId(game ++ "../a.bundle"));
    try std.testing.expectError(error.InvalidIndex, compare(alloc, ids_demo[0..2], &rows_demo, &.{}));
    const twice = [_]Row{ rows_demo[0], rows_demo[0] };
    try std.testing.expectError(error.DuplicateBundle, compare(alloc, &ids_demo, &twice, &.{}));
}
