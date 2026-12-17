# K-07 · Pasangan bundle Windows

**Keputusan desain lokal · 17 Desember 2026.** Saya memakai [B18 dan
A29–A30](../17-bundle-windows.md) pada Steam Windows `3557620` build
`27374523` untuk mengukur ketersediaan nama dan kesamaan ukuran.

## Pemicu dan urutan

`kei-ccdb.exe bundle <direktori Resource>`. Semua masukan lokal. Tidak
ada data pemain, profil, klien aktif, jaringan atau penulisan. Saya
membaca `Catalog/Windows/catalog_Windows.{bytes,hash}` dan menerapkan
seluruh pemeriksaan satu pasangan [K-04](katalog-windows.md). Penanda
tetap diperiksa bentuknya saja. Saya memakai dua direktori wajib
`Preload/Windows` dan `GameData/Windows`, hanya berkas biasa langsung
di dalamnya. Saya menghitung semua berkas biasa yang tersisa, termasuk
yang bukan bundle. Nama katalog tidak dipakai untuk membuka berkas.

## Profil dan hasil

- Untuk tiap lokasi penyedia 0, ambil ID dari indeks pertama. Gunakan
  persis dua awalan A29 diikuti `\` dan satu nama berakhiran `.bundle`.
  Nama mulai dengan huruf atau angka ASCII, sisanya huruf atau angka
  ASCII, `.`, `_`, `-` atau `'`. Bandingkan ejaan persis dalam grup
  terpilih. Tolak pasangan grup dan nama ganda, termasuk bila berkas
  hilang. Sedikitnya satu lokasi bundle wajib ada.
- Rekaman tambahan tag 7 harus memiliki kedua nama lengkap seperti
  [pembanding B18](../lampiran.md#ukuran-bundle-windows). Muatan JSON
  UTF-16LE wajib berupa objek dengan satu `m_BundleSize` bilangan bulat
  positif dalam rentang `i64`. Tolak teks angka, pecahan, eksponen,
  nilai kosong dan pengulangan field ukuran. Field lain diabaikan.
- Hitung lokasi dan jumlah byte **menurut katalog** per grup (`u64`,
  tolak luapan). Setiap lokasi masuk tepat satu kategori: `cocok`
  jika ukuran sama, `berbeda` jika ada tetapi ukuran berbeda, `hilang`
  jika tidak ada. Berkas yang berbeda ukuran bukan `sisa`.
- Cetak hanya hitungan setelah semua pemeriksaan selesai. Status 0
  untuk pengukuran lengkap termasuk selisih. Status 2 untuk jumlah
  argumen salah. Status 1 tanpa ringkasan bila sumber wajib tidak dapat
  dibaca, struktur atau profil rusak, pasangan ganda atau jumlah meluap.

## Contoh dan syarat lulus

Contoh sintetis: ID `{PlatformUtils.AddressablePreLoadPath}\a.bundle`,
opsi `{"m_BundleSize":3}`, satu berkas Preload bernama sama berukuran
dua byte. GameData hanya berisi salinan tiga byte bernama sama.

```text
Bundle: Preload=1, GameData=0, byte-Preload=3, byte-GameData=0
Berkas: cocok=0, berbeda=1, hilang=0, sisa=1
```

Uji juga ID yang urutannya terbalik dari lokasi, akhiran dan ejaan,
kerusakan K-04, serta kesalahan opsi. Pada B18 saya mengharapkan
243/27.324 lokasi, 214.680.231/17.609.692.803 byte, 27.567 cocok dan
tiga hitungan selisih nol. Tidak ada pengujian isi atau CRC bundle.
