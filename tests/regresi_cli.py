"""Pembanding CLI sintetis untuk Windows, terpisah dari pengujian Zig."""

import json
from pathlib import Path
from struct import pack
from subprocess import run
from tempfile import TemporaryDirectory
from zlib import crc32

import xxhash


ROOT = Path(__file__).resolve().parents[1]
PRIVATE = "contoh-privat"


def check(tool, code, *args, error=None):
    exe = ROOT / "zig-out" / "bin" / f"kei-{tool}.exe"
    result = run([exe, *args], capture_output=True, timeout=30)
    assert result.returncode == code, (tool, code, result.returncode, result.stderr)
    assert PRIVATE.encode() not in result.stdout + result.stderr
    if code:
        assert not result.stdout and result.stderr
        if error:
            assert error.encode() in result.stderr, result.stderr
    else:
        assert not result.stderr
    return result.stdout.decode("utf8").splitlines()


def katalog(root):
    def text(s):
        return pack("<ii", ~len(s), len(s)) + s

    def pair(stem, entry):
        path = root / "Catalog" / stem
        path.parent.mkdir(parents=True)
        data = pack("<Bi", 2, 1) + entry + bytes(4)
        path.with_suffix(".bytes").write_bytes(data)
        digest = xxhash.xxh32(data, seed=0).intdigest()
        path.with_suffix(".hash").write_bytes(f"{digest}\r\n".encode())
        return digest

    check("katalog", 2)
    check("katalog", 1, root, error="FileNotFound")
    for folder in ("Preload", "GameData"):
        (root / folder / "TableBundles").mkdir(parents=True)
    db = root / "Preload/TableBundles/contoh.db"
    data = b"contoh milik Kei"
    name = text(db.name.encode())
    table = pair("TableBundles/TableCatalog", name + b"\x04" + name + pack("<QBi", crc32(data), 1, -1))
    media = pair("MediaResources/MediaCatalog", text(b"a") + b"\x03" + text(b"b") + pack("<II", 1, 2))
    check("katalog", 1, root, error="FileNotFound")
    db.write_bytes(data)
    assert check("katalog", 0, root) == [
        f"TableCatalog: XXH32={table}, entri=1, Preload=1, GameData=0",
        "Berkas: CRC basis data cocok=1, ZIP ditemukan=0, Includes=0",
        f"MediaCatalog: XXH32={media}, entri=1",
    ]
    db.write_bytes(data + b"?")
    check("katalog", 1, root, error="CrcMismatch")
    (root / "Catalog/MediaResources/MediaCatalog.hash").write_bytes(b"0")
    check("katalog", 1, root, error="HashMismatch")


def jejak(root):
    p = root / f"{PRIVATE}.txt"
    check("jejak", 2)
    check("jejak", 2, "lain", p)
    check("jejak", 1, "klien", p, error="FileNotFound")
    check("jejak", 1, "klien", root, error="NotRegularFile")
    update = b"[2026-12-14 22:57:02] AppID 3557620 finished update, 1 mounted depots (BuildID 27374523)\n"
    state = b"AppID 3557620 state changed : Fully Installed,"
    p.write_bytes(
        update + b"[2026-12-15 00:00:00] " + state + b"App Running,\n"
        + b"[2026-12-15 00:00:01] " + state
    )
    assert check("jejak", 0, "steam", p) == [
        "Steam 3557620: sesi setelah pembaruan 27374523=1",
        "Terakhir (waktu lokal): 2026-12-15 00:00:00 - 2026-12-15 00:00:01, baris 2-3",
    ]
    p.write_bytes(update.replace(b"27374523", b"1"))
    check("jejak", 1, "steam", p, error="UnconfirmedBuild")
    p.write_bytes(b"tanpa penanda")
    check("jejak", 1, "steam", p, error="MissingUpdate")
    summary = "Penanda teks={} (sesi dan build belum dikaitkan)"
    assert check("jejak", 0, "klien", p) == [summary.format(0)]
    p.write_bytes(b"GameMainConfig\nloadLocatedCountry result(failed): " + PRIVATE.encode())
    assert check("jejak", 0, "klien", p) == ["2 GalatNegara", summary.format(1)]
    p.write_bytes(b"\xef\xbb\xbf<initapp> InitApp\r\nGameMain.InitGameData")
    assert check("jejak", 0, "klien", p) == ["1 InitApp", "2 GameMain", "2 InitGameData", summary.format(3)]
    p.write_bytes(b"InitApp\0")
    check("jejak", 1, "klien", p, error="NotTextLog")
    p.write_bytes(b"\n" * (16 * 1024 * 1024))
    assert check("jejak", 0, "klien", p) == [summary.format(0)]
    with p.open("ab") as stream:
        stream.write(b"x")
    check("jejak", 1, "klien", p, error="StreamTooLong")


def konfig(root):
    global_file = root / "GlobalConfig.json"
    local_file = root / "LocalConfig.json"
    check("konfig", 2)
    check("konfig", 2, root, root)
    check("konfig", 1, root, error="FileNotFound")
    a = {
        "StringTable": {"LastServer": PRIVATE, "LastRegion": ""},
        "NumberTable": {"n": 7},
        "BoolTable": {"b": True},
    }
    b = {
        "StringTable": {"LastServer": "", PRIVATE: "baru"},
        "NumberTable": {"n": 0},
        "BoolTable": {"b": False},
    }
    global_file.write_bytes(json.dumps(a).encode())
    check("konfig", 1, root, error="FileNotFound")
    assert not local_file.exists()
    local_file.mkdir()
    check("konfig", 1, root, error="NotRegularFile")
    local_file.rmdir()
    global_file.rename(local_file)
    check("konfig", 1, root, error="FileNotFound")
    global_file.write_bytes(b"null")
    check("konfig", 1, root, error="UnexpectedToken")

    def padded(cfg):
        return json.dumps(cfg).encode("utf-8-sig").ljust(65536)

    for first, second in ((a, b), (b, a)):
        raw = json.dumps(first).encode(), padded(second)
        global_file.write_bytes(raw[0])
        local_file.write_bytes(raw[1])
        lines = check("konfig", 0, root)
        assert (global_file.read_bytes(), local_file.read_bytes()) == raw
        assert len(lines) == 5
        for name, line in zip(first, lines[:3], strict=True):
            x, y = first[name], second[name]
            shared = x.keys() & y.keys()
            changed = sum(x[k] != y[k] for k in shared)
            assert line == (
                f"{name}: global={len(x)}, lokal={len(y)}, bersama={len(shared)}, berbeda={changed}, "
                f"hanya-global={len(x.keys() - shared)}, hanya-lokal={len(y.keys() - shared)}, hasil={len(x | y)}"
            )
        if first is a:
            assert lines[3:] == [
                "LastServer: global=terisi, lokal=kosong, sumber=lokal, hasil=kosong",
                "LastRegion: global=kosong, lokal=absen, sumber=global, hasil=kosong",
            ]
        else:
            assert lines[3:] == [
                "LastServer: global=kosong, lokal=terisi, sumber=lokal, hasil=terisi",
                "LastRegion: global=absen, lokal=kosong, sumber=lokal, hasil=kosong",
            ]

    valid = json.dumps(a).encode()
    global_file.write_bytes(valid)
    for data, error in (
        (padded(b) + b" ", "StreamTooLong"),
        (b"{", "UnexpectedEndOfInput"),
        (b"{}", "MissingField"),
        (b'{"StringTable":{"contoh-privat":"a","contoh-privat":"b"}}', "DuplicateField"),
        (b'{"StringTable":{},"NumberTable":{"k":"0"},"BoolTable":{}}', "ExpectedInteger"),
        (b'{"StringTable":{},"NumberTable":{},"BoolTable":{"k":null}}', "ExpectedBoolean"),
        (b'{"StringTable":{"k":"\xff"},"NumberTable":{},"BoolTable":{}}', "SyntaxError"),
    ):
        local_file.write_bytes(data)
        check("konfig", 1, root, error=error)
        assert (global_file.read_bytes(), local_file.read_bytes()) == (valid, data)


if __name__ == "__main__":
    if not __debug__:
        raise SystemExit("Jalankan tanpa -O agar pemeriksaan aktif.")
    tmp = ROOT / ".opencode" / "tmp"
    tmp.mkdir(parents=True, exist_ok=True)
    for test in (katalog, jejak, konfig):
        with TemporaryDirectory(dir=tmp, prefix=f"{PRIVATE} ") as folder:
            test(Path(folder))
        print(f"kei-{test.__name__}: lulus")
