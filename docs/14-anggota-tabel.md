# 14 · Memeriksa pasangan nama di setiap ZIP

## 1. Pertanyaan dan hasil

**Bisakah dua arsip yang tertukar lolos karena jumlah namanya sama?**
Saya menguji pertukaran itu dengan dua ZIP sintetis. Mode `anggota`
menolak nama pertama yang masuk ke arsip yang salah. Pada instalasi
asli, seluruh **6.976 nama dalam 6.461 ZIP** cocok dengan katalog tabel:
84 anggota Preload dan 6.892 GameData, sama dengan [B16](13-definisi-karakter.md).

Pemeriksaan ini berguna sebelum meneliti definisi lokal. Saya bisa
memisahkan masalah rujukan katalog dari masalah pembacaan isi tanpa
menjalankan klien atau menunggu balasan server.

## 2. Kondisi awal

Saya bekerja di `D:\coding\Kei` dengan Windows x64, PowerShell 5.1,
Zig 0.17.1, Python 3.12.10 dan `xxhash` 4.0.2. Saya mencocokkan
App ID `3557620`, BuildID dan TargetBuildID `27374523`, manifest
`3683023932222267880`, [19 SHA-256](bukti/27374523.sha256) dan
[SHA-256 `Excel.zip`](temuan.md#rea). [Kontrak K-05](kontrak/anggota-tabel.md)
ada di `3c29d4b`, implementasi di `4b46cf1` dan kasus baris perintah
di `3078939`.

## 3. Pekerjaan yang dilakukan

1. Di [main.zig](../src/main.zig) saya memakai `Pair.read` milik
   K-01. Sesudah XXH32 katalog tabel cocok, mode `anggota` langsung
   masuk ke [members.inspect](../src/members.zig). Saya bisa memeriksa
   pasangan nama meski katalog media dan berkas `.db` tidak tersedia.
2. Saya memperluas [Tables.next](../src/catalog.zig) supaya mengembalikan
   rentang byte `Includes` yang baru selesai diperiksa. `Members.next`
   membaca nama dari rentang itu, meski pembaca katalog sudah maju ke
   entri lain. Tidak ada salinan seluruh daftar nama.
3. `verify` memilih direktori dari `IsPrologue`, memeriksa jenis berkas,
   lalu membaca 22 byte terakhir pada posisi `ukuran − 22`. Di sana
   tersimpan jumlah anggota, posisi dan panjang direktori pusat.
   `checkEnd` memeriksa batasnya sebelum saya membaca blok itu ke
   penampung 64 KiB yang dipakai ulang.
4. `checkDirectory` memakai ukuran dan bentuk header `std.zip` pada
   Windows x64. Saya membaca metadata saja. Iterator umum Zig menolak
   entri terenkripsi, sedangkan bukti yang diperlukan di sini adalah
   nama pada direktori pusat. Field ukuran hanya dipakai untuk memeriksa
   apakah ruang sebelum direktori mungkin cukup.

## 4. Dari bukti ke kode

Saya menelusuri contoh sintetis [dalam tes `anggota`](../tests/regresi_cli.py).
Katalog juga memuat entri basis data yang sah tanpa berkas fisiknya.

| Langkah | Keadaan nama akhir |
|---|---|
| Preload memuat `rawdata/a/x.bytes` dan `rawdata/b/y.json` | `basename` memeriksa setiap komponen. `x.bytes` dan `y.json` masuk ke peta dengan nilai `false`. |
| Direktori ZIP memuat `Y.JSON` lebih dahulu | Setelah saya samakan huruf ASCII, `y.json` ditemukan dan berubah menjadi `true`. |
| Anggota kedua `x.bytes` | Kedua nama sudah cocok. Jumlah rekaman tepat dua dan seluruh blok habis terbaca. |
| GameData memuat `rawdata/z.bin` | Hanya `z.bin` yang baru ditandai `false`. Setelah cocok, hasilnya 2 ZIP, 3 nama, 2 Preload, 1 GameData. |

Kuncinya adalah **jumlah tepat dan setiap nama hanya boleh cocok
sekali**. Setiap arsip mendaftarkan tepat sebanyak nama baru seperti
jumlah rekaman yang akan dibaca. Nama dari arsip sebelumnya masih
bertanda `true`; nama dari arsip berikutnya belum terdaftar. Karena
itu saya bisa mendeteksi pertukaran tanpa menyimpan isi ZIP.

Saat `z.bin` muncul menggantikan `x.bytes` di ZIP pertama, hasilnya
`UnexpectedMember`. Jika ZIP pertama sudah benar tetapi ZIP kedua
mengulang `x.bytes`, hasilnya `DuplicateMember`. Jika katalog sendiri
mendefinisikan dua jalur berakhiran `x.bytes`, hasilnya `AmbiguousMember`.
Pembedaan ini berguna karena [A23](13-definisi-karakter.md#4-dari-bukti-ke-kode)
memperlihatkan pencarian dengan nama akhir maupun jalur lengkap.

## 5. Kesalahan dan koreksi

- Build program pertama berhasil. Namun tes Debug modul katalog
  melaporkan sembilan tes: delapan lama dan satu untuk iterator.
  Dua tes dalam `members.zig` belum ikut dijalankan. Saya menambah
  uji dari modul akar yang memanggil `members.inspect` dengan katalog
  kosong dan ekor rusak. Kini hasilnya `UnexpectedTail` sebelum
  `NoArchives`, dan Zig menjalankan 12 tes modul katalog.
- `kei-katalog anggota` semula dianggap permintaan K-01 dengan nama
  direktori `anggota`. Uji pertama memberi `FileNotFound`, status 1.
  Saya memilih mode sebelum memeriksa jumlah argumen. Tanpa direktori
  hasilnya kini status 2. Untuk direktori relatif yang kebetulan
  bernama sama, gunakan `.\anggota`.
- Penghitungan kasus melalui sintaks Python sempat menganggap setiap
  `for` memakai daftar literal. Salah satu perulangan menerima variabel.
  Saya menghitung panggilan `check` saat skrip berjalan melalui
  `sys.setprofile`, termasuk argumen salah yang tidak memakai nama mode.

## 6. Verifikasi dan cara mengulang

Dari akar proyek, sesudah [menyiapkan Zig](04-toolchain.md):

```powershell
.\zig.ps1 fmt --check src\main.zig src\catalog.zig src\members.zig
.\zig.ps1 build test --summary all -j1
.\zig.ps1 build test -Doptimize=ReleaseSafe --summary all -j1
.\zig.ps1 build -Doptimize=ReleaseSafe --summary all -j1
python -B .\tests\regresi_cli.py
```

**Diamati saat dijalankan · Kei `3078939`.** Format lulus. Debug dan
ReleaseSafe masing-masing 9/9 langkah, 12 tes katalog lulus dan tiga
modul memakai cache (7 + 5 + 5), total 29 tes per mode. Build ReleaseSafe
9/9 langkah. Kelima kelompok CLI lulus: 6 + 25 + 13 + 16 + 25 = 85
kasus. Dari 25 kasus baru, satu berhasil, dua menguji pemakaian salah
dan 22 menguji masukan yang harus ditolak. Skrip juga memeriksa
penyamaran nama, keluaran kosong saat gagal dan kedua ZIP sesudah sukses.

Sesudah [memeriksa build](01-identifikasi-klien.md), bandingkan
dengan [pembaca direktori Python](lampiran.md#direktori-tabel):

```powershell
$ErrorActionPreference = 'Stop'
$resource = 'D:\SteamLibrary\steamapps\common\BlueArchive\BlueArchive_Data\StreamingAssets\PUB\Resource'
$files = "$resource\Catalog\TableBundles\TableCatalog.bytes",
         "$resource\Catalog\TableBundles\TableCatalog.hash",
         "$resource\Preload\TableBundles\Excel.zip"
$before = Get-FileHash -LiteralPath $files
.\zig-out\bin\kei-katalog.exe anggota $resource
if ($LASTEXITCODE) { throw 'K-05 gagal' }
$after = Get-FileHash -LiteralPath $files
if (Compare-Object $before $after -Property Path,Hash) { throw 'Masukan berubah' }
.\zig-out\bin\kei-katalog.exe $resource
```

Ketiga SHA-256 yang saya bandingkan tetap sama. Keluaran K-05 lalu K-01:

```text
Anggota: ZIP=6461, Includes cocok=6976, Preload=84, GameData=6892
TableCatalog: XXH32=3410201042, entri=6465, Preload=20, GameData=6445
Berkas: CRC basis data cocok=4, ZIP ditemukan=6461, Includes=6976
MediaCatalog: XXH32=3487696740, entri=75966
```

## 7. Batas kesimpulan

K-01 menghitung 20 **entri tabel** Preload, yaitu empat basis data dan
16 ZIP. K-05 menghitung 84 **anggota** dalam 16 ZIP tersebut. Pemeriksaan
ini mencakup arsip yang dirujuk, tanpa menguji berkas tambahan, header
lokal, CRC atau isi anggota. Saya belum membuktikan pembacaan tabel
pada sesi tertentu, kepemilikan karakter atau kompatibilitas klien.
U01 tetap terbuka.
