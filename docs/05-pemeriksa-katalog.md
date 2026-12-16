# 05 · Membuat dan menguji pemeriksa katalog

## 1. Pertanyaan dan hasil

Saya berhasil memeriksa dua katalog bawaan tanpa membuka profil pemain
atau menjalankan game. `kei-katalog` membaca **6.465 entri tabel** dan
**75.966 entri media**. Empat CRC basis data cocok, semua 6.461 ZIP
yang dirujuk ditemukan. Saya bisa mengulang pemeriksaan ini sebelum
menilai apakah suatu gejala berasal dari data lokal atau dari layanan.

## 2. Kondisi awal

Saya menggunakan Windows x64, PowerShell 5.1, [Zig 0.17.1](04-toolchain.md)
dan instalasi [build 27374523](01-identifikasi-klien.md). Saya menetapkan
[kontrak K-01](kontrak/katalog-lokal.md) di `de488af` sebelum menulis
implementasi `84a753f`. Perbandingan awal dilakukan memakai Python,
tanpa pustaka Zig. Kode Zig hanya memakai pustaka standar.

## 3. Pekerjaan yang dilakukan

Saya mulai dari nilai yang tersedia di kedua sisi pemeriksaan. Dua
berkas `.hash` masing-masing berisi sepuluh digit desimal dan CRLF.
**Checksum** adalah ringkasan untuk membandingkan data. Nama berkas
`.hash` tidak memberi tahu algoritmanya. Karena angkanya muat dalam
32 bit, saya mencoba CRC-32 dan XXH32 atas seluruh byte, tidak termasuk
berkas `.hash` itu sendiri.

| Masukan | Nilai `.hash` | CRC-32 | XXH32, seed 0 |
|---|---:|---:|---:|
| TableCatalog | 3410201042 | 3501112932 | 3410201042 |
| MediaCatalog | 3487696740 | 731200021 | 3487696740 |

XXH32 cocok untuk kedua contoh, sedangkan CRC-32 cocok dengan empat
nilai di **dalam** katalog tabel untuk berkas `.db`. Fungsi kedua
algoritma ini berbeda dari SHA-256 di bab 01. Kecocokan checksum bukan
jaminan keaslian berkas. Nama `catalog_Windows` juga berakhiran `.bytes`,
tetapi struktur dan pembandingnya berbeda; tidak saya masukkan ke parser.

Selanjutnya saya menguji bentuk rekaman sampai byte terakhir. Pembacaan
yang tampak benar pada satu entri dapat bergeser di entri berikutnya.
Untuk tabel, posisi setelah entri terakhir adalah 1.272.560, menyisakan
4 byte nol dari 1.272.564 byte. Pada media, 8.479.041 dari 8.479.045
byte. Panjang, jumlah entri dan empat byte akhir diperiksa terpisah.

## 4. Dari bukti ke kode

```mermaid
flowchart TD
    P[Direktori Resource] --> R[Pair.read: baca dua pasangan]
    R --> H{verifyHash: XXH32 cocok?}
    H -->|tidak| F[Berhenti dengan status 1]
    H -->|ya| M[mediaCount: periksa bentuk media]
    M --> I[Tables.next: satu entri per langkah]
    I --> D{Jenis berkas}
    D -->|DB| C[checkFile: CRC per blok]
    D -->|ZIP| Z[checkFile: pastikan berkas biasa]
    C --> E[Periksa akhir dan ringkas]
    Z --> E
    E --> O[stdout, status 0]
```

Saya memisahkan [pembaca format](../src/catalog.zig) dari [operasi
berkas](../src/main.zig). `Cursor` memegang sisa byte. `int` memeriksa
ketersediaan sebelum membaca bilangan, lalu memajukan posisi. `text`
memeriksa sepasang panjang dan mengembalikan potongan data tanpa menyalin
nama. Potongan tetap valid selama data asal hidup. Saya menerima bentuk
ASCII yang teramati, bukan semua kombinasi format MemoryPack.

Bagian ini menghubungkan angka pembanding dengan byte di disk:

```zig
const expected = std.fmt.parseUnsigned(u32, digits, 10) catch return error.InvalidHash;
const actual = std.hash.XxHash32.hash(0, data);
if (actual != expected) return error.HashMismatch;
```

`verifyHash` menerima angka tanpa akhir baris, dengan LF, atau dengan
CRLF tunggal. Ia menolak karakter lain dan angka di luar jangkauan.
Pembatasan jenis masukan ini adalah pilihan Kei, bukan klaim mengenai
kesalahan yang akan ditampilkan klien.

**Telusuri `ExcelDB.db`.** Pada entri pertama `Tables.next` mendapatkan
nama yang sama dengan kunci, CRC `1042088821`, flag `1`, serta `-1`
sebagai jumlah `Includes`. Pembaca mengembalikan `preload=true`,
`crc` terisi dan `includes=0`. `inspect` memilih `Preload\TableBundles`.
`checkFile` menghitung CRC atas 360.017.920 byte dalam blok 64 KiB:

```zig
const n = try file.readPositionalAll(io, &buffer, offset);
crc.update(buffer[0..n]);
offset += n;
```

Hanya `n` byte yang benar-benar dibaca yang masuk perhitungan. Ketika
blok terakhir lebih pendek, kode membandingkan jumlah byte dengan ukuran
berkas serta `crc.final()` dengan nilai entri. Jika salah, `inspect`
mengembalikan kesalahan dan tidak mencetak ringkasan sukses. Untuk ZIP,
`crc=null` berarti tidak ada nilai yang dapat dibandingkan pada profil
ini. Pemeriksa hanya memastikan nama tunggal dan jenis berkas. Daftar
`Includes` dihitung, bukan dipakai untuk membuka jalur tambahan.

## 5. Kesalahan dan koreksi

| Gejala | Pemeriksaan dan penyebab | Koreksi dan hasil |
|---|---|---|
| CRC katalog berbeda dengan `.hash` | Bukan masalah pengodean angka: nilai CRC dan XXH32 dihitung dari byte yang sama. | Pakai XXH32 untuk pasangan katalog; 2/2 cocok. CRC tetap digunakan untuk `.db`. |
| Hitungan awal 6.445 ZIP tidak sama dengan 6.465 entri | Saya baru menghitung `GameData`. `Preload` menambah 16 ZIP dan 4 DB. | Gunakan flag per entri, `6445 + 16 + 4 = 6465`. |
| Ada dua berkas tambahan ketika membandingkan nama | Pola pencarian awal juga mencakup `Catalog\TableBundles`, yaitu `.bytes` dan `.hash`. | Batasi perbandingan berkas rujukan ke `Preload` dan `GameData`. |
| PowerShell tidak mengenali `Join-String` | Host adalah Windows PowerShell 5.1. | Saya menggunakan operator `-join` saat memeriksa karakter nama. |
| `fmt` gagal dengan `binary operator '*' has whitespace on one side` | Percobaan membuat buffer uji memakai pengulangan `**` tidak diterima Zig versi ini. | Saya menggunakan `const data: [72_000]u8 = @splat('A');` dan meneruskan alamatnya. Format serta semua tes kemudian lulus. |

## 6. Verifikasi dan cara mengulang

Mulai dari akar Kei. Jalankan [pemasangan dan build](04-toolchain.md)
terlebih dahulu. Gunakan salinan instalasi yang sesuai dengan bab 01.

```powershell
$resource = 'D:\SteamLibrary\steamapps\common\BlueArchive\BlueArchive_Data\StreamingAssets\PUB\Resource'
.\zig-out\bin\kei-katalog.exe $resource
$LASTEXITCODE
```

Keluaran aktual dan hasil yang diharapkan pada build ini:

```text
TableCatalog: XXH32=3410201042, entri=6465, Preload=20, GameData=6445
Berkas: CRC basis data cocok=4, ZIP ditemukan=6461, Includes=6976
MediaCatalog: XXH32=3487696740, entri=75966
0
```

### Hasil tes

`.\zig.ps1 build test --summary all`: **6/6 lulus**, 3/3 langkah.
Lima tes di `src/catalog.zig` memeriksa vektor XXH32 independen
(`123456789` → `2474356071`), pergantian DB ke ZIP, setiap awalan
terpotong dari contoh ZIP, jalur/nama/flag tidak sah dan perbedaan bentuk
media. Satu tes `src/main.zig` memakai direktori sementara: berkas hilang,
72.000 byte melintasi batas blok, kemudian satu byte dihapus.
`.\zig.ps1 build -Doptimize=ReleaseSafe --summary all`: **3/3 langkah
berhasil** dan menghasilkan `zig-out\bin\kei-katalog.exe`.

Saya juga menguji executable dengan direktori sementara yang namanya
mengandung spasi. Saya membentuk dua katalog sintetis satu entri sesuai
K-01. Nama DB `contoh.db`, isi ASCII `contoh milik Kei`, CRC dihitung
dengan `zlib.crc32`, dan masing-masing `.hash` memakai `xxhash.xxh32`.
File media tidak diperlukan. Hasilnya:

| Kondisi | Hasil aktual | Status |
|---|---|---:|
| Tanpa argumen | Petunjuk pemakaian | 2 |
| Direktori kosong | `FileNotFound` | 1 |
| Katalog tersedia, DB belum dibuat | Nama DB dan `FileNotFound` | 1 |
| DB sesuai | Satu tabel dan satu media, satu CRC cocok | 0 |
| Tambahkan `?` pada DB sintetis | `CrcMismatch` | 1 |
| Ubah hash media sintetis menjadi `0` | `HashMismatch` sebelum pembacaan DB | 1 |

Semua kasus gagal menghasilkan keluaran kesalahan tanpa ringkasan sukses
di stdout. Untuk mengulang pembanding independen pada instalasi, gunakan
[lampiran katalog](lampiran.md#katalog). Pembanding itu juga memeriksa
nama anggota ZIP di luar cakupan executable.

## 7. Batas kesimpulan

Pemeriksa ini tidak menguji isi ZIP, semantik tabel, berkas media satu
per satu atau keberhasilan server. Ia tidak menjamin keunikan setiap
kunci atau mendeteksi berkas ekstra di luar daftar. Pada build berbeda,
catat dulu perbedaan digest dan struktur. Jangan memperlonggar parser
hanya agar angka lama kembali muncul.
