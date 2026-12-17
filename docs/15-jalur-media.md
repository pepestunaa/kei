# 15 · Di mana saya mencari 75.966 jalur media?

## 1. Pertanyaan dan hasil

**Mengapa hanya 505 jalur katalog yang cocok langsung dengan berkas?**
Pada build ini, 75.461 jalur lainnya punya kecocokan dengan **nama
direktori induk ditambah `.molru`** di lokasi yang sesuai. Hanya ada
1.180 nama berkas seperti itu. Contohnya, 396 entri GameData di bawah
`Audio/BGM/` mengarah ke satu nama kandidat `Audio/BGM.molru`.

Saya menemukan cara pembentukan nama yang sama di dalam klien. Saya
juga bisa memberi nama pada dua bilangan yang dilewati K-01:
`StorageType` memilih lokasi dan `MediaType` menandai jenis media.
Ini mempersempit pencarian berkas lokal sebelum meneliti jaringan.
Kecocokan nama belum membuktikan isi suatu berkas atau kapan klien
membacanya. **U01 tetap terbuka.**

## 2. Kondisi awal

Saya melanjutkan [pemeriksaan B05](05-pemeriksa-katalog.md) dari
`0da7267` di `D:\coding\Kei`, Windows x64, PowerShell 5.1,
Python 3.12.10, `xxhash` 4.0.2, `pefile` 2024.8.26 dan Capstone
5.0.7. App ID `3557620`, build `27374523`. [19 hash](bukti/27374523.sha256)
cocok termasuk `MediaCatalog.bytes`, `.hash`, metadata dan DLL.
Saya memakai [P3](temuan.md#rea) untuk identitas PE. REA 6.7.0
tidak memiliki target terbuka. Setelah batas waktu Ghidra sebelumnya,
saya menguji rujukan langsung pada DLL dan metadata IL2CPP 31.

Tiga SHA-256 tambahan untuk membedakan sampel pada instalasi ini:

| Relatif terhadap `BlueArchive_Data/StreamingAssets` | Byte | SHA-256 |
|---|---:|---|
| `Video/logo.mp4` | 33.888 | `743e58f5c9b14b8c63e25c57fa03bca6b9f0369fc073928740d2fa85e01f37e9` |
| `PUB/Resource/Preload/MediaResources/Audio/BGM.molru` | 17.301.174 | `b7f45396418b67b4f371564200e887193487ed22c054fcaabbf15cd803f9ffce` |
| `PUB/Resource/GameData/MediaResources/Audio/BGM.molru` | 437.102.663 | `cd9ec3bdf8aacb23d7793519e6d830b8d3aabac11ccd9f9ddb008a5f73f0c186` |

## 3. Pekerjaan yang dilakukan

1. Saya membaca katalog berselang-seling: kunci, tag `3`, jalur dan
   dua bilangan 32 bit. Pada seluruh entri, kunci sama dengan jalur
   tanpa ekstensi terakhir, dengan huruf ASCII diubah menjadi kecil.
   Ada 75.966 kunci unik, tetapi hanya 51.895 nama berkas akhir unik
   setelah penyamaan huruf. Aturan nama akhir unik [K-05](14-anggota-tabel.md)
   tidak berlaku untuk media.
2. Saya cocokkan urutan dua bilangan dengan pembaca dan penulis, lalu
   saya telusuri pencarian kunci dan pemilihan direktori. Saya
   memeriksa dua pemakai jalur: audio dan latar skenario.
3. Saya mendaftar berkas pada `Audio` dan `Video` di `StreamingAssets`,
   serta kedua direktori `MediaResources` di bawah `PUB/Resource`.
   Saya menguji jalur langsung dan nama `.molru` secara terpisah
   dalam lokasi yang sama. Hasil **B17**:

| Lokasi | Audio | Video | Tekstur | Jalur langsung saja | Kandidat `.molru` saja | Berkas `.molru` unik |
|---|---:|---:|---:|---:|---:|---:|
| 1 InBuild | 2 | 4 | 0 | 6 | 0 | 0 |
| 2 Preload | 1.328 | 11 | 52 | 11 | 1.380 | 555 |
| 3 GameData | 71.236 | 373 | 2.960 | 488 | 74.081 | 625 |
| Total | 72.566 | 388 | 3.012 | 505 | 75.461 | 1.180 |

Tidak ada entri dengan dua kecocokan atau tanpa pasangan menurut
aturan di atas. Saya menemukan 1.693 berkas biasa. Delapan yang tidak
terpakai dalam perbandingan berakhiran `.mp4.mp4` dan memiliki SHA-256
sama dengan pasangannya yang berakhiran `.mp4`. Saya belum menentukan
siapa yang membuat salinan itu.

## 4. Dari bukti ke kode

### A26 · Urutan field

`Media.Service.Media` (tipe 11043) mempunyai `Path` pada `+0x10`,
`StorageType` pada `+0x18` dan `MediaType` pada `+0x1c`. Offset itu
berlaku pada objek di memori. Untuk mengetahui urutan pada disk saya
mengikuti `Media.Deserialize` 70658 (alamat berikut adalah RVA).

| Pemeriksaan | Hasil pada artefak |
|---|---|
| `0xfc40b4`, `0xfc46b3` → `0xfc46bb` | Perbandingan dengan 3 dan cabang `ReadUtf8` yang kembali ke `0xfc4499`. |
| `0xfc4499` → `0xfc44ad` | Rujukan 625973 memilih `MemoryPackReader.ReadUnmanaged` 255618 dengan argumen 34689, tepat `[11040,11041]`. |
| `0x44932` → `0x44939` | Pembaca mengambil dua nilai 32 bit berurutan, posisi relatif 0 dan 4. |
| `0xfc4681` → `0xfc468c` | Hasil pertama masuk field 52646, hasil kedua ke 52647. Penulis 70655 memakai urutan tipe yang sama lewat 626627 di `0xfc3d63`. |

Kedua enum, yaitu tipe bilangan dengan pilihan bernama, memakai
`Int32`. Pada metadata, byte `00 02 04 06` menyandikan nilai 0–3.
`StorageType` 11040: `None`, `InBuild`, `Preload`, `GameData`.
`MediaType` 11041: `None`, `Audio`, `Video`, `Texture`. Pada disk saya
menemukan 1–3 saja. Semua `Audio` berakhiran `.ogg`, `Video` `.mp4`
dan `Texture` `.jpg` atau `.png` setelah penyamaan huruf. Korelasi ini
berlaku untuk katalog yang saya ukur.

### A27 · Dari kunci ke direktori

`ResourcePatcher.Initialize` memanggil konstruktor `MediaPatchStrategy`
105602 di `0x1633978`. Pada cabang `UseDownloadAssets=1` (`0x163081a`),
kode meminta `PlatformUtils.GetPath` untuk grup 1, 2 dan 3 dengan
`resourceType=1` (`Media`). Akar grup dibentuk dari `streamingAssetsPath`,
`PUB/Resource`, nama grup dan `MediaResources`. `Catalog` adalah grup 1
**dalam `PatchGroupType`**, berbeda dari `StorageType` 1 pada entri.
`LoadLocalCatalog` 105620 merujuk `LoadMemoryPack<MediaCatalog>` lewat
630235 di `0x16314b2`. Ada panggilan `LoadBytes` di `0x2ead21e`.

Saya mengikuti `MediaService.FilePath` 70583 → `ResourcePatcher.GetMediaPath`
105716 → `MediaPatchStrategy.GetFilePath` 105618. `MediaCatalog.TryGet`
70666 mengubah kunci ke huruf kecil sebelum `TryGetValue` pada kamus
string → `Media`. Untuk hasil yang tersedia, `0x163133a` membaca
`StorageType`, lalu kode mengurangi satu dan menguji hasilnya.
`Path.Combine` di `0x1631391` menerima akar terpilih dan `Path`.

| `StorageType` | Akar yang saya ikuti | Contoh pada disk |
|---|---|---|
| 1 → `0x163135e` | `StreamingAssetPath` 71955 `+0x60` | Entri 75.485 dari nol mulai di posisi 8.434.080. `video/logo` → `Video/logo.mp4`, pasangan `1,2` mulai di 8.434.121. |
| 2 → `0x16313a3` | `LocalRootPreload` 71953 `+0x50` | `Audio/BGM/Mute.ogg`, pasangan `2,1`. |
| 3 → `0x163137b` | `LocalRootGameData` 71954 `+0x58` | Entri 0 mulai di posisi 5. `Audio/BGM/AMB_Fire.ogg`, pasangan `3,1` mulai di 62. |

Kedua nama logo [A08](06-pemicu-dan-region.md) cocok dengan entri
75.485 dan 75.486. Penerima 61578 memakai literal di `0xe20bc4` dan
`0xe20c13` secara langsung. Kesamaan nama belum membuktikan bahwa
penerima itu membaca katalog.

### A28 · Mengapa memeriksa nama induk

Pada iterator audio 70627, hasil `FilePath` di `0xfc0ee7` masuk ke
`rsi`. Panggilan 70057 mengujinya di `0xfc0f21`; bila hasil benar,
`0xfc0f50` meneruskan jalur ke `LoadAudioDataInPackFile` 70592.
Di `0xfa4f73` ada panggilan ke 70062. Pada iterator latar skenario
Steam 70643, hasil `FilePath` di `0xfc29bd` juga masuk ke `rsi`.
Cabang `UseDownloadAssets=1` meneruskannya ke 70062 di `0xfc2a33`.

Metode 70057 dan 70062 memiliki panggilan ke metode 70060 dari tipe
10972. Di sana `Path.GetDirectoryName` di `0xf8a318` diikuti literal
`.molru` dan `String.Concat` di `0xf8a32a`. Saya mempertahankan ID
karena nama metode tidak menjelaskan perannya. Ada lompatan tidak
langsung di sekitar blok itu. Saya memakai pembentukan nama sebagai
hipotesis yang dapat diperiksa di disk, tanpa menyimpulkan bahwa semua
jalur melewati blok tersebut.

## 5. Kesalahan dan koreksi

- Dengan menguji jalur langsung saja, 75.461 entri tampak hilang.
  Mengabaikan besar kecil huruf tidak menambah kecocokan. Menelusuri
  `GetAudioFilePath` 70606 saja juga menyesatkan: literal di `0xfa2e5e`
  adalah `.zip`. Saya memeriksa pemakai lain sampai menemukan A28.
- Mencoba semua leluhur direktori memberi lebih dari satu kandidat
  pada 23.795 entri. Saya hanya memakai **induk langsung**, sesuai
  operasi yang terlihat pada A28. Preload dan GameData tetap dipisah;
  `Audio/BGM.molru` pada kedua akar memiliki ukuran dan hash berbeda.
- Semua 1.180 berkas `.molru` berawalan `34 74 2b 24 01`. Pada dua
  contoh per lokasi, `zipfile.is_zipfile` memberi hasil salah. Saya
  juga membandingkan kata 32 bit di posisi 4–28 dengan jumlah rujukan
  per induk. Tidak ada posisi yang cocok untuk seluruh berkas.
  Saya tidak memakai awalan itu sebagai bukti jumlah atau daftar isi.

## 6. Verifikasi dan cara mengulang

Sesudah [memeriksa identitas](01-identifikasi-klien.md), jalankan
[pemeriksa instruksi](lampiran.md#pembaca-katalog-windows) lalu
[pembanding media](lampiran.md#jalur-katalog-media). Saya mendapat
`tipe, jalur dan nama berkas media cocok` dan tiga baris hasil B17.
Pada baris terakhir `1693 1180 23795 8` berarti seluruh berkas dalam
empat direktori, nama kandidat unik termasuk lokasinya, rujukan dengan
lebih dari satu kecocokan bila semua leluhur dicoba, lalu berkas sisa.
Pemeriksaan delapan pasang SHA-256 juga berhasil.

## 7. Batas kesimpulan

[K-06](kontrak/jalur-media.md) mengukur hubungan nama. Saya belum
memeriksa isi paket, pemilihan saat sesi 6 atau alasan klien memilih
satu sumber jika tersedia dua. Nilai selain 1 dan 2 dapat mencapai
cabang GameData pada metode 105618; itu belum cukup untuk menerima
`None` sebagai entri sah. Temuan ini belum menentukan kebutuhan
integrasi Arisu atau syarat balasan server.
