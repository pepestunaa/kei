# K-06 · Inventaris jalur media

**Keputusan desain lokal · 17 Desember 2026.** Acuan saya ialah [B17
dan A26–A28](../15-jalur-media.md) pada Steam Windows `3557620`, build
`27374523`. Saya mengukur kecocokan rujukan dengan nama fisik untuk
mengetahui bagian mana yang perlu diteliti lebih lanjut.

## Pemicu dan sumber

`kei-katalog.exe media <direktori StreamingAssets>`. Saya memilih
`StreamingAssets` karena grup InBuild berada di luar `PUB/Resource`.
Semua masukan berasal dari instalasi. Tidak ada data pemain, jaringan,
penulisan, pembacaan isi media atau pemanggilan klien.

1. Baca `PUB/Resource/Catalog/MediaResources/MediaCatalog.{bytes,hash}`
   dengan batas ukuran, aturan XXH32, teks dan ekor [K-01](katalog-lokal.md).
2. Daftar berkas biasa dalam empat direktori berikut, termasuk
   subdirektori. Keempat direktori harus tersedia. Saya membandingkan
   nama dalam memori; jalur dari katalog tidak dipakai untuk membuka
   berkas. Pisahkan nama dengan `/` dan pertahankan besar kecil huruf.
3. Periksa struktur setiap entri dan hitung dua kecocokan terpisah
   dalam lokasi yang ditunjuk. Setelah seluruh katalog sah, cetak
   jumlahnya tanpa menyertakan nama berkas, kunci atau direktori.

| `StorageType` | Direktori fisik, relatif terhadap masukan | Nama pembanding |
|---|---|---|
| 1 InBuild | `Audio`, `Video` | Sertakan `Audio/` atau `Video/` pada awal nama. |
| 2 Preload | `PUB/Resource/Preload/MediaResources` | Relatif terhadap direktori ini. |
| 3 GameData | `PUB/Resource/GameData/MediaResources` | Relatif terhadap direktori ini. |

## Profil katalog dan hasil

Katalog harus memuat setidaknya satu entri. Bentuknya: kunci teks, tag
`u8` 3, `Path` teks, `StorageType` dan `MediaType` masing-masing `i32`
dengan byte rendah dahulu. Kedua bilangan wajib berada dalam rentang
1–3. `None` belum teramati di disk. Tidak ada field opsional pada
profil ini. Pembatasan khusus mode `media`:

- `Path` memiliki sedikitnya satu direktori dan nama dengan satu
  ekstensi. Setiap komponen sebelum ekstensi tidak kosong dan hanya
  berisi huruf ASCII, angka, `-` dan `_`. Lokasi 1 hanya menerima awal
  `Audio/` atau `Video/`. Kunci unik di seluruh katalog dan persis sama
  dengan jalur tanpa ekstensi setelah diubah ke huruf kecil ASCII.
- Cocokkan `MediaType` dan ekstensi tanpa membedakan huruf besar:
  1 Audio → `.ogg`, 2 Video → `.mp4`, 3 Texture → `.jpg` atau `.png`.
  Ini profil pengamatan B17, bukan aturan validasi klien.
- Untuk setiap entri cari `Path` lengkap dan, secara terpisah,
  `direktori-induk.molru`. Jangan mencoba leluhur yang lebih jauh,
  lokasi lain atau ekstensi ganda. Kelompokkan menjadi `langsung`,
  `kandidat`, `keduanya` atau `tanpa` sesuai dua hasil tersebut.
  Masing-masing entri masuk ke satu kelompok saja.
- Hitung berkas `.molru` yang dirujuk sekali per pasangan lokasi dan
  nama, termasuk jika jalur langsung juga ada. `sisa` menghitung
  berkas biasa yang tidak cocok dengan kedua cara, sekali per berkas.

## Contoh sintetis dan kriteria lulus

Pada contoh buatan, InBuild memuat `Video/a.mp4`, Preload memiliki
`Audio/B.molru` untuk `Audio/B/x.ogg` dan `Audio/B/y.ogg`. GameData
mempunyai `UIs/p.PNG`, `UIs.molru` dan `lain.bin`. Katalog merujuk
keempat jalur itu dan `Video/hilang.mp4` di GameData.

```text
Media: entri=5, InBuild=1, Preload=2, GameData=2
Jenis: Audio=2, Video=2, Texture=1
Jalur: langsung=1, kandidat=2, keduanya=1, tanpa=1, molru-unik=2, sisa=1
```

[Pembanding Python B17](../lampiran.md#jalur-katalog-media): 75.966
entri, lokasi 6/1.391/74.569, jenis 72.566/388/3.012. Jalur berturut-turut
505/75.461/0/0, 1.180 kandidat unik dan 8 berkas sisa.

**Status 0** berarti pengukuran lengkap. `tanpa`, `keduanya` dan
`sisa` boleh bukan nol; kecocokan nama tidak menjamin ketersediaan isi.
Status 2 untuk pemakaian salah. Status 1 tanpa ringkasan untuk sumber
wajib tidak terbaca, XXH32 salah, bentuk atau nilai di luar profil,
kunci ganda dan katalog terpotong. Uji pula nama akhir yang sama pada
jalur berbeda, perpindahan lokasi, induk bertingkat, serta dua mode
`kei-katalog` sebelumnya.
