# 17 · Dari ID katalog ke ukuran bundle Windows

## 1. Pertanyaan dan hasil

**Semua 27.567 lokasi bundle pada B15 punya pasangan nama dan ukuran
di instalasi.** Saya menghitung 243 di Preload dan 27.324 di GameData,
total 17.824.373.034 byte. Bundle adalah berkas yang dapat memuat
beberapa aset. Ukuran fisik yang cocok belum menunjukkan bahwa klien
memilih berkas ini saat berjalan atau perlu mengunduh sejumlah byte itu.

## 2. Kondisi awal

Saya melanjutkan [bab 11](11-katalog-windows.md) dan [K-04](kontrak/katalog-windows.md)
di `D:\coding\Kei` setelah `e452476`. Windows x64, PowerShell 5.1,
Python 3.12.10, `pefile` 2024.8.26, Capstone 5.0.7. App ID `3557620`,
build `27374523`, [19 SHA-256](bukti/27374523.sha256) cocok. REA 6.7.0
tidak memiliki target terbuka. Saya memakai identitas [P3](temuan.md#rea)
dan memeriksa instruksi DLL dengan metadata IL2CPP 31, sesuai batas
analisis Ghidra [bab 01](01-identifikasi-klien.md).

## 3. Pekerjaan yang dilakukan

1. Saya mendaftar berkas dan ukurannya dengan `os.scandir` di
   `PUB/Resource/{Preload,GameData}/Windows`. Saya mempertahankan
   ejaan nama yang dikembalikan direktori.
2. Saya memilih lokasi dengan penyedia 0, lalu mengikuti **indeks ID**
   pada tiap rekaman. Penyedia 1 menunjuk aset; menambahkannya akan
   mencampur aset dengan berkas. Saya juga tidak membatasi pemeriksaan
   pada 27.455 lokasi yang muncul di daftar dependensi B15.
3. Saya membaca rekaman tambahan di posisi yang ditunjuk lokasi.
   Tag 7 disusul nama assembly `Unity.ResourceManager`, nama tipe
   `AssetBundleRequestOptions` dan JSON UTF-16LE. Saya membandingkan
   `m_BundleSize` dengan ukuran fisik pasangan yang ditemukan, lalu
   mengeluarkan pasangan itu dari inventaris agar duplikasi terdeteksi.

## 4. Dari bukti ke kode

### A29 · Dua nama akar

**Diamati pada artefak.** `ContentCatalogData.CreateLocator` 260014
memanggil `ExpandInternalId` di RVA `0xa98ff38` dan `ResolveInternalId`
di `0xa98ff60`. Dari 259549 ada lompatan ke 259683. Dua titik panggilan
di sana mengarah ke `EvaluateString` 260067. Saya menemukan pembatas
`0x7b` dan `0x7d` (`{` dan `}`) serta rujukan 260066 `EvaluateProperty`.
Metode itu memanggil `Type.GetProperty` di `0xa992988`.

| Awal ID sebelum `\` | Pembaca properti `PlatformUtils` | Nama grup |
|---|---|---|
| `{PlatformUtils.AddressableLoadPath}` | 26295, `0x2474700` | `+0x10`, field 16037 `GameDataGroupName` |
| `{PlatformUtils.AddressablePreLoadPath}` | 26296, `0x2474810` | `+8`, field 16036 `PreloadGroupName` |

Keduanya memanggil `get_streamingAssetsPath` dan `Path.Combine` dengan
`PUB/Resource`. `String.Concat` menerima hasil, `/`, nama grup dan
`/Windows`. Saya menghubungkan field grup dengan literal melalui
[A27](15-jalur-media.md#4-dari-bukti-ke-kode). Saya belum mengamati
pemanggilan properti lewat refleksi, yaitu pencarian anggota berdasarkan nama.

### A30 · Arti ukuran

Di `0xa98feb2` ada panggilan ke `ReadObjectFromByteArray` 259957.
Di dalamnya saya menemukan `Encoding.get_Unicode`, `Assembly.Load`,
panggilan tidak langsung, lalu `JsonUtility.FromJson` 271331 di
`0xa98923b`. Tipe 38282 menyimpan `m_BundleSize` sebagai `Int64`
(153064, `+0x40`) dan `m_Crc` sebagai `UInt32` (153057, `+0x18`).
Pembaca 261163 dan 261175 cocok dengan kedua offset ini.

`ComputeSize` 261172 juga membaca `+0x40` di `0xac5fbb3`, tetapi
memiliki cabang lain. Di `0xac5fb11` nilai hasil disiapkan nol.
Bila `StartsWith("http")` salah, `0xac5fb20` menuju `0xac5fbd7`
tanpa mengambil ukuran itu. Saya membandingkan nilai pada disk,
tanpa meniru perhitungan unduhan.

### B18 · Contoh dua lokasi

Daftar dependensi 333197 pada [B15](11-katalog-windows.md#4-dari-bukti-ke-kode)
mencakup lokasi 9 dan 27324. Keduanya memiliki ID dengan indeks sama
dengan nomor lokasinya pada contoh ini.

| Indeks ID | Grup | Posisi relatif di blok tambahan | `m_BundleSize` | Ukuran di disk |
|---:|---|---:|---:|---:|
| 9 | GameData | 7.057 | 45.274 | 45.274 |
| 27324 | Preload | 21.223.030 | 98.322 | 98.322 |

## 5. Kesalahan dan koreksi

Pemisahan dengan `/` menghasilkan satu awalan kosong untuk semua ID.
Di dalam ID ternyata ada `\`. Pola awal untuk nama dengan huruf,
angka, garis bawah, tanda hubung dan akhiran angka menolak 141 berkas.
Saya menemukan 134 nama dengan titik sebelum ekstensi dan tujuh
dengan apostrof. Saya membandingkan keseluruhan nama. Semua opsi
memuat `m_Crc=0` dan `m_Hash=""`. Saya tidak menafsirkan angka di
ujung nama sebagai CRC.

## 6. Verifikasi dan cara mengulang

Setelah [memeriksa build](01-identifikasi-klien.md), jalankan
[pemeriksa instruksi](lampiran.md#pembaca-katalog-windows) lalu
[pembanding B18](lampiran.md#ukuran-bundle-windows). Hasil saya:

```text
akar Windows dan field ukuran cocok
9 GameData 7057 45274
27324 Preload 21223030 98322
{'GameData': 27324, 'Preload': 243} {'GameData': 17609692803, 'Preload': 214680231} 17824373034 141
```

Inventaris habis dan setiap ukuran cocok. `KeyError` pada `pop`
berarti nama tidak tersedia dalam grup itu atau sudah terpakai.

## 7. Batas kesimpulan

[K-07](kontrak/bundle-windows.md) dapat menguji hubungan ini secara
luring tanpa profil. Dua isi berbeda bisa sama panjang. Saya belum
menentukan keutuhan isi, alamat sesudah transformasi saat dijalankan,
asal katalog sesi 6 atau kebutuhan balasan server. U01 tetap terbuka.
