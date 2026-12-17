const std = @import("std");

// The board tracks white sheets in column 0 and colored sheets in column 1.
const Board = [2]?u8;
const Mode = enum { replace, patch };

fn record(old: Board, sheet: ?Board) Board {
    return sheet orelse old;
}

fn snapshot(board: Board, minute: u16) struct { white: u8, time: u16 } {
    return .{ .white = board[0] orelse 0, .time = minute };
}

fn compare(available: u8, target: ?u8) !struct { positive: bool, enough: bool } {
    const required = target orelse return error.MissingTarget;
    return .{ .positive = available > 0, .enough = available >= required };
}

fn edit(old: Board, mode: Mode, input: Board) Board {
    if (mode == .replace) return input;
    var result = old;
    for (input, 0..) |value, i| {
        if (value) |n| result[i] = n;
    }
    return result;
}

pub fn main() !void {
    const initial: Board = .{ 1, 8 };
    const unchanged = record(initial, null);
    const empty = record(initial, .{ null, 8 });
    const a = snapshot(unchanged, 12);
    const b = snapshot(empty, 13);
    std.debug.print("putih@{d}={d} putih@{d}={d}\n", .{ a.time, a.white, b.time, b.white });

    const check = try compare(a.white, 3);
    std.debug.print("positif={} cukup={}\n", .{ check.positive, check.enough });

    const input: Board = .{ 4, null };
    const replace = edit(initial, .replace, input);
    const patch = edit(initial, .patch, input);
    std.debug.print("warna: ganti={?d} koreksi={?d}\n", .{ replace[1], patch[1] });
}

test "kertas absen berbeda dari kolom kosong" {
    const initial: Board = .{ 1, 8 };
    try std.testing.expectEqual(1, snapshot(record(initial, null), 12).white);
    const updated = record(initial, .{ null, 8 });
    try std.testing.expectEqual(0, snapshot(updated, 13).white);
    try std.testing.expect(updated[0] == null);
}

test "nilai positif belum tentu cukup dan batas termasuk" {
    const insufficient = try compare(1, 3);
    try std.testing.expect(insufficient.positive and !insufficient.enough);
    try std.testing.expect((try compare(3, 3)).enough);
}

test "target hilang bukan target nol" {
    try std.testing.expectError(error.MissingTarget, compare(1, null));
    try std.testing.expect((try compare(0, 0)).enough);
}

test "koreksi mempertahankan kolom lain dan menerima nol" {
    const initial: Board = .{ 1, 8 };
    const input: Board = .{ 0, null };
    try std.testing.expectEqual(Board{ 0, 8 }, edit(initial, .patch, input));
    try std.testing.expectEqual(input, edit(initial, .replace, input));
}
