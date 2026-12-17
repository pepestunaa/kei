const std = @import("std");
const Table = std.json.ArrayHashMap(std.json.Value);
const Source = struct { StringTable: Table, NumberTable: Table, BoolTable: Table };

fn parse(arena: std.mem.Allocator, data: []const u8) !Source {
    const s = try std.json.parseFromSliceLeaky(Source, arena, data, .{ .parse_numbers = false });
    for (s.StringTable.map.values()) |v| {
        if (v != .string) return error.ExpectedString;
    }
    for (s.NumberTable.map.values()) |v| {
        if (v != .number_string) return error.ExpectedInteger;
        _ = std.fmt.parseInt(i64, v.number_string, 10) catch return error.ExpectedInteger;
    }
    for (s.BoolTable.map.values()) |v| {
        if (v != .bool) return error.ExpectedBoolean;
    }
    return s;
}

const Result = struct { strings: std.json.ObjectMap, common: usize = 0, different: usize = 0 };

fn merge(arena: std.mem.Allocator, a: Source, b: Source) !Result {
    var result = Result{ .strings = try a.StringTable.map.clone(arena) };
    const local = b.StringTable.map;
    for (local.keys(), local.values()) |k, v| {
        const old = try result.strings.fetchPut(arena, k, v) orelse continue;
        result.common += 1;
        if (!std.mem.eql(u8, old.value.string, v.string)) result.different += 1;
    }
    return result;
}

const initial =
    \\{"StringTable":{"LastServer":"contoh","LastRegion":""},"NumberTable":{"n":7},"BoolTable":{"b":true}}
;
const override_data =
    \\{"StringTable":{"LastServer":"","lain":"baru"},"NumberTable":{"n":0},"BoolTable":{"b":false}}
;

pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const h = try merge(arena, try parse(arena, initial), try parse(arena, override_data));
    std.debug.print("bersama={d} berbeda={d} hasil={d}\n", .{ h.common, h.different, h.strings.count() });
}

test "pertahankan global dan timpa dengan teks kosong" {
    var storage = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer storage.deinit();
    const arena = storage.allocator();
    const a = try parse(arena, initial);
    const h = try merge(arena, a, try parse(arena, override_data));
    try std.testing.expect(h.strings.contains("LastRegion") and h.strings.contains("lain"));
    try std.testing.expectEqualStrings("", h.strings.get("LastServer").?.string);
    try std.testing.expectEqualStrings("contoh", a.StringTable.map.get("LastServer").?.string);
    try std.testing.expect(h.common == 1 and h.different == 1);
}

test "eksponen bukan token bulat" {
    var storage = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer storage.deinit();
    try std.testing.expectError(error.ExpectedInteger, parse(storage.allocator(),
        \\{"StringTable":{},"NumberTable":{"n":1e2},"BoolTable":{}}
    ));
}
