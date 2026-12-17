const std = @import("std");

fn relativeAddress(base: usize, address: usize) !usize {
    if (address < base) return error.BelowBase;
    return address - base;
}

const Trace = struct { waited: bool, ready: bool };

fn open(stored: bool, available_later: bool) Trace {
    if (stored) return .{ .waited = false, .ready = true };
    return .{ .waited = true, .ready = available_later };
}

pub fn main() !void {
    const rva = try relativeAddress(0x1000, 0x1020);
    std.debug.print("relatif={d}\n", .{rva});
    for ([_]Trace{ open(true, false), open(false, true), open(false, false) }) |j| {
        std.debug.print("tunggu={} siap={}\n", .{ j.waited, j.ready });
    }
}

test "alamat berpindah dengan selisih tetap" {
    try std.testing.expectEqual(try relativeAddress(0x1000, 0x1020), try relativeAddress(0x3000, 0x3020));
    try std.testing.expectError(error.BelowBase, relativeAddress(8, 7));
}

test "hasil akhir tidak mengungkap jalur" {
    const a = open(true, false);
    const b = open(false, true);
    try std.testing.expect(a.ready and b.ready and a.waited != b.waited);
    try std.testing.expect(!open(false, false).ready);
}
