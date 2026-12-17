# K-03 · Prioritas dua konfigurasi lokal

**Keputusan desain lokal · 17 Desember 2026.** Saya ingin memeriksa
hasil penggabungan bila **kedua** objek konfigurasi terbaca. Pada
Steam Windows `3557620`, build `27374523`, [B14](../09-konfigurasi-startup.md#b14--cari-kunci-yang-bisa-membedakan-kedua-sumber)
memberi dua masukan dan [A18](../09-konfigurasi-startup.md#a18--bedakan-penggantian-objek-dari-penulisan-per-kunci)
memberi arah penetapan per kunci. Keduanya **diamati pada artefak**.
Saya tidak mengetahui isi kedua objek saat sesi 6 dimulai.

## Pemicu, masukan dan urutan

Jalankan `kei-konfig.exe <direktori>` sesudah berkas berhenti berubah.
Saya memilih satu direktori dengan dua nama tetap agar urutan argumen
tidak bisa membalik prioritas. Masukan boleh berupa data sintetis atau
berkas milik profil lokal. Pilihan tersimpan dapat bersifat pribadi.
Tidak ada tabel instalasi, data akun dari layanan atau pesan jaringan
yang harus disediakan.

1. Baca `GlobalConfig.json`, lalu `LocalConfig.json`. Masing-masing harus
   berupa berkas biasa, paling besar 64 KiB termasuk penanda awal UTF-8
   (BOM) opsional. Baca satu dokumen JSON UTF-8 per berkas.
2. Minta tepat tiga objek di akar. Nama tabel dan kunci dibandingkan
   persis setelah penguraian JSON, peka huruf besar/kecil. Tolak duplikat
   dalam satu objek. Urutan anggota bebas; tabel boleh kosong.

   | Tabel wajib | Nilai setiap kunci teks | Dasar |
   |---|---|---|
   | `StringTable` | String, termasuk `""` | B14, A18 `+0x18` |
   | `NumberTable` | Bilangan bulat JSON bertanda 64 bit, tanpa pecahan atau eksponen | B14, A18 `+0x10` |
   | `BoolTable` | `true` atau `false` | B14, A18 `+0x20` |

3. Untuk tiap tabel, mulai dari kunci global. Tetapkan **semua** pasangan
   lokal di memori, termasuk `""`, `0`, `false` dan nilai yang sama.
   Kunci khusus global tetap ada. Nama yang sama pada tabel lain tidak
   ikut berubah. Tidak ada nilai pengganti untuk kunci yang absen.
4. Cetak jumlah global, lokal, bersama, berbeda di antara yang bersama,
   hanya global, hanya lokal dan hasil, dalam urutan tabel di atas.
   Untuk dua kunci **opsional** `StringTable.LastServer` dan `LastRegion`,
   cetak keadaan tiap masukan dan hasil (`absen`, `kosong`, `terisi`)
   serta sumber hasil (`global`, `lokal`, `absen`). Hanya label tetap
   dan hitungan yang boleh keluar, tanpa jalur, nama kunci lain atau
   nilai profil. Akhiri dengan status 0. Jangan menulis ke profil.

Status 2 untuk pemakaian salah; 1 untuk galat baca, validasi atau keluaran.
Masukan hilang, bukan berkas biasa, terlalu besar, JSON rusak, bentuk
lain, `null`, tipe salah atau angka di luar batas harus gagal tanpa
ringkasan sukses. Laporkan jenis galat saja. Batas ini milik **Kei**.
Khususnya, K-03 tidak meniru `LoadOrDefault`, menulis nilai bawaan
atau memperlakukan berkas hilang sebagai tabel kosong.

## Contoh sintetis

`GlobalConfig.json`:

```json
{"StringTable":{"LastServer":"contoh","LastRegion":""},"NumberTable":{"n":7},"BoolTable":{"b":true}}
```

`LocalConfig.json`:

```json
{"StringTable":{"LastServer":"","lain":"baru"},"NumberTable":{"n":0},"BoolTable":{"b":false}}
```

Keluaran yang diharapkan:

```text
StringTable: global=2, lokal=2, bersama=1, berbeda=1, hanya-global=1, hanya-lokal=1, hasil=3
NumberTable: global=1, lokal=1, bersama=1, berbeda=1, hanya-global=0, hanya-lokal=0, hasil=1
BoolTable: global=1, lokal=1, bersama=1, berbeda=1, hanya-global=0, hanya-lokal=0, hasil=1
LastServer: global=terisi, lokal=kosong, sumber=lokal, hasil=kosong
LastRegion: global=kosong, lokal=absen, sumber=global, hasil=kosong
```

## Pembanding dan kriteria lulus

- Gunakan [Python, bab 09 §6](../09-konfigurasi-startup.md#6-verifikasi-dan-cara-mengulang)
  untuk enam hitungan pertama. Pada keadaan B14 hasilnya `8 20 8 3 0 12`,
  `5 5 5 2 0 0`, `2 11 2 1 0 9`. Jangan cetak nilai profil, termasuk
  saat terjadi galat. Profil yang berubah memerlukan pengukuran baru.
- Periksa hasil terhadap gabungan kamus Python `global_t | local_t` per
  tabel. Jumlah akhir = global + lokal − bersama. Pada B14 saya mengharapkan
  20, 5 dan 11; kedua pilihan harus terisi dari lokal. Hanya contoh
  sintetis dengan kunci khusus global dapat membedakan penggabungan
  dari penggantian seluruh tabel pada pengujian ini.
- Periksa nilai aktual di memori pada konflik, kunci khusus tiap sumber,
  nilai sama, kosong, nol, salah dan batas `Int64`. Uji juga kunci absen,
  data tidak sah, penyamaran, status keluar dan keutuhan masukan.
- **Belum diketahui:** perlakuan klien terhadap JSON rusak dan isi
  sesudah penulis berikutnya [A19](../09-konfigurasi-startup.md#4-dari-bukti-ke-kode).
  Hasil lulus hanya menguji alat. `LastServer` tidak membuktikan isi
  `ServerInfoData`, asalnya atau syarat balasan dalam U01.
