# 16 · Menghitung jalur dan berkas media

## 1. Pertanyaan dan hasil

**75.966 rujukan katalog tidak berarti 75.966 berkas terpisah.**
Pada instalasi, saya mendapat 505 jalur langsung dan 75.461 rujukan
yang cocok dengan nama 1.180 berkas `.molru`. Delapan berkas tersisa.
Hasil `kei-katalog media` cocok dengan [B17](15-jalur-media.md).
Saya bisa menguji kesesuaian inventaris lokal sebelum meneliti apakah
suatu media perlu diunduh.

## 2. Kondisi awal

Saya bekerja di `D:\coding\Kei` pada Windows x64, PowerShell 5.1,
Zig 0.17.1, Python 3.12.10 dan `xxhash` 4.0.2. Steam App ID `3557620`,
build dan target `27374523`, manifest `3683023932222267880`. Saya
mencocokkan [19 SHA-256](bukti/27374523.sha256), `Excel.zip` dan tiga
sampel [bab 15](15-jalur-media.md#2-kondisi-awal). [K-06](kontrak/jalur-media.md)
ada di `f5e146a`, kode di `c07f545` dan regresi di `8bedf44`.

## 3. Pekerjaan yang dilakukan

1. Di [main.zig](../src/main.zig), saya memilih mode sebelum membuka
   katalog. `media` memakai `StreamingAssets` agar dua direktori InBuild
   juga terjangkau. `Pair.read` memeriksa XXH32 pasangan katalog media.
2. Saya memindahkan pembacaan per entri ke [MediaEntries.next](../src/catalog.zig).
   K-01 tetap menghitung struktur saja. Di K-06 `validate` juga memeriksa
   kunci, kedua enum A26 dan profil ekstensi; semua jalur pada B17 lulus.
3. [Group.scan](../src/media.zig) mendaftar berkas biasa di empat
   direktori. Saya menyalin nama karena penjelajah Zig memakai ulang
   penampungnya. Saya mengganti `\` dengan `/` dan mempertahankan kapital.
   Pencarian berikutnya hanya memakai peta nama dalam memori.

## 4. Dari bukti ke kode

Pada [contoh sintetis](../tests/regresi_cli.py), `Summary.record`
mencatat satu hasil per entri. Untuk `.molru` saya menyimpan nama
tanpa akhiran agar bisa mencari dengan irisan jalur sampai `/` terakhir.

| Jalur | Temuan di lokasi entri | Pengaruh |
|---|---|---|
| `Video/a.mp4` | Berkas InBuild | `langsung` menjadi 1 |
| `Audio/B/x.ogg` | `Audio/B.molru` di Preload | `kandidat` dan `molru-unik` menjadi 1 |
| `Audio/B/y.ogg` | Induk yang sudah ditandai | `kandidat` menjadi 2, `molru-unik` tetap 1 |
| `UIs/p.PNG` | Berkas dan `UIs.molru` di GameData | `keduanya` menjadi 1, `molru-unik` menjadi 2 |
| `Video/hilang.mp4` | Tidak ada pasangan di GameData | `tanpa` menjadi 1 |

Kunci unik membuat dua entri tidak mungkin memakai jalur langsung yang
sama. Dari lima berkas, saya kurangi dua jalur langsung (termasuk satu
dalam `keduanya`) dan dua kandidat unik. Tersisa satu berkas.

## 5. Kesalahan dan koreksi

Saya menguji kembali kekeliruan mencoba leluhur yang terlalu jauh pada
B17. `Audio/B.molru` tidak cocok dengan `Audio/B/C/y.ogg`. Begitu pula
`Video/A.MP4` terhadap `Video/a.mp4`: ekstensi sah tetapi ejaan fisik
berbeda. Keduanya masuk `tanpa`, status 0. Sebaliknya, kunci ganda
lintas lokasi ditolak dengan `DuplicateMediaKey`, status 1 tanpa ringkasan.
Saya tidak menemukan selisih hitungan dengan B17.

## 6. Verifikasi dan cara mengulang

Sesudah [menyiapkan Zig](04-toolchain.md), dari akar proyek:

```powershell
.\zig.ps1 fmt --check src\main.zig src\catalog.zig src\media.zig
.\zig.ps1 build test --summary all -j1
.\zig.ps1 build test -Doptimize=ReleaseSafe --summary all -j1
.\zig.ps1 build -Doptimize=ReleaseSafe --summary all -j1
python -B .\tests\regresi_cli.py
```

**Diamati saat dijalankan · Kei.** Format lulus. Kedua mode tes dan
build ReleaseSafe masing-masing 9/9 langkah. Per mode 15 tes katalog
lulus, 17 tes lain dari cache, total 32. Enam kelompok CLI lulus:
6 + 25 + 29 + 13 + 16 + 25 = 114 kasus. Dari 29 kasus K-06, enam
mengukur inventaris, dua menguji argumen dan 21 menguji kegagalan baca
atau validasi. Saya menghitung panggilan `check` dengan `sys.setprofile`.

Setelah [memeriksa build](01-identifikasi-klien.md):

```powershell
$s = 'D:\SteamLibrary\steamapps\common\BlueArchive\BlueArchive_Data\StreamingAssets'
$r = "$s\PUB\Resource"
$files = "$r\Catalog\MediaResources\MediaCatalog.bytes", "$r\Catalog\MediaResources\MediaCatalog.hash",
         "$s\Video\logo.mp4", "$r\Preload\MediaResources\Audio\BGM.molru", "$r\GameData\MediaResources\Audio\BGM.molru"
$before = Get-FileHash -LiteralPath $files
.\zig-out\bin\kei-katalog.exe media $s
if ($LASTEXITCODE) { throw 'K-06 gagal' }
$after = Get-FileHash -LiteralPath $files
if (Compare-Object $before $after -Property Path,Hash) { throw 'Masukan berubah' }
.\zig-out\bin\kei-katalog.exe $r
.\zig-out\bin\kei-katalog.exe anggota $r
```

Kelima hash tetap sama. Dua perintah terakhir memberi hasil [bab 14](14-anggota-tabel.md#6-verifikasi-dan-cara-mengulang).
Untuk `media` saya mendapat:

```text
Media: entri=75966, InBuild=6, Preload=1391, GameData=74569
Jenis: Audio=72566, Video=388, Texture=3012
Jalur: langsung=505, kandidat=75461, keduanya=0, tanpa=0, molru-unik=1180, sisa=8
```

## 7. Batas kesimpulan

Saya membandingkan nama, tanpa membaca isi media di K-06. Pemeriksa
Python [B17](lampiran.md#jalur-katalog-media) memeriksa pula awalan paket
dan hash salinan. `tanpa=0` tidak membuktikan bahwa klien dapat memuat
semua media. U01 dan kebutuhan integrasi Arisu masih terbuka.
