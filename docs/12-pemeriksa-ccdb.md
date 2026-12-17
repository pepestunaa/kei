# 12 · Menguji `kei-ccdb` pada dua salinan katalog

## 1. Pertanyaan dan hasil

**Bisakah katalog berubah tanpa perubahan penanda?** Pada data sintetis
saya mengubah satu ID tanpa mengubah panjang berkas atau `.hash`.
`kei-ccdb` mendeteksi perbedaan isi meski semua hitungan tetap sama.
Pada data asli yang berbeda hanya akhir baris penanda. Hasil untuk
kedua katalog sesuai dengan [pembanding B15](lampiran.md#pasangan-ccdb).

Alat ini memberi cara memeriksa salinan lokal sebelum membandingkan
dua sesi. Saya belum menentukan kapan klien membutuhkan balasan
server. **U01 tetap terbuka.**

## 2. Kondisi awal

Windows x64, `D:\coding\Kei`, PowerShell 5.1, Zig 0.17.1, Python
3.12.10 dan `xxhash` 4.0.2. Saya memakai App ID `3557620`, build
`27374523`, pasangan `catalog_Windows` dan `catalog_Remote` yang
diperiksa di [bab 11](11-katalog-windows.md). Urutan pekerjaan:
[kontrak K-04](kontrak/katalog-windows.md) `8c358fa`, [kode Zig](../src/ccdb.zig)
`4047e41`, [uji CLI](../tests/regresi_cli.py) `d6818d8`.

## 3. Pekerjaan yang dilakukan

1. Saya memisahkan modul ini dari pembaca MemoryPack K-01. CCDB punya
   identitas, panjang teks dan indeks sendiri. Di [build.zig](../build.zig)
   saya mendaftarkan program dan tes dalam langkah yang sama dengan
   ketiga alat lama.
2. `Pair.read` membuka dua nama tetap per direktori. `readFile`
   membatasi ukuran sebelum alokasi dan meminta satu byte lebih banyak.
   Jumlah terbaca yang tidak sama dengan ukuran awal menghasilkan
   `SizeChanged`. `marker` memeriksa penanda sebelum membandingkannya.
3. `inspect` membandingkan semua byte, lalu memanggil `parse`. Jika
   salinan berbeda, saya memeriksa struktur keduanya sebelum mencetak
   satu baris pun. Jika identik, saya memakai hasil pertama dua kali.
4. Di Python saya membuat dua lokasi dan satu dependensi. Saya
   mempertahankan salah satu katalog sebagai acuan, mengubah satu
   kondisi pada salinan, lalu memeriksa status keluar dan kedua
   saluran keluaran. Nama direktori dan satu ID mengandung penanda
   privat sintetis agar kebocoran bisa dideteksi.

## 4. Dari bukti ke kode

`Cursor.block` membatasi bacaan pada panjang deklarasi. Sebelum
mengalokasikan daftar lokasi, saya menguji bahwa panjang blok sesudah
hitungan persis `28 × jumlah lokasi`. Sebelum membuat penanda
dependensi saya memeriksa ruang untuk sedikitnya 12 byte per daftar.
Ini mencegah hitungan besar pada berkas kecil mengendalikan alokasi.

Contoh [dua lokasi K-04](kontrak/katalog-windows.md#contoh-sintetis-dan-syarat-lulus):

| Tahap | Nilai yang saya ikuti |
|---|---|
| Lokasi 0 | Penyedia 0. Rekaman tambahan dimulai pada posisi 0. Kunci utamanya 0. |
| Lokasi 1 | Penyedia 1. `dependency=0`, maka `dependencies[0]` menjadi benar. Kunci utama 1. |
| Daftar 0 | Posisi tag kunci 4. Anggotanya lokasi 0, sebuah bundle. `found` milik lokasi 0 menjadi benar. |
| Daftar 1 | Posisi tag berikutnya `4 + 1 + 4 + 1 = 10`. Lokasi 1 ditemukan. Seluruh lokasi kini ada di daftar utama masing-masing. |

Jika saya mengubah `dependency` menjadi 1, indeksnya tetap dalam
rentang, tetapi daftar tersebut berisi lokasi non-bundle. Program
menolak dengan `InvalidDependency`. Kalau yang saya ubah hanya kunci
utama lokasi 1 menjadi 0, pemeriksaan terakhir memberi `MissingPrimary`.
`last_bucket` melarang pengulangan dalam daftar yang sama dan tetap
mengizinkan lokasi yang dipakai oleh beberapa daftar berbeda.

## 5. Kesalahan dan koreksi

- `fmt` menolak pengulangan string `**` dalam contoh uji. Saya
  menggantinya dengan teks penanda eksplisit dan larik `@splat`
  untuk contoh UTF-8 283 byte.
- Empat tes awal hanya menyentuh pembaca bagian kecil. Keempatnya
  lulus di Debug dan ReleaseSafe, tetapi kompilasi program berhenti
  di `last_bucket == i`: `?u32` dan `?usize` berbeda. Saya mengubah
  indeks perulangan ke `u32` sesudah memeriksa batas jumlah, kemudian
  menambah tes kelima yang menjalankan `parse` dari awal hingga akhir
  serta menolak setiap potongan awalan katalog itu. Setelah koreksi
  tes dan program berhasil dibangun.
- Pemeriksaan sintaks Python lewat satu baris `-c` sempat gagal pada
  pengutipan jalur di PowerShell. Saya meneruskan teks ke `python -B -`
  dan memeriksa berkas lewat `ast.parse`, kemudian menjalankan skripnya.

## 6. Verifikasi dan cara mengulang

Sesudah [menyiapkan Zig](04-toolchain.md), dari akar proyek:

```powershell
.\zig.ps1 fmt --check build.zig src\ccdb.zig
.\zig.ps1 build test --summary all -j1
.\zig.ps1 build test -Doptimize=ReleaseSafe --summary all -j1
.\zig.ps1 build -Doptimize=ReleaseSafe --summary all -j1
python -B .\tests\regresi_cli.py
```

**Diamati saat dijalankan · Kei.** Format lulus. Pada `d6818d8` tiap
mode tes berhasil 9/9 langkah, 5 tes CCDB lulus dan ketiga modul
sebelumnya memakai cache (20 tes). Build ReleaseSafe 9/9 langkah.
Skrip mencetak `lulus` untuk empat alat, 60 kasus keseluruhan:
6 + 13 + 16 + 25. K-04 menguji tiga kasus argumen atau sumber hilang,
enam pasangan sah, tiga penanda salah dan 13 kerusakan struktur.

Untuk membandingkan dengan [pemeriksa Python](lampiran.md#pasangan-ccdb),
gunakan pasangan berkas dari build yang sudah dicocokkan:

```powershell
$ErrorActionPreference = 'Stop'
$resource = 'D:\SteamLibrary\steamapps\common\BlueArchive\BlueArchive_Data\StreamingAssets\PUB\Resource'
$profil = Join-Path $HOME 'AppData\LocalLow\Nexon Games\Blue Archive'
$files = foreach ($ext in 'bytes','hash') {
    Join-Path $resource "Catalog\Windows\catalog_Windows.$ext"
    Join-Path $profil "catalog_Remote.$ext"
}
$before = Get-FileHash -LiteralPath $files
.\zig-out\bin\kei-ccdb.exe $resource $profil
if ($LASTEXITCODE) { throw 'CCDB gagal' }
$after = Get-FileHash -LiteralPath $files
if (Compare-Object $before $after -Property Path,Hash) { throw 'Masukan berubah' }
```

Keempat SHA-256 tetap sama. Keluaran aktual:

```text
Windows: byte=72746683, id=180382, tipe=692, kunci=353201, lokasi=265742, bundle=27567, rujukan=1639600
Profil: byte=72746683, id=180382, tipe=692, kunci=353201, lokasi=265742, bundle=27567, rujukan=1639600
Perbandingan: katalog=sama, hash-mentah=berbeda, hash-teks=sama
```

## 7. Batas kesimpulan

Status 0 berarti kedua sumber lolos pemeriksaan struktur. Untuk
menentukan kesamaan, baca baris terakhir. Algoritma `.hash`, asal
salinan dan pemakaian saat startup tetap belum diketahui. Saya
memeriksa panjang muatan lebar, bukan seluruh pasangan karakter
UTF-16 atau skema JSON. Pembacaan berurutan tidak mengunci keempat
berkas pada waktu yang sama. Belum ada uji kompatibilitas klien.
