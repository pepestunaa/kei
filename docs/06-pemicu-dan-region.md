# 06 · Pemicu `InitApp` dan dua sumber informasi negara

## 1. Pertanyaan dan hasil

Saya menemukan pemanggil langsung `GameMain.InitApp`: **iterator
`Persistent.GameStart`**. Saya juga menelusuri callback negara sampai
ke bagian SDK yang membentuk permintaan dan bagian yang dapat membaca
locale lokal. Locale adalah pengaturan bahasa dan wilayah perangkat.
`GetCountry` kini menjadi kandidat interaksi awal, tetapi urutan paket
dan kewajiban menerima hasil jaringan masih belum terbukti.

## 2. Kondisi awal

Saya melanjutkan catatan `77d5c2c` untuk build `27374523`. Saya memakai
`GameAssembly.dll` dan `global-metadata.dat` yang sama, Python 3.12.10,
`pefile` 2024.8.26 dan Capstone 5.0.7. Semua alamat berikut berupa RVA
`GameAssembly.dll`. `BlueArchive.dll` dan `TOYSDK.dll` di sini adalah
nama image IL2CPP di metadata, bukan dua DLL terkelola yang saya muat.

## 3. Pekerjaan yang dilakukan

### A07 · Dari `Persistent.Start` ke `InitApp`

Pencarian awal di sekitar kelompok `GameMain` tidak menemukan pemanggil
`InitApp`. Saya memperluas pencarian referensi langsung ke bagian kode
modul dan menguji kecocokan terhadap awal instruksi dalam rentang fungsi.
Dengan cara itu saya menemukan baris metode **26796** di luar kelompok
yang diperiksa semula.

| Langkah | Bukti statis | Interpretasi |
|---|---|---|
| `Persistent.Start` | RVA `0x24a1ca0`, referensi tipe 87374 (`<Start>d__5`). | Membuat iterator awal. |
| `Start.MoveNext` | `0x24a1ea9` dan `0x24a1ebc` merujuk tipe 87373, sama dengan `Persistent.GameStart`. | Hubungan lewat tipe iterator, bukan `CALL GameStart` langsung. |
| `GameStart.MoveNext` | Tipe pemilik bersarang pada `Persistent`, token `0x060068ad`. Ada panggilan `ClientVersionSetting` dan `BuildInfoSetting`, lalu `0x24a23e8 → 0xe14c20`. | Target panggilan terakhir adalah `GameMain.InitApp`. |
| Sesudah panggilan | Hasil disimpan sebagai objek saat ini, keadaan menjadi 1 di `0x24a23fd`. Ada cabang dengan literal `EmptyScene` dan `LoadSceneAsync` di `0x24a2431`. | Penjadwalan berlanjut melalui coroutine; waktu transisi scene belum terukur. |

Hasil ini memperjelas [bab 02](02-alur-awal.md). Tidak ada alasan
menyisipkan panggilan langsung `GameMain.Awake → InitApp` di diagram.
`Awake` memiliki jalur tersendiri untuk menyiapkan lokasi data.

### A08 · Menelusuri pilihan implementasi platform

Satu nama metode virtual dapat memiliki beberapa implementasi. Saya
membandingkan slot tabel metode virtual (*vtable*), tipe yang dirujuk
pembentuk objek, dan panggilan langsung setelah pemilihan platform.

- `PlatformServiceManager.InitializePersistent` merujuk tipe 60938,
  `PlatformServiceNexon`. Deklarasi `PlatformService.LoadLocatedCountry`
  dan implementasi `PlatformServiceNexon` memakai slot 27. Tabel tipe
  turunan memetakan slot itu ke metode 61035. Pada `0xe0d3e0` ada
  lompatan ke `LoadLocatedCountryToy`. Metode ini meneruskan kendali
  ke `Toy.LoadLocatedCountry` lewat `JMP` di `0xe0b1b4`.
- Panggilan di `CoInitalize.MoveNext` setelah pendaftaran callback
  bersifat tidak langsung. Demikian juga pemilihan implementasi akun
  di `Toy.LoadLocatedCountry`. **Dugaan:** jalur di atas menyambung ke
  implementasi Windows. Saya tidak menganggap jenis objek runtime sudah
  teramati.
- Di SDK, baik slot 100 milik `NPAccountDesktop` maupun `NPAccountWindow`
  mengarah ke implementasi `LoadLocatedCountry`. Keduanya mempunyai
  lompatan ke `NXToyLocaleManager.loadLocatedCountry` masing-masing pada
  `0xa8e2ead` dan `0xa904f7d`. Lalu `0xa90507f` melompat ke
  `ExecuteGetCountry`, dan `0xa78e42c` memanggil konstruktor
  `NXPToyGetCountryRequest`. Pembentukan objek bukan bukti pengiriman.

## 4. Dari bukti ke keputusan

Parameter callback `<loadLocatedCountry>b__0` bernama `countryResult`.
Di `0xa9113a6` ada perbandingan satu nilai 32 bit dengan nol. Saya
tidak menamainya status HTTP. Cabang bukan nol memanggil
`NXToyLocaleManager.getCountry` di `0xa911409` dan `0xa911442`.
Di dalam `getCountry` terdapat jalur `Locale.getDefault` →
`Locale.getCountry`. Pada cabang nol, dua akses tidak langsung memakai
literal `result` lalu `countryCode` di `0xa9114f8` dan `0xa911518`.
Ada operasi lanjutan yang menerima nilai numerik hasil konversi.
Tidak cukup bukti untuk menyebut dua akses itu pembacaan field wajib
dari respons jaringan; bisa melibatkan objek yang sudah dinormalisasi.

```mermaid
flowchart TD
    L[Callback negara pada fase logo] -. pemilihan virtual .-> N[PlatformServiceNexon]
    N --> T[Toy.LoadLocatedCountry]
    T -. jenis objek belum diamati .-> W[NPAccountWindow atau Desktop]
    W --> M[NXToyLocaleManager]
    M --> R[Pembentukan GetCountry]
    R -. transport belum diamati .-> C[Callback countryResult]
    C -->|nilai bukan nol| F[getCountry dengan jalur locale lokal]
    C -->|nilai nol| J[Operasi dengan result dan countryCode]
    P[Persistent.Start] -. tipe iterator .-> G[GameStart.MoveNext]
    G --> A[GameMain.InitApp]
    A -. tipe iterator .-> D[InitGameData.MoveNext]
```

Saya sengaja menampilkan dua rangkaian tanpa panah waktu di antara
keduanya. Pilihan region terakhir `asia`, locale perangkat dan kode
negara yang diproses SDK adalah tiga konsep berbeda. Saya tidak
memasukkan salah satunya sebagai nilai balasan server Kei.

## 5. Kesalahan dan koreksi

Ada dua sumber salah tafsir. Pertama, jangkauan pencarian awal terlalu
sempit karena metode iterator `GameStart` berada jauh dari kelompok
`GameMain`. Kedua, keberadaan `JSON.Parse` di callback tidak menjamin
bahwa setiap cabang menerima JSON dari jaringan. Instruksi pemanggil
parser ada pada cabang yang juga dapat memakai informasi lokal. Saya
mempertahankan status U01 dan keputusan Arisu.

Saat mereproduksi enam perpindahan kendali, saya semula menguji semua
instruksi sebagai `CALL`. Pemeriksaan gagal pada `0xe0b1b4` walaupun
alamat tujuannya benar. Pemeriksaan instruksi menunjukkan empat `JMP`
di antara dua `CALL`. `JMP` meneruskan kendali tanpa membuat alamat
kembali baru. Saya mengoreksi pemeriksa agar menguji jenis instruksi
**dan** tujuan secara spesifik. Keenam pasangan kemudian cocok.

## 6. Verifikasi dan cara mengulang

Setelah [verifikasi hash](01-identifikasi-klien.md), jalankan blok
berikut dari PowerShell dengan paket analisis [lampiran](lampiran.md).
Saya memeriksa ulang tipe, slot virtual dan enam tujuan instruksi.

```powershell
@'
from pathlib import Path
import struct, pefile, capstone

root = Path(r'D:\SteamLibrary\steamapps\common\BlueArchive')
meta = (root/'BlueArchive_Data/il2cpp_data/Metadata/global-metadata.dat').read_bytes()
h = struct.unpack_from('<64I', meta)
raw = (root/'GameAssembly.dll').read_bytes()
pe = pefile.PE(data=raw, fast_load=True)
base = pe.OPTIONAL_HEADER.ImageBase
md = capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_64)
def name(index):
    start = h[6]+index
    return meta[start:meta.index(0, start)].decode()
def typ(index):
    return struct.unpack_from('<16i8HII', meta, h[40]+88*index)
def method(index):
    m = struct.unpack_from('<7I4H', meta, h[12]+36*index)
    owner = typ(m[1])
    module = 0xb3c2ce0 if m[1] < 22860 else 0xcb67ef0
    label, count, ptr = struct.unpack_from('<QQQ', raw, module)
    assert pe.get_string_at_rva(label-base) in (b'BlueArchive.dll', b'TOYSDK.dll')
    row = m[6] & 0xffffff
    assert 0 < row <= count
    addr = struct.unpack_from('<Q', raw, pe.get_offset_from_rva(ptr-base)+8*(row-1))[0]
    return name(owner[0])+'.'+name(m[0]), addr-base

assert typ(4351)[3] == typ(4352)[2] and name(typ(4352)[0]) == 'Persistent'
for index, slot, target in [(9846,27,61035),(27794,100,188528),(27848,100,189412)]:
    t = typ(index)
    assert slot < t[21]
    v, = struct.unpack_from('<I', meta, h[36]+4*(t[14]+slot))
    assert ((v & 0x1fffffff) >> 1) == target
    print(name(t[0]), slot, method(target)[0])
for site, op, target in [(0x24a23e8,'call',61313),(0xe0b1b4,'jmp',185199),
                         (0xa8e2ead,'jmp',189668),(0xa904f7d,'jmp',189668),
                         (0xa90507f,'jmp',192583),(0xa78e42c,'call',192514)]:
    ins = next(md.disasm(pe.get_data(site,5),site))
    label, expected = method(target)
    assert ins.mnemonic == op and int(ins.op_str,16) == expected
    print(hex(site),op,label)
'@ | python -
```

Hasil yang diharapkan: slot 27, 100, 100 dan enam perpindahan kendali
di atas. Pemeriksaan menguji tujuan instruksi, bukan eksekusinya.

## 7. Batas kesimpulan

Jejak tidak langsung, urutan aktual callback, asal nilai 32 bit, format
di jaringan dan perilaku tanpa koneksi belum diketahui. Bukti berikut
yang paling informatif adalah urutan waktu terikat build yang memperlihatkan
apakah jalur locale dapat melanjutkan startup sebelum `InitGameData`.
Tanpa itu, meniru keberhasilan `GetCountry` tidak memiliki pembanding.
