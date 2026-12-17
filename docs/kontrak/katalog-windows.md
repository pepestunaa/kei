# K-04 · Perbandingan katalog Windows dan profil

**Keputusan desain lokal · 17 Desember 2026.** Untuk Steam Windows
`3557620`, build `27374523`, saya membandingkan dua katalog aset
[B15, A20–A22](../11-katalog-windows.md). Saya membatasi pemeriksaan
pada struktur, rujukan dan kesamaan isi. Saya tidak mengetahui rumus
pembentuk `.hash`.

## Pemicu dan urutan

`kei-ccdb.exe <direktori Resource> <direktori profil Unity>` membaca
`Catalog\Windows\catalog_Windows.{bytes,hash}` dari argumen pertama
dan `catalog_Remote.{bytes,hash}` dari argumen kedua. Keempat berkas
biasa wajib ada. Sumber pertama milik instalasi, kedua salinan lokal
aset di profil. Tidak ada masukan data akun, respons server, perubahan
berkas atau akses jaringan. Jalankan ketika sumber sudah stabil.

1. Batasi tiap katalog sampai 96 MiB dan tiap `.hash` sampai 34 byte.
   Untuk profil ini terima 32 digit heksadesimal ASCII huruf kecil
   dengan akhir kosong, LF atau CRLF. Batasi akhiran lebih ketat dari
   `Replace` A21 supaya sisipan di tengah tidak lolos.
2. Bandingkan seluruh byte katalog. Periksa struktur keduanya; jika
   identik satu hasil penguraian berlaku untuk keduanya. Bandingkan
   `.hash` mentah dan 32 digitnya secara terpisah. Jangan menghitung
   XXH32 atau MD5 untuk menentukan kesamaan.
3. Setelah keduanya lolos, cetak ukuran dan hitungan tiap katalog, lalu
   tiga hasil perbandingan. Jangan cetak jalur, ID, nama aset, isi
   penanda atau JSON. Perbedaan antara dua masukan sah adalah hasil
   pengukuran (status 0), bukan kegagalan membaca.

## Bentuk yang diperiksa

**Diamati pada artefak.** Bilangan empat byte bertanda memakai urutan
byte rendah dahulu. Jumlah, panjang dan indeks tidak negatif kecuali
penanda `-1` yang disebut khusus. Panjang string luar memakai 7 bit
per byte, bit tinggi berarti masih berlanjut. Saya menerima bentuk
terpendek saja, paling banyak lima byte hingga `2^31−1`, diikuti teks
UTF-8 sebanyak panjang **byte** tersebut. Daftar string diawali jumlah
`i32`. Semua teks luar pada profil yang saya periksa wajib tidak kosong.

| Urutan | Pemeriksaan lokal |
|---|---|
| Identitas | `CCDB`, versi `u8` 1, teks `AddressablesMainContentCatalog`. |
| Penyedia | Dua teks deskripsi, daftar deskripsi, daftar dua ID lengkap berurutan `UnityEngine.ResourceManagement.ResourceProviders.AssetBundleProvider` dan `UnityEngine.ResourceManagement.ResourceProviders.BundledAssetProvider`, lalu daftar ID internal. |
| Empat blok | Masing-masing diawali panjang byte `i32` yang tidak termasuk panjang itu sendiri. Isi dibatasi sebelum pembacaan di dalamnya. |
| Akhir | Daftar teks tipe, jumlah awalan ID 0, tepat akhir berkas. |

**Keputusan desain lokal.** Daftar deskripsi, ID internal dan tipe
tidak kosong. Saya memeriksa batas teks deskripsi, bukan skema JSON.
Berikut profil empat blok yang saya uji. Semua indeks dimulai dari nol.

1. **Kunci.** Jumlah `i32`, lalu satu tag per kunci. Tag 0 dan 1
   diikuti panjang byte `i32` positif dan muatan; tag 0 ASCII, tag 1
   panjang genap (UTF-16LE pada contoh). Tag 4 diikuti empat byte.
2. **Daftar per kunci** (*bucket*). Jumlah sama dengan jumlah kunci
   dan positif. Setiap daftar berisi posisi tag dari awal blok kunci
   (termasuk empat byte jumlah), banyak lokasi positif dan sebanyak
   itu indeks lokasi `i32`. Kunci harus habis berurutan. Setiap lokasi
   harus tercantum pada daftar kunci utamanya. Indeks yang sama tidak
   boleh berulang di dalam satu daftar.
3. **Lokasi.** Jumlah positif lalu tepat tujuh `i32` per baris:
   indeks ID internal, penyedia, kunci dependensi, nilai yang belum
   saya tafsirkan, offset tambahan, kunci utama dan tipe. Periksa
   seluruh rentang. Penyedia 0 memakai dependensi `-1` dan offset
   tambahan. Penyedia 1 memakai kunci dependensi dan offset `-1`.
   Daftar yang menjadi sasaran dependensi hanya menunjuk penyedia 0.
4. **Tambahan.** Tanpa jumlah awal. Tiap offset penyedia 0 harus tepat
   di awal rekaman berikutnya. Tag 7, dua teks ASCII dengan panjang
   `u8` masing-masing, lalu panjang byte `i32` genap dan muatan.
   Ketiga panjang positif. Muatan ini dan tag 1 diperiksa batasnya
   saja. Sisa byte di blok mana pun ditolak.

## Contoh sintetis dan syarat lulus

Gunakan dua lokasi: `(0,0,-1,0,0,0,0)` dan `(1,1,0,0,-1,1,0)`.
Dua kunci ASCII satu huruf berada di offset 4 dan 10. Daftar pertama
memuat lokasi 0, kedua memuat lokasi 1. Dengan satu tipe dan satu
rekaman tambahan, kedua salinan harus memberi 2 ID, 1 tipe, 2 kunci,
2 lokasi, 1 bundle dan 2 rujukan. Jika penanda kedua hanya ditambah
CRLF, baris akhir harus berbunyi:

```text
Perbandingan: katalog=sama, hash-mentah=berbeda, hash-teks=sama
```

Ganti satu huruf ID internal tanpa mengubah kedua penanda: hanya
perbandingan katalog yang berubah. Ganti satu digit dengan katalog
tetap sama: kedua perbandingan penanda harus berbeda dari instalasi.
Untuk [pembanding Python](../lampiran.md#pasangan-ccdb) saya mendapat
180.382 ID, 692 tipe, 353.201 kunci, 265.742 lokasi, 27.567 bundle
dan 1.639.600 rujukan per katalog. Angka ini bukan konstanta parser.

**Penolakan.** Status 2 untuk jumlah argumen salah. Status 1 dan
pesan galat tanpa ringkasan jika sumber hilang, terlalu panjang,
rusak, versi atau tag tidak dikenal, daftar tidak konsisten, indeks
atau offset salah, ada bagian terpotong atau sisa. Uji juga kerusakan
pada salinan profil saja. Lulus tidak menjamin asal byte, keabsahan
semantik setiap aset maupun bahwa game menerima berkas tersebut.
