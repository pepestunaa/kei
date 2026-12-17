# 18 · Memeriksa bundle tanpa membuka isinya

## 1. Pertanyaan dan hasil

**K-07 menemukan 27.567 berkas dengan nama, grup dan ukuran yang cocok.**
Saya mendapat hasil yang sama dengan [Python B18](lampiran.md#ukuran-bundle-windows).
Tidak ada berkas hilang, berbeda ukuran atau tersisa. Pemeriksaan ini
bisa dijalankan tanpa profil dan tanpa balasan server.

## 2. Kondisi awal

Di `D:\coding\Kei` saya memakai Windows x64, PowerShell 5.1, Zig 0.17.1,
Python 3.12.10 dan `xxhash` 4.0.2. App ID `3557620`, build `27374523`,
manifest `3683023932222267880` dan [19 hash](bukti/27374523.sha256) cocok.
Urutan revisi: [kontrak K-07](kontrak/bundle-windows.md) `ef71fd8`,
implementasi `1f19794`, regresi `6881d3e`.

## 3. Pekerjaan yang dilakukan

1. Saya menambahkan mode `bundle` ke [pembaca CCDB](../src/ccdb.zig).
   `parseCatalog` memeriksa struktur yang sama untuk K-04 dan K-07.
   Hanya K-07 menyimpan posisi teks tiap ID dan memeriksa isi opsi.
2. Di [bundles.zig](../src/bundles.zig), `Options.size` menyalin byte
   UTF-16LE ke larik yang sejajar untuk `u16`, mengubahnya menjadi
   UTF-8, lalu membaca JSON. Saya memeriksa jenis nilai agar `"3"`
   dan `3.0` tidak dianggap bilangan bulat. Memori sementara dipakai
   ulang setelah setiap rekaman.
3. `Inventory.add` memilih grup dan menyimpan nama dengan ukurannya.
   Sesudah seluruh indeks sah, `Group.scan` membaca nama dan panjang
   logis `EndOfFile` dari halaman direktori Windows berukuran 64 KiB.
   Direktori, perangkat dan entri pengalihan Windows dilewati.

## 4. Dari bukti ke kode

Pada [contoh B18](17-bundle-windows.md#4-dari-bukti-ke-kode), lokasi 9
menunjuk ID 9 dan posisi tambahan 7.057. `parseCatalog` membaca ID lewat
indeks dari lokasi, bukan nomor urut lokasi. Di [tes CLI](../tests/regresi_cli.py)
saya membalik urutan ID agar kedua cara itu memberi hasil berbeda.

| Langkah | Hasil pada contoh |
|---|---|
| Pisahkan awalan ID di `\` | `AddressableLoadPath` memilih GameData. |
| Periksa tipe dan `m_BundleSize` | Tambahkan 45.274 ke jumlah byte katalog GameData. |
| Cari nama persis dalam grup | `fetchRemove` mengeluarkan nama dari daftar yang masih ditunggu. |
| Bandingkan panjang | 45.274 sama dengan 45.274; `cocok` bertambah satu. |

Nama disk yang tidak diminta masuk `sisa`. Nama yang masih ditunggu
setelah halaman terakhir masuk `hilang`. Jika namanya cocok tetapi
ukurannya berbeda, hanya `berbeda` yang bertambah.

## 5. Kesalahan dan koreksi

Versi pertama melewati 120 detik pada instalasi. `dirStatFileWindows`
di `lib/std/Io/Threaded.zig` Zig 0.17.1 membuka berkas setiap kali
`statFile` dipanggil. Saya menggantinya dengan `NtQueryDirectoryFile`
dan menguji pergantian halaman dengan 300 nama panjang beraksen.
Hasil `sisa` naik dari 1 ke 301 tanpa perubahan kategori lain.

Pemasangan hasil build sempat gagal `AccessDenied` karena program lama
masih berjalan. Setelah selesai, hasilnya cocok dengan B18. Saya
mengulang build dan mengukur versi baru dengan `Stopwatch`: 492 ms
pada satu percobaan. Keadaan cache disk kedua percobaan tidak dikontrol.

## 6. Verifikasi dan cara mengulang

Dari akar proyek setelah [menyiapkan Zig](04-toolchain.md):

```powershell
.\zig.ps1 fmt --check src\ccdb.zig src\bundles.zig
.\zig.ps1 build test --summary all -j1
.\zig.ps1 build test -Doptimize=ReleaseSafe --summary all -j1
.\zig.ps1 build -Doptimize=ReleaseSafe --summary all -j1
python -B .\tests\regresi_cli.py
```

**Diamati saat dijalankan · Kei.** Format lulus. Debug dan ReleaseSafe
masing-masing menjalankan delapan tes CCDB, 27 tes lain dari cache
(35 per mode). Build ReleaseSafe 9/9 langkah. Saya menghitung 143
panggilan `check` dengan `sys.setprofile`, termasuk 29 untuk K-07:
tiga pengukuran, dua kesalahan argumen dan 24 kegagalan masukan.

Sesudah [memeriksa build](01-identifikasi-klien.md), dengan profil
tersedia untuk pembanding K-04:

```powershell
$r = 'D:\SteamLibrary\steamapps\common\BlueArchive\BlueArchive_Data\StreamingAssets\PUB\Resource'
$p = Join-Path $HOME 'AppData\LocalLow\Nexon Games\Blue Archive'
$f = "$r\Catalog\Windows\catalog_Windows.bytes", "$r\Catalog\Windows\catalog_Windows.hash",
     "$p\catalog_Remote.bytes", "$p\catalog_Remote.hash"
$before = Get-FileHash -LiteralPath $f
$t = [Diagnostics.Stopwatch]::StartNew()
.\zig-out\bin\kei-ccdb.exe bundle $r
if ($LASTEXITCODE) { throw 'K-07 gagal' }
$t.Stop()
$t.ElapsedMilliseconds
.\zig-out\bin\kei-ccdb.exe $r $p
if ($LASTEXITCODE) { throw 'K-04 gagal' }
$after = Get-FileHash -LiteralPath $f
if (Compare-Object $before $after -Property Path,Hash) { throw 'Masukan berubah' }
```

Keempat hash tetap sama. Hasil K-04 cocok dengan
[bab 12](12-pemeriksa-ccdb.md). Hasil K-07:

```text
Bundle: Preload=243, GameData=27324, byte-Preload=214680231, byte-GameData=17609692803
Berkas: cocok=27567, berbeda=0, hilang=0, sisa=0
```

## 7. Batas kesimpulan

Status 0 berarti pengukuran selesai, termasuk jika ada selisih. Saya
tidak membaca isi bundle atau menguji dua perubahan serentak pada
direktori. Uji ini tidak menetapkan keutuhan isi, asal katalog sesi 6,
kebutuhan unduhan atau penggunaan berkas oleh klien. U01 tetap terbuka.
