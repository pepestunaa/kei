# K-01 · Pemeriksaan katalog lokal

**Keputusan desain lokal, 16 Desember 2026.** Saya memilih pasangan berkas
yang sudah mempunyai keluaran pembanding di instalasi Steam `3557620`,
build `27374523`. Kontrak ini berlaku untuk alat analisis Kei. Belum ada
kontrak permintaan atau balasan server.

## Pemicu dan urutan

Pengguna menjalankan `kei-katalog.exe <direktori Resource>`. Direktori
berasal dari `BlueArchive_Data\StreamingAssets\PUB\Resource`. Seluruh
masukan di bawah ini milik instalasi; tidak ada data pemain, cache profil,
akses jaringan atau penulisan ke instalasi.

1. Baca `Catalog\TableBundles\TableCatalog.{bytes,hash}` dan
   `Catalog\MediaResources\MediaCatalog.{bytes,hash}` sebagai pasangan.
   Hitung **XXH32** dengan seed `0` atas **semua** byte masing-masing `.bytes`.
   Cocokkan dengan angka desimal ASCII `u32` di `.hash` (pada build ini
   diakhiri CRLF). `catalog_Windows` berformat lain dan di luar kontrak.
2. Periksa struktur sampai akhir, termasuk bagian sesudah entri terakhir.
   Gunakan penanda lokasi setiap entri tabel untuk mencari berkas di
   `Preload\TableBundles` atau `GameData\TableBundles`. Periksa keberadaan
   ZIP tanpa mengekstrak isinya. Hitung CRC-32/ISO-HDLC basis data langsung
   dari berkas dalam blok terbatas.
3. Jika semua pemeriksaan lolos, keluarkan ringkasan checksum, jumlah entri
   dan distribusi tabel. Kegagalan menghasilkan status keluar bukan nol,
   tanpa ringkasan sukses. Tidak ada perubahan keadaan persisten.

## Bentuk yang saya amati

**Diamati pada artefak** (B05, A03–A04). Bilangan multibyte dibaca
*little-endian*: byte paling rendah lebih dahulu. Nama anggota di metadata
dan posisi byte saling mendukung; pembatasan pembaca di bawah adalah
**keputusan desain lokal** untuk profil yang telah diuji.

| Urutan | Bentuk pada disk | Pemeriksaan |
|---|---|---|
| Awal | `u8` = 2, lalu `i32` jumlah entri | Jumlah tidak negatif. |
| Setiap teks | `i32` komplemen panjang byte, `i32` panjang karakter, byte teks | Semua contoh ASCII tak kosong; kedua panjang harus cocok, tidak melampaui sisa input. |
| Entri tabel | kunci teks, `u8` = 4, `Name` teks, 8 byte `Crc`, 1 byte `IsPrologue`, `i32` jumlah `Includes` | Kunci = nama berkas tunggal. `1` cocok dengan Preload, `0` dengan GameData. Crc dibaca sebagai `u64` dan harus muat dalam `u32`. |
| `Includes` | `-1` atau sejumlah teks | Empat `.db` memiliki `-1`, flag 1 dan CRC terisi. Semua `.zip` memiliki daftar dan CRC 0. Nilai 0 pada ZIP tidak digunakan sebagai pembanding integritas. |
| Entri media | kunci teks, `u8` = 3, jalur teks, dua bilangan 32 bit | Nilai yang tampak 1–3; semantik keduanya belum ditetapkan. Jalur ini tidak dibuka oleh alat. |
| Akhir kedua berkas | empat byte nol | Jangan melewati bagian ini atau menerima ekor tambahan. Arti semantisnya belum dipastikan. |

Satu contoh: byte `41 19 00 00` pada offset 1 berarti `0x1941` = 6.465.
Entri pertama dimulai di offset 5. `f5 ff ff ff` mewakili `~10`, diikuti
panjang 10 dan kunci `ExcelDB.db`. Di offset 42 ada `75 03 1d 3e 00 00 00 00`
= `1042088821`. Flag 1 mengarahkan pemeriksa ke `Preload\TableBundles`;
`-1` berarti tidak ada daftar yang perlu dibaca. Entri berikut mulai di 55.
Hanya nama teknis dan angka pembanding yang dicatat, tanpa isi tabel.

## Pembanding independen dan kriteria lulus

Saya menggunakan Python 3.12.10, `struct`, `zipfile`, `zlib` 1.3.1 dan
`xxhash` 4.0.2 sebagai alat ukur terpisah sebelum menulis kode Zig.

| Pemeriksaan | Hasil pembanding |
|---|---:|
| `TableCatalog.bytes`, panjang / XXH32 | 1.272.564 / 3410201042 |
| `MediaCatalog.bytes`, panjang / XXH32 | 8.479.045 / 3487696740 |
| Entri tabel / media | 6.465 / 75.966 |
| Preload / GameData | 20 / 6.445 |
| ZIP / jumlah `Includes` | 6.461 / 6.976 |
| CRC `ExcelDB.db` / `LogicEffectDataDBSchema.db` | 1042088821 / 29825750 |
| CRC `LevelSkillDataDBSchema.db` / `SkillVisualEffectDataDBSchema.db` | 1182048458 / `0x42ed276d` |

Saat membandingkan direktori pusat ZIP secara independen, semua 6.461
daftar nama cocok setelah mengambil nama terakhir dari `Includes` dan
menyamakan huruf kecil. Ini memeriksa nama, bukan isi anggota. Pembaca
Zig cukup menghitung daftar dan memastikan berkasnya ada. Hasil lulus
pada build ini harus sama dengan tabel di atas; angka spesifik build
bukan konstanta jawaban di dalam parser.

**Kasus gagal:** pembanding kosong, non-desimal atau meluap; checksum
berbeda; struktur terpotong, panjang, tag atau flag tak dikenal; nama
berkas yang mengandung jalur; ekor tambahan; berkas hilang atau CRC salah.
Uji dengan data sintetis atau direktori sementara. Batas masukan Kei:
16 MiB per katalog, 32 byte per pembanding. Format teks lain,
opsionalitas selain yang teramati, cara klien menangani kerusakan, dan
pengaruhnya pada kewajiban menghubungi server **belum diketahui**.
