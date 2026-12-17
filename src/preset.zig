const std = @import("std");
const Io = std.Io;
const json = std.json;

const Group = struct {
    EchelonPresetDBs: json.ArrayHashMap(?json.ArrayHashMap(json.Value)),
};
const Document = struct {
    RecentPresets: struct { Base: Group, Extension: Group },
};

const Kind = enum(i32) { Base = 0, Extension = 1 };

fn integer(comptime T: type, value: json.Value) !T {
    if (value != .number_string) return error.ExpectedInteger;
    return std.fmt.parseInt(T, value.number_string, 10) catch return error.ExpectedInteger;
}

fn length(comptime T: type, value: json.Value) !usize {
    if (value != .array) return error.ExpectedArray;
    for (value.array.items) |item| _ = try integer(T, item);
    return value.array.items.len;
}

const Counts = struct {
    empty: usize = 0,
    missing: usize = 0,
    nulls: usize = 0,
    arrays: usize = 0,
    different: usize = 0,

    fn add(self: *Counts, group: Kind, row: json.ObjectMap) !void {
        for ([_][]const u8{ "GroupIndex", "Index" }) |key|
            _ = try integer(i32, row.get(key) orelse return error.MissingField);
        for ([_][]const u8{ "LeaderUniqueId", "TSSInteractionUniqueId" }) |key|
            _ = try integer(i64, row.get(key) orelse return error.MissingField);
        if ((row.get("Label") orelse return error.MissingField) != .string) return error.ExpectedString;
        const ext = try integer(i32, row.get("ExtensionType") orelse return error.MissingField);
        const striker = try length(i64, row.get("StrikerUniqueIds") orelse return error.MissingField);
        const special = try length(i64, row.get("SpecialUniqueIds") orelse return error.MissingField);
        const styles = try length(i32, row.get("CombatStyleIndex") orelse return error.MissingField);
        _ = try length(i64, row.get("MulliganUniqueIds") orelse return error.MissingField);

        // B19 distinguishes a missing key from an explicit JSON null.
        const apc = row.get("ApcUniqueIds");
        if (row.count() != @as(usize, 10) + @intFromBool(apc != null)) return error.UnknownField;
        if (apc) |value| {
            if (value == .null) {
                self.nulls += 1;
            } else {
                _ = try length(i64, value);
                self.arrays += 1;
            }
        } else {
            self.missing += 1;
        }

        const main_slots: usize = if (group == .Base) 4 else 6;
        const support: usize = if (group == .Base) 2 else 4;
        if (ext != @backingInt(group) or striker != main_slots or special != support or styles != main_slots + support)
            self.different += 1;
    }

    fn measure(group: Kind, data: Group) !Counts {
        const rows = data.EchelonPresetDBs.map;
        var counts: Counts = .{};
        // Looking up every expected key rejects gaps and leading zeros.
        for (0..rows.count()) |i| {
            var buf: [20]u8 = undefined;
            const key = try std.fmt.bufPrint(&buf, "{d}", .{i});
            const row = rows.get(key) orelse return error.InvalidPosition;
            if (row) |preset| {
                try counts.add(group, preset.map);
            } else {
                counts.empty += 1;
            }
        }
        return counts;
    }

    fn report(self: Counts, group: Kind, out: *Io.Writer) !void {
        const used = self.missing + self.nulls + self.arrays;
        try out.print(
            "{s}: posisi={d}, kosong={d}, terisi={d}, apc-absen={d}, apc-null={d}, apc-larik={d}, berbeda={d}\n",
            .{ @tagName(group), used + self.empty, self.empty, used, self.missing, self.nulls, self.arrays, self.different },
        );
    }
};

fn parse(arena: std.mem.Allocator, bytes: []const u8) ![2]Counts {
    const data = std.mem.cutPrefix(u8, bytes, "\xef\xbb\xbf") orelse bytes;
    const doc = try json.parseFromSliceLeaky(Document, arena, data, .{ .parse_numbers = false });
    return .{
        try Counts.measure(.Base, doc.RecentPresets.Base),
        try Counts.measure(.Extension, doc.RecentPresets.Extension),
    };
}

fn inspect(init: std.process.Init, path: []const u8) !void {
    const dir = Io.Dir.cwd();
    const info = try dir.statFile(init.io, path, .{ .follow_symlinks = false });
    if (info.kind != .file) return error.NotRegularFile;
    const arena = init.arena.allocator();
    const bytes = try dir.readFileAlloc(init.io, path, arena, .limited(64 * 1024 + 1));
    const counts = try parse(arena, bytes);
    var buffer: [512]u8 = undefined;
    var out: Io.File.Writer = .init(.stdout(), init.io, &buffer);
    try counts[0].report(.Base, &out.interface);
    try counts[1].report(.Extension, &out.interface);
    try out.interface.flush();
}

pub fn main(init: std.process.Init) !u8 {
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    if (args.len != 2) {
        std.debug.print("Penggunaan: kei-preset <berkas>\n", .{});
        return 2;
    }
    inspect(init, args[1]) catch |err| {
        std.log.err("Pemeriksaan preset gagal: {t}", .{err});
        return 1;
    };
    return 0;
}

test "posisi nol kosong berbeda dari kunci yang hilang" {
    var storage = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer storage.deinit();
    const arena = storage.allocator();
    const counts = try parse(arena,
        \\{"RecentPresets":{"Base":{"EchelonPresetDBs":{"1":null,"0":null}},"Extension":{"EchelonPresetDBs":{}}}}
    );
    try std.testing.expectEqual(2, counts[0].empty);
    try std.testing.expectEqual(0, counts[1].empty);
    try std.testing.expectError(error.InvalidPosition, parse(arena,
        \\{"RecentPresets":{"Base":{"EchelonPresetDBs":{}},"Extension":{"EchelonPresetDBs":{"1":null}}}}
    ));
}

test "perbedaan ekstensi dan panjang pada satu objek dihitung sekali" {
    var storage = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer storage.deinit();
    const counts = try parse(storage.allocator(),
        \\{"RecentPresets":{"Base":{"EchelonPresetDBs":{"0":{
        \\  "GroupIndex":-1,"Index":0,"Label":"","LeaderUniqueId":9223372036854775807,
        \\  "TSSInteractionUniqueId":0,"StrikerUniqueIds":[],"SpecialUniqueIds":[],
        \\  "ApcUniqueIds":null,"CombatStyleIndex":[0],"MulliganUniqueIds":[],"ExtensionType":1
        \\}}},"Extension":{"EchelonPresetDBs":{}}}}
    );
    try std.testing.expectEqualDeep(Counts{ .nulls = 1, .different = 1 }, counts[0]);
}
