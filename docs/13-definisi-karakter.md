# 13 · Dari `Includes` sampai `CharacterDB.Level`

## 1. Pertanyaan dan hasil

**Apakah ada definisi karakter yang dapat saya ikuti dari katalog
hingga pemakai di klien?** Ya. Nama yang dibentuk untuk tipe
`DefaultCharacterExcelTable` cocok dengan satu rujukan di `Excel.zip`.
Pada jalur pemrosesan `DefaultSettingData`, kode memakai `CharacterId`
untuk mencari definisi karakter. Jika pencarian berhasil, ada jalur
yang meneruskan `Level` dari baris ke `CharacterDB.Level`.

Saya memeriksa rangkaian ini **pada artefak**. Saya tidak mengetahui
isi baris atau apakah objek tersebut terdaftar pada sesi 6. Daftar
karakter bawaan di memori belum membuktikan kepemilikan Student pada
akun. Kesimpulan yang bisa diuji sekarang adalah hubungan nama katalog
dengan direktori ZIP, yang saya jadikan [K-05](kontrak/anggota-tabel.md).

## 2. Kondisi awal

Saya melanjutkan dari `26ebd96` di `D:\coding\Kei`, Steam Windows
`3557620`, build `27374523`. Saya memakai Python 3.12.10, `pefile`
2024.8.26, Capstone 5.0.7 dan `zipfile` dari PowerShell 5.1.
SHA-256 DLL, metadata IL2CPP 31 dan katalog tabel sudah cocok pada
[bab 11](11-katalog-windows.md). Saya mencocokkan juga SHA-256
`Preload\TableBundles\Excel.zip` dengan [Z1–Z3](temuan.md#rea).
Inventaris REA 6.7.0 itu mengukur direktori pusat, bagian arsip yang
mendaftar nama, ukuran dan posisi anggota. Instruksi berikut berasal
dari pembacaan DLL secara terpisah. Alamat merupakan RVA.

## 3. Pekerjaan yang dilakukan

1. Saya membaca `TableCatalog.bytes` mulai dari hitungan, bukan
   mencari teks lepas. Entri nomor 4 dari nol mulai di posisi 311.
   Nama `Excel.zip`, `IsPrologue=1`, `Crc=0`, jumlah `Includes=64`.
   Anggota nomor 25 memiliki panjang `-53, 52` di posisi 1802.
   Teks mulai di 1810: `rawdata/table/excel/defaultcharacterexceltable.bytes`.
2. Saya mengambil bagian setelah garis miring terakhir. Direktori
   pusat memuat nama tersebut sekali, juga pada indeks 25. Posisi
   header lokal 14.039.807, ukuran tertera 344 byte, ukuran terkompresi
   361, metode 8, flag 9, CRC anggota `927eaed5`. CRC anggota adalah
   catatan ZIP, berbeda dari nol pada entri katalog. Saya belum
   memeriksa CRC isi anggota.
3. Saya mengikuti dua arah: dari `Includes` ke peta nama arsip, dan
   dari tipe yang diminta ke pembentukan kunci. Saya cocokkan token
   metode, argumen tipe dan alamat pemanggil sebelum menghubungkannya.
4. Saya periksa semua 6.461 direktori pusat secara terpisah. **B16:**
   16 ZIP Preload memuat 84 nama dan 6.445 ZIP GameData memuat 6.892.
   Seluruh 6.976 nama akhir unik, ASCII huruf kecil, sama dengan
   katalog. Urutan juga cocok di sampel ini. Direktori terbesar 22.749
   byte, paling banyak 325 anggota per ZIP. Tidak ada komentar arsip
   atau anggota maupun field tambahan di direktori pusat. Seluruh
   anggota memakai metode 8 dan flag 9.

## 4. Dari bukti ke kode

### A23 · Dua jalan menuju anggota

`PatchForPrologue.MoveNext` 61693 memanggil
`MapTableRawdataPathToBundleName` di `0xe4c20d` dan `0xe611db`.
Jika `_table` ada, `0x1634277` menuju `TablePatchStrategy` 105650.
Saya mengikuti `LocalCatalog` (`+0x48`) → `Table` (`+0x10`) →
`TableBundle.Includes` (`+0x28`). Di `0x1632880` dan `0x1632884`
kode mengambil anggota sebagai kunci dan `Name` (`+0x10`) sebagai
nilai. Rujukan 122180 memilih `Add` untuk dua string. Untuk contoh
di atas peta seharusnya berisi jalur lengkap → `Excel.zip`.

Di sisi peminta, `LoadTableFromAsset<T>` membentuk
`RawData/Table/Excel/` + nama tipe. Literal `.bytes` diteruskan ke
`TableService.LoadBytes` 26267 di `0x3a1cf06`. `TableLoader.ReadBinary`
105570 memakai slot 1 `ILogicDataReader`. `InitializeTableReader`
105567 menguji `PatchOption.UseTable` di `0x162f9e1`. Pada cabang
bernilai 1 penerimanya `BundleLogicDataReader` (tipe 15996), slot
4 + 1 → 105408. Alternatifnya `RawFileLogicDataReader`. Untuk pembaca
bundle, penggabungan ekstensi dan `String.ToLower` di `0x1629806`
menghasilkan kunci yang cocok dengan B16 pada contoh ASCII ini.

| Cabang 105410 | Yang saya periksa |
|---|---|
| Nama akhir ditemukan di cache | `BuildCache` 105405 merujuk `Excel.zip` lalu 105407. `File.OpenRead` dan `ZipInputStream.GetNextEntry` mendahului pengisian cache. `Path.GetFileName` di `0x1629969`, kemudian `TryGetValue` di `0x162998c`. Jalur berhasil dapat langsung mengembalikan byte. |
| Pencarian cache meleset | `0x16299a4` menuju 105411. Metode 105651 atau 105713 mencari jalur lengkap di `_bundleMap` (`+0x60`). Setelah pemeriksaan berkas, `0x16299d1` membuka ZIP. `0x1629a8f` mengambil anggota, `0x1629aab`–`0x1629ab9` membandingkan nama dan `0x1629b36` memanggil pembaca lewat slot 34. |

`GetFilePath` 105648 menguji `UseDownloadAssets` juga. Pada jalur
bernilai 1, kode mencoba akar Preload `+0x50`, kemudian akar GameData
`+0x58` bila berkas tidak ada. Ini menjelaskan mengapa saya membedakan
flag katalog untuk pemeriksaan disk dari urutan pencarian di klien.

### A24 · Mengapa nama itu cocok dengan pembaca

Metode generik memiliki parameter tipe `T`. Nama metode saja belum
memberi tahu tabel apa yang dibaca. Untuk empat metode berikut saya
memeriksa spesialisasi, yaitu metode dengan `T` tertentu. Daftar
argumen 11301 menunjuk tipe 10077 `FlatData.DefaultCharacterExcelTable`.

| Metode | Spesialisasi | Baris pemetaan | RVA kode |
|---|---:|---:|---|
| 109233 `LoadTableFromAsset` | 562540 | 545570 | `0x3a1ce20` |
| 109285 `AddTable` | 562648 | 545666 | `0x3a25780` |
| 109286 `ParseFlatData` | 562762 | 545776 | `0x3a312a0` |
| 109287 `GetTable` | 562700 | 545717 | `0x3a29610` |

`DefaultSettingData.LoadAllTablesFromAsset` 113804 memuat 562540 di
`0x1b0f3d4` dan memanggil kode baris pertama di `0x1b0f3de`.
Setelah `LoadBytes`, saya menemukan panggilan transformasi 117292
di `0x3a1cf47`. Saya tidak menganggap byte tersimpan sebagai masukan
langsung FlatBuffers. Di `0x3a1cf77` dan `0x3a257ea` panggilan tidak
langsung memakai konteks generik IL2CPP. Entri 2781 dan 2823 modul
`BlueArchive.dll` menunjuk 562623 dan 562739, yaitu `AddTable` dan
`ParseFlatData` dengan parameter tipe yang masih terbuka.

`ParseFlatData` membuat `ByteBuffer`, lalu mencari metode bernama
`GetRootAs` + nama tipe dengan satu parameter `ByteBuffer`. Ini
refleksi, yakni pemilihan metode berdasarkan nama dan tipe saat
program berjalan. Kandidatnya 65006, bukan 65007 yang memerlukan
dua parameter. Panggilan `MethodBase.Invoke` di `0x3a314b5` belum
membuktikan bahwa refleksi berhasil. `AddTable` dan `GetTable`
memakai spesialisasi kamus yang sama, 3398.

### A25 · Menelusuri `Level`

`DefaultSettingData.DataPreprocessing` 113795 memakai 562700, membaca
`DataListLength`, lalu `DataList` dan mengambil baris 10078
`DefaultCharacterExcel`. `get_CharacterId` (`Int64`) di `0x1b0db7f`
memasok `TryGetCharacterData` di `0x1b0db99`. Hasil salah bercabang
ke `0x1b0da60`, melewati pembacaan level di bawah ini.

| Alamat | Perpindahan `Level` (`Int32`) pada jalur berhasil |
|---|---|
| `0x1b0dbcc` → `0x1b0dbd1` | Hasil 65031 di `eax` disimpan sementara di `rsp+0x84`. |
| `0x1b0dcae` → `0x1b0dcbb` | `r8d` membawa nilai ke parameter `level` 51444 milik `CharacterDBFactory.Create` 85312. |
| `0x11997b0` → `0x11998a6` → `0x11998a9` | Nilai melewati `esi` ke `r9d`, parameter `level` 51457 milik 85313. |
| `0x1199ba0` → `0x1199cba` → `0x1199cbe` | Nilai sementara `rsp+0x44` kembali ke `eax`, lalu masuk ke `CharacterDB.Level` 60789 di `+0x24`. |

Jika hasil pabrik ada, jalurnya menambahkan objek ke `defaultCharacters`
(`+0x18`). `ValidateExcel` mengambil tabel yang sama, membandingkan
panjangnya dengan jumlah objek di `0x1b0e0e1`, lalu dapat menuju
`DataValidator.WriteErrorLog` di `0x1b0e2af`. Ini pemeriksaan jumlah
bawaan, bukan rumus peningkatan level pemain.

## 5. Kesalahan dan koreksi

Pencarian `call` dan `jmp` langsung melewatkan `jne` di `0x1634277`.
Pemeriksa pertama juga berhenti pada `0x1629f4b`: tujuan 105713
benar, bentuknya `jmp`, sedangkan cabang ke 105651 memakai `call`.
Saya membetulkan jenis instruksi dan menguji kembali keduanya.

Saya sempat hendak memakai kecocokan nama akhir sebagai bukti satu
jalur tunggal. Pemeriksaan cache memperlihatkan bahwa pencarian dapat
berhenti sebelum peta jalur lengkap dipakai. Karena itu K-05 menolak
nama akhir ambigu dan tidak mencoba menebak pilihan klien.

## 6. Verifikasi dan cara mengulang

Ulangi [pembanding nama ZIP](lampiran.md#katalog) dan blok
[pemeriksa instruksi](lampiran.md#pembaca-katalog-windows) setelah
[memeriksa build](01-identifikasi-klien.md). Baris kedua hasil
pemeriksa instruksi saya: `nama, pembaca, CharacterId dan Level cocok`.
Pemeriksaan mencakup indeks 25, spesialisasi, slot, penyalinan nilai
dan pencarian terbatas atas tugas pemuatan. Untuk mengulang hitungan
B16, jalankan [pembanding direktori pusat](lampiran.md#direktori-tabel).

## 7. Batas kesimpulan

`GameDataInitializer.GetTableDatas` 109149 mempunyai 116 rujukan
`CreateLoadTask` dan enam `CreateLoadDataFromAssetTask` pada instruksi
yang diperiksa. Saya tidak menemukan tipe 17176 `DefaultSettingData`
sebagai argumen langsung di sana. Rujukan 617747 di `EchelonDBCreate`
113785 mengambil objek tersebut melalui `DataManager.Get`, tetapi
tidak menjelaskan pendaftarannya. Slot 9 dan 6 cocok dengan 113804
dan 113795 jika penerimanya benar-benar tipe itu.

Saya masih membutuhkan bukti penerima aktual dan contoh baris
pembanding untuk menguji isi definisi. Saya belum mengamati pemuatan
saat startup, nilai level ataupun daftar Student pemain. Ini tidak
mengubah status U01 atau keputusan integrasi Arisu.
