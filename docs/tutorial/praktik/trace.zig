const std = @import("std");
const mem = std.mem;
const Io = std.Io;

fn isIdentifierChar(c: u8) bool {
    return std.ascii.isAlphanumeric(c) or c == '_';
}

fn containsName(line: []const u8, name: []const u8) bool {
    var start: usize = 0;
    while (std.ascii.findIgnoreCasePos(line, start, name)) |i| {
        const end = i + name.len;
        const left = i == 0 or !isIdentifierChar(line[i - 1]);
        const right = end == line.len or !isIdentifierChar(line[end]);
        if (left and right) return true;
        start = end;
    }
    return false;
}

test "nama utuh" {
    try std.testing.expect(!containsName("GameMainConfig", "GameMain"));
    try std.testing.expect(containsName("GameMain.InitGameData", "GameMain"));
    try std.testing.expect(containsName("InitApp2 <initapp>", "InitApp"));
    try std.testing.expect(!containsName("x_InitApp", "InitApp"));
}

const markers = [_][]const u8{
    "LogoVideo",
    "UILogoVideoPlayer",
    "CoInitalize",
    "OnLocatedCountryResponded",
    "OnLoopPointReached",
    "GetCountry",
    "GameMain",
    "GameStart",
    "InitApp",
    "InitGameData",
    "DownloadServerInfoDataHttp2",
    "PreCheckForEnterGame",
    "ShowInternetNotReachableErrorPopup",
    "ShowServerConfigNotReceivedErrorPopup",
    "ShowDownloadFailedPopup",
    "popup_message_network_error",
    "popup_message_serverinfo_download_failed",
};

fn client(text: []const u8, out: *Io.Writer) !void {
    var line = mem.splitScalar(u8, text, '\n');
    var number: usize = 0;
    var count: usize = 0;
    while (line.next()) |content| {
        number += 1;
        if (content.len == 0) continue;
        if (std.ascii.findIgnoreCase(content, "loadLocatedCountry result(failed):") != null) {
            try out.print("{d} GalatNegara\n", .{number});
            count += 1;
        }
        for (markers) |name| {
            if (containsName(content, name)) {
                try out.print("{d} {s}\n", .{ number, name });
                count += 1;
            }
        }
    }
    try out.print("Penanda teks={d} (sesi dan build belum dikaitkan)\n", .{count});
}

test "label tetap" {
    var buffer: [256]u8 = undefined;
    var out = Io.Writer.fixed(&buffer);
    try client("GameMainConfig\rExecuteGetCountry\r\n" ++
        "loadLocatedCountry result(failed): contoh-privat\n" ++
        "<initapp> InitApp\nGameMain.InitGameData", &out);
    try std.testing.expectEqualStrings(
        "2 GalatNegara\n3 InitApp\n4 GameMain\n4 InitGameData\n" ++
            "Penanda teks=4 (sesi dan build belum dikaitkan)\n",
        out.buffered(),
    );
}

const Stamp = struct {
    number: usize,
    time: []const u8,
};

const Session = struct {
    count: usize,
    start: Stamp,
    end: Stamp,
};

fn parseStamp(number: usize, text: []const u8) !Stamp {
    const pattern = "[0000-00-00 00:00:00]";
    if (text.len != pattern.len) return error.InvalidTimestamp;
    for (text, pattern) |c, p| {
        const matches = if (p == '0') std.ascii.isDigit(c) else c == p;
        if (!matches) return error.InvalidTimestamp;
    }
    const t = text[1..20];
    const year = try std.fmt.parseUnsigned(u16, t[0..4], 10);
    const month = try std.fmt.parseUnsigned(u8, t[5..7], 10);
    const day = try std.fmt.parseUnsigned(u8, t[8..10], 10);
    if (year == 0 or month == 0 or month > 12) return error.InvalidTimestamp;
    const boundary = std.time.epoch.getDaysInMonth(year, @fromBackingInt(@intCast(month)));
    if (day == 0 or day > boundary) return error.InvalidTimestamp;
    const hour = try std.fmt.parseUnsigned(u8, t[11..13], 10);
    const minute = try std.fmt.parseUnsigned(u8, t[14..16], 10);
    const second = try std.fmt.parseUnsigned(u8, t[17..19], 10);
    if (hour > 23 or minute > 59 or second > 59) return error.InvalidTimestamp;
    return .{ .number = number, .time = t };
}

const app = "AppID 3557620 ";
const update = app ++ "finished update";
const build = "27374523";
const status = app ++ "state changed : ";
const closed = status ++ "Fully Installed,";
const running = closed ++ "App Running,";

fn lastBoundary(text: []const u8) !usize {
    var line = mem.splitScalar(u8, text, '\n');
    var number: usize = 0;
    var boundary: ?usize = null;
    while (line.next()) |content| {
        number += 1;
        if (mem.find(u8, content, update) != null) boundary = number;
    }
    return boundary orelse error.MissingUpdate;
}

fn checkBuild(message: []const u8) !void {
    if (!mem.startsWith(u8, message, update ++ ", ")) return error.UnconfirmedBuild;
    const parts = mem.cut(u8, message, "(BuildID ") orelse return error.UnconfirmedBuild;
    if (!mem.startsWith(u8, parts[1], build ++ ")")) return error.UnconfirmedBuild;
    if (mem.find(u8, parts[1], "(BuildID ") != null) return error.UnconfirmedBuild;
}

fn steam(text: []const u8) !Session {
    const boundary = try lastBoundary(text);
    var line = mem.splitScalar(u8, text, '\n');
    var number: usize = 0;
    var previous: []const u8 = "";
    var start: ?Stamp = null;
    var count: usize = 0;
    var last: ?Session = null;
    while (line.next()) |content| {
        number += 1;
        if (number < boundary) continue;
        const trimmed = mem.trimEnd(u8, content, "\r \t");
        const parts = mem.cut(u8, trimmed, "] ") orelse {
            if (number == boundary or mem.find(u8, trimmed, status) != null) return error.InvalidTimestamp;
            continue;
        };
        const message = parts[1];
        const opening = mem.eql(u8, message, running);
        if (number == boundary) {
            try checkBuild(message);
        } else if (!opening and !mem.eql(u8, message, closed)) {
            if (mem.startsWith(u8, message, app) and mem.find(u8, message, "App Running") != null)
                return error.UnknownState;
            continue;
        }
        const stamp = try parseStamp(number, trimmed[0 .. parts[0].len + 1]);
        if (mem.order(u8, stamp.time, previous) == .lt) return error.TimeReversed;
        previous = stamp.time;
        if (number == boundary) continue;
        if (opening) {
            if (start != null) return error.OverlappingSessions;
            start = stamp;
        } else if (start) |a| {
            count += 1;
            last = .{ .count = count, .start = a, .end = stamp };
            start = null;
        }
    }
    if (start != null) return error.IncompleteSession;
    return last orelse error.NoSession;
}

const update_line = "[2026-12-14 22:57:02] " ++ update ++ ", 1 mounted depots (BuildID 27374523)\n";
const begin_line = "[2026-12-15 00:00:00] " ++ running ++ "\n";
const end_line = "[2026-12-15 00:00:01] " ++ closed ++ "\n";

test "pasangan terakhir" {
    const result = try steam(begin_line ++ end_line ++ update_line ++ begin_line ++ end_line);
    try std.testing.expectEqual(1, result.count);
    try std.testing.expectEqual(4, result.start.number);
    try std.testing.expectEqual(5, result.end.number);
    try std.testing.expectEqualStrings("2026-12-15 00:00:01", result.end.time);
}

test "sesi gagal" {
    try std.testing.expectError(error.MissingUpdate, steam(begin_line ++ end_line));
    try std.testing.expectError(error.NoSession, steam(update_line ++ end_line));
    try std.testing.expectError(error.UnconfirmedBuild, steam(update_line ++ begin_line ++ end_line ++
        "[2026-12-16 00:00:00] " ++ update ++ ", 1 mounted depots (BuildID 273745230)"));
    try std.testing.expectError(error.OverlappingSessions, steam(update_line ++ begin_line ++ begin_line));
    try std.testing.expectError(error.IncompleteSession, steam(update_line ++ begin_line ++ end_line ++
        "[2026-12-15 00:00:02] " ++ running));
    try std.testing.expectError(error.TimeReversed, steam(update_line ++ end_line ++ begin_line));
    try std.testing.expectError(error.InvalidTimestamp, steam(update_line ++ "[2027-02-29 00:00:00] " ++ running));
}

const Mode = enum { steam, client };

fn report(mode: Mode, data: []const u8, out: *Io.Writer) !void {
    if (mem.findScalar(u8, data, 0) != null) return error.NotTextLog;
    const text = mem.cutPrefix(u8, data, "\xef\xbb\xbf") orelse data;
    switch (mode) {
        .client => try client(text, out),
        .steam => {
            const s = try steam(text);
            try out.print("Steam 3557620: sesi setelah pembaruan {s}={d}\n", .{ build, s.count });
            try out.print("Terakhir (waktu lokal): {s} - {s}, baris {d}-{d}\n", .{
                s.start.time, s.end.time, s.start.number, s.end.number,
            });
        },
    }
}

test "teks dan biner" {
    var buffer: [128]u8 = undefined;
    var out = Io.Writer.fixed(&buffer);
    try std.testing.expectError(error.NotTextLog, report(.client, "InitApp\x00", &out));
    try report(.client, "\xef\xbb\xbftanpa penanda", &out);
    try std.testing.expectEqualStrings("Penanda teks=0 (sesi dan build belum dikaitkan)\n", out.buffered());
}

fn inspect(init: std.process.Init, mode: Mode, path: []const u8) !void {
    const dir = Io.Dir.cwd();
    const info = try dir.statFile(init.io, path, .{ .follow_symlinks = false });
    if (info.kind != .file) return error.NotRegularFile;
    const data = try dir.readFileAlloc(init.io, path, init.arena.allocator(), .limited(16 * 1024 * 1024 + 1));
    var buffer: [4096]u8 = undefined;
    var out: Io.File.Writer = .init(.stdout(), init.io, &buffer);
    try report(mode, data, &out.interface);
    try out.interface.flush();
}

pub fn main(init: std.process.Init) !u8 {
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    const choice: ?Mode = if (args.len != 3)
        null
    else if (mem.eql(u8, args[1], "klien"))
        .client
    else if (mem.eql(u8, args[1], "steam"))
        .steam
    else
        null;
    const mode = choice orelse {
        std.debug.print("Penggunaan: jejak <steam|klien> <berkas>\n", .{});
        return 2;
    };
    inspect(init, mode, args[2]) catch |err| {
        std.log.err("Pemeriksaan jejak gagal: {t}", .{err});
        return 1;
    };
    return 0;
}
