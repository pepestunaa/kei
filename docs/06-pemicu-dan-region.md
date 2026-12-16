# 06 · Pemicu `InitApp` dan dua sumber informasi negara

## 1. Pertanyaan dan hasil

Saya menemukan pemanggil langsung `GameMain.InitApp`: **iterator
`Persistent.GameStart`**. Saya juga menelusuri callback negara sampai
ke bagian SDK yang membentuk permintaan dan bagian yang dapat membaca
locale lokal. Locale adalah pengaturan bahasa dan wilayah perangkat.
`GetCountry` merupakan kandidat interaksi awal. Hasil negara memiliki
konsumen konkret: **pemilihan video logo lokal**. Jalur galat SDK pun
dapat mengisi objek hasil. Belum terbukti bahwa startup memerlukan
balasan negara yang sukses dari jaringan.

**Pembaruan:** [sesi 6](08-sesi-diagnostik.md) memperlihatkan konstruktor
permintaan, `ExecuteGetCountry` dan callback SDK dengan `errorCode=-2`
sebelum pengguna mencapai lobi. A14 membedakan pesan ini dari rincian
aplikasi Steam. A15 membedakan `CachedLocatedCountry` dari negara yang
diteruskan ke `StartLogin`. Hasil pemilihan video belum tercatat.

## 2. Kondisi awal

Saya melanjutkan catatan `77d5c2c` untuk build `27374523`. Saya memakai
`GameAssembly.dll` dan `global-metadata.dat` yang sama, Python 3.12.10,
`pefile` 2024.8.26 dan Capstone 5.0.7. Alamat instruksi berupa RVA
`GameAssembly.dll`. Untuk membaca `raw` saya memakai offset berkas.
`BlueArchive.dll` dan `TOYSDK.dll` di sini adalah
nama image IL2CPP di metadata, bukan dua DLL terkelola yang saya muat.
Untuk pemeriksaan lanjutan saya memakai [B06](01-identifikasi-klien.md)
dan tabel `UnityEngine.VideoModule.dll` pada offset berkas `0xcb9e7f8`
di `GameAssembly.dll` (122 entri, tabel penunjuk di offset berkas
`0xe1d75e0`).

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
  di `0xe21277` memakai `+0x2e8` di `0xe21289`. Di
  `Toy.LoadLocatedCountry`, `0xa714693` mengambil `+0x778` sebelum
  lompatan di `0xa7146aa`. Dengan basis `0x138` dan langkah `0x10`
  pada build ini, keduanya cocok dengan slot 27 dan 100.
- Di SDK, baik slot 100 milik `NPAccountDesktop` maupun `NPAccountWindow`
  mengarah ke implementasi `LoadLocatedCountry`. Keduanya mempunyai
  lompatan ke `NXToyLocaleManager.loadLocatedCountry` masing-masing pada
  `0xa8e2ead` dan `0xa904f7d`. Lalu `0xa90507f` melompat ke
  `ExecuteGetCountry`, dan `0xa78e42c` memanggil konstruktor
  `NXPToyGetCountryRequest`. `NPAccountSteam` (27811) mewarisi
  `NPAccountWindow` (27848) dan slot 100 keduanya menunjuk ke metode
  189412. **Dugaan:** objek akun yang dipakai saat peluncuran Steam
  menggunakan implementasi itu.
- `ExecuteGetCountry` merujuk instansiasi generik 627213 di `0xa78e431`,
  lalu melompat di `0xa78e448`. Tabel metode mengikatnya ke
  `NXPToyBoltRequestManager.Execute<NXPToyCountryResult>` (192585).
  Konstruktor permintaan merujuk pembentuk alamat dasar dan header
  (`0xa789205`, `0xa789241`). Ini bukti pembentukan, bukan pengiriman.

## 4. Dari bukti ke kode

### A08 · Ikuti nilai `country` sampai video

Saya mengikuti argumen antarfungsi, bukan hanya nama `GetCountry`.
`LoadLocatedCountryToy` memakai metode 60939 di `0xe0b18a`. Lewat
`Toy`, tindakan itu dapat diteruskan ke `NXToyLocaleManager` yang
menyimpannya di `+0x10` dengan instruksi `0xa905003`, lalu menyiapkan
callback 189674 di `0xa905055`. Kedua callback menerima
`NXPToyCountryResult` (29410). Ini objek SDK, belum tentu bentuk pesan.

| Titik | Apa yang saya cocokkan pada artefak |
|---|---|
| `0xa9113a6` | Nilai 32 bit yang semula belum bernama adalah `NXPResult.errorCode` (tipe induk 27130, field 106950, `+0x10`). Nol menuju `0xa9114ad`. Ini bukan kode status HTTP. |
| Cabang bukan nol | `getCountry` di `0xa911409` dan `0xa911442` memiliki jalur `Locale.getDefault` → `Locale.getCountry`. Hasil konversi ditulis di `0xa911420` dan `0xa911459` ke `result.country` (`String`) dan `result.countryCode` (`Int32`). Ada `JSON.Parse` di `0xa91146b` sebelum pemanggilan slot 5 (`set_resultJson`). |
| Cabang nol | Akses dengan literal `result` dan `countryCode` di `0xa9114f8` dan `0xa911518`. Kedua cabang dapat mencapai pemanggilan tindakan di `0xa9114aa` jika terpasang. |
| Callback platform 60939 | `result` ada di `+0x38` (115217). `0xe06fa0` dan `0xe06fa4` membaca `+0x10/+0x18` dari `ResultSet` (29409). `0xe06fcc` dan `0xe06fd8` mengisi `RetLocatedCountry` (9867). Pembaruan cache objek platform terjadi di `0xe06fe6` dan `0xe06ff5`, lalu event `LocatedCountryResponded` diperiksa di `0xe06ffb`. |
| Penerima logo 61578 | Metode didaftarkan melalui rujukan `0xe21257`. Di `0xe20bdf` ia membaca `LOCATEDCOUNTRY` pada `+0x10`, mengubah ke huruf kecil lalu membandingkan dengan `kr` di `0xe20c03`. |

Untuk string yang tersedia, pilihan awal `StreamingAssets/Video/logo.mp4`
berubah menjadi `Video/logo_kr.mp4` di bawah direktori yang sama bila
perbandingan cocok. Kedua berkas ada di instalasi. `VideoPlayer.set_url`
di `0xe20c3b` menerima path lokal. `0xe20d9b` memulai coroutine dan
`0xe20db2` meneruskan kendali ke `VideoPlayer.Play`.

Ada **tiga jalan statis** menuju `OnLoopPointReached` (`0xe20dc0`).
Dalam `Awake`, `0xe21080` mendaftarkan metode 61579 untuk akhir video;
`0xe210c4` mendaftarkan metode 61581 untuk galat video, yang melompat
ke 61579 di `0xe20fc4`. Jalur ketiga memakai iterator 9929 sesudah
callback negara. Ia membuat `WaitForSeconds(4.0)` di `0xe2138a` dan
saat dilanjutkan memanggil 61579 di `0xe213be`. Angka empat adalah
argumen jeda video, bukan batas waktu permintaan negara. Nama iterator
`DelayLoadSceneOnGooglePlayGames` tidak membuktikan platform yang aktif.
Metode 61579 memiliki jalur melepas event negara (`0xe20ebc`),
melepas layanan (`0xe20eec`) dan memuat `GameMain` (`0xe20f0f`).

```mermaid
flowchart TD
    L[Daftarkan penerima negara pada fase logo] -. pemilihan virtual .-> N[PlatformServiceNexon]
    N --> T[Toy.LoadLocatedCountry]
    T -. jenis objek belum diamati .-> W[Slot 100: Steam mewarisi Window]
    W --> M[NXToyLocaleManager]
    M --> R[Pembentukan GetCountry]
    R -. transport belum diamati .-> C[Callback countryResult]
    C -->|errorCode bukan nol| F[getCountry dengan jalur locale lokal]
    C -->|errorCode nol| J[Operasi dengan result dan countryCode]
    F -. tindakan terpasang .-> V[RetLocatedCountry dan event]
    J -. tindakan terpasang .-> V
    V -. penerima terdaftar .-> O[OnLocatedCountryResponded]
    O --> B[Pilih video lokal]
    B -. akhir video .-> S[OnLoopPointReached dan LoadScene]
    B -. galat video .-> S
    B -. coroutine jeda dilanjutkan .-> S
    S -. pemuatan aktual belum diamati .-> P
    P[Persistent.Start] -. tipe iterator .-> G[GameStart.MoveNext]
    G --> A[GameMain.InitApp]
    A -. tipe iterator .-> D[InitGameData.MoveNext]
```

Garis putus-putus memerlukan pemilihan objek, callback atau penjadwalan
yang belum teramati. Pilihan region terakhir `asia`, locale perangkat dan kode
negara yang diproses SDK adalah tiga konsep berbeda. Saya tidak
memasukkan salah satunya sebagai nilai balasan server Kei.

### A07 · Sesudah `InitApp`: video judul dan pemeriksaan konfigurasi

Video judul dan logo memakai objek berbeda. Keadaan 1 `GameStart` menuju
`LoadSceneAsync`, keadaan 2 menuju jalur `UIManager.OpenAsync` dengan
tipe `UITitleVideoPlay` (instansiasi 630078, `0x24a2528`). Saya mengikuti
tiga metode anonim, yaitu fungsi yang disiapkan untuk dipanggil kembali:

1. Rujukan 26791 di `0x24a24e6` mengarah ke fungsi yang menaruh tindakan
   26792 pada `AfterPlayVideoAction` (`+0xf8`, `0x24a2116`). Ada
   pemanggilan bersyarat dan pengosongan field itu di `co_PlayVideo`
   (`0xe73553`, `0xe73556`) serta penangan galat (`0xe72b16`, `0xe72b1d`).
2. Metode 26792 merujuk 26793 di `0x24a2229` dan
   `OpenAsync<UIPatchDownload>` di `0x24a226b` (629818).
3. `0x24a22bd` memanggil `UIPatchDownload.Initialize` dengan
   `isFirstInstall=true`, `isBackgroundPatch=false`, callback kosong.
   `0xe3f040` menyimpan argumen pertama di `+0xe8`. Ini flag yang
   diberikan pemanggil, bukan pemeriksaan riwayat instalasi Steam.
   [Bab 02](02-alur-awal.md) mengikuti pembaca flag sampai pemeriksaan `Data`.

## 5. Kesalahan dan koreksi

Ada dua sumber salah tafsir. Pertama, jangkauan pencarian awal terlalu
sempit karena metode iterator `GameStart` berada jauh dari kelompok
`GameMain`. Kedua, keberadaan `JSON.Parse` di callback tidak menjamin
bahwa setiap cabang menerima JSON dari jaringan. Instruksi pemanggil
parser ada pada cabang yang juga dapat memakai informasi lokal. Saya
mempertahankan status U01 dan keputusan Arisu.

Koreksi lanjutan: saya semula hanya mengetahui ukuran nilai yang diuji
callback. Tipe parameter dan induknya mengikat nilai itu ke `errorCode`.
Pemanggilan parser pada jalur locale memperlihatkan mengapa string
`result` dan `countryCode` belum cukup untuk menetapkan field wajib.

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
for index, slot, target in [(9846,27,61035),(27794,100,188528),
                            (27848,100,189412),(27811,100,189412)]:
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

Hasil aktual: slot 27, 100, 100, 100 dan enam perpindahan kendali di
atas. Untuk menguji kembali `errorCode`, referensi `Execute` dan dua
`OpenAsync`, gunakan [pemeriksa metadata](lampiran.md#tipe-dan-cabang).
Pemeriksaan menguji tujuan instruksi, bukan eksekusinya.

## 7. Batas kesimpulan

Sampai tahap statis ini saya belum memiliki urutan callback. Setelah
[pengamatan berikutnya](08-sesi-diagnostik.md), batasnya bergeser ke
bagian **sesudah** log galat SDK: hasil akhir, penerima logo dan transisi
ke `InitGameData` belum terlihat dalam satu jejak. Asal galat, format di
jaringan dan perilaku tanpa koneksi juga belum diketahui.
