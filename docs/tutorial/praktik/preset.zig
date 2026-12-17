const std = @import("std");
const Row = std.json.ArrayHashMap(std.json.Value);
const Positions = std.json.ArrayHashMap(?Row);
const Counts = struct { empty: usize = 0, missing: usize = 0, nulls: usize = 0, arrays: usize = 0 };

fn measure(arena: std.mem.Allocator, data: []const u8) !Counts {
    const positions = try std.json.parseFromSliceLeaky(Positions, arena, data, .{ .parse_numbers = false });
    var n: Counts = .{};
    for (0..positions.map.count()) |i| {
        var buf: [20]u8 = undefined;
        const k = try std.fmt.bufPrint(&buf, "{d}", .{i});
        const slot = positions.map.get(k) orelse return error.InvalidPosition;
        const row = slot orelse {
            n.empty += 1;
            continue;
        };
        const apc = row.map.get("ApcUniqueIds") orelse {
            n.missing += 1;
            continue;
        };
        switch (apc) {
            .null => n.nulls += 1,
            .array => |a| {
                for (a.items) |v| {
                    if (v != .number_string) return error.ExpectedInteger;
                    _ = std.fmt.parseInt(i64, v.number_string, 10) catch return error.ExpectedInteger;
                }
                n.arrays += 1;
            },
            else => return error.ExpectedArray,
        }
    }
    return n;
}

const sample =
    \\{"0":null,"1":{},"2":{"ApcUniqueIds":null},"3":{"ApcUniqueIds":[]}}
;

pub fn main(init: std.process.Init) !void {
    const n = try measure(init.arena.allocator(), sample);
    std.debug.print("kosong={d} absen={d} null={d} larik={d}\n", .{ n.empty, n.missing, n.nulls, n.arrays });
}

test "empat keadaan terpisah" {
    var storage = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer storage.deinit();
    const n = try measure(storage.allocator(), sample);
    try std.testing.expect(n.empty == 1 and n.missing == 1 and n.nulls == 1 and n.arrays == 1);
}

test "posisi hilang dan anggota pecahan" {
    var storage = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer storage.deinit();
    const a = storage.allocator();
    try std.testing.expectError(error.InvalidPosition, measure(a,
        \\{"1":null}
    ));
    try std.testing.expectError(error.ExpectedInteger, measure(a,
        \\{"0":{"ApcUniqueIds":[1.5]}}
    ));
}
