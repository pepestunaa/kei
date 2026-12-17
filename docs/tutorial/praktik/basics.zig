const std = @import("std");

fn countFilled(data: []const u8) !usize {
    var filled: usize = 0;
    for (data) |flag| {
        if (flag > 1) return error.InvalidFlag;
        if (flag == 1) filled += 1;
    }
    return filled;
}

pub fn main() !void {
    const line = [_]u8{ 1, 0, 1 };
    const n = try countFilled(&line);
    std.debug.print("terisi={d}/{d}\n", .{ n, line.len });
}

test "nol bukan posisi terisi" {
    try std.testing.expectEqual(2, try countFilled(&.{ 1, 0, 1 }));
    try std.testing.expectEqual(0, try countFilled(&.{}));
}

test "tolak penanda asing meski hitungan sudah ada" {
    try std.testing.expectError(error.InvalidFlag, countFilled(&.{ 1, 2 }));
}
