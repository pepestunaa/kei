const std = @import("std");

const Book = struct { copy: u16, title: u16 };
const Shelf = [3]u16;
const Order = enum { title, year };
const View = struct { focus: usize, order: Order };

fn lookup(books: []const Book, copy: u16) ?u16 {
    for (books) |book| {
        if (book.copy == copy) return book.title;
    }
    return null;
}

fn index(number: usize, count: usize) !usize {
    if (number == 0 or number > count) return error.InvalidShelfNumber;
    return number - 1;
}

fn makeCard(shelves: Shelf, books: []const Book) Shelf {
    var result: Shelf = .{ 0, 0, 0 };
    for (shelves, 0..) |copy, i| {
        if (copy == 0) continue;
        result[i] = lookup(books, copy) orelse 0;
    }
    return result;
}

fn sameMarks(a: []const u8, b: []const u8) bool {
    for (0..@max(a.len, b.len)) |i| {
        const left = if (i < a.len) a[i] else 0;
        const right = if (i < b.len) b[i] else 0;
        if (left != right) return false;
    }
    return true;
}

pub fn main() !void {
    const books = [_]Book{
        .{ .copy = 41, .title = 7 },
        .{ .copy = 82, .title = 7 },
    };
    const shelves = [_]Shelf{ .{ 41, 82, 0 }, .{ 82, 0, 99 } };
    const view: View = .{ .focus = 1, .order = .year };
    const number = view.focus + 1;
    const i = try index(number, shelves.len);
    const result = makeCard(shelves[i], &books);
    std.debug.print("rak={d} tempat={d} urutan={s}\n", .{ shelves.len, shelves[i].len, switch (view.order) {
        .year => "tahun",
        .title => "judul",
    } });
    std.debug.print("fokus={d} nomor={d} indeks={d}\n", .{ view.focus, number, i });
    std.debug.print("judul=[{d},{d},{d}]\n", .{ result[0], result[1], result[2] });
    std.debug.print("tanda sama={}\n", .{sameMarks(&.{2}, &.{ 2, 0 })});
}

test "dua salinan menunjuk satu judul tanpa memadatkan posisi" {
    const books = [_]Book{
        .{ .copy = 41, .title = 7 },
        .{ .copy = 82, .title = 7 },
    };
    try std.testing.expectEqual(Shelf{ 7, 0, 7 }, makeCard(.{ 41, 0, 82 }, &books));
    try std.testing.expect(lookup(&books, 99) == null);
    try std.testing.expectEqual(Shelf{ 0, 0, 7 }, makeCard(.{ 99, 0, 82 }, &books));
}

test "nomor pertama dan terakhir kembali ke indeks awal" {
    for (0..2) |i| try std.testing.expectEqual(i, try index(i + 1, 2));
}

test "tolak nomor di kedua sisi dan rak yang belum ada" {
    try std.testing.expectError(error.InvalidShelfNumber, index(0, 2));
    try std.testing.expectError(error.InvalidShelfNumber, index(3, 2));
    try std.testing.expectError(error.InvalidShelfNumber, index(1, 0));
}

test "ekor nol setara tetapi tanda lain berbeda di kedua arah" {
    try std.testing.expect(sameMarks(&.{}, &.{ 0, 0 }));
    try std.testing.expect(sameMarks(&.{ 2, 0 }, &.{2}));
    try std.testing.expect(!sameMarks(&.{2}, &.{ 2, 3 }));
    try std.testing.expect(!sameMarks(&.{ 2, 3 }, &.{2}));
}
