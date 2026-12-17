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
dengan `.\.tools\analisis\Scripts\python.exe -`. Semua pemeriksaan di
lampiran ini membaca berkas tanpa menjalankan game.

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
extra = 'BlueArchive_Data/globalgamemanagers.assets'
assert hashlib.sha1((root/extra).read_bytes()).digest() == files[extra]
print(files[extra].hex())
'@ | python -
```

Hasil: SHA-256 manifest sesuai bab 01, lalu `35909 19` dan SHA-1
tambahan B06 `8835e629adbc344e80d0506f1e2dee589728b616`. Bila Steam
terpasang di tempat lain, lihat `SteamPath` di `HKCU:\Software\Valve\Steam`
dan sesuaikan `cache`. Bila cache lama tidak tersedia, pemeriksaan
SHA-256 saja tetap bisa diulang, tetapi pembanding depot belum diuji.

## Scene

Saya memeriksa berkas serialisasi Unity versi 22, platform 19, tanpa
pohon tipe. Header ukuran memakai urutan byte besar dahulu, rekaman
objek sebaliknya. Offset data `level0`, `level1` dan
`globalgamemanagers.assets` berturut-turut `0x1000`, `0x2100`, `0x47080`.
Saya tidak menggunakan nama kelas sebagai kunci pencarian: mulai dari
ID komponen pada [B06](01-identifikasi-klien.md), lalu periksa apakah
tabel skrip dan komponen mengarah ke objek eksternal yang sama.

```powershell
@'
from pathlib import Path
from struct import unpack_from as read
import hashlib

base = Path(r'D:\SteamLibrary\steamapps\common\BlueArchive\BlueArchive_Data')
def text(d, pos):
    n, = read('<i', d, pos)
    end = pos + 4 + n
    return d[pos+4:end].decode(), (end+3) & ~3

def objects(file, expected):
    d = (base/file).read_bytes()
    assert read('>I', d, 8) == (22,) and d[16] == 0
    _, size, data = read('>IQQ', d, 0x14)
    assert size == len(d) and read('<iB', d, 0x3c) == (19, 0)
    print(file, hex(data))
    p, types = 0x45, []
    for _ in range(read('<i', d, 0x41)[0]):
        cls, _, script = read('<iBh', d, p)
        types.append((cls, script))
        p += 23 + (16 if cls == 114 else 0)
    assert read('<i', d, p) == (expected,)
    p = (p+7) & ~3
    table = {}
    for _ in range(expected):
        key, rel, length, t = read('<qQIi', d, p)
        assert data+rel+length <= size and key not in table
        table[key] = (data+rel, *types[t])
        p += 24
    return d, table, p

assets, scripts, _ = objects('globalgamemanagers.assets', 12083)
assert hashlib.sha256(assets).hexdigest() == '539977e806486d6292d11c44d8e511c0c877c3f99dc1f34922aeca5c84b752cb'
for file, count, ids in [('level0', 38, [35]), ('level1', 244, [178, 175])]:
    d, table, p = objects(file, count)
    ns, = read('<i', d, p)
    ext = p+4+12*ns
    assert read('<i', d, ext)[0] >= 1 and d[ext+4] == 0
    assert d[ext+25:].split(b'\0',1)[0] == b'globalgamemanagers.assets'
    for key in ids:
        pos, cls, idx = table[key]
        assert cls == 114 and 0 <= idx < ns
        local, go, enabled, fid, sid = read('<iqB3xiq', d, pos)
        assert (local, enabled, fid) == (0, 1, 1)
        assert read('<iq', d, p+4+12*idx) == (fid, sid)
        a, kind, _ = scripts[sid]
        assert kind == 115
        _, q = text(assets, a)
        name, q = text(assets, q+20)
        namespace, q = text(assets, q)
        assembly, q = text(assets, q)
        assert (namespace, assembly) == ('', 'BlueArchive.dll')
        node, child, chain = go, key, []
        while node:
            g, kind, _ = table[node]
            n, = read('<i', d, g)
            items = [read('<iq', d, g+4+12*j) for j in range(n)]
            assert kind == 1 and (0, child) in items and items[0][0] == 0
            owner, end = text(d, g+8+12*n)
            if node == go:
                print(file, go, owner, key, hex(pos), sid, hex(a), name)
            assert d[end+2] == 1
            transform = items[0][1]
            assert transform not in chain
            chain.append(transform)
            tr, kind, _ = table[transform]
            assert kind == 4 and read('<iq', d, tr) == (0, node)
            children, = read('<i', d, tr+52)
            fid, child = read('<iq', d, tr+56+12*children)
            assert fid == 0
            if not child:
                break
            parent, kind, _ = table[child]
            fid, node = read('<iq', d, parent)
            assert kind == 4 and fid == 0 and node != 0
        print('Transform', chain, '-> null')
'@ | python -
```

Hasil saya sesuai tiga baris B06. Contoh: `level1 6 GameMain 175 0x5718
6738 0xfeda8 GameMain` lalu `Transform [77, 81] -> null`. Dua rantai
lainnya `[13, 12]` untuk `UILogo` dan `[81]` untuk `Persistent`.
Perulangan induk hanya untuk hierarki build ini setelah hash cocok.
Status aktif berlaku pada berkas.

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

## Tipe dan cabang

Di [bab 02](02-alur-awal.md) saya perlu membedakan tiga indeks:
definisi tipe di metadata, rujukan tipe di DLL dan nomor field. Untuk
build ini saya membaca pasangan jumlah/penunjuk dari tabel registrasi
di disk, bukan memakai alamat memori proses. `h[24]` menunjuk definisi
field, `h[16]` menunjuk nilai bawaan dan `h[18]` menunjuk byte nilainya.
Pemeriksa berikut hanya mendekode contoh `Int32` positif atau nol yang
muat dalam satu byte. `HTTPMethods` memakai `Byte` langsung.

```powershell
@'
from pathlib import Path
from struct import unpack_from as read
import struct, pefile, capstone

root = Path(r'D:\SteamLibrary\steamapps\common\BlueArchive')
b = (root/'BlueArchive_Data/il2cpp_data/Metadata/global-metadata.dat').read_bytes()
h = read('<64I', b)
assert h[:2] == (0xfab11baf, 31)
d = (root/'GameAssembly.dll').read_bytes()
pe = pefile.PE(data=d, fast_load=True)
md = capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_64)
def name(i):
    p = h[6]+i
    return b[p:b.index(0,p)].decode()
def typ(i):
    return read('<16i8HII', b, h[40]+88*i)
def ptr(p):
    va, = read('<Q', d, p)
    return pe.get_offset_from_rva(va-pe.OPTIONAL_HEADER.ImageBase)
def table(p, size):
    assert read('<Q', d, p)[0] == size
    return ptr(p+8)
def type_id(i):
    return read('<Q', d, ptr(types+8*i))[0]
def ref(site, tag):
    ins = next(md.disasm(pe.get_data(site, 12), site))
    assert ins.mnemonic == 'mov' and 'rip' in ins.op_str
    rva = site+ins.size+read('<i', ins.bytes, ins.size-4)[0]
    value, = read('<Q', pe.get_data(rva, 8))
    assert value >> 29 == tag
    return (value & 0x1fffffff) >> 1

types = table(0xc98ec60, 0x1abd4)
offsets = table(0xc98ec80, 40015)
for owner, field, at, target in [(9765,43138,24,9760),(9760,43119,16,25246),
        (9881,43589,40,25297),(9763,43144,40,11308),(27130,106950,16,25362),
        (29410,115217,56,29409),(22893,87400,228,22882),(22894,87435,24,25362)]:
    t = typ(owner)
    j = field-t[8]
    assert 0 <= j < t[18]
    n, y, _ = read('<III', b, h[24]+12*field)
    assert read('<i', d, ptr(offsets+8*owner)+4*j)[0] == at
    assert type_id(y) == target
    if field == 106950:
        assert name(n) == 'errorCode' and typ(29410)[4] == typ(owner)[2]
    print(owner, field, hex(at), name(typ(target)[0]))
assert type_id(ref(0xe16928,1)) == type_id(ref(0xe70988,1)) == 9765
assert [type_id(ref(a,1)) for a in (0xe3f549,0xe3f586,0xe41862,0xe6fa08)] == [9941,9943,9943,9944]
assert [ref(a,5) for a in (0xe7163a,0xe7180a,0xe719ea)] == [26378,26378,26377]
assert [ref(a,5) for a in (0x24a1bba,0x24a1bd6)] == [1909,1908]
t = typ(11308)
for slot, method in [(4,71866),(6,71869),(8,71877),(9,71878),(12,71887)]:
    entry, = read('<I', b, h[36]+4*(t[14]+slot))
    assert slot < t[21] and entry >> 29 == 3 and (entry & 0x1fffffff) >> 1 == method
    print(slot, name(read('<I', b, h[12]+36*method)[0]))

defaults = {i:(ty,pos) for i,ty,pos in struct.iter_unpack('<iii', b[h[16]:h[16]+h[17]])}
values = {}
for i, label, expected in [(87360,'Finished',3),(47524,'STEAM',6),
                           (53543,'GET',0),(87344,'Get',0),(87346,'Post',2)]:
    assert name(read('<I', b, h[24]+12*i)[0]) == label
    ty, pos = defaults[i]
    kind = name(typ(type_id(ty))[0])
    raw = b[h[18]+pos]
    assert kind == 'Byte' or (kind == 'Int32' and raw < 128 and raw % 2 == 0)
    value = raw if kind == 'Byte' else raw >> 1
    assert value == expected
    values[label] = value
    print(label, raw, value)
def instructions(start, n):
    return list(md.disasm(pe.get_data(start,n),start))
branch = instructions(0x1007d5a,33)
assert [u.mnemonic for u in branch] == 'call add cmp ja lea movsxd add jmp'.split()
assert branch[0].op_str == '0x4f8ad0'
assert instructions(0x4f8ad5,6)[0].op_str == 'esi, dword ptr [rcx + 0xe4]'
assert [u.op_str for u in branch[1:4]] == ['eax, -3','eax, 4','0x10080f0']
assert [u.op_str for u in branch[5:]] == ['rax, dword ptr [rcx + rax*4]','rax, rcx','rax']
index = values['Finished'] + int(branch[1].op_str.split(', ')[1])
assert index == 0 and branch[4].op_str.startswith('rcx, [rip + ')
base = branch[4].address + branch[4].size + read('<i', branch[4].bytes,3)[0]
assert base == 0xb0848c0
dest = [base+x for x in read('<5i', pe.get_data(base,20))]
assert dest == [0x1007d7b,0x1007ec0,0x1007e07,0x1007e5a,0x1007db1]
assert instructions(0x1007d89,5)[0].op_str == '0x4f8e10'
print('Finished', hex(dest[index]))
ops = instructions(0x4f8e10,32)
assert [x.mnemonic for x in ops] == 'mov cmp setge cmp setl and cmp sete or ret'.split()
assert [int(x.op_str.split(', ')[1],16) for x in ops if x.mnemonic == 'cmp'] == [200,300,304]

inst = table(0xc98ec40, 0x8d84)
specs = table(0xc98ec70, 0x99eef)
def spec(index):
    method, cls, args = read('<iii', d, specs+12*index)
    assert cls == -1 and args >= 0
    row = ptr(inst+8*args)
    assert read('<Q', d, row)[0] == 1
    arg = ptr(ptr(row+8))
    value, flags = read('<QI', d, arg)
    kind = (flags >> 16) & 255
    assert kind in (0x12,0x1c,0x1d)
    target = read('<Q', d, ptr(arg))[0] if kind == 0x1d else value
    label = name(typ(target)[0]) + ('[]' if kind == 0x1d else '')
    return method, label
for site, index, method, label in [
    (0xdda9d8,622508,227501,'ServerInfoData'),
    (0xdce3dc,622505,227501,'ServerInfoConnectionGroupData[]'),
    (0xa78e431,627213,192585,'NXPToyCountryResult'),
    (0x24a2528,630078,46658,'UITitleVideoPlay'),
    (0x24a226b,629818,46658,'UIPatchDownload')]:
    assert ref(site,6) == index and spec(index) == (method,label)
    n, owner = read('<II', b, h[12]+36*method)
    print(index, name(typ(owner)[0]), name(n), label)
mapping = table(0xc98ec50, 0x8ab9b)
shared, code = read('<ii', d, mapping+16*555738)
assert (shared, code) == (573224,555491) and spec(shared) == (227501,'Object')
addr, = read('<Q', d, table(0xb217ef8,567953)+8*code)
for site in (0xdda937, 0xdd2f4a):
    call = next(md.disasm(pe.get_data(site,5),site))
    assert call.mnemonic == 'call' and int(call.op_str,16) == addr-pe.OPTIONAL_HEADER.ImageBase
print('kode bersama', hex(addr-pe.OPTIONAL_HEADER.ImageBase))
'@ | python -
```

Saya memperoleh `9765 43138 0x18 ServerInfoData`, `Finished 6 3`,
`STEAM 12 6` dan `Finished 0x1007d7b`. Sesudah `get_State`, kode
mengurangi nilai dengan 3 dan membandingkan hasil **tanpa tanda**
dengan 4. Hanya status 3–7 memilih salah satu dari lima entri. Untuk
`Finished`, indeksnya `3 − 3 = 0`. Bila hasil di luar rentang, tujuan
`0x10080f0` menandai selesai tanpa memeriksa status HTTP di cabang ini.

Saya mendapat dua baris `JsonConvert DeserializeObject` dengan argumen
berbeda. `0x2d3cc20` adalah badan
yang juga terdaftar untuk `Object`. Mencari indeks 622508 langsung di
tabel alamat generik semula tidak menghasilkan kecocokan. Saya lalu
memisahkan **tipe yang dipilih pemanggil** dari **alamat kode bersama**.
Uji pertama menolak entri bersama karena pemeriksa hanya menerima kelas
(`0x12`) dan larik (`0x1d`). Entri 573224 memuat `0x1c` dan definisi
25565 (`Object`). Setelah menambahkan jenis itu, kedua tujuan cocok.
Pemeriksaan ini tidak menjalankan pembaca JSON dan tidak membuktikan
bahwa semua blok bercabang dilalui.

## Kunci popup

Saya membandingkan literal, yaitu teks konstan dalam metadata, dengan
kolom `Key` di cache terjemahan. Gunakan profil saat game sudah ditutup.
Saya hanya membuka berkas dengan hash berikut dan tanpa jurnal
pendamping. Akhiran `-wal` menandai berkas perubahan SQLite yang mungkin
belum tergabung dalam basis data. Jika ada, hentikan pemeriksaan ini.

```powershell
@'
from pathlib import Path
from contextlib import closing
import hashlib, sqlite3, struct, xxhash

db = Path.home()/'AppData/LocalLow/Nexon Games/Blue Archive/LocalizeCodeInBuildDBSchema'
assert not any(Path(str(db)+s).exists() for s in ('-wal','-journal'))
digest = hashlib.sha256(db.read_bytes()).hexdigest()
assert digest == 'ce7e47cd6db08c9f3251f57b1df0d08e91414a5acf28da6b6511f0eace6f281e'
with closing(sqlite3.connect(db.as_uri()+'?mode=ro&immutable=1', uri=True)) as conn:
    rows = [k for k, in conn.execute('SELECT Key FROM LocalizeCodeInBuildDBSchema')]
keys = set(rows)
assert len(rows) == len(keys) == 82
root = Path(r'D:\SteamLibrary\steamapps\common\BlueArchive\BlueArchive_Data')
b = (root/'il2cpp_data/Metadata/global-metadata.dat').read_bytes()
h = struct.unpack_from('<64I', b)
assert h[:2] == (0xfab11baf,31) and h[3] == 29309*8
hits = {}
for i,(n,offset) in enumerate(struct.iter_unpack('<II',b[h[2]:h[2]+h[3]])):
    assert offset+n <= h[5]
    literal = b[h[4]+offset:h[4]+offset+n]
    key = xxhash.xxh32(literal, seed=0).intdigest()
    if key in keys:
        hits[i] = key
assert len(hits) == len(set(hits.values())) == 33
print('baris', len(rows), 'literal', h[3]//8, 'cocok', len(hits))
for i in (26377,26378,26379,22383):
    print(i,hits[i])
'@ | python -
```

Hasil aktual: `baris 82 literal 29309 cocok 33`. Nilai di atas `2³¹−1`
harus tetap positif untuk pembanding ini. Ketika saya menafsirkan hasil
hash sebagai bilangan 32 bit bertanda, hanya 14 yang cocok.

| Indeks | Literal | XXH32 tanpa tanda |
|---|---|---:|
| 26377 | `popup_message_network_error` | 97281560 |
| 26378 | `popup_message_serverinfo_download_failed` | 1899024031 |
| 26379 | `popup_title` | 2868154404 |
| 22383 | `button_ok` | 4049972456 |

Saya tidak mengambil kolom `Bytes`. Kesamaan angka 32 bit dapat terjadi
untuk dua masukan yang berbeda. Ini pembanding kunci lokal, bukan bukti
algoritma yang dijalankan, bahasa yang tampil atau format pesan jaringan.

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

## Sesi Steam

Untuk [K-02](kontrak/jejak-startup.md) saya menguji empat pasangan awal
dan menambahkan dua pasangan sesudah percobaan diagnostik. Saya memakai
**identitas proses**, terpisah dari cara Zig memasangkan
status aplikasi. Saya tidak mencetak ID proses, argumen atau isi baris.
Posisi ini khusus log [bab 07](07-jejak-startup.md) dan
[bab 08](08-sesi-diagnostik.md). Jika
Steam sudah memindahkan atau mengganti log, cari ulang batas pembaruan
dan pasangan proses. Jangan menggeser nomor baris dengan perkiraan.

```powershell
@'
from pathlib import Path
import re

root = Path(r'C:\Program Files (x86)\Steam\logs')
def lines(name):
    return [b''] + (root/(name+'_log.txt')).read_bytes().splitlines()
t, g, c = map(lines, ('content','gameprocess','console'))
assert t[6533].startswith(b'[2026-12-14 22:57:02] AppID 3557620 finished update,')
assert b'(BuildID 27374523)' in t[6533]
def pid(row):
    return re.search(rb'AppID 3557620 adding PID (\d+)\b',row)[1]
def console(row, action, exe, expected):
    assert b'Game process '+action in row and b'AppID 3557620 ' in row
    assert exe in row and re.search(rb', ProcID (\d+)\b',row)[1] == expected
for first,last,start,end,add,remove in [
        (6568,6570,9323,9331,11376,11382), (6591,6592,9337,9343,11414,11419),
        (6593,6594,9345,9351,11434,11439), (6617,6618,9364,9376,11494,11558),
        (6663,6664,9398,9404,11935,11940), (6665,6666,9406,9412,11953,11958)]:
    status = b'AppID 3557620 state changed : Fully Installed,'
    assert t[first].rstrip().endswith(status+b'App Running,')
    assert t[last].rstrip().endswith(status)
    assert t[first][:21] == g[start][:21] == c[add][:21]
    assert t[last][:21] == g[end][:21] == g[end+1][:21] == c[remove][:21]
    assert b'BlueArchive.exe' in g[start]
    main = pid(g[start])
    code = b'-1073740771' if start == 9406 else b'0'
    assert b'AppID 3557620 no longer tracking PID '+main+b', exit code '+code in g[end]
    assert b'3557620 from running list' in g[end+1]
    console(c[add], b'added', b'BlueArchive.exe', main)
    if remove == 11558:
        assert b'UnityCrashHandler64.exe' in g[9367] and pid(g[9367]) != main
        console(c[remove], b'removed', b'UnityCrashHandler64.exe', pid(g[9367]))
    else:
        console(c[remove], b'removed', b'BlueArchive.exe', main)
    print(first,last,'utama',start,end,'akhir aplikasi',end+1)
assert b'-logfile' not in g[9398].lower()
path = rb'D:\coding\kei\.opencode\evidence\27374523\startup-01.log'
assert b'-logfile '+path.lower() in g[9406].lower()
assert b'UnityCrashHandler64.exe' in g[9408] and pid(g[9408]) != pid(g[9406])
assert b'no longer tracking PID '+pid(g[9408])+b', exit code -1073741819' in g[9411]
'@ | python -
```

Hasil baris keempat: `6617 6618 utama 9364 9376 akhir aplikasi 9377`.
Hasil keenam: `6665 6666 utama 9406 9412 akhir aplikasi 9413`.
Awalan kosong dalam `lines` membuat posisi daftar sama dengan nomor
baris editor. Membandingkan 21 byte pertama berarti membandingkan detik
lokal dalam kurung siku. Dua proses dapat berhenti pada detik yang sama.

## Pencatatan Unity

Saya memeriksa dua hal yang berbeda: nama opsi dalam `UnityPlayer.dll`
dan penanganan log standar dalam `GameAssembly.dll`. Ini uji referensi
di disk, bukan uji apakah opsi berhasil mengaktifkan pencatatan.

```powershell
@'
from pathlib import Path
import struct, pefile, capstone

root = Path(r'D:\SteamLibrary\steamapps\common\BlueArchive')
md = capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_64)
def ins(pe, site):
    return next(md.disasm(pe.get_data(site,12),site))
def address(op):
    assert 'rip' in op.op_str
    return op.address + op.size + struct.unpack_from('<i',op.bytes,op.size-4)[0]
def call(pe, site):
    op = ins(pe,site)
    assert op.mnemonic == 'call'
    return int(op.op_str,16)

unity = pefile.PE(str(root/'UnityPlayer.dll'),fast_load=True)
for site, check, label in [(0x560e45,0x560e8d,b'logfile'),(0x560fc5,0x560ff2,b'nolog')]:
    op = ins(unity,site)
    assert op.mnemonic == 'lea' and unity.get_string_at_rva(address(op)) == label
    assert call(unity,check) == 0x55ab80
    print(hex(site),label.decode())
game = pefile.PE(str(root/'GameAssembly.dll'),fast_load=True)
assert call(game,0x24a19ef) == 0x24a1a20
b = (root/'BlueArchive_Data/il2cpp_data/Metadata/global-metadata.dat').read_bytes()
h = struct.unpack_from('<64I',b)
for site, idx, path, exists, delete in [
        (0x24a1bba,1909,b'/Player.log',0x24a1bf0,0x24a1bfe),
        (0x24a1bd6,1908,b'/Player-prev.log',0x24a1c08,0x24a1c16)]:
    value, = struct.unpack('<Q',game.get_data(address(ins(game,site)),8))
    assert value >> 29 == 5 and (value & 0x1fffffff) >> 1 == idx
    n,offset = struct.unpack_from('<II',b,h[2]+8*idx)
    assert b[h[4]+offset:h[4]+offset+n] == path
    assert call(game,exists) == 0x9e44910 and call(game,delete) == 0x9e44860
    print(idx,path.decode(),hex(delete))
'@ | python -
```

Saya memperoleh `logfile`, `nolog`, lalu rujukan 1909 dan 1908.
Kedua pasangan tujuan cocok dengan `File.Exists` dan `File.Delete`
(metode 183022 dan 183021). Pemeriksa menguji tujuan panggilan.
Keberadaan atau penghapusan berkas saat bermain belum teramati.

## Profil sesi keenam

Saya memakai jam lokal UTC+7 dan hanya menampilkan nama umum, waktu,
hitungan dan perbandingan. Pemeriksa ini ditujukan untuk keadaan
[sesudah sesi 6](08-sesi-diagnostik.md), bukan syarat format profil.
`json.loads` membaca data lokal; jangan mencetak objek hasilnya.

```powershell
@'
from pathlib import Path
from datetime import datetime, timezone, timedelta
from hashlib import sha256
import json, struct

p = Path.home()/'AppData/LocalLow/Nexon Games/Blue Archive'
game = Path('D:/SteamLibrary/steamapps/common/BlueArchive')
catalog = game/'BlueArchive_Data/StreamingAssets/PUB/Resource/Catalog/Windows'
zone = timezone(timedelta(hours=7))
def modified(f):
    return datetime.fromtimestamp(f.stat().st_mtime,zone).isoformat(timespec='milliseconds')
for n in ('LocalizeCodeInBuildDBSchema','catalog_Remote.bytes','catalog_Remote.hash',
          'LastConnectSaveData','Library','LocalConfig.json','GlobalConfig.json'):
    print(n,modified(p/n))
for f in p.glob('*LobbyCharacterSelectData*'):
    if f.is_file() and '2026-12-16T22:10:56' <= modified(f) < '2026-12-16T22:12:12':
        print('data lobi',modified(f))
assert sha256((p/'LocalizeCodeInBuildDBSchema').read_bytes()).hexdigest() == 'ce7e47cd6db08c9f3251f57b1df0d08e91414a5acf28da6b6511f0eace6f281e'
assert (p/'catalog_Remote.bytes').read_bytes() == (catalog/'catalog_Windows.bytes').read_bytes()
assert (p/'catalog_Remote.hash').read_bytes() == (catalog/'catalog_Windows.hash').read_bytes()+b'\r\n'
last = json.loads((p/'LastConnectSaveData').read_bytes())
local = json.loads((p/'LocalConfig.json').read_bytes())['StringTable']
common = json.loads((p/'GlobalConfig.json').read_bytes())['StringTable']
assert isinstance(last['ServerName'],str) and last['ServerName'] == local['LastServer'] != ''
assert last['Region'] == local['LastRegion'] == 'asia' and common['LastServer'] == ''
lib = (p/'Library').read_bytes()
assert sha256(lib).hexdigest() == '284d6881760eaeafc23427f4aa0ce359fa5cb205d4da8bd6a1bb7acc0a4ffd4c'
assert struct.unpack('<iQi',lib) == (3,1,0)
print('isi HTTPCache',len(list((p/'HTTPCache').iterdir())))
keys = ('ServerInfoData DefaultConnectionGroup ConnectionGroupsJson ServerInfoConnectionGroupData '
        'OverrideConnectionGroups GetConnectionGroupRegion ServerInfo DataHash NXPToyCountryResult InitGameData')
terms = keys.split()+['loadLocatedCountry result(failed):']
patterns = [s.lower().encode(enc) for s in terms for enc in ('utf8','utf-16le')]
files = [f for f in p.iterdir() if f.is_file()]
selected = [f for f in files if f.stat().st_size <= 16*1024*1024]
hits = 0
for f in selected:
    data = f.read_bytes().lower()
    hits += any(word in data for word in patterns)
print('akar',len(files),'diperiksa',len(selected),'berkas cocok',hits)
'@ | python -
```

Saya memperoleh `isi HTTPCache 0` dan `akar 158 diperiksa 156 berkas cocok 0`.
`<iQi` membaca bilangan 32 bit bertanda, 64 bit tanpa tanda, lalu 32 bit
bertanda dalam urutan byte kecil dahulu. Saya memilih susunan ini setelah
mencocokkan `BinaryWriter.Write` slot 18, 21, 18 di `SaveLibrary`
(`0x943140`, `0x943187`, `0x9431d0`) dengan `BinaryReader.ReadInt32`,
`ReadUInt64`, `ReadInt32` di `LoadLibrary` (`0x945d4c`, `0x945d77`,
`0x945dcb`). Panggilan `0x9431b3` memakai `get_Count` dari kamus
`Uri → HTTPCacheFileInfo` (598819). Pemeriksaan berhenti di header
versi 3 yang kosong ini. Tidak ada contoh isi entri yang bisa dibandingkan.

## Akhir proses

Saya memeriksa direktori stream `MDMP` dari berkas yang cocok dengan
hash sesi 6. Stream 15 memberi ID dan waktu pembuatan proses, 6 memberi
kode dan alamat pengecualian, 4 memberi rentang modul. Saya mengurangi
alamat pengecualian dengan basis **modul yang memuatnya** dalam dump.
Untuk versi rekaman ini satu entri modul berukuran 108 byte.

```powershell
@'
from pathlib import Path
from hashlib import sha256
from struct import unpack_from
from datetime import datetime
import os, re

root = Path(os.environ['LOCALAPPDATA'])/'Temp/Nexon Games/Blue Archive/Crashes'
digest = 'd804a7bc1234ee46850d6d2f055c2a745c906dade09bc4a63d45fd11ba76ce6e'
found = [f for f in root.rglob('*.dmp') if f.stat().st_size == 437255
         and sha256(f.read_bytes()).hexdigest() == digest]
assert len(found) == 1
d = found[0].read_bytes()
assert d[:4] == b'MDMP'
log = Path('.opencode/evidence/27374523/startup-01.log').read_bytes()
assert any(f.read_bytes() == log for f in found[0].parent.glob('*.log'))
def read(fmt, pos):
    return unpack_from('<'+fmt,d,pos)
count,table,_,stamp = read('4I',8)
streams = {}
for i in range(count):
    kind,size,at = read('3I',table+12*i)
    assert at+size <= len(d)
    streams[kind] = at
flags,pid,start = read('3I',streams[15]+4)
assert flags & 3 == 3
steam = Path('C:/Program Files (x86)/Steam/logs/gameprocess_log.txt')
row = steam.read_bytes().split(b'\n')[9405]
assert pid == int(re.search(rb'AppID 3557620 adding PID (\d+)\b',row)[1])
assert row.startswith(datetime.fromtimestamp(start).strftime('[%Y-%m-%d %H:%M:%S]').encode())
code, = read('I',streams[6]+8)
addr, = read('Q',streams[6]+24)
modules = streams[4]
for i in range(read('I',modules)[0]):
    base,size,_,_,name = read('Q4I',modules+4+108*i)
    if base <= addr < base+size:
        n, = read('I',name)
        assert d[name+4:name+4+n].decode('utf-16le').lower().endswith('\\ntdll.dll')
        assert (code,addr-base) == (0xc0000005,0x1a12d)
        print(datetime.fromtimestamp(stamp),hex(code),hex(addr-base))
        break
else:
    raise AssertionError('Modul tidak ditemukan')
'@ | python -
```

Hasil saya: `2026-12-16 22:12:01 0xc0000005 0x1a12d`. Untuk
memeriksa kejadian Windows, saya membaca hanya jendela sesi 6 sampai
satu detik setelah pelepasan aplikasi. Jalankan di PowerShell UTC+7:

```powershell
$logs = 'C:\Program Files (x86)\Steam\logs'
$row = (Get-Content -LiteralPath "$logs\gameprocess_log.txt" -TotalCount 9406 -ErrorAction Stop)[-1]
if ($row -notmatch '^\[2026-12-16 22:10:56\].*AppID 3557620 adding PID (\d+)\b.*BlueArchive\.exe.*-logFile .*startup-01\.log') {
    throw 'Periksa ulang batas Steam'
}
$mainId = [int]$Matches[1]
$f = @{LogName='Application';Id=1000;StartTime=[datetime]'2026-12-16T22:10:56';EndTime=[datetime]'2026-12-16T22:12:12'}
Get-WinEvent -FilterHashtable $f | Sort-Object TimeCreated | ForEach-Object {
    $e = @{}
    ([xml]$_.ToXml()).Event.EventData.Data | ForEach-Object { $e[$_.Name] = $_.'#text' }
    if ($e.AppName -eq 'BlueArchive.exe' -and [int]$e.ProcessId -eq $mainId) {
        $start = [datetime]::FromFileTime([long]$e.ProcessCreationTime)
        $_.TimeCreated.ToString('HH:mm:ss.fff'),$start.ToString('HH:mm:ss.fff'),$e.ModuleName,$e.ExceptionCode,$e.FaultingOffset -join ' '
    }
}
```

Saya memperoleh dua baris untuk waktu mulai `22:10:56.646`, dengan
`c0000005` lalu `c000041d`. Bila log sudah berganti atau folder sementara
dibersihkan, pembanding ini tidak lagi tersedia. Jangan memakai dump lain
berdasarkan nama atau ukuran saja.

## Pembanding sesi keenam

Untuk menguji [A13–A16](08-sesi-diagnostik.md),
[A17](02-alur-awal.md#cache-http-pada-jalur-unduhan) dan
[A18–A19](09-konfigurasi-startup.md) saya mengulangi
[pemetaan token metode](#panggilan). Saya memakai tabel modul
berikut di `GameAssembly.dll`. Kedua kolom alamat di sini adalah
**offset berkas**. Di dalam blok, `op` dan `jump` memakai **RVA**.

| Image IL2CPP | Deskriptor | Jumlah metode | Tabel alamat |
|---|---|---|---|
| `BlueArchive.dll` | `0xb3c2ce0` | 151457 | `0xdb8c210` |
| `BestHTTP.dll` | `0xb31e620` | 18070 | `0xdb66d80` |
| `TOYSDK.dll` | `0xcb67ef0` | 12524 | `0xe16a5f0` |
| `mscorlib.dll` | `0xcb2b550` | 14076 | `0xe109060` |
| `UnityEngine.CoreModule.dll` | `0xcb8ed40` | 5520 | `0xe1b1780` |
| `UnityEngine.JSONSerializeModule.dll` | `0xcb8fc90` | 6 | `0xe1c0e90` |

Pemeriksa konstanta berikut hanya menangani `Int32` positif atau nol
yang tersandi dalam satu atau dua byte. Misalnya `OK=200` tersandi
sebagai `81 90`: saya mendapat `0x190 = 400`, lalu `400 / 2 = 200`.
Rumus ini tidak berlaku untuk field bertipe `Byte`.

```powershell
@'
from pathlib import Path
from collections import Counter
from struct import unpack_from as read, iter_unpack
import pefile, capstone

game = Path('D:/SteamLibrary/steamapps/common/BlueArchive')
b = (game/'BlueArchive_Data/il2cpp_data/Metadata/global-metadata.dat').read_bytes()
h = read('<64I',b)
assert h[:2] == (0xfab11baf,31)
d = (game/'GameAssembly.dll').read_bytes()
pe = pefile.PE(data=d,fast_load=True)
base = pe.OPTIONAL_HEADER.ImageBase
md = capstone.Cs(capstone.CS_ARCH_X86,capstone.CS_MODE_64)
def name(i):
    p = h[6]+i
    return b[p:b.index(0,p)].decode()
def typ(i):
    return read('<16i8HII',b,h[40]+88*i)
def method(i):
    return read('<7I4H',b,h[12]+36*i)
def ptr(p):
    return pe.get_offset_from_rva(read('<Q',d,p)[0]-base)
def field(owner,i):
    t = typ(owner)
    assert 0 <= i-t[8] < t[18]
    pos = ptr(ptr(0xc98ec88)+8*owner)+4*(i-t[8])
    return name(read('<I',b,h[24]+12*i)[0]),read('<i',d,pos)[0]
def slot(owner,i):
    t = typ(owner)
    assert i < t[21]
    v, = read('<I',b,h[36]+4*(t[14]+i))
    return v >> 29,(v & 0x1fffffff) >> 1
def op(site):
    return next(md.disasm(pe.get_data(site,15),site))
def relative(u):
    assert 'rip' in u.op_str
    return u.address+u.size+read('<i',u.bytes,u.size-4)[0]
def ref(site,tag):
    u = op(site)
    assert u.mnemonic == 'mov'
    v, = read('<Q',pe.get_data(relative(u),8))
    assert v >> 29 == tag
    return (v & 0x1fffffff) >> 1
def jump(site,kind,module,i):
    m = method(i)
    t = typ(m[1])
    assert t[9] <= i < t[9]+t[16] and m[6] >> 24 == 6
    row = m[6] & 0xffffff
    assert 0 < row <= read('<Q',d,module+8)[0]
    va, = read('<Q',d,ptr(module+16)+8*(row-1))
    u = op(site)
    assert u.mnemonic == kind and int(u.op_str,16) == va-base, hex(site)
def args(i):
    p = ptr(ptr(0xc98ec48)+8*i)
    return [read('<Q',d,ptr(ptr(p+8)+8*k))[0] for k in range(read('<Q',d,p)[0])]
defaults = {i:(t,o) for i,t,o in iter_unpack('<iii',b[h[16]:h[16]+h[17]])}
def number(i):
    t,o = defaults[i]
    p = h[18]+o
    v = b[p]
    assert t == 53475 and v < 192
    if v >= 128:
        v = ((v & 63) << 8) | b[p+1]
    assert v % 2 == 0
    return v >> 1

ba, http, toy, core, js = 0xb3c2ce0,0xb31e620,0xcb67ef0,0xcb8ed40,0xcb8fc90
assert field(32864,130474) == ('s_Logger',8)
assert ref(0x24a1a91,1) == typ(32977)[2] == 52303
t = typ(32979)
interfaces = dict(read('<ii',b,h[38]+8*(t[15]+j)) for j in range(t[23]))
assert interfaces[52303] == 4 and method(224530)[9] == 2
assert [slot(32979,4+i) for i in (2,3)] == [(3,224543),(3,224546)]
assert op(0x24a1bac).op_str == 'edx, 4' and op(0xad64720).op_str == 'edx, 3'
assert op(0xad97e90).op_str == 'dword ptr [rcx + 0x1c], edx'
assert op(0xad9810f).op_str == 'eax, 4' and op(0xad98112).op_str == '0xad98148'
assert [number(i) for i in (130347,130348,124834,111689)] == [3,4,200,1]
jump(0xa707efc,'call',core,222519)
jump(0xe16273,'call',ba,71519)
assert ref(0xff0695,3) == 71520
jump(0xff06b5,'jmp',core,222175)
jump(0xff06fe,'call',core,222149)
ops = list(md.disasm(pe.get_data(0xff0703,12),0xff0703))
assert [x.mnemonic for x in ops] == ['xor','cmp','setne','or','jne']
assert [x.op_str for x in ops] == ['al, 1','esi, 4','cl','cl, al','0xff0760']
assert ref(0xa9113b0,5) == 25033 and slot(29410,3) == (3,184106)
jump(0xa9113f5,'call',toy,184336)
jump(0xa911409,'call',toy,189667)
assert [(method(i)[9],method(i)[2]) for i in range(192383,192386)] == [(0,51547),(1,66566),(2,63072)]
assert [op(a).op_str for a in (0xa8b03f5,0xa8b0457)] == ['eax, 0xc8','eax, 1']
assert [ref(a,5) for a in (0xa8b058c,0xa8b0612)] == [20633,20634]
jump(0xa8b0605,'call',toy,187372)
jump(0xa8b060d,'call',toy,187373)
jump(0xa8b1633,'call',js,271328)
print('filter dan SDK cocok')

assert field(4281,16327) == ('COUNTRY',0x38) and field(3286,11556) == ('country',0x20)
assert field(29391,115193) == ('signUpCountry',0xa8)
assert field(9863,43444)[1] == 0x98 and field(9863,43437)[1] == 0x60
jump(0xe9ed33,'call',ba,20663)
jump(0x2303e59,'jmp',ba,20665)
for site in (0xe0a18a,0x230c83d):
    jump(site,'call',ba,26318)
jump(0x230c930,'call',ba,19171)
assert ref(0x248854b,6) == 617998 and args(33041) == [4272]
assert op(0x2488563).op_str == 'eax, 0x42'
def enum(owner):
    t = typ(owner)
    return {number(i):name(read('<I',b,h[24]+12*i)[0])
            for i in range(t[8],t[8]+t[18]) if i in defaults}
countries,regions = enum(4272),enum(4273)
assert set(countries) == set(range(249)) and set(regions) == set(range(5))
table = relative(op(0x248847b))
assert table == 0xb0bc640 and op(0x2488472).op_str == 'eax, 0xf8'
values = read('<249I',pe.get_data(table,996))
assert countries[61] == 'id' and countries[66] == 'sg'
assert values[61] == values[66] == 2 and regions[2] == 'asia'
print('region',dict(Counter(regions[v] for v in values)))

jump(0x2304838,'call',ba,20672)
jump(0x2304a65,'call',ba,144939)
jump(0x1fe8d69,'call',ba,60441)
assert ref(0xdd793f,3) == 60447 and ref(0xdd7954,6) == 618993
jump(0xdd797a,'jmp',ba,60456)
assert ref(0xdd7b71,3) == 60473 and op(0xdd7ba6).op_str == '0xdd7cf8'
assert op(0x1fe8d71).op_str == '0x1fe8dce'
assert args(11503) == [21574,21566] and args(31900) == [21567]
for site,spec,definition in [(0x2304a28,613182,145032),(0x1fea028,613186,145027),
                             (0x1fe8d9c,613190,145026),(0x1fe8e8e,613190,145026)]:
    assert ref(site,6) == spec
    assert read('<iii',d,ptr(0xc98ec78)+12*spec) == (definition,11503,31900)
assert slot(21567,5) == (3,144936) and slot(21567,6) == (3,144940)
print('grup dan repositori cocok')

assert field(11308,53492)[1] == 0x60 and field(22893,87418) == ('disableCache',0x161)
assert op(0x1007bc0).op_str == 'dl, 1' and op(0x4fddac).op_str == 'byte ptr [rsi + 0x161], bl'
assert [number(i) for i in (87358,87359,96369,96682)] == [1,2,5,3]
for site,kind,i in [(0x1007bcf,'jmp',151679),(0x1008533,'call',151803),
        (0x502668,'jmp',151616),(0x4fb90f,'call',169479),(0x4fb987,'call',151733),
        (0x4fb9ee,'call',168983),(0x4fcdf5,'call',169087),(0x91cc31,'call',169085),
        (0x91d019,'call',169088),(0x91d6d6,'call',169459)]:
    jump(site,kind,http,i)
ops = list(md.disasm(pe.get_data(0x9488ee,22),0x9488ee))
assert [x.mnemonic for x in ops] == ['movzx','xor','lea','cmp','jne']
assert [x.op_str for x in ops] == ['eax, byte ptr [rdi + 0x161]','eax, 1',
                                  'eax, [rax + rax*2]','eax, 3','0x948a8d']
assert op(0x948a8d).op_str == 'eax, eax' and op(0x4fb916).op_str == '0x4fb97a'
assert op(0x91cb08).op_str == 'eax, [rdx - 0x12d]'
masks = [int(op(a).op_str.split(', ')[1],16) for a in (0x91cb2f,0x91cc05)]
assert masks == [0xc3,0x34] and all((m >> (304-301)) & 1 == 0 for m in masks)
for a,target in [(0x91cc1a,'0x91d01e'),(0x91d602,'0x91d77b')]:
    assert (op(a).mnemonic,op(a).op_str) == ('jne',target)
assert [ref(a,5) for a in (0x9447b9,0x944a1e)] == [9086,10724]
assert ref(0x9431ac,6) == 598819 and args(3459) == [31066,25050]
assert [method(i)[9] for i in (183318,183321,183285,183288)] == [18,21,15,18]
print('cache HTTP cocok')

ms = 0xcb2b550
jump(0xe16201,'call',ba,19149)
jump(0x229eb58,'call',ba,19151)
assert field(3035,10703) == ('configs',0x10)
assert [field(3033,i) for i in (10705,10704,10706)] == [
    ('stringTable',0x18),('numberTable',0x10),('boolTable',0x20)]
for site,label in [(0x229ed0f,b'GlobalConfig.json'),(0x229ed6f,b'LocalConfig.json'),
                   (0x2eacf96,b'.json'),(0x22a12e1,b'LastServer'),(0x22a1861,b'LastRegion')]:
    n,start = read('<II',b,h[2]+8*ref(site,5))
    assert b[h[4]+start:h[4]+start+n] == label
for site in (0x229ed29,0x229ed8b):
    jump(site,'call',ms,183022)
assert args(36181) == [3033] and name(typ(3033)[0]) == 'GameConfigData'
for site in (0x229ed32,0x229eda6,0x229f5ed):
    assert ref(site,6) == 630233
assert read('<iii',d,ptr(0xc98ec78)+12*630233) == (20145,-1,36181)
assert all(op(s).op_str == '0x2eacf20' for s in (0x229ed3c,0x229edb0,0x229f5f7))
jump(0x2eacfb1,'call',ba,20138)
jump(0x22e009d,'jmp',ms,183030)
for site,kind,dest in [(0x229ed92,'je',0x229f60e),(0x229eda0,'je',0x229f5ed),
        (0x229edb8,'je',0x229ee0c),(0x229f5eb,'jne',0x229f60e),(0x229eb5f,'je',0x229eb67)]:
    assert (op(site).mnemonic,op(site).op_str) == (kind,hex(dest))
assert all((op(s).mnemonic,op(s).op_str) == ('xor','esi, esi') for s in (0x229ed76,0x229ee0c))
assert op(0x229f55b).op_str == 'dword ptr [rbp + 0x18], 0x10'
assert op(0x229f5e4).op_str == op(0x229f60b).op_str == 'sil, 1'
assert op(0x229ed45).op_str == op(0x229f600).op_str == 'qword ptr [rcx], rax'
assert op(0x229edba).op_str == 'qword ptr [rbp - 8], rax'

def generic(i):
    # Untuk tipe generik, penunjuk pertama membawa kelas dan daftar argumen.
    p = ptr(ptr(0xc98ec68)+8*i)
    assert (read('<I',d,p+8)[0] >> 16) & 255 == 0x15
    cls = ptr(p)
    a = ptr(cls+8)
    return read('<Q',d,ptr(cls))[0], [read('<Q',d,ptr(ptr(a+8)+8*k))[0]
                                     for k in range(read('<Q',d,a)[0])]
assert generic(read('<I',b,h[24]+12*10705+4)[0]) == (31496,[25246,25246])
for src,dst,at,iface,value,site in [
        (0x229edbe,0x229ef5c,0x18,0x229ef69,25246,0x229efcf),
        (0x229f068,0x229f20c,0x10,0x229f219,25363,0x229f27f),
        (0x229f318,0x229f4cc,0x20,0x229f4d9,25297,0x229f543)]:
    assert op(src).op_str == f'rsi, qword ptr [rax + {at:#x}]'
    assert op(dst).op_str == f'r15, qword ptr [r15 + {at:#x}]'
    assert generic(ref(iface,1)) == (26715,[25246,value])
    assert op(site).mnemonic == 'call' and op(site).op_str == 'qword ptr [rax]'
assert [op(s).op_str for s in (0x229efa2,0x229f252,0x229f512)] == ['r8w, 1']*3
assert [op(s).op_str for s in (0x229efc6,0x229efc9,0x229efcc)] == ['rcx, r15','rdx, rbx','r8, r14']
assert ref(0x22a0e2a,1) == 16533 and op(0x22a0e62).op_str == 'r8w, 7'
assert field(25246,97605) == ('Empty',0)
assert ref(0x229f97c,1) == ref(0x22a01fc,1) == typ(25246)[2]
assert [ref(s,5) for s in (0x229f98d,0x22a020d)] == [10639,10638]
assert [ref(s,1) for s in (0x229f9bd,0x22a023d,0x22a122e,0x22a17ae)] == [16533]*4
t = typ(31496)
offsets = dict(read('<ii',b,h[38]+8*(t[15]+j)) for j in range(t[23]))
assert generic(16454)[0] == 26715 and offsets[16454] == 4
for i,index,definition in [(182042,1,213514),(182048,7,213530)]:
    assert method(i)[1] == 26715 and method(i)[9] == index
    assert slot(31496,4+index) == (3,definition)
    assert name(method(i)[0]) == name(method(definition)[0])
for site,i in [(0x22a1318,19160),(0x22a1898,19160),(0xe16be1,19165),
        (0x230c8ba,19165),(0x229eb6a,19158),(0x22a04d8,19158),
        (0x2300e7f,19168),(0x2300f0b,19166),(0x2300f84,19172),
        (0x2300ffd,19150),(0x2301077,19165),(0x230116b,19171)]:
    jump(site,'call',ba,i)
jump(0x2300e8d,'call',ms,170186)
assert op(0x2300e94).mnemonic == 'je' and op(0x2300e94).op_str == '0x23011e6'
for site in (0x229eb72,0x22a04e0):
    jump(site,'call',ba,19153)
for site in (0xe1494b,0x23011e1,0x253474a,0x2824d3b,0x282dfbf):
    jump(site,'call',ba,19152)
for site in (0x229eb7f,0x22a04ed):
    jump(site,'jmp',ba,19152)
assert ref(0x22a04b7,6) == ref(0x22a03f7,6) == 630238
assert read('<iii',d,ptr(0xc98ec78)+12*630238) == (20142,-1,36181)
jump(0x2ead38f,'jmp',ba,20136)
jump(0x22e0063,'jmp',ms,183032)
print('prioritas konfigurasi cocok')
'@ | python -
```

Saya memperoleh empat pesan `cocok` dan distribusi `global: 137`,
`na: 59`, `asia: 49`, `tw: 3`, `kr: 1`. Bagian terakhir memeriksa
dua jalur untuk hasil pembaca lokal: disimpan sementara saat ada objek
global, atau langsung dipasang bila objek global null. Saya memeriksa
pasangan field sumber dan tujuan serta nomor slot untuk ketiga tabel.
Untuk `SaveLocal` dan `SaveGlobal`, blok ini menguji kembali sembilan
titik yang ditemukan, bukan memindai ulang seluruh DLL.

Saya membandingkan tujuan panggilan langsung, slot, beberapa instruksi,
tipe dan nilai pada disk.
Blok ini tidak menjalankan klien, menilai semua lintasan atau membaca
nilai permintaan dari proses.

## Pembaca katalog Windows

Untuk [A20–A22](11-katalog-windows.md), saya periksa kembali bagian
angka yang menentukan kesimpulan. Saya memakai pemetaan DLL yang sama
untuk [A23–A25](13-definisi-karakter.md) setelah baris `print` pertama
dan [A26–A28](15-jalur-media.md) setelah baris kedua. Sesudah itu
saya memeriksa [A29–A30](17-bundle-windows.md),
[A31–A33](19-sinkronisasi-akun.md), [A34–A36](20-saldo-ap.md),
[A37–A39](21-biaya-masuk.md), [A40–A42](22-balasan-weekdungeon.md),
[A43–A45](23-inventaris-student.md), [A46–A48](24-formasi.md),
[A49–A51](25-nomor-dan-preset.md), [A52–A53](26-riwayat-preset.md)
dan [A54–A56](28-fokus-tim.md).
Saya memakai kembali fungsi
pembaca metadata di awal blok untuk semua pemeriksaan ini.
Posisi modul dihitung dari awal
berkas DLL. `site` adalah RVA. Saya memeriksa tujuan langsung dan
entri tabel fungsi secara terpisah.

```powershell
@'
from pathlib import Path
from struct import unpack_from as read, iter_unpack
import pefile, capstone

game = Path('D:/SteamLibrary/steamapps/common/BlueArchive')
b = (game/'BlueArchive_Data/il2cpp_data/Metadata/global-metadata.dat').read_bytes()
d = (game/'GameAssembly.dll').read_bytes()
h = read('<64I',b)
assert h[:2] == (0xfab11baf,31)
pe = pefile.PE(data=d,fast_load=True)
base = pe.OPTIONAL_HEADER.ImageBase
md = capstone.Cs(capstone.CS_ARCH_X86,capstone.CS_MODE_64)
def ptr(p):
    return pe.get_offset_from_rva(read('<Q',d,p)[0]-base)
def typ(i):
    return read('<16i8HII',b,h[40]+88*i)
def field(i,j):
    t = typ(i)
    assert 0 <= j-t[8] < t[18]
    start = h[6]+read('<I',b,h[24]+12*j)[0]
    at = ptr(ptr(0xc98ec88)+8*i)+4*(j-t[8])
    return b[start:b.index(0,start)].decode(),read('<i',d,at)[0]
def slot(i,j):
    t = typ(i)
    assert j < t[21]
    v, = read('<I',b,h[36]+4*(t[14]+j))
    assert v >> 29 == 3
    return (v & 0x1fffffff) >> 1
def op(site):
    return next(md.disasm(pe.get_data(site,15),site))
def ref(site,kind):
    u = op(site)
    assert u.mnemonic == 'mov' and 'rip' in u.op_str
    at = site+u.size+read('<i',u.bytes,u.size-4)[0]
    v, = read('<Q',pe.get_data(at,8))
    assert v >> 29 == kind
    return (v & 0x1fffffff) >> 1
def literal(site):
    n,p = read('<II',b,h[2]+8*ref(site,5))
    return b[h[4]+p:h[4]+p+n]
def direct(site,module,j,kind='call'):
    m = read('<7I',b,h[12]+36*j)
    t = typ(m[1])
    row = m[6] & 0xffffff
    assert t[9] <= j < t[9]+t[16] and m[6] >> 24 == 6
    assert 0 < row <= read('<Q',d,module+8)[0]
    target = read('<Q',d,ptr(module+16)+8*(row-1))[0]-base
    u = op(site)
    assert u.mnemonic == kind and int(u.op_str,16) == target,hex(site)

ba,ms,aa = 0xb3c2ce0,0xcb2b550,0xcb6c580
for module,dll in [(ba,b'BlueArchive.dll'),(ms,b'mscorlib.dll'),(aa,b'Unity.Addressables.dll')]:
    assert pe.get_string_at_rva(read('<Q',d,module)[0]-base) == dll
direct(0x1633918,ba,105578)
assert field(16051,71996) == ('<_addressable>k__BackingField',32)
assert [field(16029,j)[1] for j in range(71939,71945)] == list(range(16,57,8))
assert [literal(s) for s in (0x1630088,0x16300cb)] == [b'catalog_Remote.bytes',b'catalog_Remote.hash']
assert [literal(s) for s in (0x16302ea,0x1630300)] == [b'catalog_Windows.bytes',b'file://']
assert [literal(s) for s in (0x24873f0,0x2489330,0x248764b)] == [b'PUB/Resource',b'Catalog',b'Windows']
defaults = {j:b[h[18]+o] for j,ty,o in iter_unpack('<iii',b[h[16]:h[16]+h[17]]) if ty == 53475 and o >= 0}
assert [defaults[j] for j in (130254,16047,16051)] == [4,2,0]
assert ref(0x16302b6,6) == 612054
assert read('<iii',d,ptr(0xc98ec78)+612054*12) == (24437,10934,-1)
args = ptr(ptr(0xc98ec48)+8*10934)
assert read('<Q',d,ptr(ptr(args+8)))[0] == 9884
assert field(9884,43537) == ('<UseDownloadAssets>k__BackingField',32)
assert op(0xe166a5).op_str == 'byte ptr [r15 + 0x20], 1'
assert op(0x16302cb).op_str == 'byte ptr [rax + 0x20], 1'
direct(0x16302fb,ba,26308)
direct(0x1633ac7,ba,105395)
assert field(25246,97605) == ('Empty',0)
assert slot(26821,13) == 182739 and op(0x1628e77).op_str == 'qword ptr [rax + 0x208]'
for cr,lf,c1,c2 in [(0x1628e97,0x1628ec3,0x1628ea4,0x1628ed0),
                    (0x1635b21,0x1635b4e,0x1635b2b,0x1635b5b)]:
    assert (literal(cr),literal(lf)) == (b'\r',b'\n')
    direct(c1,ms,170275)
    direct(c2,ms,170275)
direct(0x163566e,ba,105708)
table = 0xb0b7260
assert [table+x for x in read('<4i',pe.get_data(table,16))] == [0x163598b,0x1635ae5,0x1635a05,0x1635a65]
assert [slot(11308,j) for j in (4,7,6)] == [71866,71870,71869]
assert ref(0x163714c,6) == 615288
t = typ(16029)
assert read('<ii',b,h[38]+8*t[15]) == (typ(16030)[2],4)
assert ref(0x1635a98,1) == typ(16030)[2] == 52533
assert [slot(16029,4+j) for j in (5,1,2)] == [105591,105592,105585]
assert op(0x1635ad6).op_str == 'r8w, 2' and op(0x1635e40).op_str == 'qword ptr [rax]'
direct(0x163052f,ba,19363)
direct(0x1630545,ba,19362,'jmp')
assert slot(26826,22) == 182789 and op(0x22ac783).op_str == 'qword ptr [rax + 0x298]'
direct(0xa98a250,aa,259964)
direct(0xa98a3bb,aa,259969)
direct(0xa98a410,aa,259971,'jmp')
assert literal(0xa98c3e7) == b'.bytes'
direct(0xa98c5a1,aa,259963)
direct(0xa98a5d8,aa,260016)
direct(0xa98a7ca,aa,260006)
assert [slot(26870,j) for j in (16,10,22,15,25)] == [183286,183280,183292,183285,183297]
assert op(0xa98b29d).op_str == 'eax, 0x42444343' and op(0xa98b2c8).op_str == 'al, 1'
direct(0x9e58a25,ms,183299)
for site in (0xa98b5a5,0xa98b5ce,0xa98b798):
    direct(site,aa,260005)
for site in (0xa98b5f7,0xa98b620,0xa98b649,0xa98b672):
    direct(site,aa,260009)
assert [field(38115,j)[1] for j in range(152514,152520)] == list(range(192,233,8))
print('jalur, slot, penulis dan pembaca cocok')

import zipfile
def name(pos):
    start = h[6]+pos
    return b[start:b.index(0,start)].decode()
def method(i):
    return read('<7I4H',b,h[12]+36*i)
def spec(j):
    return read('<iii',d,ptr(0xc98ec78)+12*j)
def params(i):
    p = ptr(ptr(0xc98ec48)+8*i)
    return [read('<Q',d,ptr(ptr(p+8)+8*k))[0] for k in range(read('<Q',d,p)[0])]

sharp,flat = 0xb3c5110,0xb3c4c40
for module,dll in [(sharp,b'ICSharpCode.SharpZipLib.dll'),(flat,b'FlatBuffers.dll')]:
    assert pe.get_string_at_rva(read('<Q',d,module)[0]-base) == dll
resource = game/'BlueArchive_Data/StreamingAssets/PUB/Resource'
key = (literal(0x3a1cecc)+name(typ(10077)[0]).encode()+literal(0x3a1cef6)).lower()
catalog = (resource/'Catalog/TableBundles/TableCatalog.bytes').read_bytes()
assert catalog.count(key) == 1 and catalog.index(key) == 1810
assert read('<ii',catalog,1802) == (~52,52)
archive = resource/'Preload/TableBundles'/literal(0x1629202).decode()
with zipfile.ZipFile(archive) as z:
    member = z.infolist()[25]
    assert member.filename.encode() == key.rsplit(b'/',1)[1]
    assert (member.header_offset,member.file_size,member.compress_size) == (14039807,344,361)
    assert (member.flag_bits,member.compress_type,member.CRC) == (9,8,0x927eaed5)
for site in (0xe4c20d,0xe611db):
    direct(site,ba,105712)
direct(0x1634277,ba,105650,'jne')
assert [field(i,j)[1] for i,j in [(16032,71963),(9804,43258),(9802,43257),
        (9802,43254),(16032,71966)]] == [72,16,40,16,96]
assert ref(0x1632888,6) == 122180 and spec(122180) == (181947,1141,-1)
assert params(1141) == [25246,25246]
assert field(16039,71993) == ('<UseTable>k__BackingField',18)
assert op(0x162f9e1).op_str == 'byte ptr [rdi + 2], 1'
actual = read('<ii',b,h[38]+8*typ(15996)[15])
assert actual == (typ(17688)[2],4) and slot(15996,5) == 105408
direct(0x162fa00,ba,105403)
direct(0x3a1cf06,ba,26267)
direct(0x24738d3,ba,105570,'jmp')
direct(0x1629806,ms,170295)
direct(0x1629818,ba,105410,'jmp')
direct(0x162920c,ba,105407)
direct(0x1629393,ms,183027)
direct(0x162943f,sharp,266182)
assert ref(0x162997e,6) == 597622
direct(0x16299a4,ba,105411)
direct(0x1629f05,ba,105651)
direct(0x1629f4b,ba,105713,'jmp')
assert ref(0x1632a29,6) == ref(0x16342df,6) == 122210
direct(0x16299d1,ms,183027)
direct(0x1629a8f,sharp,266182)
assert slot(39013,34) == 266191 and op(0x1629b20).op_str == 'r10, qword ptr [rax + 0x358]'

assert params(11301) == [10077] and params(11150) == [10078]
for row,j,m,rva in [(545570,562540,109233,0x3a1ce20),(545666,562648,109285,0x3a25780),
                    (545776,562762,109286,0x3a312a0),(545717,562700,109287,0x3a29610)]:
    v,c = read('<ii',d,ptr(0xc98ec58)+16*row)
    assert v == j and spec(j) == (m,-1,11301)
    assert read('<Q',d,ptr(0xb217f00)+8*c)[0] == base+rva
for row,owner,idx,j,m in [(530,109233,2781,562623,109285),(540,109285,2823,562739,109286)]:
    token,start,n = read('<III',d,ptr(ba+72)+12*row)
    assert token == method(owner)[6] and start <= idx < start+n
    p = ptr(ba+88)+16*idx
    assert read('<Q',d,p)[0] == 3 and read('<I',d,ptr(p+8))[0] == j and spec(j)[0] == m
assert [ref(a,6) for a in (0x1b0f3d4,0x1b0d9fc,0x1b0db34)] == [562540,562700,352702]
assert op(0x1b0f3de).op_str == '0x3a1ce20' and op(0x1b0da0e).op_str == '0x3a29610'
assert slot(17176,9) == 113804 and slot(17176,6) == 113795
direct(0x3a1cf47,ba,117292)
direct(0x3a31386,flat,271356)
direct(0x3a31444,ms,172575)
direct(0x3a314b5,ms,179326)
assert literal(0x3a313a7).decode()+name(typ(10077)[0]) == name(method(65006)[0])
assert method(65006)[10] == 1 and method(65007)[10] == 2
assert read('<I',b,h[22]+12*method(65006)[4]+8)[0] == typ(39929)[2]
direct(0xedc965,flat,271379)
assert spec(598570)[1] == spec(598573)[1] == 3398
assert [ref(a,6) for a in (0x3a258a0,0x3a296ae)] == [598570,598573]
assert params(32893) == [17176] and spec(ref(0x1b0c634,6)) == (109291,-1,32893)
assert ref(0x1b0e0ab,6) == 562700
direct(0x1b0e0cf,ba,65012)
for site,j in [(0x1b0da18,65012),(0x1b0dad4,65010),(0x1b0db7f,65027),(0x1b0db99,113280),
               (0x1b0dbcc,65031),(0x1b0dcbb,85312),(0x11998a9,85313),(0x1b0e2af,117348)]:
    direct(site,ba,j)
assert (method(65027)[2],method(65031)[2]) == (typ(25363)[2],typ(25362)[2])
assert [op(a).op_str for a in (0x1b0dbd1,0x1b0dcae,0x11997b0,0x11998a6,0x1199ba0,0x1199cba,0x1199cbe)] == [
    'dword ptr [rsp + 0x84], eax','r8d, dword ptr [rsp + 0x84]','esi, r8d','r9d, esi',
    'dword ptr [rsp + 0x44], r9d','eax, dword ptr [rsp + 0x44]','dword ptr [r13 + 0x24], eax']
assert field(13460,60789) == ('<Level>k__BackingField',36)
assert field(17176,76365) == ('defaultCharacters',24)
assert op(0x1b0e0e4).op_str == '0x1b0e28c'
from collections import Counter
tasks = Counter()
start,end = 0x1a5b7a0,0x1a60072
for ins in md.disasm(pe.get_data(start,end-start),start):
    if ins.mnemonic != 'mov' or 'rip +' not in ins.op_str or not ins.op_str.endswith(']'):
        continue
    addr = ins.address+ins.size+read('<i',ins.bytes,ins.size-4)[0]
    v, = read('<Q',pe.get_data(addr,8))
    if v >> 29 != 6:
        continue
    m,cls,arg = spec((v & 0x1fffffff) >> 1)
    nm = name(method(m)[0])
    if nm in ('CreateLoadTask','CreateLoadDataFromAssetTask'):
        tasks[nm] += 1
        assert all(17176 not in params(j) for j in (cls,arg) if j >= 0)
assert tasks == {'CreateLoadTask':116,'CreateLoadDataFromAssetTask':6}
print('nama, pembaca, CharacterId dan Level cocok')

mp,core = 0xcb11860,0xcb8ed40
for mod,dll in [(mp,b'MemoryPack.dll'),(core,b'UnityEngine.CoreModule.dll')]:
    assert pe.get_string_at_rva(read('<Q',d,mod)[0]-base) == dll
def field_type(i):
    entry = read('<I',b,h[24]+12*i+4)[0]
    return read('<Q',d,ptr(ptr(0xc98ec68)+8*entry))[0]
def operands(*sites):
    return [op(site).op_str for site in sites]
for i,first,values in [(11040,52636,'None InBuild Preload GameData'),
                       (11041,52641,'None Audio Video Texture')]:
    assert typ(i)[8] == first-1 and field_type(first-1) == 25362
    for j,label in enumerate(values.split()):
        assert name(read('<I',b,h[24]+12*(first+j))[0]) == label
        assert defaults[first+j] == 2*j
assert [name(typ(i)[0]) for i in (25362,25246,11040,11041)] == ['Int32','String','StorageType','MediaType']
assert [field_type(j) for j in (52645,52646,52647)] == [25246,11040,11041]
assert [field(11043,j)[1] for j in (52645,52646,52647)] == [16,24,28]
assert operands(0xfc40b4,0xfc46bb,0xfc44ad) == ['ebx, 3','0xfc4499','0x448d0']
direct(0xfc46b3,mp,255592)
assert spec(ref(0xfc4499,6)) == (255618,-1,34689)
assert spec(ref(0xfc3d63,6)) == (255720,-1,34689)
assert params(34689) == [11040,11041]
assert operands(0x448d9,0x448dc,0x44932,0x44934,0x44936,0x44939) == [
    'rdi, r8','rbx, rdx','ecx, dword ptr [rax]','dword ptr [rbx], ecx',
    'eax, dword ptr [rax + 4]','dword ptr [rdi], eax']
assert operands(0xfc44a0,0xfc44a5,0xfc4681,0xfc4685,0xfc4688,0xfc468c) == [
    'rdx, [rsp + 0x2c]','r8, [rsp + 0x28]','eax, dword ptr [rsp + 0x2c]',
    'dword ptr [rdi + 0x18], eax','eax, dword ptr [rsp + 0x28]','dword ptr [rdi + 0x1c], eax']
direct(0x1633978,ba,105602)
assert field(16051,71998) == ('<_media>k__BackingField',48)
assert ref(0x1630805,6) == 612054 and op(0x163081a).op_str == 'byte ptr [rax + 0x20], 1'
assert [literal(a) for a in (0x1630874,0x163089a)] == [b'MediaCatalog.bytes',b'MediaCatalog.hash']
assert spec(ref(0x16314b2,6)) == (20147,-1,9217) and params(9217) == [11045]
assert op(0x16314b9).op_str == '0x2ead1c0'
direct(0x2ead21e,ba,20140)
direct(0xfc50ca,ms,170295)
assert spec(ref(0xfc50d4,6)) == (181965,3262,-1) and params(3262) == [25246,11043]
assert [field(16031,j)[1] for j in (71953,71954,71955)] == [80,88,96]
assert operands(0x16308b9,0x16308be,0x16308db,0x16308e0) == ['ecx, 2','edx, 1','ecx, 3','edx, 1']
for a in (0x1630846,0x16308c6,0x16308e8):
    direct(a,ba,26307)
direct(0x1630cce,core,222156)
direct(0x24875f5,ba,26305)
direct(0x2487407,ba,26303)
assert [literal(a) for a in (0x248935b,0x2489384,0x2487664)] == [b'Preload',b'GameData',b'MediaResources']
assert operands(0x248725f,0x2487264,0x2487269,0x24872b7,0x24872e0) == [
    'esi','0x24872bd','0x2487294','rax, 8','rax, 0x10']
assert [field(4277,i) for i in (16036,16037)] == [('PreloadGroupName',8),('GameDataGroupName',16)]
direct(0x16343d4,ba,105618)
direct(0x1631307,ba,70666)
assert operands(0x163133a,0x163133f) == ['edx, dword ptr [rdi + 0x18]','rdi, qword ptr [rdi + 0x10]']
assert op(0x163133d).mnemonic == 'dec'
assert operands(0x1631350,0x1631353,0x1631355,0x1631358,0x163135a,0x163135c) == [
    'edx, 2','0x163137b','edx, 1','0x16313a3','edx, edx','0x163137b']
assert operands(0x163135e,0x16313a3,0x163137b) == [
    'rsi, qword ptr [rsi + 0x60]','rsi, qword ptr [rsi + 0x50]','rsi, qword ptr [rsi + 0x58]']
direct(0x1631391,ms,183449)
assert [literal(a) for a in (0xe20bc4,0xe20c13)] == [b'/Video/logo.mp4',b'/Video/logo_kr.mp4']
direct(0xfa33b0,ba,105716,'jmp')
for a,j in [(0xfc0ee7,70583),(0xfc0f21,70057),(0xfc0f50,70592),(0xfa4f73,70062),
            (0xfc29bd,70583),(0xfc2a33,70062),(0xf89ddf,70060),(0xf8c8cd,70060)]:
    direct(a,ba,j)
assert operands(0xfc0eec,0xfc0f19,0xfc0f47,0xfc29c2,0xfc2a28) == [
    'rsi, rax','rcx, rsi','rcx, rsi','rsi, rax','rcx, rsi']
assert ref(0xfc29f4,6) == 612054 and op(0xfc2a09).op_str == 'byte ptr [rax + 0x20], 1'
direct(0xf8a318,ms,183451)
assert literal(0xf8a31d) == b'.molru' and op(0xf8a324).op_str == 'rcx, rax'
direct(0xf8a32a,ms,170249)
assert literal(0xfa2e5e) == b'.zip'
print('tipe, jalur dan nama berkas media cocok')

rm = 0xcb80a60
assert pe.get_string_at_rva(read('<Q',d,rm)[0]-base) == b'Unity.ResourceManager.dll'
for site,i in [(0xa98feb2,259957),(0xa98ff38,260007),(0xa98ff60,259549),
               (0xa96cea4,260067),(0xa96cede,260067),(0xa97b709,260068),
               (0xa9901dc,260029)]:
    direct(site,aa,i)
direct(0xa970af0,aa,259683,'jmp')
assert ref(0xa97b6d1,3) == 260066
assert operands(0xa97b6fd,0xa97b701) == ['dx, 0x7b','r8w, 0x7d']
direct(0xa9891cf,ms,175857)
direct(0xa98920d,ms,179725)
direct(0xa98923b,0xcb8fc90,271331)
assert name(method(271331)[0]) == 'FromJson'
for module,i,addr in [(ba,26295,0x2474700),(ba,26296,0x2474810),
                      (rm,261163,0xac5f8d0),(rm,261175,0xac5fc10),(rm,261172,0xac5f9a0)]:
    row = method(i)[6] & 0xffffff
    assert read('<Q',d,ptr(module+16)+8*(row-1))[0]-base == addr
for delta,prop,member in [(0,'AddressableLoadPath','0x10'),(0x110,'AddressablePreLoadPath','8')]:
    i = 26295 + int(delta != 0)
    assert name(method(i)[0]) == 'get_'+prop and method(i)[1] == 4277
    direct(0x2474750+delta,core,222156)
    assert literal(0x247476d+delta) == b'PUB/Resource'
    direct(0x247477a+delta,ms,183449)
    assert ref(0x247477f+delta,1) == 60945
    assert op(0x247478d+delta).op_str == f'r8, qword ptr [rcx + {member}]'
    assert literal(0x2474798+delta) == b'/' and literal(0x2474791+delta) == b'/Windows'
    direct(0x24747ab+delta,ms,170251)
direct(0xa992988,ms,172582)
assert name(typ(38282)[0]) == 'AssetBundleRequestOptions'
assert field(38282,153064) == ('m_BundleSize',64) and field_type(153064) == 25363
assert field(38282,153057) == ('m_Crc',24) and field_type(153057) == 25442
assert [name(typ(i)[0]) for i in (25363,25442)] == ['Int64','UInt32']
assert operands(0xac5f8d0,0xac5fc10) == ['rax, qword ptr [rcx + 0x40]','eax, dword ptr [rcx + 0x18]']
assert literal(0xac5fb0a) == b'http'
direct(0xac5fb19,ms,170189)
assert op(0xac5fb20).mnemonic == 'je'
assert operands(0xac5f9b0,0xac5fb11,0xac5fb20,0xac5fbb3,0xac5fbd7) == [
    'rsi, rcx','edi, edi','0xac5fbd7','rdi, qword ptr [rsi + 0x40]','rax, rdi']
print('akar Windows dan field ukuran cocok')

# A31: cocokkan kedua jalur penambahan pada List dengan getter tiap tipe balasan.
def entry(j):
    row = method(j)[6] & 0xffffff
    assert 0 < row <= read('<Q',d,ba+8)[0]
    return read('<Q',d,ptr(ba+16)+8*(row-1))[0]-base
def generic_type(index):
    p = ptr(ptr(0xc98ec68)+8*index)
    assert (read('<I',d,p+8)[0] >> 16) & 255 == 0x15
    cls = ptr(p)
    args = ptr(cls+8)
    return read('<Q',d,ptr(cls))[0], [read('<Q',d,ptr(ptr(args+8)+8*k))[0]
                                     for k in range(read('<Q',d,args)[0])]
def backing(owner,j,label,off):
    assert field(owner,j) == ('<'+label+'>k__BackingField',off)
def protocol(owner):
    t = typ(owner)
    j, = [k for k in range(t[9],t[9]+t[16]) if name(method(k)[0]) == 'get_Protocol']
    assert method(j)[2] == typ(12185)[2]
    u = op(entry(j))
    assert u.mnemonic == 'mov' and u.op_str.startswith('eax, ')
    assert op(u.address+u.size).mnemonic == 'ret'
    return int(u.op_str.split(', ')[1],0)
assert method(20775)[1] == 3279 and typ(3279)[3] == typ(3287)[2]
assert name(typ(3287)[0]) == 'LoginTask' and entry(20775) == 0x230ac70
assert spec(ref(0x230b5eb,6)) == (71535,-1,34869) and params(34869) == [2009]
arg = ptr(ptr(ptr(ptr(0xc98ec48)+8*34869)+8))
assert (read('<I',d,arg+8)[0] >> 16) & 255 == 0x12
shared,code = read('<ii',d,ptr(0xc98ec58)+16*558321)
assert spec(shared) == (71535,-1,122)
assert int(op(0x230b5f2).op_str,16) == read('<Q',d,ptr(0xb217f00)+8*code)[0]-base
assert spec(ref(0x230b600,6)) == (182194,11415,-1) and params(11415) == [11271]
assert name(method(182194)[0]) == 'Enqueue' and op(0x230b60a).op_str == 'rdx, rax'
assert name(typ(12185)[0]) == 'Protocol'
assert typ(2009)[4] == typ(2011)[2] and slot(2009,8) == 12986
assert name(typ(2009)[0]) == 'AccountLoginSyncNoPartNetworkTask'
assert method(12989)[9] == 8 and name(method(12989)[0]) == 'get_SyncProtocols'
assert ref(0x21d88e9,1) == method(12986)[2] == method(12989)[2] == 24478
assert generic_type(24478) == (26730,[12185])
assert spec(ref(0x21d8910,6)) == (182090,10383,-1) and params(10383) == [12185]
assert name(method(182090)[0]) == 'Add'
start = entry(12986)
assert start == 0x21d88b0
ops = list(md.disasm(pe.get_data(start,0x21d923d-start),start))
assert ops[-1].address == 0x21d923c and ops[-1].mnemonic == 'ret'
def constants(prefix):
    return [int(u.op_str[len(prefix):],0) for u in ops
            if u.mnemonic == 'mov' and u.op_str.startswith(prefix)]
requested = constants('dword ptr [rax + rcx*4 + 0x20], ')
assert requested == constants('edx, ') and len(requested) == len(set(requested)) == 28
assert sum(u.mnemonic == 'call' and u.op_str == 'qword ptr [r8 + 8]' for u in ops) == 28
assert requested[:3] == [20000,1003,2000]
assert protocol(12121) == protocol(12122) == 0x3fb
for j,label,v in [(56401,'Account_CurrencySync',1003),(56417,'Account_LoginSync',1019),
                  (56424,'Character_List',2000)]:
    assert name(read('<I',b,h[24]+12*j)[0]) == label
    off, = [o for k,ty,o in iter_unpack('<iii',b[h[16]:h[16]+h[17]]) if k == j and ty == 53475]
    assert read('>H',b,h[18]+off)[0] == 0x8000 | (v << 1)
assert typ(12122)[8] == 56256 and typ(12122)[18] == 36
responses = {}
for j in range(56257,56286):
    i = field_type(j)
    v = protocol(i)
    assert v not in responses
    responses[v] = (j,i,field(12122,j)[1])
assert set(requested) <= responses.keys() and responses.keys()-set(requested) == {4000}
assert responses[4000] == (56262,12725,0x88) and name(typ(12725)[0]) == 'ItemListResponse'
assert responses[1003] == (56258,12088,0x68)
print('NoPart',len(requested),'tipe balasan',len(responses),'tambahan',4000)

# A32: pengirim, penerima, percabangan dan badan generik bersama.
assert ref(0x21db225,1) == typ(2010)[2] and typ(2010)[3] == typ(2011)[2]
assert field(2010,8501) == ('<>4__this',32)
assert entry(12996) == 0x21db2b0 and method(12996)[1] == 2010
assert operands(0x21db251,0x21db365,0x21db46c) == [
    'qword ptr [rdi + 0x20], rsi','rdi, qword ptr [rsi + 0x20]','qword ptr [rax + 0x1b8]']
backing(12121,56254,'SyncProtocols',64)
backing(12121,56255,'SkillCutInOption',72)
assert operands(0x21db476,0x21db489) == ['qword ptr [rbx + 0x40], rax','qword ptr [rbx + 0x48], r14']
assert [ref(a,3) for a in (0x21db4ad,0x21db4da,0x21db524)] == [12990,12988,12992]
for a,j in [(0x21db45a,77085),(0x21db504,71757),(0x21db599,71531),(0x21d9374,71762)]:
    direct(a,ba,j)
direct(0x21db435,ms,173381)
direct(0x21db556,core,225415)
assert operands(0x21db4f8,0x21db4fb,0x21db4fe) == ['rcx, rbx','rdx, r14','r8, r15']
backing(11271,53355,'SessionFinished',48)
assert op(entry(12992)).op_str == 'eax, byte ptr [rcx + 0x30]'
assert generic_type(method(71762)[2]) == (25430,[12185,25246])
assert operands(0x21d9385,0x21d9388,0x21d93ce) == [
    'ebx, dword ptr [rax + 0x10]','dword ptr [rsp + 0x2c], 0x3fb','rdx, qword ptr [rdi + 0x18]']
direct(0x21d93c5,ms,173379)
assert op(0x21d93cc).mnemonic == 'je' and op(0x21d93cc).op_str == '0x21d9432'
assert slot(2011,7) == 71588 and op(0x21d944e).op_str == 'qword ptr [rax + 0x1a8]'
assert op(0x21d9454).mnemonic == 'xor' and op(0x21d9454).op_str == 'eax, eax'
assert spec(ref(0x21d93d2,6)) == (71580,-1,35636) and params(35636) == [12122]
shared,code = read('<ii',d,ptr(0xc98ec58)+16*560234)
assert spec(shared) == (71580,-1,122) and params(122) == [25565]
assert name(typ(25565)[0]) == 'Object' and name(method(71580)[0]) == 'Deserialize'
assert int(op(0x21d93e7).op_str,16) == read('<Q',d,ptr(0xb217f00)+8*code)[0]-base

# A33: dua masukan untuk cache yang sama.
backing(12122,56258,'AccountCurrencySyncResponse',104)
backing(12088,56170,'AccountCurrencyDB',88)
backing(13373,60287,'AccountCurrencyDB',32)
assert field(1314,6081) == ('CurrencyInfo',104) and field_type(6081) == 1287
backing(1287,5993,'DBCache',16)
assert [field_type(j) for j in (56170,60287,5993)] == [13407]*3
assert operands(0x21d93f5,0x21d9554,0x21d955b,0x21d95d0,0x21d95dd) == [
    'rsi, rax','rdi, qword ptr [rsi + 0x68]','0x21d9679',
    'rcx, qword ptr [rax + 0x68]','rdx, qword ptr [rdi + 0x58]']
assert operands(0x199c850,0x199c9f5,0x199ca02) == [
    'rdi, r9','rcx, qword ptr [rsi + 0x68]','rdx, qword ptr [rdi + 0x20]']
direct(0x21d95e7,ba,8075)
direct(0x199ca09,ba,8075)
assert [op(a).mnemonic for a in (0x21d955b,0x1993f5d,0x1993f60,0x1993f62)] == ['je','test','je','mov']
assert operands(0x1993f5d,0x1993f60,0x1993f62,0x199b200,0x199b209) == [
    'rdx, rdx','0x1993fcf','qword ptr [rcx + 0x10], rdx',
    'rax, qword ptr [rsi + 0x68]','rsi, qword ptr [rax + 0x10]']
print('pengirim, dua jalur ke cache dan pembaca cocok')

# A34: nilai enum, kamus dan dua pembaca.
def enum_value(owner,j,label,value):
    t = typ(owner)
    assert t[8] <= j < t[8]+t[18] and field_type(j) == owner
    assert name(read('<I',b,h[24]+12*j)[0]) == label
    assert defaults[j] == 2*value < 128
def dictionary(site,j,cls=2440):
    assert spec(ref(site,6)) == (j,cls,-1),hex(site)
enum_value(10436,46840,'ActionPoint',5)
assert [name(typ(i)[0]) for i in (10436,25363,25306)] == ['CurrencyTypes','Int64','DateTime']
for j,label,off in [(60521,'AccountLevel',16),(60522,'AcademyLocationRankSum',24),
                    (60523,'CurrencyDict',32),(60524,'UpdateTimeDict',40)]:
    backing(13407,j,label,off)
assert field_type(60521) == field_type(60522) == 25363
for j,cls in [(60523,2440),(60524,2438),(60240,2440)]:
    assert generic_type(read('<I',b,h[24]+12*j+4)[0]) == (26711,params(cls))
assert params(2440) == [10436,25363] and params(2438) == [10436,25306]
assert [name(method(j)[0]) for j in (181952,181945,181946,181965)] == [
    'ContainsKey','get_Item','set_Item','TryGetValue']
direct(0x199b267,ba,8311)
direct(0x199b27e,ba,84930,'jmp')
direct(0x118b9f1,ba,85025,'jmp')
assert operands(0x199b265,0x199b274,0x118b9e4) == ['esi, edx','edx, esi','rcx, qword ptr [rcx + 0x18]']
assert entry(85025) == 0x118ac70 and op(0x118ac75).mnemonic == 'dec'
assert operands(0x118ac75,0x118ac77,0x118ac8a) == ['edx','edx, 0x1c','rcx, dword ptr [rax + rdx*4]']
tab = 0x118ac8a + read('<i',op(0x118ac83).bytes,3)[0]
assert tab == 0xb0ae3f4 and tab+read('<i',pe.get_data(tab+4*(5-1),4))[0] == 0x118aec8
assert op(0x118af10).op_str == '0x118b8f0' and op(0x118b8f0).mnemonic == 'xor'
assert op(0x118b8f0).op_str == 'eax, eax'
for a,b1,c,e in [(0x118aefd,0x118af04,0x118af23,0x118af2a),
                 (0x1188dff,0x1188e06,0x1188e1d,0x1188e24)]:
    dictionary(a,181952)
    dictionary(c,181945)
    assert operands(b1,e) == ['edx, 5']*2
assert name(method(84903)[0]) == 'get_ActionPoint' and entry(84903) == 0x1188dc0

# A35: periksa asal waktu dan penerusannya ke snapshot.
for j,label,off in [(11916,'lastSyncedServerTimeInTick',32),(11917,'roundTripOffsetTicks',40),
                    (11919,'elapsedSinceLastSync',56)]:
    assert field(3375,j) == (label,off)
assert operands(0x232fc84,0x232fc8b,0x232fc8d,0x232fc91) == [
    'rdx, qword ptr [rsi + 0x20]','0x232fc97','rdx, qword ptr [rsi + 0x38]',
    'rdx, qword ptr [rsi + 0x28]']
assert [op(a).mnemonic for a in (0x232fc8b,0x232fc8d,0x232fc91)] == ['je','add','add']
for a,j in [(0x232fcae,171166),(0x232fcbf,171168),(0x232fcd8,171116)]:
    direct(a,ms,j)
assert [entry(j) for j in (21500,21502,21503,21504)] == [0x23324d0,0x23325a0,0x2332630,0x2332690]
assert operands(0x23325a8,0x2332638,0x2332690) == ['qword ptr [rcx + 0x20], rdx']*3
direct(0x23324e1,core,225620)
assert read('<f',pe.get_data(0x23324ee+read('<i',op(0x23324e6).bytes,4)[0],4))[0] == 10000000
assert op(0x23324fb).mnemonic == 'add' and op(0x23324fb).op_str == 'qword ptr [rsi + 0x38], rax'
direct(0x199b238,ba,21498)
assert operands(0x199b23d,0x199b240) == ['rcx, rsi','rdx, rax']
direct(0x199b24b,ba,84224,'jmp')
direct(0x1157c0e,ba,84926)
direct(0x118a683,ba,84226)
direct(0x118a6a5,ba,85022)
assert operands(0x118a666,0x118a66e,0x118a6aa,0x118a735) == [
    'qword ptr [rsi + 0x20], rdi','qword ptr [rsi + 0x10], rbx',
    'qword ptr [rsi + 0x18], rdi','qword ptr [rsi + 0x10], rbx']

# A36: bedakan kedua batas dan saldo pada kunci 5.
assert operands(0x1157fc4,0x1157fc8) == ['rdx, qword ptr [rsi + 0x10]','r8, qword ptr [rsi + 0x18]']
for a,j in [(0x1157fcf,84227),(0x11586f3,112919),(0x11587cf,117996),(0x11589ec,124087),
            (0x1158159,113770),(0x11581ee,124083),(0x11581fb,124084),(0x115820c,124088),
            (0x1158230,84221)]:
    direct(a,ba,j)
assert operands(0x11586e7,0x11587c9,0x11587de,0x11587e3) == [
    'r8, [rbp - 0x50]','rcx, [rbp - 0x50]','edx, 5','r8, rax']
dictionary(0x11587d4,181947)
dictionary(0x11589d1,181952)
assert op(0x11589e5).mnemonic == 'jne' and op(0x11589e5).op_str == '0x1158a06'
assert operands(0x1158013,0x11581b4) == ['rdx, qword ptr [rsi + 0x20]','rcx, qword ptr [rax + 0x28]']
dictionary(0x1158020,181955)
dictionary(0x115808b,181946)
dictionary(0x1158173,181965)
dictionary(0x115818e,181965)
dictionary(0x11581c1,181965,2438)
dictionary(0x1158235,181946)
assert operands(0x11581aa,0x11581d6) == ['0x1158060']*2
assert operands(0x1158211,0x1158216,0x115821b,0x115821f,0x1158223,0x1158226,0x115822d) == [
    'qword ptr [rsp + 0x30], rax','qword ptr [rsp + 0x28], rsi','dword ptr [rsp + 0x20], ebx',
    'rcx, qword ptr [rbp + 0x68]','rdx, r14','r8, qword ptr [rbp + 0x90]','r9d, edi']
m = method(84221)
args = [read('<3I',b,h[22]+12*j) for j in range(m[4],m[4]+m[10])]
assert [name(a[0]) for a in args] == [
    'lastValue','lastUpdateTime','serverTime','autoChargeMsec','autoChargeAmount','autoChargeLimit','maxLimit']
assert [a[2] for a in args] == [53511,45143,45143,53475,53475,53511,53511]
assert [op(a).mnemonic for a in (0x11572cb,0x1157333,0x11573e3,0x11573e7,0x11573ec,0x11573f0)] == [
    'jl','jle','divsd','cvttsd2si','imul','add']
direct(0x1157304,ms,171782,'jmp')
for a,j in [(0x1157327,171195),(0x115737f,172293),(0x1157391,172286),(0x115739f,172310),
            (0x11573b0,172315),(0x11573da,172279),(0x1157416,171782),(0x1157441,171782)]:
    direct(a,ms,j)
assert read('<d',pe.get_data(0x115738f+read('<i',op(0x1157387).bytes,4)[0],8))[0] == 1.0
print('AP 5, waktu dan batas cocok')

# A37: pemeriksaan riwayat, jadwal dan tahap tambahan.
def branches(*cases):
    for site,kind,target in cases:
        u = op(site)
        assert u.mnemonic == kind and int(u.op_str,16) == target,hex(site)
assert field(3374,11887) == ('histories',16)
assert field(3374,11890) == ('additionalStages',40)
assert field(17610,77615) == ('openScheduleExcelTables',64)
for a,j in [(0x23302ae,116982),(0x23302c9,21465),(0x23302e4,21466),
            (0x2330340,143143),(0x2330405,143143),(0x2330421,116982),(0x2330431,143139),
            (0x23304a6,21498),(0x23304c8,91362),(0x129985a,91356),(0x233053b,116987),
            (0x1c02e01,143262),(0x1c02e13,143261),(0x2330548,143140),(0x233056b,143139)]:
    direct(a,ba,j)
direct(0x1299880,ms,171157)
branches((0x23302b5,'je',0x23302ef),(0x23302d0,'je',0x23302ed),
         (0x2330428,'je',0x2330479),(0x2330473,'je',0x233058f),
         (0x2330560,'jne',0x233058b),(0x2330589,'je',0x233058f))
dictionary(0x2330462,181952,3052)
assert params(3052) == [25363,13712] and name(typ(13712)[0]) == 'WeekDungeonStageHistoryDB'
assert ref(0x1c00a68,1) == typ(17603)[2] and method(117004)[1] == 17603
assert operands(0x1c00aaa,0x1c02f78,0x1c02f7b,0x1c02dc0) == [
    'dword ptr [rbx + 0x2c], esi','eax, dword ptr [rsi + 0x2c]',
    'dword ptr [rdi + 0x28], eax','edx, dword ptr [rsi + 0x28]']
dictionary(0x1c02dc7,181965,3466)
assert [name(typ(i)[0]) for i in params(3466)] == ['WeekDay','WeekDungeonOpenScheduleExcel']
assert spec(ref(0x233054d,6)) == (238027,-1,8243) and params(8243) == [10293]
assert spec(ref(0x2330575,6)) == (182099,458,-1) and params(458) == [25363]
assert name(method(238027)[0]) == name(method(182099)[0]) == 'Contains'
assert operands(0x233058b,0x233058f) == ['al, 1','eax, eax']

# A38: tabel biaya dan dua perbandingan.
assert field(17610,77617) == ('enterCostTables',80)
for a,j in [(0x1bfe9ef,116977),(0x1bfeef8,143145),(0x1bfef0f,143144),(0x1bfef21,143144),
            (0x1bfef32,143147),(0x1bfef43,143150),(0x1bfef77,85112),(0x1bff060,143139),
            (0x1187e70,116997),(0x1187e83,84672),(0x117bfc9,84671),
            (0x2330649,143140),(0x2330661,116978),(0x2330677,143139),(0x2330725,143139),
            (0x233068c,84855),(0x2330737,84855),(0x2330712,8313),(0x233076d,8313)]:
    direct(a,ba,j)
assert operands(0x1bff057,0x1c02752) == ['rsi, qword ptr [rax + 0x50]','rcx, qword ptr [rsi + 0x50]']
dictionary(0x1bff06a,181947,2732)
dictionary(0x1c0275b,181965,2732)
dictionary(0x117bff1,181955)
assert operands(0x117bfc2,0x117c033,0x117c038,0x117c03c) == [
    'qword ptr [rsi], 0','dword ptr [rbp - 0x50], edi','rax, qword ptr [rbp - 0x48]','qword ptr [rsi], rax']
assert op(0x117c03c).mnemonic == 'add'
for i,label in enumerate('None ChaserA ChaserB ChaserC FindGift Blood ChaserD ChaserE'.split()):
    enum_value(10293,45255+i,label,i)
for j,label,v in [(46845,'WeekDungeonFindGiftTicket',10),(46846,'WeekDungeonBloodTicket',11),
                  (46857,'ChaserTotalTicket',22)]:
    enum_value(10436,j,label,v)
assert entry(116978) == 0x1c00040
assert operands(0x1c00040,0x1c00043,0x1c00048,0x1c0004d,0x1c00053) == [
    'ecx, [rdx - 1]','ecx, 7','eax, 0x16','r8d, 0x67','r8d, ecx']
branches((0x1c00046,'jae',0x1c00059),(0x1c00057,'jb',0x1c00071))
assert operands(0x1c00059,0x1c0005b,0x1c0005e,0x1c00066,0x1c00069) == [
    'eax, eax','edx, 5','ecx, 0xb','edx, 4','eax, 0xa']
assert [op(a).mnemonic for a in (0x1c00053,0x1c00063,0x1c0006e)] == ['bt','cmovne','cmovne']
assert operands(0x233066e,0x2330684,0x233070a,0x2330732,0x2330768) == [
    'edi, eax','edx, 5','edx, 5','edx, edi','edx, edi']
branches((0x2330668,'je',0x233077a),(0x2330693,'je',0x233077a),
         (0x233071c,'jl',0x233077a),(0x233073e,'je',0x233077a))
assert operands(0x2330717,0x2330772) == ['rax, qword ptr [rsp + 0x30]','rax, qword ptr [rsp + 0x28]']
assert op(0x2330777).mnemonic == 'setge' and op(0x233077a).op_str == 'eax, ebx'

# A39: bandingkan pemanggil antarmuka dengan CanPlayStage.
enum_value(10433,46792,'Currency',2)
backing(13368,60272,'Key',16)
backing(13368,60273,'Amount',32)
assert field_type(60272) == 13370 and field_type(60273) == 25363
backing(13370,60279,'Type',16)
backing(13370,60280,'Id',24)
for a,j in [(0xd5a2c0,116997),(0xd5a382,8333),(0x19a00e7,8334),(0x19a020a,8311),
            (0xd5a661,54615),(0xd5a4a7,21464),(0xd64abf,21464),(0x2330879,21465)]:
    direct(a,ba,j)
direct(0x19a02ba,ba,84930,'jmp')
assert operands(0x19a012e,0x19a0201,0x19a0204,0x19a020f,0x19a02ae) == [
    'ecx, -2','esi, dword ptr [rsi + 8]','ebx, [rsi - 2]','ebx, 2','edx, esi']
assert operands(0xd5a3ac,0xd5a3cf,0xd5a3ea,0xd5a400) == [
    'r15d, 2','r15, 5','r14, qword ptr [rbx + 0x20]','r14, r14']
branches((0x19a0131,'je',0x19a01db),(0x19a0212,'ja',0x19a02a6),
         (0xd5a3d3,'jne',0xd5a400),(0xd5a3ee,'jge',0xd5a31a),
         (0xd5a3f4,'jmp',0xd5a65f),(0xd5a403,'jg',0xd5a31a))
print('riwayat, jadwal, biaya AP dan tiket cocok')

# A40–A42: cocokkan setiap pasangan permintaan dan balasan secara terpisah.
def check_task(owner,make,iterator,ctor,handler,callback,send,parse,constant,compare,
               mismatch,other,error_call,selection,deserialize,request,value):
    assert slot(owner,7) == 71588 and slot(owner-1,6) == iterator
    assert typ(owner-1)[3] == typ(owner)[2] and ref(make,1) == typ(owner-1)[2]
    assert method(handler)[1] == owner and ref(callback,3) == handler
    t = typ(request)
    method_id, = [k for k in range(t[9],t[9]+t[16]) if name(method(k)[0]) == '.ctor']
    direct(ctor,ba,method_id)
    assert operands(send-12,send-9,send-6) == ['rcx, rbx','rdx, r14','r8, r15']
    direct(send,ba,71757)
    direct(parse,ba,71762)
    assert protocol(request) == protocol(request+1) == value
    assert op(constant).op_str.endswith(', '+hex(value))
    direct(compare,ms,173379)
    branches((mismatch,'je',other))
    assert op(error_call).mnemonic == 'call' and op(error_call).op_str == 'qword ptr [rax + 0x1a8]'
    j,c,m = spec(ref(selection,6))
    assert (j,c,params(m)) == (71580,-1,[request+1])
    assert op(deserialize).mnemonic == 'call' and op(deserialize).op_str == op(0x21d93e7).op_str
check_task(2964,0x228cd25,18764,0x228d00e,18760,0x228d02b,0x228d082,0x228ce16,
           0x228ce2a,0x228ce67,0x228ce6e,0x228cef7,0x228cf13,0x228ce78,0x228ce8d,13110,23000)
check_task(2962,0x228c765,18753,0x228cb3e,18745,0x228cb6b,0x228cbc2,0x228c858,
           0x228c86c,0x228c8a9,0x228c8b0,0x228c8f6,0x228c912,0x228c8b6,0x228c8cb,13112,23001)
check_task(2960,0x228bf95,18738,0x228c56e,18731,0x228c5b4,0x228c60b,0x228c0ca,
           0x228c0de,0x228c11b,0x228c122,0x228c29b,0x228c2b7,0x228c12c,0x228c141,13114,23002)
assert name(method(71588)[0]) == 'HandleWebAPIError'
assert [ref(a,3) for a in (0x228d058,0x228cb98,0x228c5e1)] == [18761,18742,18733]
assert operands(0x228cf10,0x228c90f,0x228c2b4) == ['r9b, 1']*3
branches((0x228c918,'jmp',0x228ca0b),(0x228c2bd,'jmp',0x228c43f))
assert operands(0x228cf19,0x228ca0b,0x228c43f) == ['al, 1']*3

backing(13111,59639,'AdditionalStageIdList',88)
backing(13111,59640,'WeekDungeonStageHistoryDBList',96)
for j,i in [(59639,25363),(59640,13712),(59650,13712),(59651,13460)]:
    assert generic_type(read('<I',b,h[24]+12*j+4)[0]) == (26730,[i])
assert operands(0x228ced7,0x228cee6) == ['rdx, qword ptr [rsi + 0x60]','rdx, qword ptr [rsi + 0x58]']
direct(0x228cee1,ba,21469)
direct(0x228cef0,ba,21459)
dictionary(0x23309fe,181951,3052)
dictionary(0x2330a54,181947,3052)
assert name(method(181951)[0]) == 'Clear'
assert operands(0x23309f5,0x232fa5c,0x232fa78) == [
    'rcx, qword ptr [rdi + 0x10]','rax, qword ptr [rsi + 0x28]','rcx, qword ptr [rsi + 0x28]']
backing(13712,61942,'StageUniqueId',24)
assert operands(0x2330a0a,0x2330a3a,0x232fa6c,0x232fa73) == [
    'rsi, rsi','r15, qword ptr [rax + 0x18]','dword ptr [rax + 0x18], 0','rdx, rdx']
branches((0x2330a0d,'je',0x2330a70),(0x232fa76,'je',0x232fa91))
assert spec(ref(0x232fa85,6)) == (182093,458,-1) and name(method(182093)[0]) == 'AddRange'

for owner,j,label,off,t in [(2962,10511,'SelectedStageId',64,25363),(2962,10512,'SelectedEchelon',72,25362),
        (13112,59641,'StageUniqueId',64,25363),(13112,59642,'EchelonIndex',72,25363),
        (13113,59643,'ParcelResultDB',88,13373),(13113,59644,'Seed',96,25362),
        (13113,59645,'Sequence',100,25362),(2960,10507,'BattleSummary',64,15492),
        (15492,69698,'StageId',32,25363),(13114,59646,'StageUniqueId',64,25363),
        (13114,59647,'PassCheckCharacter',72,25297),(13114,59648,'Summary',80,15492),
        (13115,59649,'WeekDungeonStageHistoryDB',88,13712),(13115,59652,'ParcelResultDB',112,13373)]:
    backing(owner,j,label,off)
    assert field_type(j) == t,j
assert op(0x228cb4b).mnemonic == 'movsxd'
assert [name(typ(i)[0]) for i in (25362,25297)] == ['Int32','Boolean']
assert operands(0x228c9f6,0x2330d6a,0x2330e30) == [
    'dword ptr [rsp + 0x20], ecx','ebp, dword ptr [rsp + 0x80]','rdx, r12']
assert operands(0x228cb43,0x228cb47,0x228cb4b,0x228cb4f) == [
    'rax, qword ptr [rdi + 0x40]','qword ptr [rbx + 0x40], rax',
    'rax, dword ptr [rdi + 0x48]','qword ptr [rbx + 0x48], rax']
assert operands(0x228c97f,0x228c9e7,0x228c9eb,0x228c9ef,0x228c9f3) == [
    'r9, qword ptr [rdi + 0x58]','rdx, qword ptr [rsi + 0x40]','r8d, dword ptr [rsi + 0x48]',
    'r9d, dword ptr [rdi + 0x60]','ecx, dword ptr [rdi + 0x64]']
assert [field(3373,j) for j in (11909,11910,11912,11913)] == [
    ('stageId',32),('echelonNumber',40),('seed',56),('sequence',60)]
assert operands(0x2330e14,0x2330e19,0x2330e1e,0x2330e23) == [
    'qword ptr [r12 + 0x20], rbx','dword ptr [r12 + 0x28], edi',
    'dword ptr [r12 + 0x38], esi','dword ptr [r12 + 0x3c], ebp']
direct(0x2330e44,core,225244,'jmp')

backing(13115,59650,'PrevStageHistoryDBs',96)
backing(13115,59651,'LevelUpCharacterDBs',104)
assert operands(0x228c573,0x228c580,0x228c584,0x228c593) == [
    'rax, qword ptr [rdi + 0x40]','rax, qword ptr [rax + 0x20]',
    'qword ptr [rbx + 0x40], rax','qword ptr [rbx + 0x50], rdx']
assert operands(0x228c1c0,0x228c1cf,0x228c240,0x228c311) == [
    'rdx, qword ptr [rbx + 0x58]','rdx, qword ptr [rbx + 0x60]',
    'r9, qword ptr [rbx + 0x70]','rdx, qword ptr [rbx + 0x68]']
for a,j in [(0x228c9a8,8316),(0x228ca06,21472),(0x228c173,19869),(0x228c1ca,21470),
            (0x228c1d9,21471),(0x228c269,8316),(0x228c31b,6020),(0x228c32f,101917),
            (0x228c37b,60814),(0x228c3c8,19858),(0x228c43a,71688),
            (0x2330b59,84848),(0x2330bdf,84848)]:
    direct(a,ba,j)
dictionary(0x2330b7d,181952,3052)
dictionary(0x2330bfd,181964,3052)
dictionary(0x2330c47,181947,3052)
dictionary(0x2330d14,181946,3052)
assert [name(method(j)[0]) for j in (181964,181947,181946)] == ['Remove','Add','set_Item']
assert ref(0x2330bac,3) == 21478 and spec(ref(0x2330bc1,6)) == (238004,-1,33087)
assert name(method(238004)[0]) == 'First'
assert operands(0x2331a61,0x2331a64,0x2330b5e,0x2330b89,0x2330be4) == [
    'rcx, qword ptr [rsi]','rcx, qword ptr [rax + 0x18]','ebp, eax','r14d, r14d','r14d, eax']
assert op(0x2331a68).mnemonic == 'sete' and op(0x2330b89).mnemonic == 'xor'
branches((0x2330b51,'je',0x2330c53),(0x2330b8e,'je',0x2330c09),
         (0x2330cc8,'je',0x2330d30),(0x2330cce,'jle',0x2330d30))
assert operands(0x2330c09,0x2330cfa,0x2330d1e) == [
    'ecx, ecx','r15, qword ptr [rax + 0x18]','rdx, r15']
assert op(0x2330c09).mnemonic == 'xor'
assert field(3374,11896) == ('LatestClearStageId',80)
assert operands(0x2330c11,0x2330c27,0x2330c2e) == [
    'r14d, ebp','rcx, qword ptr [rcx + 0x18]','qword ptr [rdx + 0x50], rcx']
branches((0x2330c18,'je',0x2330c2e),(0x228c336,'je',0x228c380))
print('WeekDungeon 23000, 23001 dan 23002 cocok')

# A43: bedakan daftar akun dan pembaruan setelah pertempuran.
assert responses[2000] == (56259,12336,0x70)
backing(12122,56259,'CharacterListResponse',112)
assert field(1314,6077) == ('CharacterInventory',72) and field_type(6077) == 920
for j,label,off,i in [(57301,'CharacterDBs',88,13460),(57302,'TSSCharacterDBs',96,13460),
                      (57303,'WeaponDBs',104,13709),(57304,'CostumeDBs',112,13507)]:
    backing(12336,j,label,off)
    assert generic_type(read('<I',b,h[24]+12*j+4)[0]) == (26730,[i])
assert operands(0x21d97be,0x21d983a,0x21d9847,0x21d984b,0x228c304,0x228c315) == [
    'rdi, qword ptr [rsi + 0x70]','rcx, qword ptr [rax + 0x48]','rdx, qword ptr [rdi + 0x58]',
    'r8b, 1','rcx, qword ptr [rax + 0x48]','r8d, r8d']
branches((0x21d97c5,'je',0x21d996c))
assert op(0x228c315).mnemonic == 'xor'
assert operands(0x21d98d2,0x21d995d) == ['rdx, qword ptr [rdi + 0x68]','rdx, qword ptr [rdi + 0x70]']
for a,j in [(0x21d9851,6020),(0x21d98dc,11158),(0x21d9967,10739)]:
    direct(a,ba,j)
def arguments(j):
    m = method(j)
    return [(name(n),k) for n,_,k in (read('<3I',b,h[22]+12*i) for i in range(m[4],m[4]+m[10]))]
assert arguments(6020) == [('list',23235),('bClear',40068)]
assert generic_type(23235) == (26730,[13460]) and generic_type(typ(920)[4]) == (1302,[928])
assert params(5525) == [25363,928] and params(7577) == [13460]
backing(920,4683,'NeedResync',48)
assert operands(0x10de610,0x10de67d,0x10de681,0x10de69a,0x10de73e) == [
    'ebx, r8d','bl, bl','rcx, qword ptr [rdi + 0x18]','byte ptr [rdi + 0x30], 0','bl, bl']
assert spec(ref(0x10de69e,6)) == (89014,-1,7577) and name(method(89014)[0]) == 'IsNullOrEmpty'
assert operands(0x10de6ad,0x10de6b2,0x10de6b5) == ['al, 1','eax, [rax + rax*2]','eax, 3']
for a,j in [(0x10de68e,181951),(0x10de72b,181952),(0x10de6e0,181947),
            (0x10de82f,181952),(0x10de84c,181945),(0x10df060,181947)]:
    dictionary(a,j,5525)
branches((0x10de67f,'je',0x10de69e),(0x10de6b8,'jne',0x10de7bf),
         (0x10de73c,'je',0x10de760),(0x10de740,'jne',0x10de6f5),
         (0x10de7b4,'jne',0x10de6e0),(0x10de83d,'je',0x10de8af))
assert operands(0x10de727,0x10de77a,0x10de6ea,0x10de82b) == [
    'rdx, qword ptr [rax + 0x10]','r15, qword ptr [rax + 0x10]','rdx, r15','rdx, qword ptr [rdi + 0x10]']
for a,j in [(0x10de759,6021),(0x10de7ac,6208),(0x10de866,6213),(0x10df04e,6208)]:
    direct(a,ba,j)
direct(0x10de8bc,ba,6023,'jmp')

# A44: ikuti penyalinan ID, level dan pengalaman.
direct(0x10dea38,ba,6211,'jmp')
assert typ(928)[4] == typ(1289)[2]
for label,j,k,source,dest,t,wrapped,call,ctor in [
        ('ServerId',60786,6028,16,16,25363,3948,0x10e62dc,24514),
        ('UniqueId',60787,6029,24,24,25363,3948,0x10e6319,24514),
        ('Level',60789,6033,36,56,25362,3949,0x10e6dee,24528),
        ('Exp',60790,6034,40,64,25363,3948,0x10e6e28,24514)]:
    backing(13460,j,label,source)
    backing(1289,k,label,dest)
    assert field_type(j) == t and field_type(k) == method(ctor)[1] == wrapped
    direct(call,ba,ctor)
assert operands(0x10e62b7,0x10e62e5,0x10e62f4,0x10e6322) == [
    'rbx, qword ptr [rsi + 0x10]','qword ptr [rdi + 0x10], r14',
    'r15, qword ptr [rsi + 0x18]','qword ptr [rdi + 0x18], r14']
assert operands(0x10e6dcb,0x10e6df7,0x10e6e03,0x10e6e31) == [
    'ebp, dword ptr [rdi + 0x24]','qword ptr [rsi + 0x38], rbx',
    'r14, qword ptr [rdi + 0x28]','qword ptr [rsi + 0x40], rbx']
backing(13424,60639,'AssistCharacterServerId',136)
assert ref(0x10e653d,1) == typ(13424)[2]
assert operands(0x10e62e1,0x10e657f,0x10e65a8,0x10dea71) == [
    'rbx, [rdi + 0x10]','r15, qword ptr [rsi + 0x88]','qword ptr [rbx], r14','rax, qword ptr [rdi + 0x10]']
branches((0x10e6567,'jne',0x10e65b6),(0x10dea75,'jne',0x10deac2))
direct(0x10e65a3,ba,24514)
direct(0x10e65bc,ba,6215)
direct(0x10dea9c,ba,6215)

# A45: pemeriksaan kepemilikan pada layar detail.
for i,label in enumerate(['Owned','DefaultInfo','ExchangeCharacterByGoods'],1):
    enum_value(5376,21779+i,label,i)
for j,label,off in [(21785,'OwnedCharacterIds',16),(21786,'NotOwnedCharacterIds',24),(21790,'State',56)]:
    backing(5377,j,label,off)
assert field(5377,21788) == ('_showCharacterId',40) and field_type(21790) == 5376
assert [n for n,k in arguments(33448)] == ['showIds','showCharacterId','listAll','isDefaultInfo']
assert operands(0x2679e36,0x2679eb8,0x2679ec5,0x2679ed3,0x2679eee,0x2679ef3,0x2679efa) == [
    'eax, 2','rcx, qword ptr [rax + 0x48]','rdx, qword ptr [r14 + 0x28]','qword ptr [rax + 0x1a8]',
    'al, 1','eax, [rax*2 + 1]','dword ptr [rcx + 0x38], eax']
assert op(0x2679eee).mnemonic == 'xor'
branches((0x2679e44,'jmp',0x2679efa),(0x2679ffd,'je',0x267a050))
assert operands(0x2679da2,0x2679ddc,0x2679ff5,0x2679fff,0x267a050,0x267ad60,0x267ad73) == [
    'rsi, [r14 + 0x10]','rdi, [r14 + 0x18]','qword ptr [rax + 0x1a8]','rcx, qword ptr [rsi]',
    'rcx, qword ptr [rdi]','r9, qword ptr [rax + 0x1a8]','r9']
assert spec(ref(0x267a00b,6)) == spec(ref(0x267a05c,6)) == (182090,458,-1)
assert slot(920,7) == 6033 and name(method(6033)[0]) == 'HasObjectWithSameUniqueId'
direct(0x10e015c,ba,113337)
direct(0x10e016c,ba,121154)
branches((0x10e0163,'je',0x10e0178))
assert op(0x10e0174).mnemonic == 'cmovg' and operands(0x10e0171,0x10e0174) == ['rax, rax','rsi, rax']
assert spec(ref(0x10e0178,6)) == (8255,369,-1) and params(369) == [928]
for row,j,addr in [(226253,8255,0x5d3de20),(6578,8279,0x4c1c980)]:
    shared,code = read('<ii',d,ptr(0xc98ec58)+16*row)
    assert spec(shared) == (j,122,-1) and read('<Q',d,ptr(0xb217f00)+8*code)[0]-base == addr
branches((0x10e0185,'call',0x5d3de20),(0x4c1c9a0,'jne',0x4c1c9bf))
assert read('<3I',d,ptr(0xb3c2d28)+10*12) == (typ(1302)[25],179,80)
for i,j,a in [(12,181942,0x5d3de94),(13,8279,0x5d3ded6),(16,238023,0x5d3def3)]:
    p = ptr(0xb3c2d38)+16*(179+i)
    assert read('<Q',d,p)[0] == 3 and spec(read('<I',d,ptr(p+8))[0])[0] == j
    assert op(a).op_str.endswith(f'[rax + {8*i:#x}]')
direct(0x4c1c997,ba,24515)
assert operands(0x4c1c991,0x4c1c99c,0x4c1c9a5,0x4c1c9bf) == [
    'rcx, qword ptr [rdx + 0x18]','rax, qword ptr [rdi + 0x10]','r8, qword ptr [rax + 0x1d8]','eax, eax']
assert slot(928,10) == 6237 and entry(6237) == 0x10e8450
assert op(0x10e8450).op_str == 'al, 1' and op(0x10e8452).mnemonic == 'ret'
print('dua mode sinkronisasi, ServerId dan UniqueId cocok')

# A46: dari daftar formasi ke penulis dan dua pembaca tim.
assert requested[4] == 5000 and responses[5000] == (56263,12521,144)
backing(12122,56263,'EchelonListResponse',144)
backing(12521,57722,'EchelonDBs',88)
assert field(1314,6082) == ('EchelonInfo',112) and field_type(6082) == 1900
assert generic_type(read('<I',b,h[24]+12*57722+4)[0]) == (26730,[13526])
assert operands(0x21d9a07,0x21d9a86,0x21d9a93,0x21b3796) == [
    'rdi, qword ptr [rsi + 0x90]','rcx, qword ptr [rax + 0x70]','rdx, rdi','rdi, qword ptr [rdi + 0x58]']
branches((0x21d9a11,'je',0x21d9a9e),(0x21b37c6,'je',0x21b37e1),(0x21b3858,'je',0x21b3999))
direct(0x21d9a99,ba,12338)
assert ref(0x21b37ae,3) == 12374 and spec(ref(0x21b37c8,6)) == (182115,7676,-1)
assert params(7676) == [13526] and name(method(182115)[0]) == 'ForEach'
direct(entry(12374),ba,12339,'jmp')
direct(0x21b387c,ba,12446)
assert field(1900,8190) == ('container',16)
for j,label,off,t in [(61119,'EchelonType',24,10339),(61120,'EchelonNumber',32,25363),
                      (61121,'ExtensionType',40,10340)]:
    backing(13526,j,label,off)
    assert field_type(j) == t
assert operands(0x21b3854,0x21b3881,0x21b3885,0x21b3888,0x21b38c6) == [
    'dword ptr [rsi + 0x18], 0','rbx, qword ptr [rbx + 0x10]','edx, dword ptr [rsi + 0x18]',
    'r8d, dword ptr [rsi + 0x28]','rcx, qword ptr [rsi + 0x20]']
assert params(12195) == [10339,10340] and params(8496) == [1907]
for pair,lookup,get,dec,convert,item,access in [
        (0x21b3895,0x21b38af,181945,0x21b38e8,0x21b38ed,0x21b38fb,182086),
        (0x21b5235,0x21b524b,181945,0x21b5277,0x21b527f,0x21b5289,182085),
        (0x21b5340,0x21b535f,181965,0x21b5391,0x21b539b,0x21b53b9,182085)]:
    assert spec(ref(pair,6)) == (172777,12195,-1)
    dictionary(lookup,get,2327)
    assert op(dec).mnemonic == 'dec'
    direct(convert,ms,170951)
    assert spec(ref(item,6)) == (access,8496,-1)
assert [name(method(j)[0]) for j in (182086,182085)] == ['set_Item','get_Item']
branches((0x21b537a,'je',0x21b53d9),(0x21b53a8,'jne',0x21b53db),(0x21b53b7,'jge',0x21b53d9))
assert operands(0x21b53b4,0x21b53d9,0x21b53db) == ['eax, dword ptr [rcx + 0x18]','ebx, ebx','eax, ebx']

# A47: bedakan jumlah tim dari kapasitas setiap tim.
enum_value(10340,45788,'Base',0)
enum_value(10340,45789,'Extension',1)
for v,label in enumerate(['Explosion','Pierce','Mystic','Sonic','Chemical'],28):
    enum_value(10339,45752+v,'TacticalRelay'+label,v)
assert ref(0x21b2dc3,2) == typ(10339)[2]
direct(0x21b2e0f,ms,173367)
assert [n for n,k in arguments(12373)][:2] == ['baseCount','extensionCount']
assert operands(0x21b3042,0x21b3046,0x21b304c,0x21b3072) == [
    'r12d, -3','r12d, 0x1f','eax, 0xc0700ef7','eax, 0x3e000000']
assert op(0x21b3051).mnemonic == op(0x21b3077).mnemonic == 'bt'
branches((0x21b2f6c,'je',0x21b2e60),(0x21b304a,'ja',0x21b3095),
         (0x21b3055,'jae',0x21b3072),(0x21b307b,'jae',0x21b3095))
assert operands(0x21b305a,0x21b305f,0x21b3080,0x21b3085,0x21b3098,0x21b309d) == [
    'edx, 1','r8d, 1','edx, 5','r8d, r8d','edx, 4','r8d, 4']
assert op(0x21b3085).mnemonic == 'xor'
assert [defaults[j] for j in range(45752,45787)] == list(range(0,70,2))
for a in (0x21b2fc3,0x21b302c):
    dictionary(a,181947,2327)
for a in (0x21b32db,0x21b33de):
    dictionary(a,181945,2327)
for a in (0x21b3068,0x21b308b,0x21b30a6):
    direct(a,ba,12373)
for a in (0x21b331d,0x21b341b):
    assert spec(ref(a,6)) == (182090,8496,-1)
for a in (0x21b330f,0x21b3411):
    direct(a,ba,12445)
assert operands(0x21b32ca,0x21b33ca) == ['r8d, r8d','r8d, 1']
branches((0x21b336d,'jne',0x21b32b1),(0x21b3463,'jne',0x21b33b1))
for db,helper,alloc,n in [(86933,95533,0x21b3b17,4),(86934,95532,0x21b3bdd,2)]:
    x,y = entry(db),entry(helper)
    assert op(x+2).op_str == 'dword ptr [rcx + 0x28], 0' and op(y+2).op_str == 'ecx, ecx'
    assert op(x+6).mnemonic == op(y+4).mnemonic == op(alloc-3).mnemonic == 'setne'
    assert operands(x+9,y+7,alloc) == [f'{reg}, [rax*2 + {n}]' for reg in ('eax','eax','edx')]
    assert op(x+16).mnemonic == op(y+14).mnemonic == 'ret'
assert entry(86935) == 0x11b4430 and entry(95531) == 0x13b7f60 and entry(95534) == 0x13b7fa0
for eq,shift,cmp,below,both in [(0x11b4437,0x11b443a,0x11b443d,0x11b4440,0x11b4443),
        (0x13b7f62,0x13b7f65,0x13b7f68,0x13b7f6b,0x13b7f6e),
        (0x21b3ca3,0x21b3ca6,0x21b3ca9,0x21b3cac,0x21b3caf),
        (0x13b7fa4,0x13b7fb4,0x13b7fb7,0x13b7fba,0x13b7fbd)]:
    assert [op(a).mnemonic for a in (eq,shift,cmp,below,both)] == ['sete','add','cmp','setb','and']
    assert op(shift).op_str.endswith(', -0x1c') and op(cmp).op_str.endswith(', 5')
assert operands(0x11b4448,0x13b7f73,0x21b3cb4,0x13b7fb0,0x13b7fc2,0x13b7fc5) == [
    'eax, eax','eax, eax','edx, edx','eax, [r8 + rax*2]','eax, [rax + rcx*2]','eax, 6']
assert op(0x13b7fa7).mnemonic == 'setne' and op(0x13b7fc8).mnemonic == 'ret'
assert operands(0x21b3af1,0x21b3bb7,0x21b3c7d,0x21b3c80) == [
    'ebp, dword ptr [rsi + 0x28]','ebp, dword ptr [rsi + 0x28]',
    'ebp, dword ptr [rsi + 0x18]','r12d, dword ptr [rsi + 0x28]']
assert operands(0x21b3b2e,0x21b3bf4,0x21b3cc6) == [
    'qword ptr [rdi + 0x30], rax','qword ptr [rdi + 0x38], rax','qword ptr [rdi + 0x40], rax']

# A48: daftar sumber, larik tujuan dan pemeriksaan keanggotaan.
for i,label in enumerate(['Main','Support','APC']):
    backing(13526,61123+i,label+'SlotServerIds',56+8*i)
    backing(1907,8246+i,label+'ServerId',48+8*i)
    assert generic_type(read('<I',b,h[24]+12*(61123+i)+4)[0]) == (26730,[25363])
    assert read('<I',b,h[24]+12*(8246+i)+4)[0] == 35857
for k in (35856,35857):
    p = ptr(ptr(0xc98ec68)+8*k)
    assert (read('<I',d,p+8)[0] >> 16) & 255 == 0x1d and read('<Q',d,ptr(p))[0] == 25363
assert [ref(a,1) for a in (0x21b3b1e,0x21b3be4,0x21b3cb6)] == [35856]*3
for i,(first,last,load,get,store,b1,b2,stop) in enumerate([
        (0x21b3cf8,0x21b3d63,0x21b3d25,0x21b3d3b,0x21b3d56,0x21b3d23,0x21b3d39,0x21b3d6f),
        (0x21b3d74,0x21b3dd4,0x21b3d95,0x21b3dab,0x21b3dc7,0x21b3d93,0x21b3da9,0x21b3de0),
        (0x21b3de5,0x21b3e55,0x21b3e16,0x21b3e2c,0x21b3e48,0x21b3e14,0x21b3e2a,0x21b3e61)]):
    direct(first,ba,86933+i)
    direct(last,ba,86933+i)
    assert op(load).op_str == f'rcx, qword ptr [rsi + {56+i*8:#x}]'
    assert spec(ref(get,6)) == (182085,458,-1) and op(store).op_str.endswith('*8 + 0x20], rax')
    branches((b1,'jge',stop),(b2,'jge',stop))
assert ref(0x21b360b,3) == 12376 and spec(ref(0x21b3631,6)) == (238023,-1,8496)
direct(0x21b8564,ba,24515)
direct(0x21b857c,ba,86967,'jmp')
direct(0x11b657e,ba,86951)
assert spec(ref(0x11b6588,6)) == (182099,458,-1)
for i,(load,predicate,where) in enumerate([(0x11b4c9e,0x11b4d0c,0x11b4d49),
        (0x11b4d5e,0x11b4dd3,0x11b4e13),(0x11b4e3a,0x11b4eaf,0x11b4eef)]):
    assert op(load).op_str.endswith(f'[rsi + {56+i*8:#x}]')
    assert ref(predicate,3) == 86974+i and spec(ref(where,6)) == (237949,-1,458)
    x = entry(86974+i)
    assert op(x).op_str == 'rdx, rdx' and [op(x+k).mnemonic for k in (0,3,6)] == ['test','setne','ret']
assert spec(ref(0x11b4e25,6)) == spec(ref(0x11b4f01,6)) == (237972,-1,458)
assert spec(ref(0x11b4f13,6)) == (237994,-1,458)
print('formasi 5000, indeks, kapasitas dan ID nonnol cocok')

# A49: dua tabel dengan indeks dan isi yang berbeda.
def table_at(site):
    u = op(site)
    assert u.mnemonic == 'lea' and 'rip' in u.op_str
    return site+u.size+read('<i',u.bytes,u.size-4)[0]
direct(0xd5a25e,ba,143140)
direct(0xd5a274,ba,116980)
direct(0x1c000e2,ba,117026,'jmp')
direct(0xd5a27b,ba,58668)
assert operands(0xd5a26f,0xd5a279,0x1c000f6,0x1c000f9,0x1c00107) == [
    'edx, eax','edx, eax','eax, [rcx - 1]','eax, 7','eax, dword ptr [rcx + rax*4]']
branches((0x1c000fc,'jae',0x1c00111))
week = read('<7I',pe.get_data(table_at(0x1c00100),28))
assert week == (5,8,9,10,7,33,34)
for i,v in enumerate(week,1):
    label = field(10293,45255+i)[0]
    enum_value(10339,45752+v,'WeekDungeon'+label,v)
assert entry(84253) == 0x115be00 and arguments(84253) == [('requestEchelonDB',46511)]
assert operands(0x115be16,0x115be19,0x115be1b,0x115be2b,0x115be2f,0x115be32) == [
    'eax, dword ptr [rcx + 0x18]','eax','eax, 0x21','rax, dword ptr [rdx + rax*4]','rax, rdx','rax']
assert [op(a).mnemonic for a in (0x115be19,0x115be2b,0x115be2f,0x115be32)] == ['dec','movsxd','add','jmp']
branches((0x115be1e,'ja',0x115bfbc))
tab = table_at(0x115be24)
targets = [tab+delta for delta in read('<34i',pe.get_data(tab,136))]
assert all(targets[v-1] == 0x115be34 and 0xc0700ef7 >> (v-3) & 1 for v in week)
assert targets[26] == 0x115bfbc
direct(0x115bfe0,ms,171887)
groups = [
    (0x115be34,64838,[3,4,5,7,8,9,10,12,13,14,18,23,24,25,33,34]),
    (0x115be5f,64866,[28,29,30,31,32]),(0x115be8a,64836,[2,20,21,22,26]),
    (0x115beb5,64852,[6,19]),(0x115bee0,64844,[16]),(0x115bf0b,64840,[11]),
    (0x115bf33,64850,[17]),(0x115bf5b,64834,[1]),(0x115bf83,64842,[15])]
for start,getter,values in groups:
    assert [v for v,t in enumerate(targets,1) if t == start] == values
    assert op(start).op_str == 'rsi, qword ptr [rcx + 0x20]'
    direct(start+11,ba,113682)
    direct(start+33,ba,getter)
    if start+38 != 0x115bfa9:
        branches((start+38,'jmp',0x115bfa9))
assert operands(0x115bfab,0x115bfae) == ['rsi, rax','al']
assert [op(a).mnemonic for a in (0x115bfa9,0x115bfab,0x115bfae)] == ['cdqe','cmp','setle']

# A50: dari ID server ke dua larik preset.
assert method(12453)[2] == typ(13536)[2] and arguments(12453) == [('groupIndex',53475),('extensionType',46518)]
assert operands(0x21b9dd0,0x21b9dd5,0x21b9e7d,0x11aaf18,0x11aaf7b) == [
    'ebx, r8d','rsi, rcx','r9d, ebx','edi, r9d','dword ptr [rsi + 0x58], edi']
direct(0x21b9e80,ba,87029)
backing(13536,61162,'ExtensionType',88)
for j,label,off,ctor,getter,n in [(61157,'StrikerUniqueIds',48,0x11aaf85,87025,4),
                                  (61158,'SpecialUniqueIds',56,0x11aafc2,87026,2)]:
    backing(13536,j,label,off)
    assert read('<I',b,h[24]+12*j+4)[0] == 35857
    x = entry(getter)
    assert op(x+2).op_str == 'dword ptr [rcx + 0x58], 0' and op(x+6).mnemonic == 'setne'
    assert operands(ctor,x+9) == [f'{reg}, [rax*2 + {n}]' for reg in ('edx','eax')]
assert arguments(8346) == arguments(8253) == [('serverId',53511)]
assert spec(ref(0x19a2861,6)) == (8253,369,-1)
assert field(1314,6105) == ('ClanAssistInventory',296) and field(1314,6106) == ('SystemAssistInventory',304)
assert operands(0x19a2858,0x19a2875,0x19a28a2) == [
    'rcx, qword ptr [rdi + 0x48]','rcx, qword ptr [rdi + 0x128]','rcx, qword ptr [rdi + 0x130]']
branches((0x19a2873,'jne',0x19a289b),(0x19a2899,'je',0x19a28a2))
direct(0x19a2887,ba,9332)
direct(0x19a28ba,ba,12499,'jmp')
for off,src,load,find,dest,uid,convert,store in [
        (48,0x21b9ee3,0x21b9efd,0x21b9fb4,0x21b9fb9,0x21b9fc5,0x21b9fcb,0x21b9fe6),
        (56,0x21ba08c,0x21ba0a6,0x21ba154,0x21ba159,0x21ba169,0x21ba16f,0x21ba18a)]:
    assert operands(src,load,find-6,dest,uid,store) == [
        f'rax, qword ptr [rsi + {off:#x}]','r14, qword ptr [rax + r12*8 + 0x20]','rdx, r14',
        f'r13, qword ptr [rdi + {off:#x}]','rcx, qword ptr [rax + 0x18]','qword ptr [r13 + r12*8 + 0x20], rax']
    direct(find,ba,8346)
    direct(convert,ba,24515)
branches((0x21b9f05,'je',0x21b9f40),(0x21ba0ae,'je',0x21ba0e0),
         (0x21b9fc0,'je',0x21ba040),(0x21ba160,'je',0x21ba200),(0x21ba210,'jb',0x21ba080))
for a in (0x21b9f59,0x21ba0f9,0x21ba056,0x21ba080):
    assert op(a).mnemonic == 'mov' and op(a).op_str.endswith('r12*8 + 0x20], 0')

# A51: indeks gaya dan daftar APC mempunyai jalur sendiri.
backing(13526,61129,'CombatStyleIndex',104)
backing(13536,61160,'CombatStyleIndex',72)
backing(13536,61159,'ApcUniqueIds',64)
assert params(139) == [25362] and spec(ref(0x21b9e97,6)) == (237993,-1,139)
assert operands(0x21b9e8e,0x21b9ea7,0x21b9ecc,0x21ba1cb,0x21ba1ce,0x21ba1f2) == [
    'rcx, qword ptr [rax + 0x68]','qword ptr [rdi + 0x48], rax','dword ptr [r14 + r12*4 + 0x20], eax',
    'r13d, eax','r13, r12','dword ptr [r14 + rcx*4 + 0x20], eax']
assert op(0x21ba1ce).mnemonic == 'add'
branches((0x21ba035,'jb',0x21b9ecc),(0x21ba1d5,'jge',0x21ba089))
for a,j in [(0x21ba029,6121),(0x21ba1b9,87025),(0x21ba1e0,6121),(0x21ba3ec,8346),(0x21ba402,24515)]:
    direct(a,ba,j)
assert operands(0x21ba228,0x21ba231,0x21ba27b,0x21ba3fc,0x21ba442) == [
    'rax, qword ptr [rsi + 0x10]','rbx, qword ptr [rax + 0x48]','qword ptr [rdi + 0x40], r15',
    'rcx, qword ptr [rax + 0x18]','qword ptr [rcx + r8*8 + 0x20], rax']
assert spec(ref(0x21ba239,6)) == (89017,-1,458) and spec(ref(0x21ba410,6)) == (182090,458,-1)
direct(0x222fb52,ba,71762)
assert op(0x222fb66).op_str == 'dword ptr [rsp + 0x34], 0x1388'
assert spec(ref(0x222fbb0,6)) == (71580,-1,35758) and params(35758) == [12521]
assert op(0x222fbc5).op_str == op(0x21d93e7).op_str
direct(0x222fc6b,ba,12338)
direct(0x21b8b87,ba,12453)
direct(0x1fddbb0,ba,12453)
assert operands(0x1fddb94,0x1fddba1,0x1fddba8,0x1fddbb5,0x1fddd0a) == [
    'rax, qword ptr [rbx + 0x10]','r8d, dword ptr [rax + 0x28]','edx, 0xffffffff','rdi, rax','rdx, rdi']
direct(0x1fddd0d,ba,144670)
direct(0x1fdd03b,ba,144677)
branches((0x1fddd18,'jne',0x1fddd72))
direct(0x1fddd21,ba,113685)
direct(0x1fddd37,ba,63677)
assert params(2587) == [25362,13536] and op(0x1fddd15).op_str == 'eax, -1'
dictionary(0x1fddd80,181945,2587)
dictionary(0x1fddd95,181946,2587)
dictionary(0x1fdddb6,181946,2587)
assert op(0x1fdddc0).mnemonic == 'xor' and operands(0x1fdddc0,0x1fdddc2) == ['edx, edx','r8, rdi']
print('7 jenis WeekDungeon, 34 entri tabel nomor tim dan ID preset cocok')

# A52: kamus luar memilih ekstensi, kamus dalam memilih posisi riwayat.
for owner,j,label,inst in [(21519,82319,'RecentPresets',2455),(21517,82320,'EchelonPresetDBs',2587)]:
    backing(owner,j,label,16)
    assert generic_type(read('<I',b,h[24]+12*j+4)[0]) == (26711,params(inst))
assert params(2455) == [10340,21517]
for j,label,t in [(61152,'GroupIndex',25362),(61153,'Index',25362),(61154,'Label',25246),
                  (61155,'LeaderUniqueId',25363),(61156,'TSSInteractionUniqueId',25363)]:
    assert field_type(j) == t and field(13536,j)[0] == '<'+label+'>k__BackingField'
backing(13536,61161,'MulliganUniqueIds',80)
for j in (61159,61161):
    assert generic_type(read('<I',b,h[24]+12*j+4)[0]) == (26730,[25363])
assert read('<I',b,h[24]+12*61160+4)[0] == 35838
p = ptr(ptr(0xc98ec68)+8*35838)
assert (read('<I',d,p+8)[0] >> 16) & 255 == 0x1d and read('<Q',d,ptr(p))[0] == 25362
assert [slot(21519,i) for i in (9,10,11)] == [144672,144208,144668]
direct(0x1fdd579,ms,173367)
direct(0x1fdd6d6,ba,144678)
for a,j in [(0x1fdd6e4,181947),(0x1fddcee,181945)]:
    dictionary(a,j,2455)
for a,j in [(0x1fdd7f9,181951),(0x1fdd830,181947),(0x1fdc9ec,181938),(0x1fddd48,181938)]:
    dictionary(a,j,2587)
for a in (0x1fdd81f,0x1fdca16):
    direct(a,ba,63677)
assert operands(0x1fdd7f0,0x1fdd824,0x1fdd827,0x1fdd83a,0x1fdd83d,0x1fdd845,0x1fdd848) == [
    'r14, qword ptr [rax + 0x10]','r15d, eax','r12d, r12d','edx, r12d','r8d, r8d','r12d','r12d, r15d']
assert [op(a).mnemonic for a in (0x1fdd827,0x1fdd83d,0x1fdd845)] == ['xor','xor','inc']
branches((0x1fdd82d,'jge',0x1fdd7d0),(0x1fdd84b,'jl',0x1fdd830),(0x1fdca1e,'jne',0x1fdc9a3))
assert operands(0x1fdc9fb,0x1fdca1b,0x1fddcaa,0x1fddceb,0x1fddd03,0x1fdddd7) == [
    'r13d, eax','r13d, eax','rcx, qword ptr [rsi + 0x10]','edx, dword ptr [rax + 0x28]',
    'rbx, qword ptr [rax + 0x10]','qword ptr [rax + 0x1d8]']
assert op(0x1fdddd7).mnemonic == 'call' and name(method(144208)[0]) == 'Save'

# A53: pembanding gaya memakai nol untuk indeks di luar panjang.
assert operands(0x1fdd033,0x1fdd037,0x1fdd040,0x1fdd06b,0x1fdd070) == [
    'rcx, qword ptr [rsi + 0x48]','rdx, qword ptr [r15 + 0x48]','al, r12b','eax, 0xffffffff','eax, r14d']
assert op(0x1fdd040).mnemonic == 'test' and op(0x1fdd070).mnemonic == 'cmove'
direct(0x1fdd1e7,ms,171770)
assert name(method(171770)[0]) == 'Max'
assert operands(0x1fdd1aa,0x1fdd1ac,0x1fdd1b6,0x1fdd1c6,0x1fdd1ee) == [
    'ebx, ebx','ebp, 0','ebp, dword ptr [rdi + 0x18]','ebx, dword ptr [rsi + 0x18]','al, 1']
branches((0x1fdd043,'je',0x1fdcd60),(0x1fdd1b4,'je',0x1fdd1b9),(0x1fdd1c4,'je',0x1fdd1cb),
         (0x1fdd1f2,'jle',0x1fdd2ca),(0x1fdd1fb,'je',0x1fdd267),(0x1fdd204,'je',0x1fdd297),
         (0x1fdd229,'jl',0x1fdd240),(0x1fdd24e,'jge',0x1fdd236),(0x1fdd25b,'jne',0x1fdd2c8),
         (0x1fdd263,'jne',0x1fdd220),(0x1fdd295,'jmp',0x1fdd2c8),(0x1fdd2c6,'je',0x1fdd2b0))
assert operands(0x1fdd220,0x1fdd240,0x1fdd245,0x1fdd250,0x1fdd258,0x1fdd28d,0x1fdd2c1,0x1fdd2c8) == [
    'r11d, 0','r11d, dword ptr [rdi + r9*4 + 0x20]','ebx, ebx','ebx, dword ptr [rsi + r9*4 + 0x20]',
    'r11d, ebx','dword ptr [rdi + r8*4 + 0x20], 0','r10d, dword ptr [rsi + r9*4 + 0x20]','eax, eax']
assert all(op(a).mnemonic == 'xor' for a in (0x1fdd245,0x1fdd2a2,0x1fdd2c8))
print('dua kamus riwayat, inisialisasi dan pembanding gaya cocok')

# A54: nilai awal yang diberikan pemanggil atau fokus yang diingat.
assert field(6766,28849) == ('indexDic',392)
assert field(6766,28829) == ('UIEchelonInfo',232) and field_type(28829) == 6748
assert field(6766,28856) == ('formationModel',448) and field_type(28856) == 6667
assert field(6667,28397) == ('CurrentEchelonId',48) and field_type(28397) == 25363
assert arguments(41956)[5] == ('startIndex',53502)
assert read('<Q',d,ptr(ptr(0xc98ec68)+8*53502))[0] == 25362
assert slot(6766,38) == 41941 and method(41941)[2] == 46518
assert slot(21542,10) == 144208 and params(2458) == [10339,25362]
for i,key in enumerate(('Base','Extension')):
    assert field(21542,82369+i) == ('FocusEchelonIndexDic_'+key,16+8*i)
for j in (82369,82370,28849):
    assert generic_type(read('<I',b,h[24]+12*j+4)[0]) == (26711,params(2458))
for a in (0x28f3d11,0x28f9d9b):
    assert spec(ref(a,6)) == (145032,11502,31830) and params(31830) == [21542]
assert operands(0x28f3b28,0x28f3c69,0x28f3c7a,0x28f3cab,0x28f3cce) == [
    'rsp, 0x38','ebx, dword ptr [rsp + 0xa0]','ebx, -1','r14, qword ptr [rsi + 0x188]','r8d, ebx']
branches((0x28f3c7d,'je',0x28f3ce4),(0x1fe2448,'je',0x1fe2454),(0x1fe244c,'jne',0x1fe246e))
for a in (0x28f3cb4,0x28f3d55,0x28f3dbf,0x28f9bc3,0x28f9ddf,0x28f9e17):
    direct(a,ba,41600)
direct(0x28f3d83,ba,144810)
assert operands(0x28f3d69,0x28f3d7b,0x28f3d7d,0x28f3d88,0x28f3db6,0x28f3dd9) == [
    'qword ptr [rax + 0x398]','edx, ebp','r8d, eax','ebp, eax','r14, qword ptr [rsi + 0x188]','r8d, ebp']
assert operands(0x1fe2417,0x1fe243d,0x1fe2445,0x1fe244e,0x1fe2454,0x1fe2464,0x1fe246e) == [
    'edi, r8d','dword ptr [rsp + 0x2c], 0','edi, 1','rcx, qword ptr [rsi + 0x10]',
    'rcx, qword ptr [rsi + 0x18]','r8, [rsp + 0x2c]','eax, dword ptr [rsp + 0x2c]']
dictionary(0x1fe245d,181965,2458)
for a in (0x28f3cc2,0x28f3dcd,0x28f9bd1,0x1fe1eec,0x28f8677):
    dictionary(a,181946,2458)
direct(0x28f861e,ba,12330)
assert operands(0x28f862c,0x28f865f,0x28f8683) == [
    'dword ptr [rax + 0x18], 1','rsi, qword ptr [r12 + 0x188]','r8d, r8d']
branches((0x28f8630,'jne',0x28f868b))
assert op(0x28f8683).mnemonic == 'xor'

# A55: indeks dipertahankan untuk fokus dan ditambah satu untuk pemilihan tim.
assert arguments(41935) == [('value',40068),('current',53475)]
assert arguments(144805) == [('echelonType',46585),('index',53475),('extensionType',46518)]
assert operands(0x28f9b2a,0x28f9b2d,0x28f9b66,0x28f9b6e,0x28f9b7e,0x28f9b84,0x28f9bba,0x28f9bdd) == [
    'edi, r8d','ebx, edx','bl, bl','rax, qword ptr [rsi + 0x1c0]','ecx, [rdi + 1]',
    'qword ptr [rax + 0x30], rcx','rbx, qword ptr [rsi + 0x188]','r8d, edi']
branches((0x28f9b68,'je',0x28f9e65),(0x28f9b88,'je',0x28f9e65),
         (0x1fe1ed7,'je',0x1fe1ee3),(0x1fe1edb,'jne',0x1fe1ef8))
for a in (0x28f9c42,0x28f9cb5,0x28f9d2e,0x28f9e21,0x28f6eb9):
    dictionary(a,181945,2458)
direct(0x28f9c58,ba,41906)
direct(0x28f9cda,ba,41624)
for a in (0x28f9ccf,0x28f9d48,0x28f6ed3):
    assert op(a).mnemonic == 'inc' and operands(a,a+2) == ['eax','rdx, eax']
assert slot(6748,13) == 41637 and arguments(41637) == [('echelonEntityId',53511)]
assert op(0x28f9d5a).op_str == op(0x28f6ee5).op_str == 'qword ptr [rax + 0x208]'
for i,j,label,refsite,arg,store,load,call,target,reg in [
        (6721,28690,'entityId',0x28dd829,0x28dd807,0x28dd861,0x28e8e5a,0x28e8e61,12352,'rdx, qword ptr [rbx + 0x28]'),
        (6727,28720,'echelonEntityId',0x28dede9,0x28dedc7,0x28dee21,0x28eb918,0x28eb925,12350,'r9, qword ptr [rsi + 0x28]')]:
    assert ref(refsite,1) == typ(i)[2] and field(i,j) == (label,40)
    assert operands(arg,store,load) == ['rsi, rdx','qword ptr [rbx + 0x28], rsi',reg]
    direct(call,ba,target)
assert operands(0x28eb719,0x28eb911,0x28eb914,0x21b51d8,0x21b5277) == [
    'rsi, rcx','edx, dword ptr [rax + 0x28]','r8d, dword ptr [rax + 0x38]','rsi, r9','rsi']
assert field(6748,28654) == ('formationModel',320) and field_type(28654) == 6667
assert field(6667,28396) == ('EchelonType',40) and field(6667,28398) == ('_extensionType',56)
assert operands(0x28eb79a,0x28eb7aa,0x28eb7ae,0x28eb8fc,0x28f9d63) == [
    'rax, qword ptr [rdi + 0x140]','rcx, qword ptr [rsi + 0x28]','qword ptr [rax + 0x30], rcx',
    'rax, qword ptr [rdi + 0x140]','rdx, rax']
branches((0x28f9cdf,'jmp',0x28f9d60))
direct(0x28f9d69,core,225244)
assert operands(0x28f9e0e,0x28f9e32,0x28f9e41,0x28f9e5a,0x28f9e5d) == [
    'r14, qword ptr [rsi + 0x188]','ebp, eax','qword ptr [rax + 0x398]','r8d, ebp','r9d, eax']
direct(0x28f9e60,ba,144805)
assert operands(0x1fe1ea8,0x1fe1ed4,0x1fe1edd,0x1fe1ee3,0x1fe1efb,0x1fe1f14) == [
    'edi, r9d','edi, 1','rcx, qword ptr [rsi + 0x10]','rcx, qword ptr [rsi + 0x18]',
    'r8, qword ptr [rax + 0x1d8]','r8']
assert op(0x1fe1f14).mnemonic == 'jmp'

# A56: pengurutan memakai kamus lain dengan jenis tim sebagai kunci.
assert field(21472,82205) == ('SavedSubSortingRule',24)
backing(21472,82206,'CurrentEchelonType',32)
assert field_type(82206) == 10339 and params(2459) == [10339,3144]
assert generic_type(10944) == (26711,params(2459)) and name(typ(3144)[0]) == 'SortingRuleWrapper'
assert spec(ref(0x295b275,6)) == (145032,11502,31799) and params(31799) == [21472]
direct(0x295b2c9,ba,144438)
assert operands(0x295b2c0,0x1fd5729,0x1fd572c,0x1fd574f) == [
    'edx, dword ptr [rax + 0x28]','dword ptr [rsi + 0x20], edx','rcx, qword ptr [rsi + 0x18]',
    'r8, qword ptr [rax + 0x1c8]']
assert slot(21472,9) == 144429 and op(0x1fd574b).mnemonic == 'ret'
branches((0x1fd5743,'je',0x1fd574c),(0x1fd568b,'jne',0x1fd56c7),(0x1fd56a7,'je',0x1fd56da))
enum_value(3124,10958,'WeekDungeonSchoolBuff',56)
assert arguments(144437) == [('sortingRule',65774)]
assert operands(0x1fd5657,0x1fd5688,0x1fd5696,0x1fd56b2,0x1fd56c7,0x1fd56da,0x1fd56dd) == [
    'ebx, r8d','ebx, 0x38','edx, dword ptr [rdi + 0x20]','r8d, dword ptr [rdi + 0x20]',
    'dword ptr [rsi], ebx','xmm0, xmm0','xmmword ptr [rsi], xmm0']
assert op(0x1fd56da).mnemonic == 'xorps'
for a,j in [(0x1fd5735,181952),(0x1fd5699,181952),(0x1fd56b6,181945),(0x1fd5624,181946)]:
    dictionary(a,j,2459)
for a,j in [(0xc78fc3,144437),(0xc78fd6,19714),(0xc783b7,144437),(0xc7846b,144436)]:
    direct(a,ba,j)
print('fokus, indeks + 1 dan pilihan pengurutan cocok')
'@ | python -
```

## Riwayat preset lokal

Untuk [B19](26-riwayat-preset.md), saya membaca berkas yang berakhiran
`FormationPresetSaveData.save` di akar profil. Saya membandingkan
SHA-256 sebelum dan sesudah pembacaan di memori. Jangan bagikan
nama berkas, label, nilai ID atau isi profil. Urutan berdasarkan ukuran
hanya untuk memudahkan pembandingan. Hasil ini khusus sampel B19.

```powershell
@'
from pathlib import Path
from hashlib import sha256
import json

root = Path.home()/'AppData/LocalLow/Nexon Games/Blue Archive'
files = sorted(root.glob('*FormationPresetSaveData.save'),key=lambda f:f.stat().st_size)
def unique(pairs):
    assert len(pairs) == len(dict(pairs))
    return dict(pairs)
def ints(xs,bits):
    assert type(xs) is list
    assert all(type(n) is int and -(1 << (bits-1)) <= n < 1 << (bits-1) for n in xs)
def measure(data):
    doc = json.loads(data.decode('utf-8-sig'),object_pairs_hook=unique)
    assert set(doc) == {'RecentPresets'}
    groups = doc['RecentPresets']
    assert set(groups) == {'Base','Extension'}
    result = []
    for ext,key in enumerate(('Base','Extension')):
        assert set(groups[key]) == {'EchelonPresetDBs'}
        rows = groups[key]['EchelonPresetDBs']
        assert set(rows) == set(map(str,range(len(rows))))
        used = [r for r in rows.values() if r is not None]
        missing = nulls = lists = mismatch = 0
        for r in used:
            assert set(r) - {'ApcUniqueIds'} == set(
                'GroupIndex Index Label LeaderUniqueId TSSInteractionUniqueId StrikerUniqueIds '
                'SpecialUniqueIds CombatStyleIndex MulliganUniqueIds ExtensionType'.split())
            assert type(r['Label']) is str
            ints([r['Index'],r['GroupIndex'],r['ExtensionType']],32)
            ints([r['LeaderUniqueId'],r['TSSInteractionUniqueId']],64)
            for field in ('StrikerUniqueIds','SpecialUniqueIds','MulliganUniqueIds'):
                ints(r[field],64)
            ints(r['CombatStyleIndex'],32)
            if 'ApcUniqueIds' not in r:
                missing += 1
            elif r['ApcUniqueIds'] is None:
                nulls += 1
            else:
                ints(r['ApcUniqueIds'],64)
                lists += 1
            shape = tuple(len(r[k]) for k in ('StrikerUniqueIds','SpecialUniqueIds','CombatStyleIndex'))
            mismatch += r['ExtensionType'] != ext or shape != ((4,2,6),(6,4,10))[ext]
        result.append(f'{key}: posisi={len(rows)}, kosong={len(rows)-len(used)}, terisi={len(used)}, '
                      f'apc-absen={missing}, apc-null={nulls}, apc-larik={lists}, berbeda={mismatch}')
    return result
for f in files:
    data = f.read_bytes()
    digest = sha256(data).digest()
    lines = measure(data)
    assert digest == sha256(f.read_bytes()).digest()
    print(f'{len(data)} byte',*lines,sep='\n')
'@ | python -
```

## Pasangan CCDB

Untuk [B15](11-katalog-windows.md#4-dari-bukti-ke-kode) saya memakai
dua cara: membandingkan berkas apa adanya, lalu membaca indeks sebagai
himpunan lokasi. Contoh ini khusus pasangan yang sama dengan B12.
Pemeriksaan kunci utama memakai himpunan lokasi yang benar-benar saya
temukan dalam setiap daftar. Saya juga membuka JSON deskripsi untuk
memastikan batas teks; nama aset tidak dicetak.

```powershell
@'
from pathlib import Path
from struct import unpack, iter_unpack
from io import BytesIO
from collections import Counter
from hashlib import md5
import json, re

base = Path('D:/SteamLibrary/steamapps/common/BlueArchive/BlueArchive_Data/StreamingAssets')
settings = json.loads((base/'aa/settings.json').read_bytes())
remote,cache,main = settings['m_CatalogLocations']
assert main['m_Dependencies'] == remote['m_Keys']+cache['m_Keys']
assert remote['m_InternalId'] == cache['m_InternalId'] == '{UnityEngine.Application.persistentDataPath}/catalog_Remote.hash'
assert main['m_InternalId'] == '{UnityEngine.Application.persistentDataPath}/catalog_Remote.bytes'
win = base/'PUB/Resource/Catalog/Windows/catalog_Windows'
profile = Path.home()/'AppData/LocalLow/Nexon Games/Blue Archive/catalog_Remote'
data = win.with_suffix('.bytes').read_bytes()
marker = win.with_suffix('.hash').read_bytes()
assert data == profile.with_suffix('.bytes').read_bytes()
assert profile.with_suffix('.hash').read_bytes() == marker+b'\r\n'
assert re.fullmatch(b'[a-f0-9]{32}',marker) and md5(data).hexdigest().encode() != marker
assert marker not in data and bytes.fromhex(marker.decode()) not in data
print(len(data),'byte sama, tambahan CRLF')

def integer(s):
    return unpack('<i',s.read(4))[0]
def take(s,n):
    assert n >= 0
    v = s.read(n)
    assert len(v) == n
    return v
def text(s):
    n = 0
    for shift in range(0,35,7):
        v = take(s,1)[0]
        n += (v & 127) << shift
        if v < 128:
            return take(s,n).decode()
    raise ValueError('panjang teks')
def array(s):
    return [text(s) for _ in range(integer(s))]

s = BytesIO(data)
assert s.read(5) == b'CCDB\x01' and text(s) == main['m_Keys'][0]
for raw in [text(s),text(s),*array(s)]:
    assert json.loads(raw)['m_Id']
providers,ids = array(s),array(s)
assert [v.rsplit('.',1)[1] for v in providers] == ['AssetBundleProvider','BundledAssetProvider']
blocks = []
for _ in range(4):
    n = integer(s)
    print(s.tell()-4,n)
    blocks.append(take(s,n))
types = [json.loads(x)['m_ClassName'] for x in array(s)]
assert integer(s) == 0 and s.tell() == len(data)
keys,buckets,entries,extra = map(BytesIO,blocks)
count = integer(keys)
assert count == integer(buckets)
total = integer(entries)
rows = list(iter_unpack('<7i',entries.read()))
assert len(rows) == total
deps = {r[2] for r in rows if r[2] != -1}
targets = set()
primary = set()
tags = Counter()
links = 0
for j in range(count):
    assert integer(buckets) == keys.tell()
    tag = take(keys,1)[0]
    tags[tag] += 1
    if tag == 4:
        integer(keys)
    else:
        take(keys,integer(keys)).decode({0:'ascii',1:'utf-16le'}[tag])
    n = integer(buckets)
    assert n > 0
    members = set(unpack(f'<{n}i',take(buckets,4*n)))
    assert len(members) == n and 0 <= min(members) <= max(members) < total
    primary.update(i for i in members if rows[i][5] == j)
    links += n
    if j in deps:
        targets.update(members)
    if j == 333197:
        assert members == {9,27327,27463,27324}
assert not keys.read() and not buckets.read() and len(primary) == total
assert all(rows[i][1] == 0 for i in targets)
for internal,provider,dep,opaque,pos,key,kind in rows:
    assert 0 <= internal < len(ids) and 0 <= kind < len(types)
    if provider == 1:
        assert 0 <= dep < count and pos == -1
        continue
    assert provider == 0 and dep == -1 and pos == extra.tell()
    assert take(extra,1) == b'\x07'
    for _ in range(2):
        take(extra,take(extra,1)[0]).decode('ascii')
    json.loads(take(extra,integer(extra)).decode('utf-16le'))
assert not extra.read()
print(len(ids),len(types),dict(tags),total,links)
print(dict(Counter(r[1] for r in rows)),len(deps),len(targets))
'@ | python -
```

## Direktori tabel

Pembanding [B16](13-definisi-karakter.md) memakai `zipfile` untuk
metadata direktori saja. Saya menguji urutan terpisah dari kesamaan
himpunan. Pengukuran ini berlaku pada katalog instalasi saat diperiksa.

```powershell
@'
from collections import Counter
from pathlib import Path
from struct import unpack_from
from zipfile import ZipFile
import xxhash

root = Path('D:/SteamLibrary/steamapps/common/BlueArchive/BlueArchive_Data/StreamingAssets/PUB/Resource')
data = (root/'Catalog/TableBundles/TableCatalog.bytes').read_bytes()
assert xxhash.xxh32(data).intdigest() == 3410201042
p = 5
def text():
    global p
    inv,n = unpack_from('<ii',data,p)
    assert inv == ~n and n > 0
    p += 8+n
    return data[p-n:p].decode('ascii')

archives,names = set(),set()
summary = Counter()
maximum = largest = reordered = 0
for i in range(unpack_from('<i',data,1)[0]):
    start = p
    name = text()
    assert data[p] == 4
    p += 1
    assert text() == name and Path(name).name == name
    crc,pre,n = unpack_from('<QBi',data,p)
    p += 13
    if n == -1:
        continue
    assert name.lower() not in archives and n > 0 and crc == 0
    archives.add(name.lower())
    paths = [text() for _ in range(n)]
    assert all(k.startswith('rawdata/') and k == k.lower() for k in paths)
    expected = [k.rsplit('/',1)[1] for k in paths]
    if i == 4:
        assert (start,name,n,pre) == (311,'Excel.zip',64,1)
        assert expected[25] == 'defaultcharacterexceltable.bytes'
    group = 'Preload' if pre else 'GameData'
    path = root/group/'TableBundles'/name
    with ZipFile(path) as z:
        assert not z.comment
        actual = z.namelist()
        assert len(actual) == len(set(actual)) == n
        assert not names.intersection(actual)
        assert all(s.isascii() and s == s.lower() and '/' not in s for s in actual)
        assert sorted(actual) == sorted(expected)
        reordered += actual != expected
        names.update(actual)
        for m in z.infolist():
            assert (m.flag_bits,m.compress_type,m.extra,m.comment) == (9,8,b'',b'')
            assert m.header_offset+30+len(m.filename)+m.compress_size <= z.start_dir
        maximum = max(maximum,path.stat().st_size-22-z.start_dir)
        largest = max(largest,n)
    summary[group] += n
    summary[group+' ZIP'] += 1
assert data[p:] == bytes(4)
print(len(archives),len(names),maximum,largest,reordered)
print(dict(summary))
'@ | python -
```

Hasil: `6461 6976 22749 325 0`, lalu Preload 84 anggota dalam 16 ZIP
dan GameData 6.892 anggota dalam 6.445 ZIP. Nol terakhir menghitung
arsip dengan urutan nama yang berbeda.

## Jalur katalog media

Untuk B17 saya memakai `StreamingAssets` sebagai akar. Saya mencatat
nama fisik dari direktori terlebih dahulu. Perbandingan memakai ejaan
jalur yang persis sama, termasuk huruf besar. Hanya kunci katalog
yang saya bandingkan dengan jalur tanpa ekstensi dalam huruf kecil.

```powershell
@'
from collections import Counter
from hashlib import file_digest
from pathlib import Path
from struct import unpack_from
import xxhash

assets = Path('D:/SteamLibrary/steamapps/common/BlueArchive/BlueArchive_Data/StreamingAssets')
root = assets/'PUB/Resource'
catalog = root/'Catalog/MediaResources/MediaCatalog.bytes'
data = catalog.read_bytes()
assert xxhash.xxh32(data).intdigest() == int(catalog.with_suffix('.hash').read_bytes()) == 3487696740
folders = [(1,assets,'Audio'),(1,assets,'Video'),
           (2,root/'Preload/MediaResources',''),(3,root/'GameData/MediaResources','')]
files = {}
for location,base,sub in folders:
    assert (base/sub).is_dir()
    for path in (base/sub).rglob('*'):
        if path.is_file():
            files[location,path.relative_to(base).as_posix()] = path
assert all(not f.is_symlink() and not f.is_junction() for f in files.values())
for (_,name),path in files.items():
    if name.endswith('.molru'):
        with path.open('rb') as f:
            assert f.read(5) == bytes.fromhex('34 74 2b 24 01')

tag,count = unpack_from('<Bi',data)
assert (tag,count) == (2,75966)
p = 5
def text():
    global p
    inv,n = unpack_from('<ii',data,p)
    assert inv == ~n and 0 < n <= len(data)-p-8
    p += 8+n
    return data[p-n:p].decode('ascii')

keys,ends,used,packed = set(),set(),set(),set()
summary,kinds = Counter(),Counter()
multiple = 0
for i in range(count):
    start = p
    key = text()
    assert data[p] == 3
    p += 1
    path = text()
    loc,kind = unpack_from('<II',data,p)
    p += 8
    stem,ext = path.rsplit('.',1)
    assert stem.lower() == key and key not in keys
    assert all(part not in ('','.','..') for part in path.split('/'))
    assert kind == {'ogg':1,'mp4':2,'png':3,'jpg':3}[ext.lower()]
    if i == 75485:
        assert (start,key,path,loc,kind) == (8434080,'video/logo','Video/logo.mp4',1,2)
    keys.add(key)
    ends.add(path.rsplit('/',1)[-1].lower())
    kinds[kind] += 1
    direct = loc,path
    candidate = loc,path.rsplit('/',1)[0]+'.molru'
    a,b = direct in files,candidate in files
    summary[loc,a,b] += 1
    if a:
        used.add(direct)
    if b:
        used.add(candidate)
        packed.add(candidate)
        multiple += any((loc,path[:j]+'.molru') in files
                        for j,c in enumerate(path) if c == '/' and j < path.rfind('/'))
assert data[p:] == bytes(4)
extra = files.keys()-used
print(len(keys),len(ends),sorted(kinds.items()))
print(sorted(summary.items()))
print(len(files),len(packed),multiple,len(extra))
for loc,name in extra:
    assert loc == 3 and name.endswith('.mp4.mp4') and (loc,name[:-4]) in used
    with files[loc,name].open('rb') as a, files[loc,name[:-4]].open('rb') as b:
        assert file_digest(a,'sha256').digest() == file_digest(b,'sha256').digest()
'@ | python -
```

Setiap kunci `summary` menunjukkan kode lokasi, kecocokan jalur langsung
dan kecocokan nama kandidat dalam kelompok yang sama. Hasil pembanding:

```text
75966 51895 [(1, 72566), (2, 388), (3, 3012)]
[((1, True, False), 6), ((2, False, True), 1380), ((2, True, False), 11), ((3, False, True), 74081), ((3, True, False), 488)]
1693 1180 23795 8
```

## Ukuran bundle Windows

Untuk [B18](17-bundle-windows.md), saya membaca katalog instalasi
secara mandiri. Saya memakai indeks ID dari lokasi dan posisi rekaman
tambahan, lalu menghapus pasangan **lokasi dan nama** dari inventaris
setelah memeriksa ukuran. Pemeriksaan ini tidak memerlukan profil.

```powershell
@'
from collections import Counter
from io import BytesIO
from pathlib import Path
from struct import unpack, iter_unpack
import json, os, re

root = Path('D:/SteamLibrary/steamapps/common/BlueArchive/BlueArchive_Data/StreamingAssets/PUB/Resource')
groups = {'{PlatformUtils.AddressableLoadPath}':'GameData',
          '{PlatformUtils.AddressablePreLoadPath}':'Preload'}
files = {}
for group in groups.values():
    with os.scandir(root/group/'Windows') as entries:
        for f in entries:
            assert f.is_file(follow_symlinks=False)
            files[group,f.name] = f.stat(follow_symlinks=False).st_size
def num(s):
    n, = unpack('<i',s.read(4))
    assert n >= 0
    return n
def text(s):
    size = 0
    for shift in range(0,35,7):
        v = s.read(1)[0]
        size |= (v & 127) << shift
        if v < 128:
            return s.read(size).decode('utf8')
    raise ValueError('panjang')
def strings(s):
    return [text(s) for _ in range(num(s))]

s = BytesIO((root/'Catalog/Windows/catalog_Windows.bytes').read_bytes())
assert s.read(5) == b'CCDB\x01' and text(s) == 'AddressablesMainContentCatalog'
text(s),text(s),strings(s)
assert strings(s)[0].endswith('.AssetBundleProvider')
ids = strings(s)
for _ in range(2):
    s.seek(num(s),1)
rows = BytesIO(s.read(num(s)))
options = BytesIO(s.read(num(s)))
n = num(rows)
assert n * 28 == len(rows.getbuffer()) - 4
counts,sizes = Counter(),Counter()
exceptions = 0
for i,provider,dep,opaque,offset,key,kind in iter_unpack('<7i',rows.read()):
    if provider != 0:
        continue
    prefix,name = ids[i].split('\\')
    group = groups[prefix]
    assert name.endswith('.bundle') and len(name) > 7
    exceptions += not re.fullmatch(r'[a-zA-Z0-9_-]+_[0-9]+\.bundle',name)
    assert offset == options.tell() and options.read(1) == b'\x07'
    asm,cls = [options.read(options.read(1)[0]).decode('ascii') for _ in range(2)]
    assert asm == 'Unity.ResourceManager, Version=0.0.0.0, Culture=neutral, PublicKeyToken=null'
    assert cls == 'UnityEngine.ResourceManagement.ResourceProviders.AssetBundleRequestOptions'
    obj = json.loads(options.read(num(options)).decode('utf-16le'))
    size = obj['m_BundleSize']
    assert type(size) is int and 0 < size < 2**63
    assert obj['m_Hash'] == '' and obj['m_Crc'] == 0
    assert files.pop((group,name)) == size
    counts[group] += 1
    sizes[group] += size
    if i in (9,27324):
        print(i,group,offset,size)
assert not options.read() and not files
print(dict(counts),dict(sizes),sum(sizes.values()),exceptions)
'@ | python -
```

Dua baris pertama memberi indeks ID, grup, posisi dan ukuran. Baris
terakhir memberi jumlah dan ukuran per grup, total byte dan jumlah
nama yang ditolak pola awal.
