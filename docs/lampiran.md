# Lampiran · Mengulang pemeriksaan statis

Saya menggunakan Python sebagai alat ukur pembanding, terpisah dari
implementasi Zig. Blok berikut dijalankan dari `D:\coding\Kei` di
PowerShell, setelah memastikan identitas lewat [bab 01](01-identifikasi-klien.md).
Gunakan Python 3.12.10. Bagian depot hanya menggunakan pustaka standar;
bagian lain memakai `pefile` 2024.8.26, `capstone` 5.0.7 dan `xxhash`
4.0.2. Paket ini sudah tersedia saat pemeriksaan. Contoh instalasi ulang
di lingkungan virtual baru (belum diperlukan atau diuji di mesin ini):

```powershell
py -3.12 -m venv .tools\analisis
.\.tools\analisis\Scripts\python.exe -m pip install pefile==2024.8.26 capstone==5.0.7 xxhash==4.0.2
```

Jika menggunakan lingkungan itu, ganti `python -` pada akhir setiap blok
dengan `.\.tools\analisis\Scripts\python.exe -`. Ketiga pembacaan tidak
menjalankan program game.

## Depot

Steam menyimpan beberapa bagian biner dengan penanda dan ukuran. Bagian
pertama memiliki pesan Protocol Buffers. Untuk sampel ini, field 1 di
setiap rekaman adalah nama dan 5 adalah SHA-1 isi. Pembaca kecil berikut
hanya menangani tipe kawat yang diperlukan. Ia menguji identitas bagian
metadata dan memilih **tepat** nama dari daftar SHA-256, bukan sembarang
berkas di direktori. Jangan menjalankan dengan opsi Python `-O` karena
akan mengabaikan `assert`.

```powershell
@'
from pathlib import Path
import hashlib, struct

root = Path(r'D:\SteamLibrary\steamapps\common\BlueArchive')
cache = Path(r'C:\Program Files (x86)\Steam\depotcache')
data = (cache/'3557621_3683023932222267880.manifest').read_bytes()
print(hashlib.sha256(data).hexdigest())

def varint(buf, pos):
    value = 0
    for shift in range(0, 64, 7):
        octet = buf[pos]
        pos += 1
        value |= (octet & 127) << shift
        if octet < 128:
            return value, pos
    raise ValueError('varint')

def fields(buf):
    pos = 0
    while pos < len(buf):
        tag, pos = varint(buf, pos)
        wire = tag & 7
        if wire == 0:
            val, pos = varint(buf, pos)
        else:
            if wire == 2:
                length, pos = varint(buf, pos)
            else:
                length = {1:8, 5:4}[wire]
            val = buf[pos:pos+length]
            assert len(val) == length
            pos += length
        yield tag >> 3, val

magic, size = struct.unpack_from('<II', data)
assert magic == 0x71f617d0
mark, length = struct.unpack_from('<II', data, 8+size)
assert mark == 0x1f4812be
meta = dict(fields(data[16+size:16+size+length]))
assert (meta[1], meta[2]) == (3557621, 3683023932222267880)
files = {}
for number, payload in fields(data[8:8+size]):
    if number == 1:
        item = dict(fields(payload))
        files[item[1].decode().replace('\\','/')] = item.get(5)
rows = Path('docs/bukti/27374523.sha256').read_text().splitlines()
for row in rows:
    sha, path = row.split('  ', 1)
    b = (root/path).read_bytes()
    assert hashlib.sha1(b).digest() == files[path], path
    assert hashlib.sha256(b).hexdigest() == sha, path
print(len(files), len(rows))
'@ | python -
```

Hasil: SHA-256 manifest sesuai bab 01, lalu `35909 19`. Bila Steam
terpasang di tempat lain, lihat `SteamPath` di `HKCU:\Software\Valve\Steam`
dan sesuaikan `cache`. Bila cache lama tidak tersedia, pemeriksaan
SHA-256 saja tetap bisa diulang, tetapi pembanding depot belum diuji.

## Panggilan

Saya menghubungkan tiga hal: metadata → token metode → fungsi native.
Angka di bawah adalah parameter yang diperiksa pada build ini. Tabel
metadata menggunakan pasangan offset dan ukuran byte, bukan jumlah baris.
Saya menguji pembagian tepat: `3.521.320 / 88 = 40.015` tipe,
`9.776.160 / 36 = 271.560` metode dan `4.320 / 40 = 108` image.
Image di sini adalah kelompok definisi, bukan gambar. Jumlah ini berbeda
dari panjang `ScriptingAssemblies.json`; keduanya daftar yang berbeda.

Untuk memeriksa contoh `InitGameData`, saya memvalidasi nama modul,
token, posisi tabel metode, titik awal dan batas fungsi dari direktori
penanganan pengecualian PE. Instruksi `call` langsung mengandung tujuan
yang bisa dibandingkan. Panggilan dinamis tidak disimpulkan dari cara ini.

```powershell
@'
from pathlib import Path
import struct, pefile, capstone

game = Path(r'D:\SteamLibrary\steamapps\common\BlueArchive')
b = (game/'BlueArchive_Data/il2cpp_data/Metadata/global-metadata.dat').read_bytes()
h = struct.unpack_from('<64I', b)
assert h[:2] == (0xfab11baf, 31)
assert (h[41], h[13], h[43]) == (3521320, 9776160, 4320)
names = b[h[6]:h[6]+h[7]]
def text(i):
    return names[i:names.index(0,i)].decode()

raw = (game/'GameAssembly.dll').read_bytes()
pe = pefile.PE(data=raw, fast_load=True)
base = pe.OPTIONAL_HEADER.ImageBase
module, count, ptr = struct.unpack_from('<QQQ', raw, 0xb3c2ce0)
assert pe.get_string_at_rva(module-base) == b'BlueArchive.dll'
assert count == 151457
table = pe.get_offset_from_rva(ptr-base)
assert table == 0xdb8c210
def method(i):
    name, owner, _, _, _, _, token = struct.unpack_from('<7I', b, h[12]+36*i)
    t = struct.unpack_from('<16i8HII', b, h[40]+88*owner)
    assert t[9] <= i < t[9]+t[16] and token >> 24 == 6
    row = token & 0xffffff
    assert 1 <= row <= count
    addr = struct.unpack_from('<Q', raw, table+8*(row-1))[0]-base
    return text(name), addr

directory = pe.OPTIONAL_HEADER.DATA_DIRECTORY[3]
entries = pe.get_data(directory.VirtualAddress, directory.Size)
ends = {a:z for a,z,_ in struct.iter_unpack('<III',entries)}
decoder = capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_64)
for source, site, target in [(61381,0xe16201,19149), (61387,0xe16b14,60480),
                             (60491,0xddf96e,71876), (105702,0x1633af0,105643),
                             (105643,0x16320ba,105395), (105706,0x1633fc6,89733)]:
    fn, start = method(source)
    callee, expected = method(target)
    body = pe.get_data(start, ends[start]-start)
    ins = next(x for x in decoder.disasm(body,start) if x.address == site)
    assert ins.mnemonic == 'call' and int(ins.op_str,16) == expected
    print(fn, hex(site), callee, hex(expected))
for index in [8640, 8891, 10836, 16147, 16148]:
    size, offset = struct.unpack_from('<II', b, h[2]+index*8)
    pos = h[4]+offset
    print(index, b[pos:pos+size].decode())
'@ | python -
```

Saya memperoleh enam tujuan panggilan: `LoadOrDefault`,
`DownloadServerInfoDataHttp2`, `.ctor`, `LoadLocalCatalog`,
`LoadLocalHash` dan `Compute`. Untuk `.ctor`, tipe pemilik dari entri
71876 adalah `Http2DownloadMessage`. Kelima literal berturut-turut adalah
`GameMain`, `GlobalConfig.json`, `LocalConfig.json`, `TableCatalog.bytes`,
`TableCatalog.hash`. Pembacaan literal hanya menguji identitas string.
Untuk menilai aliran kontrol, gunakan rentang fungsi `ends[start]` dan
ikuti tujuan cabang yang disebut di [bab 02](02-alur-awal.md).

## Katalog

Saya memakai pembanding berikut untuk dua algoritma berbeda. `xxhash`
membaca seluruh pasangan katalog. `zlib` menghitung CRC per blok sehingga
tidak perlu memuat seluruh basis data ke memori. `zipfile` hanya membaca
direktori pusat untuk membandingkan nama, tanpa mengekstrak isinya.

```powershell
@'
from pathlib import Path
import struct, xxhash, zipfile, zlib

r = Path(r'D:\SteamLibrary\steamapps\common\BlueArchive\BlueArchive_Data\StreamingAssets\PUB\Resource')
def take(fmt):
    global pos
    values = struct.unpack_from('<'+fmt, data, pos)
    pos += struct.calcsize('<'+fmt)
    return values
def text():
    global pos
    inv, n = take('ii')
    assert inv == ~n and 0 < n <= len(data)-pos
    pos += n
    return data[pos-n:pos].decode('ascii')

for stem in ['TableBundles/TableCatalog', 'MediaResources/MediaCatalog']:
    path = r/'Catalog'/stem
    data = path.with_suffix('.bytes').read_bytes()
    digest = xxhash.xxh32(data, seed=0).intdigest()
    assert digest == int(path.with_suffix('.hash').read_bytes())
    pos = archives = members = databases = 0
    marker, count = take('Bi')
    assert marker == 2 and count >= 0
    for _ in range(count):
        key = text()
        tag, = take('B')
        name = text()
        if stem.startswith('Media'):
            assert tag == 3
            take('II')
            continue
        assert tag == 4 and key == name and Path(name).name == name
        crc, pre, n = take('QBi')
        assert pre in [0,1]
        file = r/('Preload' if pre else 'GameData')/'TableBundles'/name
        if n == -1:
            actual = 0
            with file.open('rb') as f:
                while chunk := f.read(65536):
                    actual = zlib.crc32(chunk, actual)
            assert crc == actual
            databases += 1
        else:
            assert crc == 0 and n >= 0
            names = sorted(text().rsplit('/',1)[-1].lower() for _ in range(n))
            with zipfile.ZipFile(file) as archive:
                assert sorted(s.lower() for s in archive.namelist()) == names
            archives += 1
            members += n
    assert data[pos:] == bytes(4)
    print(stem, digest, count, databases, archives, members)
'@ | python -
```

Hasil yang diharapkan: `3410201042 6465 4 6461 6976` dan
`3487696740 75966 0 0 0`. Tiga nol pada baris media berarti pemeriksaan
berkas tabel tidak berlaku pada cabang tersebut.
