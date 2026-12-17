# 11 · Menelusuri katalog Windows dan salinan di profil

## 1. Pertanyaan dan hasil

**Apakah `catalog_Remote` membuktikan klien mengunduh katalog?** Saya
menemukan jalur yang membuat alamat `file://` dari katalog instalasi.
Pembaca lain bisa membuka berkas profil langsung. Nama berkas dan
kesamaan byte belum menentukan jalur yang dipakai sesi 6.

Pada pasangan [B04 dan B12](temuan.md), seluruh **72.746.683 byte**
katalog sama. Kedua berkas `.hash` berbeda: salinan profil memiliki
dua byte tambahan `0D 0A`, yaitu pengembalian kursor dan pindah baris
(CR dan LF). Pembaca teks menghapus keduanya. Saya juga menemukan
penulis yang memakai `WriteLine`. Itu menjelaskan bagaimana perbedaan
ini **bisa** terjadi. Saya belum mengamati siapa yang menulisnya.

Format `CCDB` dan hubungan antartabelnya bisa diperiksa tanpa server.
Saya menetapkan [K-04](kontrak/katalog-windows.md) untuk itu. **U01
tetap terbuka**: katalog aset ini bukan bukti asal `ServerInfoData`.

## 2. Kondisi awal

Saya melanjutkan dari `68fef94` di `D:\coding\Kei`. Aturan kelanjutan
mandiri tercatat di `6015f09`. Pada 17 Desember 2026 saya memeriksa
Steam Windows `3557620`, BuildID dan TargetBuildID `27374523`, manifest
`3683023932222267880`. Tujuh SHA-256 [acuan](bukti/27374523.sha256)
cocok: `GameAssembly.dll`, metadata, `aa/settings.json`, pasangan
`TableCatalog` dan pasangan `catalog_Windows`. Profil Unity terpisah dari
depot. Saya membaca berkasnya tanpa menjalankan game.

Alat: PowerShell 5.1, Python 3.12.10, `pefile` 2024.8.26, Capstone 5.0.7
dan REA 6.7.0. `binary_session` melaporkan tidak ada target terbuka.
Saya memakai ulang identitas [P3](temuan.md#rea) dan cara memetakan
[metode ke instruksi](lampiran.md#panggilan) setelah batas waktu Ghidra
di [bab 02](02-alur-awal.md). Hasil instruksi di bawah berasal dari
DLL dan metadata lokal, bukan dari pembacaan sumber daya PE oleh REA.
Alamat instruksi adalah RVA, jarak dari awal modul.

## 3. Pekerjaan yang dilakukan

1. Saya memeriksa `m_CatalogLocations` Addressables 1.19.19. Kunci
   `AddressablesMainContentCatalog` memakai `ContentCatalogProvider`.
   Dua dependensinya berakhiran `RemoteHash` dan `CacheHash`. Keduanya
   memakai `TextDataProvider` dengan **alamat profil yang sama**.
   Alamat katalog berakhir `catalog_Remote.bytes`. Pengaturan
   `m_DisableCatalogUpdateOnStart=true` hanya mengikat konteks itu.
2. Saya membandingkan seluruh byte, kemudian teks pendamping secara
   terpisah. SHA-256 `.hash` instalasi ada di baris 19 daftar acuan;
   untuk `.hash` profil hasilnya
   `29dd459ad46b7973c7864f400ff0ec12200fd9256e6a56fa64ebfea2cdf6717c`.
3. Saya mengikuti metode pembentuk jalur, pembaca hash, pemanggilan
   melalui antarmuka, penulis dan pembaca biner. Panggilan langsung
   saya cocokkan dengan alamat tujuan. Untuk panggilan tidak langsung
   saya periksa nomor **slot**, yaitu posisi metode dalam tabel fungsi
   milik tipe penerima.
4. Saya menguji bentuk katalog sampai byte terakhir. Untuk menguji
   arti indeks, saya memeriksa juga arah balik: apakah setiap lokasi
   tercantum pada daftar kunci utamanya sendiri?

## 4. Dari bukti ke kode

### A20 · Dua arti lokal

**Diamati pada artefak.** `ResourcePatcher.Initialize` (105700)
memanggil konstruktor `AddressableCatalogStrategy` (105578) di
`0x1633918`, lalu menyimpan objek di `_addressable` (`+0x20`).
Berikut dua kelompok alamat dalam objek itu:

| Field | Asal nilai | Tujuan |
|---|---|---|
| `+0x18`, `+0x20` | `Application.persistentDataPath` di `0x163005a`, literal 22526 dan 22527 | `catalog_Remote.bytes` dan `.hash` di profil |
| `+0x28`, `+0x30` | `Application.platform` → `GetURLRoot` (105588), lalu penggantian akhiran lewat pola 1249 dan pengganti 804 | `RemoteCatalogURL` dan `RemoteCatalogHashURL`. Alamat pertama dapat berupa berkas lokal. |

Untuk `WindowsPlayer=2`, `0x1630298` mengarah ke pembacaan
`MonoSingleton<GameMain>.Instance` (rujukan 612054). Perbandingan
`0x16302cb` menguji `GameMain.UseDownloadAssets` (`+0x20`) terhadap 1.
Pada jalur non-editor [InitGameData](02-alur-awal.md), `0xe166a5`
menulis 1 di sana. Ini dua lokasi kode terpisah; nilai saat pembacaan
belum terukur. `GameMain.SetBasicGameData` juga menulis ke field itu.

- Jika sama dengan 1, `0x16302ea` memilih `catalog_Windows.bytes`.
  `PlatformUtils.GetPath(1, 0, nama)` memakai `StreamingAssets`,
  `PUB/Resource`, `Catalog` dan `Windows`. Di `0x1630300` ada awalan
  `file://`. Angka 1 adalah `PatchGroupType.Catalog`, 0 adalah
  `ResourceType.AssetBundle`. `GetGroupTypePath` mengurangi indeks
  satu kali sebelum memilih nama.
- Cabang lain di `0x1630374` memakai `Application.dataPath` dan
  `/../ServerData/Windows/catalog_Windows.bytes`. Saya tidak menganggap
  keberadaan literal sebagai bukti keberadaan berkas.

### A21 · Pembaca dan penulis `.hash`

`ResourcePatcher.LoadLocalCatalog` (105702) mengambil `_addressable`,
menguji `File.Exists` untuk `+0x20`, kemudian memanggil
`AssetBundleService.LoadLocalHash` di `0x1633ac7` dan menyimpan hasil
ke `+0x38`. Bentuk serupa ada di 105590. `StreamReader.ReadToEnd`
(slot 13) diikuti dua `String.Replace` dengan CR lalu LF dan
`String.Empty`. Operasi ini berlaku di seluruh teks. Pada sampel
keduanya hanya muncul di akhir.

Jalur pembaruan terpisah dari pembacaan tadi:

| Langkah statis | Nilai yang saya ikuti |
|---|---|
| `UpdateAddressableCatalog` → `MoveNext` 105745 | Di `0x1635666` objek `+0x20` diteruskan ke `UpdateCatalog` 105708. Strategi disimpan di `+0x20` milik iterator baru. |
| `MoveNext` 105763, tabel `0xb0b7260` | Keadaan 0 meminta alamat hash (slot 5 `IPatchStrategy`), 1 memeriksa hasil dan menghapus CR/LF dari teks di `0x1635b2b` dan `0x1635b5b`. Hasil disimpan di `+0x38` milik iterator. Keadaan 2 memakai alamat katalog (slot 1). |
| `DownloadTextCoroutineReturnValue` 105794 | Membentuk `Http2DownloadMessage` di `0x1636f64`. Jika `Error` kosong, membaca `DownloadData` lalu `DownloadText` melalui slot 7 dan 6. Rujukan 615288 membentuk hasil tiga bagian. |
| Keadaan 3, `0x1635a65` | Setelah pengujian tanda hasil, `0x1635a90` mengambil teks pembanding dan `0x1635a94` mengambil data dari hasil. Di `0x1635e40` slot 2 antarmuka memanggil `UpdateRemoteCatalog` **si penerima**. Untuk tipe 16029, awal antarmuka 4 + 2 = slot 6, metode 105585. |
| `UpdateRemoteCatalog(remoteHash, bytes)` | Menetapkan hash di memori. Jika larik ada dan panjangnya bukan nol, `0x163052f` memanggil `FileService.Write` 19363 untuk `.bytes`. Di `0x1630545` ada lompatan ke 19362 untuk `.hash`, juga dapat dicapai bila penulisan byte dilewati. |

19362 membuat `StreamWriter` lalu memanggil slot 22 `WriteLine` di
`0x22ac783`. Dua operasi penulisan terpisah menjelaskan mengapa
pemeriksa tidak boleh menyimpulkan kesamaan `.bytes` dari `.hash`.
Saya tidak menyamakan nama kelas pengambil data dengan bukti koneksi.

### A22 dan B15 · Katalog sebagai indeks

`ContentCatalogProvider.Provide` → `InternalOp.Start` →
`DetermineIdToLoad` → `LoadCatalog`. Pada cabang akhiran `.bytes`,
`LoadBinaryCatalog` menguji `ShouldPathUseWebRequest`. Jika salah dan
berkas ada, `0xa98a5d8` memanggil `ContentCatalogData.FromBinaryStream`
(260016). Jika tidak ada, jalur lokal meneruskan nol ke `OnCatalogLoaded`.
Cabang permintaan mempunyai pembaca `FromBinary` (260006) tersendiri.
Pemilihan cabang aktual belum diketahui.

Pada jalur berkas, `BinaryReader` menguji `0x42444343` (byte `CCDB`)
dan versi 1. `ReadString` memanggil `Read7BitEncodedInt`. Setelah
identitas dan data penyedia, `BinReadStringArray` membaca daftar
penyedia dan ID internal. `BinReadBytes` dipanggil empat kali.
`CreateLocator` (260014) memakai blok-blok ini saat membentuk lokasi.

| Posisi panjang, dari nol | Field `ContentCatalogData` | Byte isi | Hasil pembanding |
|---:|---|---:|---|
| 15.098.023 | `m_KeyData` `+0xc0` | 19.306.804 | 353.201 kunci |
| 34.404.831 | `m_BucketData` `+0xc8` | 9.384.012 | 353.201 daftar, 1.639.600 rujukan |
| 43.788.847 | `m_EntryData` `+0xd0` | 7.440.780 | 265.742 lokasi, masing-masing 28 byte sesudah hitungan |
| 51.229.631 | `m_ExtraData` `+0xd8` | 21.413.463 | 27.567 rekaman bertanda 7 |

Contoh: pada posisi 44.560.731, lokasi **27567** menunjuk penyedia
1 dan daftar dependensi **333197**. Daftar pada posisi 39.086.083
menunjuk offset kunci 19.206.784 dan empat lokasi: 9, 27327, 27463,
27324. Semuanya memakai penyedia 0 (`AssetBundleProvider`). Daftar
kunci utama 27567 juga memuat lokasi 27567. Di seluruh katalog ada
**27.375 daftar dependensi berbeda** yang merujuk 27.455 lokasi
penyedia 0. Itu berbeda dari jumlah seluruh lokasi penyedia 0.

## 5. Kesalahan dan koreksi

- Membaca setiap empat byte sebagai bilangan menghasilkan nilai besar
  sejak byte kelima. Ternyata versi hanya satu byte, kemudian panjang
  teks 30 di posisi 5. Pada posisi 36, `9b 02` berarti
  `27 + 2 × 128 = 283` byte. Dengan pembacaan ini saya mencapai ujung
  keempat blok, 692 tipe, nol awalan dan akhir berkas secara tepat.
- Teks 32 digit heksadesimal membuat saya menguji MD5 langsung atas
  seluruh `.bytes`. Hasilnya berbeda. Saya juga tidak menemukan nilai
  pembanding sebagai teks atau 16 byte dalam urutan heksadesimal itu.
  `Hash128.Compute` yang terlihat di `DetermineIdToLoad` menerima
  hasil transformasi ID di register `r13`; itu bukan bukti perhitungan
  atas isi katalog. Saya memperlakukan nilai tersebut sebagai penanda.
- Pencarian panggilan langsung melewatkan penulis. Setelah memeriksa
  antarmuka strategi, saya mendapatkan kandidat lewat slot 2. Hubungan
  ini bersyarat pada tipe yang dikirim oleh pemanggil.

## 6. Verifikasi dan cara mengulang

Setelah [mencocokkan build](01-identifikasi-klien.md), gunakan
[pemeriksa instruksi](lampiran.md#pembaca-katalog-windows) dan
[pembanding struktur](lampiran.md#pasangan-ccdb). Saya mendapat
`jalur, slot, penulis dan pembaca cocok` serta hitungan pada tabel
di atas. Pembanding memakai Python dan `struct`, tidak memakai kode
Kei. Untuk profil berbeda, periksa dulu perbandingan mentah, baru
posisi struktur pertama yang berbeda. Jangan memindahkan offset ke
build lain tanpa pemeriksaan ulang.

## 7. Batas kesimpulan

**Diamati pada artefak:** hubungan field, panggilan, format dan
kesamaan dua salinan saat diperiksa. **Dugaan:** `WriteLine` adalah
asal CRLF sesi 6. **Belum diketahui:** nilai flag pada waktu pemilihan,
alamat setelah transformasi, sumber aktual byte, rumus `.hash` dan
kebijakan jika salah satu berkas berubah. Pembanding yang membedakan
sumber harus mengaitkan pilihan jalur dengan pembacaan dan penulisan
dalam sesi yang sama. Pemeriksaan format tidak membutuhkan Arisu.
