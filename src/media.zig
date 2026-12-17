const std = @import("std");
const Io = std.Io;
const catalog = @import("catalog.zig");
const Allocator = std.mem.Allocator;

const Group = struct {
    files: std.StringHashMapUnmanaged(void) = .empty,
    packages: std.StringHashMapUnmanaged(bool) = .empty,

    fn scan(self: *Group, root: Io.Dir, io: Io, arena: Allocator, path: []const u8, prefix: []const u8) !void {
        const dir = try root.openDir(io, path, .{ .iterate = true, .follow_symlinks = false });
        defer dir.close(io);
        var walk = try dir.walk(arena);
        defer walk.deinit();
        while (try walk.next(io)) |entry| {
            if (entry.kind != .file) continue;
            const name = try std.mem.concat(arena, u8, &.{ prefix, entry.path });
            std.mem.replaceScalar(u8, name, '\\', '/');
            // Simpan nama induk agar pencarian per entri tidak membentuk string baru.
            if (std.mem.cutSuffix(u8, name, ".molru")) |parent| {
                try self.packages.put(arena, parent, false);
            } else {
                try self.files.put(arena, name, {});
            }
        }
    }
};

fn validate(row: catalog.Media) ![]const u8 {
    if (row.storage < 1 or row.storage > 3) return error.InvalidStorage;
    if (row.storage == 1 and !std.mem.startsWith(u8, row.path, "Audio/") and
        !std.mem.startsWith(u8, row.path, "Video/")) return error.InvalidMediaPath;

    const dot = std.mem.findScalarLast(u8, row.path, '.') orelse return error.InvalidMediaPath;
    const stem = row.path[0..dot];
    const slash = std.mem.findScalarLast(u8, stem, '/') orelse return error.InvalidMediaPath;
    var parts = std.mem.splitScalar(u8, stem, '/');
    while (parts.next()) |part| {
        if (part.len == 0) return error.InvalidMediaPath;
        for (part) |c| if (!std.ascii.isAlphanumeric(c) and c != '-' and c != '_') return error.InvalidMediaPath;
    }
    const ext = row.path[dot + 1 ..];
    const matches = switch (row.kind) {
        1 => std.ascii.eqlIgnoreCase(ext, "ogg"),
        2 => std.ascii.eqlIgnoreCase(ext, "mp4"),
        3 => std.ascii.eqlIgnoreCase(ext, "jpg") or std.ascii.eqlIgnoreCase(ext, "png"),
        else => return error.InvalidMediaType,
    };
    if (!matches) return error.MediaTypeMismatch;
    if (row.key.len != stem.len) return error.KeyMismatch;
    for (stem, row.key) |c, k| if (std.ascii.toLower(c) != k) return error.KeyMismatch;
    return stem[0..slash];
}

pub const Summary = struct {
    storage: [3]usize = @splat(0),
    kinds: [3]usize = @splat(0),
    direct: usize = 0,
    candidates: usize = 0,
    both: usize = 0,
    neither: usize = 0,
    unique: usize = 0,
    unused: usize = 0,

    fn record(self: *Summary, group: *Group, row: catalog.Media, parent: []const u8) void {
        self.storage[@intCast(row.storage - 1)] += 1;
        self.kinds[@intCast(row.kind - 1)] += 1;
        const direct = group.files.contains(row.path);
        if (group.packages.getPtr(parent)) |used| {
            if (!used.*) self.unique += 1;
            used.* = true;
            if (direct) self.both += 1 else self.candidates += 1;
        } else if (direct) {
            self.direct += 1;
        } else {
            self.neither += 1;
        }
    }

    pub fn print(self: Summary, io: Io) !void {
        var buffer: [512]u8 = undefined;
        var out: Io.File.Writer = .init(.stdout(), io, &buffer);
        const total = self.storage[0] + self.storage[1] + self.storage[2];
        try out.interface.print(
            \\Media: entri={d}, InBuild={d}, Preload={d}, GameData={d}
            \\Jenis: Audio={d}, Video={d}, Texture={d}
            \\Jalur: langsung={d}, kandidat={d}, keduanya={d}, tanpa={d}, molru-unik={d}, sisa={d}
            \\
        , .{
            total,           self.storage[0], self.storage[1], self.storage[2],
            self.kinds[0],   self.kinds[1],   self.kinds[2],   self.direct,
            self.candidates, self.both,       self.neither,    self.unique,
            self.unused,
        });
        try out.interface.flush();
    }
};

pub fn measure(root: Io.Dir, io: Io, arena: Allocator, data: []const u8) !Summary {
    var rows = try catalog.MediaEntries.init(data);
    if (rows.remaining == 0) return error.EmptyMedia;
    var groups: [3]Group = @splat(.{});
    try groups[0].scan(root, io, arena, "Audio", "Audio/");
    try groups[0].scan(root, io, arena, "Video", "Video/");
    try groups[1].scan(root, io, arena, "PUB/Resource/Preload/MediaResources", "");
    try groups[2].scan(root, io, arena, "PUB/Resource/GameData/MediaResources", "");

    var keys: std.StringHashMapUnmanaged(void) = .empty;
    var result: Summary = .{};
    while (try rows.next()) |row| {
        const parent = try validate(row);
        if ((try keys.getOrPut(arena, row.key)).found_existing) return error.DuplicateMediaKey;
        result.record(&groups[@intCast(row.storage - 1)], row, parent);
    }
    // Kunci unik memastikan setiap jalur langsung terhitung paling banyak sekali.
    for (&groups) |*group| result.unused += group.files.count() + group.packages.count();
    result.unused -= result.direct + result.both + result.unique;
    return result;
}

test "kunci harus mewakili seluruh jalur tanpa ekstensi dalam huruf kecil" {
    var row: catalog.Media = .{ .key = "uis/a/b", .path = "UIs/A/B.PNG", .storage = 3, .kind = 3 };
    try std.testing.expectEqualStrings("UIs/A", try validate(row));
    for ([_][]const u8{ "b", "uis/a/B", "uis/a/b.png", "uis/b/b" }) |key| {
        row.key = key;
        try std.testing.expectError(error.KeyMismatch, validate(row));
    }
}

test "jalur media tidak boleh merujuk induk atau menyisipkan ekstensi kedua" {
    for ([_][]const u8{ "x.ogg", "A/../x.ogg", "A//x.ogg", "A/.ogg", "A/x.ogg.ogg", "A/b\\x.ogg", "/A/x.ogg" }) |path| {
        try std.testing.expectError(error.InvalidMediaPath, validate(.{
            .key = "a/x",
            .path = path,
            .storage = 2,
            .kind = 1,
        }));
    }
}
