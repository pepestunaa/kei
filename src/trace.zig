const std = @import("std");
const Io = std.Io;
const mem = std.mem;

const app = "AppID 3557620 ";
const update = app ++ "finished update";
const build_id = "27374523";
const state = app ++ "state changed : ";
const running = state ++ "Fully Installed,App Running,";
const installed = state ++ "Fully Installed,";

const Stamp = struct {
    line: usize,
    time: []const u8,

    fn parse(line: usize, text: []const u8) !Stamp {
        if (text.len != 21) return error.InvalidTimestamp;
        for (text, "[0000-00-00 00:00:00]") |c, format| {
            const matches = if (format == '0') std.ascii.isDigit(c) else c == format;
            if (!matches) return error.InvalidTimestamp;
        }
        const t = text[1..20];
        const year = try std.fmt.parseUnsigned(u16, t[0..4], 10);
        const month = try std.fmt.parseUnsigned(u8, t[5..7], 10);
        const day = try std.fmt.parseUnsigned(u8, t[8..10], 10);
        if (year == 0 or month == 0 or month > 12 or day == 0 or
            day > std.time.epoch.getDaysInMonth(year, @fromBackingInt(@intCast(month))) or
            try std.fmt.parseUnsigned(u8, t[11..13], 10) > 23 or
            try std.fmt.parseUnsigned(u8, t[14..16], 10) > 59 or
            try std.fmt.parseUnsigned(u8, t[17..19], 10) > 59)
            return error.InvalidTimestamp;
        return .{ .line = line, .time = t };
    }
};

const Session = struct {
    count: usize,
    start: Stamp,
    end: Stamp,
};

fn steam(data: []const u8) !Session {
    // Pilih batas pembaruan dahulu agar sesi dari build lama tidak terbawa.
    var lines = mem.splitScalar(u8, data, '\n');
    var number: usize = 0;
    var boundary: ?usize = null;
    while (lines.next()) |line| {
        number += 1;
        if (mem.find(u8, line, update) != null) boundary = number;
    }
    const first = boundary orelse return error.MissingUpdate;
    lines.reset();
    number = 0;
    var previous: []const u8 = "";
    var start: ?Stamp = null;
    var count: usize = 0;
    var last: ?Session = null;
    while (lines.next()) |raw| {
        number += 1;
        if (number < first) continue;
        const line = mem.trimEnd(u8, raw, "\r \t");
        const split = mem.cut(u8, line, "] ") orelse {
            if (number == first or mem.find(u8, line, state) != null) return error.InvalidTimestamp;
            continue;
        };
        const event = split[1];
        if (number == first) {
            const build = mem.cut(u8, event, "(BuildID ") orelse return error.UnconfirmedBuild;
            if (!mem.startsWith(u8, event, update ++ ", ") or
                !mem.startsWith(u8, build[1], build_id ++ ")") or
                mem.find(u8, build[1], "(BuildID ") != null) return error.UnconfirmedBuild;
        } else if (!mem.eql(u8, event, running) and !mem.eql(u8, event, installed)) {
            if (mem.startsWith(u8, event, app) and mem.find(u8, event, "App Running") != null)
                return error.UnknownState;
            continue;
        }

        const stamp = try Stamp.parse(number, line[0 .. split[0].len + 1]);
        if (mem.order(u8, stamp.time, previous) == .lt) return error.TimeReversed;
        previous = stamp.time;
        if (number == first) continue;
        if (mem.eql(u8, event, running)) {
            if (start != null) return error.OverlappingSessions;
            start = stamp;
        } else if (start) |opened| {
            count += 1;
            last = .{ .count = count, .start = opened, .end = stamp };
            start = null;
        }
    }
    if (start != null) return error.IncompleteSession;
    return last orelse error.NoSession;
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

fn identifier(c: u8) bool {
    return std.ascii.isAlphanumeric(c) or c == '_';
}

fn containsName(line: []const u8, name: []const u8) bool {
    var from: usize = 0;
    while (std.ascii.findIgnoreCasePos(line, from, name)) |i| {
        from = i + name.len;
        if ((i == 0 or !identifier(line[i - 1])) and
            (from == line.len or !identifier(line[from]))) return true;
    }
    return false;
}

fn client(data: []const u8, out: *Io.Writer) !void {
    var lines = mem.splitScalar(u8, data, '\n');
    var number: usize = 0;
    var hits: usize = 0;
    while (lines.next()) |line| {
        number += 1;
        if (line.len == 0) continue;
        // Hanya label tetap yang boleh dicetak, termasuk bila baris memuat data akun.
        if (std.ascii.findIgnoreCase(line, "loadLocatedCountry result(failed):") != null) {
            try out.print("{d} GalatNegara\n", .{number});
            hits += 1;
        }
        for (markers) |name| {
            if (!containsName(line, name)) continue;
            try out.print("{d} {s}\n", .{ number, name });
            hits += 1;
        }
    }
    try out.print("Penanda teks={d} (sesi dan build belum dikaitkan)\n", .{hits});
}

const Mode = enum { steam, klien };

fn report(mode: Mode, bytes: []const u8, out: *Io.Writer) !void {
    if (mem.findScalar(u8, bytes, 0) != null) return error.NotTextLog;
    const data = mem.cutPrefix(u8, bytes, "\xef\xbb\xbf") orelse bytes;
    switch (mode) {
        .steam => {
            const s = try steam(data);
            try out.print(
                \\Steam 3557620: sesi setelah pembaruan {s}={d}
                \\Terakhir (waktu lokal): {s} - {s}, baris {d}-{d}
                \\
            , .{ build_id, s.count, s.start.time, s.end.time, s.start.line, s.end.line });
        },
        .klien => try client(data, out),
    }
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
    const mode = if (args.len == 3) std.meta.stringToEnum(Mode, args[1]) else null;
    if (mode == null) {
        std.debug.print("Penggunaan: kei-jejak <steam|klien> <berkas>\n", .{});
        return 2;
    }
    inspect(init, mode.?, args[2]) catch |err| {
        std.log.err("Pemeriksaan jejak gagal: {t}", .{err});
        return 1;
    };
    return 0;
}

const current = "[2026-12-14 22:57:02] " ++ update ++ ", 1 mounted depots (BuildID 27374523)\r\n";
const begin = "[2026-12-15 19:10:32] " ++ running ++ "\r\n";
const end = "[2026-12-15 19:35:31] " ++ installed ++ "\r\n";

test "hanya jendela lengkap setelah pembaruan terakhir untuk aplikasi yang dipilih" {
    const data = begin ++ end ++ current ++
        "[2026-12-14 22:57:02] " ++ installed ++ "\n" ++
        "[2026-12-14 23:59:59] " ++ running ++ "\n" ++
        "[2026-12-15 00:00:01] " ++ installed ++ "\n" ++ begin ++
        "[2026-12-15 19:11:00] AppID 35576201 state changed : Fully Installed,\n" ++ end;
    const result = try steam(data);
    try std.testing.expectEqual(2, result.count);
    try std.testing.expectEqual(7, result.start.line);
    try std.testing.expectEqual(9, result.end.line);
    try std.testing.expectEqualStrings("2026-12-15 19:35:31", result.end.time);
}

test "rotasi, pembaruan berbeda dan sesi parsial tidak menghidupkan hasil lama" {
    const complete = current ++ begin ++ end;
    try std.testing.expectError(error.MissingUpdate, steam(begin ++ end));
    try std.testing.expectError(error.NoSession, steam(current ++ end));
    try std.testing.expectError(error.UnconfirmedBuild, steam(complete ++
        "[2026-12-16 00:00:01] " ++ update ++ ", 1 mounted depots (BuildID 273745230)"));
    try std.testing.expectError(error.UnconfirmedBuild, steam(complete ++ "[2026-12-16 00:00:01] " ++ update));
    try std.testing.expectError(error.UnconfirmedBuild, steam(complete ++
        "[2026-12-16 00:00:01] " ++ update ++ ", 1 mounted depots (BuildID 1) (BuildID 27374523)"));
    try std.testing.expectError(error.InvalidTimestamp, steam(complete ++
        "[2026-12-16 00:00:01 " ++ update ++ ", 1 mounted depots (BuildID 1)"));
    try std.testing.expectError(error.IncompleteSession, steam(complete ++ "[2026-12-16 00:00:01] " ++ running));
    try std.testing.expectError(error.OverlappingSessions, steam(current ++ begin ++ begin));
    try std.testing.expectError(error.UnknownState, steam(current ++ "[2026-12-15 20:00:00] " ++ state ++ "App Running,"));
}

test "pembaruan valid kedua pada build yang sama juga mengatur ulang hitungan" {
    const again = current ++ begin ++ end ++
        "[2026-12-16 00:00:01] " ++ update ++ ", 1 mounted depots (BuildID 27374523)\n";
    try std.testing.expectError(error.NoSession, steam(again));
    const session = try steam(again ++
        "[2026-12-16 00:01:00] " ++ running ++ "\n" ++
        "[2026-12-16 00:02:00] " ++ installed);
    try std.testing.expectEqual(1, session.count);
    try std.testing.expectEqual(5, session.start.line);
    try std.testing.expectEqual(6, session.end.line);
}

test "waktu log terbalik dan tanggal atau jam mustahil ditolak" {
    try std.testing.expectError(error.TimeReversed, steam(current ++ end ++ begin));
    try std.testing.expectError(error.InvalidTimestamp, steam(current ++ "[2027-02-29 12:10:32] " ++ running));
    try std.testing.expectError(error.InvalidTimestamp, steam(current ++ "[2026-12-15 24:00:00] " ++ running));
    try std.testing.expectError(error.InvalidTimestamp, steam(current ++ "[2026-12-15 19:10:xx] " ++ running));
}

test "penanda disaring per baris tanpa menyertakan data di sisinya" {
    var buffer: [256]u8 = undefined;
    var out = Io.Writer.fixed(&buffer);
    try report(.klien, "\xef\xbb\xbfGameMainConfig GetCountryLetterCode\r\n" ++
        "loadLocatedCountry result(failed): akun=contoh\r\n" ++
        "https://example.invalid/ InitApp2 <initapp> InitApp\n" ++
        "GameMain.InitGameData data=rahasia", &out);
    try std.testing.expectEqualStrings(
        "2 GalatNegara\n3 InitApp\n4 GameMain\n4 InitGameData\n" ++
            "Penanda teks=4 (sesi dan build belum dikaitkan)\n",
        out.buffered(),
    );
}

test "CR tunggal tidak menggeser baris LF galat negara atau menambah label" {
    var buffer: [256]u8 = undefined;
    var out = Io.Writer.fixed(&buffer);
    try report(.klien, "a\rb\rExecuteGetCountry\r\n" ++
        "<CoInitalize>d__2:MoveNext()\rCoInitalize\r\n" ++
        "loadLocatedCountry result(failed): contoh-privat\r\n" ++
        "<loadLocatedCountry>b__0(NXPToyCountryResult)\nGetAppDetails", &out);
    try std.testing.expectEqualStrings(
        "2 CoInitalize\n3 GalatNegara\nPenanda teks=2 (sesi dan build belum dikaitkan)\n",
        out.buffered(),
    );
}

test "log tanpa penanda berbeda dari masukan biner" {
    var buffer: [128]u8 = undefined;
    var out = Io.Writer.fixed(&buffer);
    try std.testing.expectError(error.NotTextLog, report(.klien, "InitApp\x00", &out));
    try report(.klien, "teks biasa", &out);
    try std.testing.expectEqualStrings("Penanda teks=0 (sesi dan build belum dikaitkan)\n", out.buffered());
}
