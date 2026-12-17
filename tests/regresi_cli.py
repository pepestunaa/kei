"""Pembanding CLI sintetis untuk Windows, terpisah dari pengujian Zig."""

import json
from io import BytesIO
from pathlib import Path
from struct import pack, unpack_from
from subprocess import run
from tempfile import TemporaryDirectory
from zipfile import ZIP_DEFLATED, ZipFile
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


def text(s):
    return pack("<ii", ~len(s), len(s)) + s


def pair(root, stem, *entries):
    path = root / "Catalog" / stem
    path.parent.mkdir(parents=True, exist_ok=True)
    data = pack("<Bi", 2, len(entries)) + b"".join(entries) + bytes(4)
    path.with_suffix(".bytes").write_bytes(data)
    digest = xxhash.xxh32(data, seed=0).intdigest()
    path.with_suffix(".hash").write_bytes(f"{digest}\r\n".encode())
    return digest


def katalog(root):
    check("katalog", 2)
    check("katalog", 1, root, error="FileNotFound")
    for folder in ("Preload", "GameData"):
        (root / folder / "TableBundles").mkdir(parents=True)
    db = root / "Preload/TableBundles/contoh.db"
    data = b"contoh milik Kei"
    name = text(db.name.encode())
    table = pair(root, "TableBundles/TableCatalog", name + b"\x04" + name + pack("<QBi", crc32(data), 1, -1))
    media = pair(root, "MediaResources/MediaCatalog", text(b"a") + b"\x03" + text(b"b") + pack("<II", 1, 2))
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


def anggota(root):
    stem = "TableBundles/TableCatalog"
    pre = root / "Preload/TableBundles" / f"{PRIVATE}.zip"
    game = root / "GameData/TableBundles/two.zip"
    for p in (pre, game):
        p.parent.mkdir(parents=True)

    def entry(file, preload, *paths):
        name = text(file.name.encode())
        return (name + b"\x04" + name + pack("<QBi", 0, preload, len(paths))
                + b"".join(text(path.encode()) for path in paths))

    def archive(*names):
        buf = BytesIO()
        with ZipFile(buf, "w", ZIP_DEFLATED) as z:
            for name in names:
                z.writestr(name, PRIVATE)
        return buf.getvalue()

    def fail(error):
        check("katalog", 1, "anggota", root, error=error)

    check("katalog", 2, "anggota")
    check("katalog", 2, "lain", root)
    a = entry(pre, 1, "rawdata/a/x.bytes", "rawdata/b/y.json")
    b = entry(game, 0, "rawdata/z.bin")
    db = text(b"absent.db")
    database = db + b"\x04" + db + pack("<QBi", 123, 1, -1)
    pair(root, stem, database)
    fail("NoArchives")
    pair(root, stem, database, a, b)
    first, second = archive("Y.JSON", "x.bytes"), archive("z.bin")
    pre.write_bytes(first)
    wrong = pre.parent / game.name
    wrong.write_bytes(second)
    fail("FileNotFound")
    wrong.rename(game)
    assert check("katalog", 0, "anggota", root) == [
        "Anggota: ZIP=2, Includes cocok=3, Preload=2, GameData=1"
    ]
    assert (pre.read_bytes(), game.read_bytes()) == (first, second)
    (root / "Catalog/TableBundles/TableCatalog.hash").write_bytes(b"0")
    fail("HashMismatch")

    for bad, error in (
        (entry(game, 0), "MemberCountMismatch"),
        (entry(game, 0, "rawdata/z.bin", "rawdata/w.bin"), "MemberCountMismatch"),
        (entry(game, 0, "rawdata/../z.bin"), "InvalidMemberName"),
        (entry(game, 0, "rawdata/other/x.bytes"), "AmbiguousMember"),
        (entry(pre.with_name(f"{PRIVATE.upper()}.zip"), 0, "rawdata/z.bin"), "DuplicateArchive"),
    ):
        pair(root, stem, a, bad)
        fail(error)
    pair(root, stem, a, b)
    pre.write_bytes(archive("Y.JSON", "z.bin"))
    game.write_bytes(archive("x.bytes"))
    fail("UnexpectedMember")
    pre.write_bytes(archive("x.bytes", "X.bytes"))
    fail("DuplicateMember")
    pre.write_bytes(first)
    fail("DuplicateMember")
    game.write_bytes(archive("a/z.bin"))
    fail("InvalidMemberName")
    game.write_bytes(second[:21])
    fail("TruncatedZip")

    directory, = unpack_from("<I", second, len(second) - 6)
    for offset, replacement, error in (
        (-22, b"!", "UnsupportedZip"),
        (-14, pack("<H", 65535), "UnsupportedZip"),
        (-6, pack("<I", directory - 1), "InvalidDirectory"),
        (directory, b"!", "UnsupportedMember"),
        (directory + 8, b"\x01", "UnsupportedMember"),
        (directory + 10, b"\x00", "UnsupportedMember"),
        (directory + 28, pack("<H", 6), "InvalidMemberName"),
        (directory + 30, b"\x01", "UnsupportedMember"),
        (directory + 42, pack("<I", 0xffffffff), "InvalidMemberOffset"),
    ):
        game.write_bytes(second[:offset] + replacement + second[offset + len(replacement):])
        fail(error)
    assert pre.read_bytes() == first


def media(root):
    resource = root / "PUB/Resource"
    stem = "MediaResources/MediaCatalog"
    pre = resource / "Preload/MediaResources"
    game = resource / "GameData/MediaResources"

    def entry(path, storage, kind, key=None):
        if key is None:
            key = path.rsplit(".", 1)[0].lower()
        return text(key.encode()) + b"\x03" + text(path.encode()) + pack("<ii", storage, kind)

    def fail(error):
        check("katalog", 1, "media", root, error=error)

    check("katalog", 2, "media")
    check("katalog", 2, "media", root, root)
    fail("FileNotFound")
    logo = entry("Video/a.mp4", 1, 2)
    x = entry("Audio/B/x.ogg", 2, 1)
    y = entry("Audio/B/y.ogg", 2, 1)
    image = entry("UIs/p.PNG", 3, 3)
    missing = entry("Video/hilang.mp4", 3, 2)
    pair(resource, stem, logo, x, y, image, missing)
    for folder in (root / "Audio", root / "Video", pre / "Audio", game / "UIs"):
        fail("FileNotFound")
        folder.mkdir(parents=True)
    files = [root / "Video/a.mp4", pre / "Audio/B.molru", game / "UIs/p.PNG",
             game / "UIs.molru", game / "lain.bin"]
    for file in files:
        file.write_bytes(PRIVATE.encode())
    assert check("katalog", 0, "media", root) == [
        "Media: entri=5, InBuild=1, Preload=2, GameData=2",
        "Jenis: Audio=2, Video=2, Texture=1",
        "Jalur: langsung=1, kandidat=2, keduanya=1, tanpa=1, molru-unik=2, sisa=1",
    ]
    assert all(file.read_bytes() == PRIVATE.encode() for file in files)

    # Lokasi lain, beda kapital, leluhur jauh dan ekstensi ganda tidak cocok.
    (game / "Video").mkdir()
    (game / "Video/hilang.mp4.mp4").touch()
    for row in (entry("Audio/B/x.ogg", 3, 1), entry("Video/A.MP4", 1, 2),
                entry("Audio/B/C/y.ogg", 2, 1), missing):
        pair(resource, stem, row)
        assert check("katalog", 0, "media", root)[2] == (
            "Jalur: langsung=0, kandidat=0, keduanya=0, tanpa=1, molru-unik=0, sisa=6")
    (game / "Audio").mkdir()
    (game / "Audio/B.molru").touch()
    (game / "Audio/C.molru").touch()
    pair(resource, stem, x, entry("Audio/B/y.ogg", 3, 1), entry("Audio/C/x.ogg", 3, 1))
    assert check("katalog", 0, "media", root)[2] == (
        "Jalur: langsung=0, kandidat=3, keduanya=0, tanpa=0, molru-unik=3, sisa=5")

    for bad, error in (
        (entry("Video/a.MP4", 3, 2), "DuplicateMediaKey"),
        (entry("Video/b.mp4", 1, 2, PRIVATE), "KeyMismatch"),
        (entry("UIs/b.jpg", 1, 3), "InvalidMediaPath"),
        (entry("Audio/../b.ogg", 2, 1), "InvalidMediaPath"),
        (entry("Video/b.mp4.mp4", 3, 2), "InvalidMediaPath"),
        (entry("Video/b.mp4", 0, 2), "InvalidStorage"),
        (entry("Video/b.mp4", 4, 2), "InvalidStorage"),
        (entry("Video/b.mp4", 2, -1), "InvalidMediaType"),
        (entry("Video/b.mp4", 2, 4), "InvalidMediaType"),
        (entry("Video/b.mp4", 1, 1), "MediaTypeMismatch"),
        (entry("UIs/b.gif", 3, 3), "MediaTypeMismatch"),
        (text(b"x") + b"\x04", "UnsupportedMedia"),
        (x[:-5], "Truncated"),
        (x + b"!", "UnexpectedTail"),
    ):
        pair(resource, stem, logo, bad)
        fail(error)
    pair(resource, stem)
    fail("EmptyMedia")
    pair(resource, stem, logo)
    (resource / "Catalog" / stem).with_suffix(".hash").write_bytes(b"0")
    fail("HashMismatch")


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


def ccdb(root):
    win = root / "Catalog/Windows/catalog_Windows"
    cache = root / "catalog_Remote"
    win.parent.mkdir(parents=True)
    marker = b"0123456789abcdef" * 2
    provider = b"UnityEngine.ResourceManagement.ResourceProviders."

    def text(value):
        n = len(value)
        size = bytes([n]) if n < 128 else bytes([128 | (n & 127), n >> 7])
        return size + value

    def block(data):
        return pack("<i", len(data)) + data

    def catalog(*, asset=PRIVATE.encode(), primary=1, dep=0, offset=10, refs=(1,),
                extra_offset=0, key_tag=0, count=2, tail=b"", extra_tag=7):
        header = (b"CCDB\x01" + text(b"AddressablesMainContentCatalog") + text(b"{}") * 2
                  + pack("<i", 1) + text(b"{}") + pack("<i", 2)
                  + text(provider + b"AssetBundleProvider") + text(provider + b"BundledAssetProvider")
                  + pack("<i", 2) + text(b"b" * 130) + text(asset))
        keys = pack("<iB", 2, key_tag) + block(b"a") + b"\0" + block(b"b")
        buckets = pack("<6i", 2, 4, 1, 0, offset, len(refs)) + pack(f"<{len(refs)}i", *refs)
        rows = (pack("<i", count) + pack("<7i", 0, 0, -1, 0, extra_offset, 0, 0)
                + pack("<7i", 1, 1, dep, 0, -1, primary, 0))
        extra = bytes([extra_tag]) + b"\x01a\x01b" + block("{}".encode("utf-16le"))
        return (header + block(keys) + block(buckets) + block(rows) + block(extra)
                + pack("<i", 1) + text(b"{}") + bytes(4) + tail)

    check("ccdb", 2, root)
    check("ccdb", 1, root, root, error="FileNotFound")
    good = catalog()
    win.with_suffix(".bytes").write_bytes(good)
    win.with_suffix(".hash").write_bytes(marker)
    check("ccdb", 1, root, root, error="FileNotFound")
    remote = cache.with_suffix(".bytes")
    sidecar = cache.with_suffix(".hash")
    for data, raw in (
        (good, marker), (good, marker + b"\r\n"), (good, marker + b"\n"),
        (catalog(asset=b"x" * len(PRIVATE)), marker + b"\r\n"),
        (good, b"f" * 32), (catalog(asset=b"x"), b"f" * 32),
    ):
        remote.write_bytes(data)
        sidecar.write_bytes(raw)
        lines = check("ccdb", 0, root, root)
        for line, name, size in zip(lines[:2], ("Windows", "Profil"), (len(good), len(data)), strict=True):
            assert line == f"{name}: byte={size}, id=2, tipe=1, kunci=2, lokasi=2, bundle=1, rujukan=2"
        a, b, c = ("sama" if match else "berbeda" for match in
                   (data == good, raw == marker, raw.rstrip(b"\r\n") == marker))
        assert lines[2:] == [f"Perbandingan: katalog={a}, hash-mentah={b}, hash-teks={c}"]
        assert (remote.read_bytes(), sidecar.read_bytes()) == (data, raw)

    for raw, error in ((marker + b"\r\n ", "StreamTooLong"), (marker[:31], "InvalidMarker"),
                       (marker[:8] + b"\n" + marker[8:], "InvalidMarker")):
        sidecar.write_bytes(raw)
        check("ccdb", 1, root, root, error=error)
    sidecar.write_bytes(marker)
    for data, error in (
        (good[:4] + b"\x02" + good[5:], "UnsupportedCatalog"),
        (good[:-1], "Truncated"), (catalog(tail=b"x"), "UnexpectedTail"),
        (catalog(key_tag=2), "UnknownKey"), (catalog(offset=9), "InvalidKeyOffset"),
        (catalog(count=2**31-1), "InvalidLocationCount"),
        (catalog(extra_offset=1), "InvalidBundle"), (catalog(extra_tag=0), "UnknownExtra"),
        (catalog(refs=(2,)), "InvalidIndex"), (catalog(refs=(1, 1)), "DuplicateLocation"),
        (catalog(primary=0), "MissingPrimary"), (catalog(dep=1), "InvalidDependency"),
        (catalog(dep=-2), "InvalidDependency"),
    ):
        remote.write_bytes(data)
        check("ccdb", 1, root, root, error=error)
    assert win.with_suffix(".bytes").read_bytes() == good
    assert win.with_suffix(".hash").read_bytes() == marker


if __name__ == "__main__":
    if not __debug__:
        raise SystemExit("Jalankan tanpa -O agar pemeriksaan aktif.")
    tmp = ROOT / ".opencode" / "tmp"
    tmp.mkdir(parents=True, exist_ok=True)
    for test in (katalog, anggota, media, jejak, konfig, ccdb):
        with TemporaryDirectory(dir=tmp, prefix=f"{PRIVATE} ") as folder:
            test(Path(folder))
        name = ("katalog " if test in (anggota, media) else "") + test.__name__
        print(f"kei-{name}: lulus")
