# K-05 · Memasangkan `Includes` dengan direktori ZIP

**Keputusan desain lokal · 17 Desember 2026.** Saya memakai [B05,
B16 dan A23](../13-definisi-karakter.md) pada Steam Windows `3557620`,
build `27374523`. K-05 memeriksa hubungan nama sebelum pemrosesan
isi. Pembacaan karakter, kepemilikan pemain dan pesan server tidak
menjadi masukan atau keluaran.

## Pemicu, masukan dan urutan

`kei-katalog.exe anggota <direktori Resource>` memakai kembali
[pembaca tabel K-01](katalog-lokal.md). Mode ini membutuhkan
`Catalog\TableBundles\TableCatalog.{bytes,hash}` dan ZIP pada
`Preload\TableBundles` serta `GameData\TableBundles`. Tidak memerlukan
profil, media, berkas `.db` atau jaringan. Tidak ada penulisan.

1. Periksa XXH32 katalog tabel dan bentuk entri K-01. Abaikan berkas
   basis data setelah memeriksa entri katalognya. Untuk ZIP, pilih
   direktori dari `IsPrologue`. Periksa arsip reguler bernama `Name`.
   Tidak ada pencarian di direktori alternatif. Nama arsip harus unik
   sesudah penyamaan huruf kecil ASCII.
2. Gunakan daftar `Includes` tidak kosong. Jalur harus diawali
   `rawdata/`. Tiap bagian dipisah `/`, memuat hanya `a`–`z`, angka,
   `-`, `_` atau `.`, kecuali komponen kosong, `.` dan `..` ditolak.
   Nama terakhir maksimal 255 byte dan unik di seluruh katalog tabel.
   Jalur ini hanya kunci di memori, tidak diteruskan ke sistem berkas.
3. Baca 22 byte terakhir dan direktori pusat yang ditunjuk. Jangan
   mengekstrak anggota. Bandingkan himpunan nama akhir per arsip,
   dengan menyamakan huruf ASCII ke huruf kecil. Semua nama harus cocok
   tepat satu kali, urutan bebas. Perbedaan dua arsip tidak boleh
   saling meniadakan meski jumlah dan gabungan nama sama.
4. Setelah memeriksa sampai akhir katalog, cetak satu ringkasan jumlah
   ZIP, jumlah `Includes` cocok, serta jumlah **anggota** di kedua
   direktori. Jangan mencetak nama masukan, jalur atau isi anggota.

## Bentuk ZIP yang diperiksa

**Diamati pada artefak.** Direktori B16 menyimpan nama tunggal ASCII,
metode 8 dan flag 9. Satu arsip memuat 1–325 anggota. Saya membatasi
profil di bawah ini untuk pemeriksaan metadata pada Windows x64.
Semua bilangan berurutan byte rendah dahulu.

| Bagian | Tipe dan syarat lokal |
|---|---|
| Akhir ZIP | `PK 05 06`, dua nomor disk `u16` nol, dua hitungan `u16` sama dengan jumlah `Includes`, ukuran dan posisi direktori `u32`, panjang komentar `u16` nol. Tidak menerima penanda ZIP64. |
| Batas direktori | Maksimal 64 KiB dan harus berakhir tepat sebelum rekaman akhir. Seluruh rekaman harus muat dan menghabiskan blok. |
| Tiap rekaman | Header 46 byte `PK 01 02`, metode `u16` 8, flag `u16` 9 atau 0 (contoh sintetis biasa). Panjang nama `u16` positif maksimal 255, panjang tambahan, komentar dan nomor disk nol. Ukuran dan offset `u32` biasa, tanpa ZIP64. |
| Posisi isi | Posisi header lokal + 30 + panjang nama + ukuran terkompresi tidak boleh melebihi awal direktori. Ini batas bawah ruang yang diperlukan; pemeriksa tidak membaca header lokal. |
| Nama sesudah header | Satu komponen ASCII sesuai alfabet `Includes`, huruf besar diterima untuk perbandingan. Tidak menerima jalur bertingkat di dalam ZIP. |

## Contoh dan kriteria lulus

**Sintetis.** Satu ZIP Preload memiliki `rawdata/a/x.bytes` dan
`rawdata/b/y.json`. Nama dalam ZIP `Y.JSON`, `x.bytes` dengan urutan
terbalik harus diterima. Dengan satu ZIP GameData berisi `z.bin`
yang cocok, hasilnya:

```text
Anggota: ZIP=2, Includes cocok=3, Preload=2, GameData=1
```

[Pembanding `zipfile`](../lampiran.md#direktori-tabel) untuk B16:
6.461 ZIP, 6.976 nama cocok, 84 Preload, 6.892 GameData. Angka asli
tidak menjadi syarat program. K-05 menggunakan status 0 untuk hasil
sah, 2 untuk pemakaian salah dan 1 untuk kegagalan pemeriksaan tanpa
ringkasan. Tolak arsip hilang, penanda katalog berbeda, hitungan nol
atau berbeda, nama ganda, nama tertukar, struktur terpotong, tag atau
panjang tidak sesuai serta posisi di luar berkas. K-01 tetap diuji
dengan pemanggilan satu direktori.

Lulus memastikan hubungan **nama** pada bagian yang dibaca, bukan
isi, CRC anggota, keberhasilan `ReadBinary` atau pilihan cache klien.
