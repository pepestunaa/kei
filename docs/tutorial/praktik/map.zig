const std = @import("std");
const Map = std.json.ArrayHashMap(u8);

fn fill(arena: std.mem.Allocator) !usize {
    var table: Map = .{};
    var changes: usize = 0;
    for ([_]u8{ 7, 7, 0 }) |value| {
        const old = try table.map.fetchPut(arena, "kursi", value) orelse continue;
        if (old.value != value) changes += 1;
    }
    if (table.map.get("kursi") != 0) return error.UnexpectedValue;
    return changes;
}

pub fn main() !void {
    var storage = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer storage.deinit();
    const n = try fill(storage.allocator());
    std.debug.print("berubah={d}\n", .{n});
}

test "hanya peralihan 7 ke 0 yang berbeda" {
    var storage = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer storage.deinit();
    try std.testing.expectEqual(1, try fill(storage.allocator()));
}

test "kehabisan memori bukan kunci baru" {
    var empty: [0]u8 = .{};
    var fixed = std.heap.FixedBufferAllocator.init(&empty);
    try std.testing.expectError(error.OutOfMemory, fill(fixed.allocator()));
}
