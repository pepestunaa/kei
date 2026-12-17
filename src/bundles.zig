const std = @import("std");
const Io = std.Io;
const Allocator = std.mem.Allocator;

pub const Options = struct {
    assembly: []const u8,
    class: []const u8,
    json: []const u8,

    fn size(self: Options, scratch: Allocator) !u64 {
        if (!std.mem.eql(u8, self.assembly, "Unity.ResourceManager, Version=0.0.0.0, Culture=neutral, PublicKeyToken=null") or
            !std.mem.eql(u8, self.class, "UnityEngine.ResourceManagement.ResourceProviders.AssetBundleRequestOptions"))
            return error.InvalidOptionsType;

        // Offset JSON dalam blok tidak selalu sejajar untuk u16.
        if (self.json.len % 2 != 0) return error.InvalidLength;
        const words = try scratch.alloc(u16, self.json.len / 2);
        @memcpy(std.mem.sliceAsBytes(words), self.json);
        const text = try std.unicode.utf16LeToUtf8Alloc(scratch, words);
        const Fields = struct { m_BundleSize: std.json.Value };
        const fields = try std.json.parseFromSliceLeaky(Fields, scratch, text, .{ .ignore_unknown_fields = true });
        const value = fields.m_BundleSize;
        if (value != .integer or value.integer <= 0) return error.InvalidBundleSize;
        return @intCast(value.integer);
    }
};

const Group = struct {
    expected: std.StringHashMapUnmanaged(u64) = .empty,
    bytes: u64 = 0,

    fn add(self: *Group, alloc: Allocator, name: []const u8, size: u64) !void {
        const stem = std.mem.cutSuffix(u8, name, ".bundle") orelse return error.InvalidBundleName;
        if (stem.len == 0 or !std.ascii.isAlphanumeric(stem[0])) return error.InvalidBundleName;
        for (stem) |ch| {
            if (!std.ascii.isAlphanumeric(ch) and std.mem.findScalar(u8, "._-'", ch) == null)
                return error.InvalidBundleName;
        }
        const total = try std.math.add(u64, self.bytes, size);
        const slot = try self.expected.getOrPut(alloc, name);
        if (slot.found_existing) return error.DuplicateBundle;
        slot.value_ptr.* = size;
        self.bytes = total;
    }

    fn scan(self: *Group, root: Io.Dir, io: Io, path: []const u8, result: *Counts) !void {
        const w = std.os.windows;
        const Info = w.FILE_DIRECTORY_INFORMATION;
        const dir = try root.openDir(io, path, .{ .iterate = true, .follow_symlinks = false });
        defer dir.close(io);
        // Ambil panjang logis bersama nama. statFile Windows membuka tiap bundle lagi.
        var buf: [64 * 1024]u8 align(@alignOf(Info)) = undefined;
        var name: [Io.Dir.max_name_bytes]u8 = undefined;
        while (true) {
            var status: w.IO_STATUS_BLOCK = undefined;
            switch (w.ntdll.NtQueryDirectoryFile(dir.handle, null, null, null, &status, &buf, buf.len, .Directory, .FALSE, null, .FALSE)) {
                .NO_MORE_FILES => break,
                .SUCCESS => if (status.Information == 0) return error.EmptyDirectoryPage,
                .ACCESS_DENIED => return error.AccessDenied,
                else => return error.DirectoryReadFailed,
            }
            var it = w.FileInformationIterator(Info){ .buf = buf[0..status.Information] };
            while (it.next()) |file| {
                const attrs = file.FileAttributes;
                if (attrs.DIRECTORY or attrs.REPARSE_POINT or attrs.DEVICE) continue;
                const words = @as([*]const u16, @ptrCast(&file.FileName))[0 .. file.FileNameLength / 2];
                if (words.len > name.len / 3) return error.NameTooLong;
                const len = std.unicode.wtf16LeToWtf8(&name, words);
                const pair = self.expected.fetchRemove(name[0..len]) orelse {
                    result.unused += 1;
                    continue;
                };
                if (file.EndOfFile == pair.value) result.same += 1 else result.different += 1;
            }
        }
        result.missing += self.expected.count();
    }
};

const Counts = struct {
    same: usize = 0,
    different: usize = 0,
    missing: usize = 0,
    unused: usize = 0,
};

pub const Inventory = struct {
    scratch: std.heap.ArenaAllocator,
    preload: Group = .{},
    game: Group = .{},

    pub fn init(alloc: Allocator) Inventory {
        return .{ .scratch = std.heap.ArenaAllocator.init(alloc) };
    }

    pub fn deinit(self: *Inventory) void {
        self.preload.expected.deinit(self.scratch.child_allocator);
        self.game.expected.deinit(self.scratch.child_allocator);
        self.scratch.deinit();
    }

    // Nama tetap meminjam byte katalog. Alokasi konversi hanya hidup satu rekaman.
    pub fn add(self: *Inventory, id: []const u8, options: Options) !void {
        const sep = std.mem.findScalar(u8, id, '\\') orelse return error.InvalidBundlePath;
        const group = if (std.mem.eql(u8, id[0..sep], "{PlatformUtils.AddressablePreLoadPath}"))
            &self.preload
        else if (std.mem.eql(u8, id[0..sep], "{PlatformUtils.AddressableLoadPath}"))
            &self.game
        else
            return error.InvalidBundlePath;
        defer _ = self.scratch.reset(.retain_capacity);
        try group.add(self.scratch.child_allocator, id[sep + 1 ..], try options.size(self.scratch.allocator()));
    }

    pub fn compare(self: *Inventory, root: Io.Dir, io: Io) !void {
        const pre = self.preload.expected.count();
        const game = self.game.expected.count();
        if (pre == 0 and game == 0) return error.NoBundles;
        var result: Counts = .{};
        try self.preload.scan(root, io, "Preload/Windows", &result);
        try self.game.scan(root, io, "GameData/Windows", &result);
        var buf: [512]u8 = undefined;
        var out: Io.File.Writer = .init(.stdout(), io, &buf);
        try out.interface.print(
            \\Bundle: Preload={d}, GameData={d}, byte-Preload={d}, byte-GameData={d}
            \\Berkas: cocok={d}, berbeda={d}, hilang={d}, sisa={d}
            \\
        , .{
            pre,         game,             self.preload.bytes, self.game.bytes,
            result.same, result.different, result.missing,     result.unused,
        });
        try out.interface.flush();
    }
};

test "periksa nama lengkap dan tolak duplikasi sebelum melihat disk" {
    const alloc = std.testing.allocator;
    var group = Group{};
    defer group.expected.deinit(alloc);
    const good = "a-b.x_'1.bundle";
    try group.add(alloc, good, 3);
    try std.testing.expectError(error.DuplicateBundle, group.add(alloc, good, 2));
    for ([_][]const u8{ ".bundle", "../x.bundle", "x\\y.bundle", "a.BUNDLE", "a.bundle:1" }) |name|
        try std.testing.expectError(error.InvalidBundleName, group.add(alloc, name, 3));
    try std.testing.expect(group.expected.count() == 1 and group.bytes == 3);
}

test "jumlah byte per grup tidak membungkus saat melebihi u64" {
    const alloc = std.testing.allocator;
    var group = Group{};
    defer group.expected.deinit(alloc);
    try group.add(alloc, "a.bundle", std.math.maxInt(i64));
    try group.add(alloc, "b.bundle", std.math.maxInt(i64));
    try std.testing.expectError(error.Overflow, group.add(alloc, "c.bundle", 2));
    try group.add(alloc, "d.bundle", 1);
    try std.testing.expectEqual(std.math.maxInt(u64), group.bytes);
}
