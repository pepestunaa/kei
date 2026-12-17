# Daftar temuan Kei

## Steam 3557620 · build 27374523 · 16–17 Desember 2026

ID B, A, R, K, U dan T adalah nomor catatan Kei. ID `ev_` berasal dari
REA. **Diamati pada artefak** mencakup struktur berkas dan panggilan
statis. **Diamati saat dijalankan** di sini hanya berlaku pada program
yang disebut, tidak otomatis berlaku pada game. Satu catatan dapat
memunculkan dugaan terpisah. Perubahan build memerlukan tabel baru.

| ID | Pernyataan dan sumber | Status | Batas, keputusan dan rujukan |
|---|---|---|---|
| B01 | `appmanifest_3557620.acf:3,8,13,21,27–30` → depot `3557621`, manifest `3683023932222267880`. SHA-1 isi cocok 19/19. | Diamati pada artefak | Subset berkas, bukan seluruh instalasi. [SHA-256](bukti/27374523.sha256), [uji depot](lampiran.md#depot). |
| B02 | EXE dan dua DLL PE32+ x64, ekspor IL2CPP, metadata versi 31, Unity `2021.3.56f2` (offset 48), `1.96.485453` (offset 4644). | Diamati pada artefak | Versi aplikasi adalah string lokal. [Identitas](01-identifikasi-klien.md), REA P1–P3. |
| B03 | `LocalConfig.json` dan `LastConnectSaveData` menyimpan `asia`. Tidak ada dua log Unity standar di akar profil. | Diamati pada artefak | Region terakhir, bukan region wajib atau pengukuran sesi. [Batas profil](01-identifikasi-klien.md). |
| B04 | `aa/settings.json` menunjuk ke dua path persisten. SHA-256 `catalog_Remote.bytes` = SHA-256 `catalog_Windows.bytes`. | Diamati pada artefak | Tidak membuktikan asal, waktu baca, atau transaksi. [Bab 01](01-identifikasi-klien.md). |
| B05 | `Catalog/TableBundles` dan `Catalog/MediaResources`: XXH32 seed 0 cocok 2/2. Empat CRC cocok; 6.976 nama dalam 6.461 ZIP cocok dengan daftar katalog. | Diamati pada artefak | Korelasi dua berkas bukan bukti algoritma jaringan. [Pembanding](lampiran.md#katalog), [K-01](kontrak/katalog-lokal.md), REA Z1–Z3. |
| B06 | `level0:35` → skrip 1299 `UILogoVideoPlayer`. `level1:178,175` → 2322 `Persistent`, 6738 `GameMain`. Objek aktif, `GameMain` anak `Persistent`. | Diamati pada artefak | Satu [berkas tambahan](01-identifikasi-klien.md) cocok dengan depot. [Uji scene](lampiran.md#scene) memeriksa tautan dan status di disk, bukan urutan `Awake`. |
| B07 | `LocalizeCodeInBuildDBSchema` di profil: 82 kunci unik. XXH32 tanpa tanda, seed 0: 33 dari 29.309 literal cocok, termasuk 26377, 26378, 26379, 22383. | Diamati pada artefak | REA L1–L2 hanya skema dan sampel. [Hitungan mandiri](lampiran.md#kunci-popup) pada satu cache; asal build cache tidak terjamin. |
| B08 | `content_log.txt:6533` → empat sesi. Pasangan terakhir `6617–6618` cocok dengan proses utama `gameprocess_log.txt:9364,9376` dan pelepasan aplikasi `9377`. | Diamati pada artefak · log Steam | [Pembanding tiga log](lampiran.md#sesi-steam). Konsol `11558` milik proses pendamping. Kode keluar 0 bukan bukti login. |
| B09 | Empat waktu modifikasi di profil berada dalam sesi keempat; `Player.log` dan `Player-prev.log` tidak ditemukan saat diperiksa. | Diamati pada artefak | [Waktu dan cakupan pencarian](07-jejak-startup.md). Tidak menetapkan waktu baca atau keadaan cache di awal sesi. |
| B10 | Dua sesi tambahan pada 16 Desember. Hanya sesi keenam memakai `-logFile` di antara keduanya. `gameprocess_log.txt:9406,9412`, pelepasan aplikasi di 9413. | Diamati pada artefak · log Steam | [Enam pasangan](lampiran.md#sesi-steam). B08 adalah acuan sebelum percobaan. |
| B11 | `startup-01.log:238–254` (LF) memperlihatkan pembentukan `GetCountry`, lalu galat SDK `-2`. Baris 256–264 memperlihatkan `GetAppDetails`. Pengguna mencapai lobi dengan cache dipertahankan. | Diamati saat dijalankan · log klien dan pengguna | [Bab 08](08-sesi-diagnostik.md): SHA-256, baris, waktu dan pemeriksa. Lobi dilaporkan pengguna. Belum ada nilai negara akhir, hasil grup atau transaksi informasi server. |
| B12 | Profil sesi 6: `LastConnectSaveData` dan konfigurasi lokal sepakat pada pilihan server dan region `asia`. Katalog cocok dengan instalasi. `Library` versi 3 berisi nol entri dan `HTTPCache` kosong. | Diamati pada artefak | [Profil sesudah sesi](lampiran.md#profil-sesi-keenam). Waktu modifikasi bukan jejak baca atau identitas penulis. |
| B13 | `Crash!!!` baris LF 290, salinan log identik, dump `MDMP` dan dua kejadian Windows ID 1000 terkait proses utama pada akhir sesi 6. Kode keluar utama `0xc000041d`. | Diamati saat dijalankan · Windows dan Steam | [Pemeriksaan ID dan offset](lampiran.md#akhir-proses). Pengguna memilih keluar normal. Penyebab galat belum diketahui. |
| B14 | Dua konfigurasi sesudah sesi 6: 8 kunci teks bersama, 3 nilai berbeda. `LastServer` dan `LastRegion` kosong di berkas global, terisi di berkas lokal. | Diamati pada artefak | [Perbandingan tanpa mencetak nilai](09-konfigurasi-startup.md#6-verifikasi-dan-cara-mengulang). Tidak ada contoh kunci khusus global pada tiga tabel ini. |
| B15 | Dua CCDB versi 1 identik: 353.201 kunci, 265.742 lokasi dan 1.639.600 rujukan. Hanya `.hash` profil berakhir CRLF. | Diamati pada artefak | [Pembanding struktur](lampiran.md#pasangan-ccdb). 27.375 daftar dependensi berbeda, 27.455 lokasi tujuan. Rumus `.hash` belum diketahui. |
| B16 | `Excel.zip` entri 4, `Includes` nomor 25 cocok dengan nama yang dibentuk dari `DefaultCharacterExcelTable`. Total 84 anggota Preload dan 6.892 GameData, semua nama akhir unik. | Diamati pada artefak | [Direktori pusat](lampiran.md#direktori-tabel), [contoh](13-definisi-karakter.md), Z1–Z3. CRC anggota hanya nilai yang tertera. |
| B17 | Katalog media: 75.966 kunci unik, 505 jalur langsung dan 75.461 kecocokan nama induk dengan 1.180 `.molru`. Delapan berkas sisa mempunyai pasangan dengan SHA-256 sama. | Diamati pada artefak | [Pengukuran Python](lampiran.md#jalur-katalog-media) dan [tiga hash tambahan](15-jalur-media.md#2-kondisi-awal). Isi paket belum diperiksa. |
| B18 | 243 bundle Preload dan 27.324 GameData cocok berdasarkan grup, nama dan ukuran. Total 17.824.373.034 byte. | Diamati pada artefak | [Pengukuran Python](lampiran.md#ukuran-bundle-windows). Isi belum diperiksa. |
| B19 | Tiga JSON riwayat: 30 posisi, 19 kosong, 11 terisi. `ApcUniqueIds` absen satu kali dan `null` sepuluh kali. | Diamati pada artefak | [Pembanding](lampiran.md#riwayat-preset-lokal). Build penulis belum diketahui. |
| B20 | Dua kunci fokus Base, nol Extension. Satu kunci pengurutan tersimpan, berbeda dari jenis aktif. | Diamati pada artefak | [Pembanding](28-fokus-tim.md#6-verifikasi-dan-cara-mengulang). Satu berkas per jenis, penulis belum diketahui. |
| A01 | EXE `entry` → `__scrt_common_main_seh` → `UnityMain`. | Diamati pada artefak | Lintas modul berhenti di perantara impor. [Bab 02](02-alur-awal.md), REA E1–E6. |
| A02 | `GameConfig.Load` (`0x229eb90`) merujuk dua nama JSON, memeriksa path dan memiliki jalur pembacaan teks. | Diamati pada artefak | [Jejak awal](02-alur-awal.md). A18–A19 memperjelas penggabungan dan cabang nilai bawaan. |
| A03 | `ResourcePatcher.LoadLocalCatalog` → `TablePatchStrategy.LoadLocalCatalog` → pembantu → `UnityFileHelper.LoadBytes`. | Diamati pada artefak | Waktu relatif terhadap jaringan belum diketahui. [Panggilan](lampiran.md#panggilan), [pembaca](../src/catalog.zig). |
| A04 | `TableBundle` memuat `Name`, `Crc`, `IsPrologue`, `Includes`. `Deserialize` memanggil `MemoryPackReader`. `TableBundleCRC` memanggil `CRCService.Compute`. | Diamati pada artefak | Profil K-01 terbatas; lihat [kode](../src/catalog.zig) dan [tes](../src/main.zig). |
| A05 | `InitGameData.MoveNext` menguji `Data` di `0xe16988`. Kosong → jalur `0xe16b14` menuju iterator unduhan, keadaan 1 dan pemeriksaan ulang. Terisi → pemilihan menurut flag `+0x28`. | Diamati pada artefak | `InitApp` menulis nol; cabang itu meneruskan `DefaultConnectionGroup` ke `SetLastServer`. [Diagram](02-alur-awal.md). |
| A06 | Tipe 9765, field 43138 `+0x18` cocok dengan `get_Data` dan `set_Data`. Tipe nilainya `ServerInfoData` (9760). `PreCheckForEnterGame` juga menguji isi `DefaultConnectionGroup`. | Diamati pada artefak | Koreksi dugaan awal tentang identitas slot. [Pembanding](lampiran.md#tipe-dan-cabang). `LastServer` di disk belum membuktikan ketersediaan objek. |
| A07 | `Persistent.GameStart` memanggil `InitApp` di `0x24a23e8`. Rujukan `OpenAsync` 630078 dan 629818 mengikat video judul dan `UIPatchDownload`; 26793 meneruskan `isFirstInstall=true`. | Diamati pada artefak | [Bab 06](06-pemicu-dan-region.md). Flag milik pemanggil ini; waktu callback dan riwayat instalasi belum diketahui. |
| A08 | Slot 100 `NPAccountSteam` menunjuk 189412 milik `NPAccountWindow`. Callback negara menguji `NXPResult.errorCode`. Cabang bukan nol dapat memakai locale; `OnLocatedCountryResponded` memilih video lokal. | Diamati pada artefak | [Slot dan panggilan](06-pemicu-dan-region.md). B11 mengonfirmasi konstruktor dan galat SDK, belum objek penerima, pilihan video atau negara akhir. |
| A09 | `OnRequestFinished`: `Finished=3` → `0x1007d7b`, pemeriksaan 200–299 atau 304. Rujukan 622508 dan 622505 memilih `ServerInfoData` dan `ServerInfoConnectionGroupData[]`. | Diamati pada artefak | [Tabel dan tipe](lampiran.md#tipe-dan-cabang). `completed`, status HTTP dan hasil pembacaan teks adalah tiga hal berbeda. |
| A10 | String dari `PlatformUtils` → kandidat GET → pembacaan teks → `Data`, atau jalur galat dengan pengosongan hasil. | Dugaan | [Jejak instruksi](02-alur-awal.md) menghubungkan blok secara statis. Belum ada satu eksekusi lengkap, URL aktual, syarat field atau contoh respons. |
| A11 | `ShowDownloadFailedPopup` dan `ShowServerConfigNotReceivedErrorPopup` merujuk literal 26378, berbeda dari 26377 untuk jaringan. | Diamati pada artefak | [Cabang UI](02-alur-awal.md) dan B07. Kunci pesan dasar tidak mengidentifikasi penyebab tunggal. |
| A12 | `UnityPlayer.dll:0x560e20` merujuk `logfile` dan `nolog`. `Persistent.Awake` → `FilterLog` dengan dua jalur `File.Delete` untuk nama log standar. | Diamati pada artefak | [Pemeriksaan instruksi](lampiran.md#pencatatan-unity). B10–B11 mengonfirmasi berkas pilihan, belum penghapusan aktual log standar. |
| A13 | `FilterLog` memberi 4 (`Exception`) ke `ILogger` slot 2. Untuk `Logger`, slot 6 menulis `+0x1c` dan `Log` dapat melewati pesan biasa. `HandleException` (71520) juga menyaring jenis selain 4. | Diamati pada artefak | [Pembanding](lampiran.md#pembanding-sesi-keenam). Penjelasan untuk jeda log masih dugaan. |
| A14 | Callback 189674 mencetak hasil sebelum jalur pemulihan. Callback 187258 menguji `OK=200` dan `Completed=1`, lalu `Load` dan `ToString` untuk rincian Steam. | Diamati pada artefak | [Dua callback SDK](08-sesi-diagnostik.md). Kedua `{}` pada B11 tidak menetapkan isi mentah balasan. |
| A15 | `InitializeToy` membaca `CachedLocatedCountry`. Jalur klik ke `StartLogin` memakai `RetLogin.COUNTRY`. Tabel `0xb0bc640` memetakan 49 dari 249 indeks ke `asia`, termasuk indeks cadangan 66. | Diamati pada artefak | [Pemeriksaan tabel](lampiran.md#pembanding-sesi-keenam). B12 tidak menentukan negara atau jalur yang dipilih. |
| A16 | `AccountAuthStart` → `LastConnectSaveData.Update` → pencarian grup → penyimpanan bila grup dan repositori tersedia. `SetDefaultData` juga merujuk 613190. | Diamati pada artefak | [Penulis dan syarat grup](08-sesi-diagnostik.md). Waktu B12 tidak membuktikan alur ini dijalankan. |
| A17 | `Http2DownloadMessage.Init` menyetel `DisableCache` ke 1. `SendRequest`, jalur 304 dan `TryStoreInCache` memiliki pemeriksaan yang dapat melewati pemakaian cache BestHTTP. | Diamati pada artefak | [Jejak nilai](02-alur-awal.md#cache-http-pada-jalur-unduhan), [uji](lampiran.md#pembanding-sesi-keenam). Tidak membuktikan pengiriman, asal `Data` atau nilai flag saat berjalan. |
| A18 | Bila dua objek konfigurasi dimuat, `GameConfig.Load` menulis isi tabel lokal per kunci ke objek global di memori. Jika `File.Exists` lokal salah, `LoadOrDefault` menuju nilai bawaan dan penyimpanan keduanya. | Diamati pada artefak | [Cabang pembacaan](09-konfigurasi-startup.md), [instruksi](lampiran.md#pembanding-sesi-keenam). B14 tidak mengungkap cabang yang ditempuh pada sesi 6. |
| A19 | `FindLastServer` membaca tabel di memori. `InitGameData` dapat mengganti pilihan. `GameMain.OnDestroy` dan `LoginTask.OnLoginFinish` memiliki panggilan ke `SaveLocal`. | Diamati pada artefak | [Jejak nilai](09-konfigurasi-startup.md#4-dari-bukti-ke-kode). Waktu tulis B12 tidak mengidentifikasi penulis atau membuktikan asal `Data`. |
| A20 | `GetURLRoot` 105588: untuk Windows dan `UseDownloadAssets=1` ada jalur `file://` ke `catalog_Windows.bytes`. | Diamati pada artefak | [Jalur profil dan instalasi](11-katalog-windows.md#4-dari-bukti-ke-kode). Nilai saat pemilihan belum diketahui. |
| A21 | `LoadLocalHash` 105395 menghapus CR dan LF. `UpdateCatalog` melalui slot 2 dapat mencapai 105585 dan penulis `WriteLine`. | Diamati pada artefak | [Slot dan panggilan](lampiran.md#pembaca-katalog-windows). Asal CRLF sesi 6 masih dugaan. |
| A22 | `LoadBinaryCatalog` 259963 dapat memanggil `FromBinaryStream` 260016. Pemeriksaan `CCDB` dan versi mendahului empat blok. | Diamati pada artefak | [Posisi dan rujukan](11-katalog-windows.md#4-dari-bukti-ke-kode). Katalog aset berbeda dari informasi server. |
| A23 | `TablePatchStrategy` membentuk peta `Includes` → `Name`. Pembaca bundle dapat memperoleh byte dari cache atau mencari arsip dengan jalur lengkap. | Diamati pada artefak | [Dua jalur](13-definisi-karakter.md#4-dari-bukti-ke-kode). Penerima bergantung pada `UseTable`. |
| A24 | Spesialisasi 562540 dan 562700 memakai tipe 10077. Refleksi mencari pembaca dengan satu `ByteBuffer` yang cocok dengan metode 65006. | Diamati pada artefak | [Pemetaan](lampiran.md#pembaca-katalog-windows). Belum ada bukti keberhasilan transformasi dan pemuatan. |
| A25 | 113795 meneruskan `CharacterId` ke pencarian. Ada jalur `Level` → 85312 → 85313 → field 60789. | Diamati pada artefak | [Jejak nilai](13-definisi-karakter.md#4-dari-bukti-ke-kode). Bukan bukti daftar Student milik pemain. |
| A26 | `Media.Deserialize` 70658 membaca `Path`, `StorageType`, `MediaType`. Dua tipe terakhir sesuai argumen generik 34689 pada pembaca dan penulis. | Diamati pada artefak | [Posisi dan tipe](15-jalur-media.md#4-dari-bukti-ke-kode), [uji](lampiran.md#pembaca-katalog-windows). |
| A27 | 105620 merujuk `LoadMemoryPack<MediaCatalog>`. 105618 memakai `StorageType` untuk memilih akar lalu menggabungkannya dengan `Path`. | Diamati pada artefak | [Akar dan dua logo](15-jalur-media.md#4-dari-bukti-ke-kode). A08 juga punya literal langsung. |
| A28 | Dua iterator media memiliki jalur ke 70062. Metode 70060 memuat `GetDirectoryName` → `.molru` → `Concat`. | Diamati pada artefak | [Pemakai audio dan latar](15-jalur-media.md#4-dari-bukti-ke-kode). Ada lompatan tidak langsung; belum membuktikan isi atau pemilihan aktual. |
| A29 | `CreateLocator` → `ResolveInternalId` → `EvaluateString`. 26295 dan 26296 membentuk akar Windows berbeda. | Diamati pada artefak | [Nama properti dan grup](17-bundle-windows.md#4-dari-bukti-ke-kode). Resolusi saat berjalan belum teramati. |
| A30 | `m_BundleSize` field 153064 `Int64` pada `+0x40`. `ComputeSize` dapat mengembalikan nol. | Diamati pada artefak | [Instruksi](lampiran.md#pembaca-katalog-windows). Ukuran berkas belum menunjukkan ukuran unduhan. |
| A31 | `LoginTask` merujuk `CreateTask` untuk `NoPart`. 28 angka dari slot 8 punya pasangan di 29 tipe balasan; tambahan 4000. | Diamati pada artefak | [Perbandingan dua himpunan](19-sinkronisasi-akun.md#4-dari-bukti-ke-kode). Kehadiran field bukan kewajiban pengiriman. |
| A32 | `SendRequest` menerima penangan 12990. Cabang 1019 memakai `Deserialize` dengan tipe 12122. | Diamati pada artefak | [Pemeriksa](lampiran.md#pembaca-katalog-windows). Belum ada transaksi pembanding. |
| A33 | Dua pemanggil 8075 memakai `AccountCurrencyDB`. Argumen `null` melewati penulisan `DBCache`. | Diamati pada artefak | [Jalur akun dan parcel](19-sinkronisasi-akun.md#4-dari-bukti-ke-kode). Belum menentukan keadaan awal cache. |
| A34 | Kunci AP 5 cocok pada pembaca khusus 84903 dan cabang umum 85025. | Diamati pada artefak | [Dua pembaca](20-saldo-ap.md#4-dari-bukti-ke-kode). Kunci hilang berbeda dari kamus kosong karena `null`. |
| A35 | 8311 memakai 21498. Jalur tanpa waktu tersinkron memakai `DateTime.Now`. | Diamati pada artefak | [Asal waktu](20-saldo-ap.md#4-dari-bukti-ke-kode). Cabang aktual belum diketahui. |
| A36 | `APAutoChargeMax` untuk kunci 5 terpisah dari `OverChargeLimit` pada 84221. | Diamati pada artefak | [Pemeriksa](lampiran.md#pembaca-katalog-windows). Nilai baris, hasil saldo dan aturan server belum teruji. |
| A37 | 21465 menguji riwayat bila tahap sebelumnya ditemukan, kemudian jadwal atau ID tambahan. | Diamati pada artefak | [Bab 21](21-biaya-masuk.md). Jadwal aktual belum diketahui. |
| A38 | 21466 membandingkan biaya AP lalu tiket 10, 11 atau 22 menurut jenis tahap. | Diamati pada artefak | [Dua saldo](21-biaya-masuk.md#4-dari-bukti-ke-kode). Harga belum diketahui. |
| A39 | 58666 membandingkan AP dengan jumlah entri dan menguji saldo positif untuk mata uang lain. | Diamati pada artefak | [Jalur UI](21-biaya-masuk.md#4-dari-bukti-ke-kode). Belum membuktikan tindakan server. |
| A40 | 23000 → 18760 → 21469 dan 21459. Keduanya mengosongkan tujuan sebelum menguji daftar masukan. | Diamati pada artefak | [Riwayat dan ID tambahan](22-balasan-weekdungeon.md#4-dari-bukti-ke-kode). Belum menguji deserialisasi field hilang. |
| A41 | 23001 → 18745 → parcel dan `StartBattle`. Pilihan tahap dan tim berasal dari tugas, `Seed` dan `Sequence` dari objek balasan. | Diamati pada artefak | [Empat argumen](22-balasan-weekdungeon.md#4-dari-bukti-ke-kode). Belum mengukur biaya. |
| A42 | 23002 → 18731 → riwayat per ID, parcel dan daftar karakter. Ketiga penangan dapat memberi 1 setelah galat protokol. | Diamati pada artefak | [Pemeriksa](lampiran.md#pembaca-katalog-windows), [batas B11](22-balasan-weekdungeon.md#6-verifikasi-dan-cara-mengulang). Belum menguji hadiah. |
| A43 | 6020 menerima `bClear` benar dari 12990 dan salah dari 18731. Kunci kamus adalah `ServerId`. | Diamati pada artefak | [Dua pemanggil](23-inventaris-student.md#4-dari-bukti-ke-kode). Belum mengamati daftar pemain. |
| A44 | 6211 memisahkan kedua ID dan 6215 menyalin level serta pengalaman. Cabang bantuan bisa menulis ulang `ServerId` objek. | Diamati pada artefak | [Penyalinan](23-inventaris-student.md#5-kesalahan-dan-koreksi). Belum membuktikan perubahan level. |
| A45 | 33448 memakai slot 7. Tipe 920 menguji `UniqueId` setelah kemungkinan penggantian dengan `MainCombatStyleId` positif. | Diamati pada artefak | [Pemeriksa](lampiran.md#pembaca-katalog-windows). Keadaan tampilan bukan bukti hak pertukaran. |
| A46 | 5000 → 12338 → 12374 → 12339. Penulis dan dua pembaca mengurangi nomor tim dengan satu. | Diamati pada artefak | [Tiga akses](24-formasi.md#4-dari-bukti-ke-kode). Belum ada pilihan aktual. |
| A47 | 12336 menentukan jumlah objek awal, 12446 mengalokasikan larik untuk satu tim. | Diamati pada artefak | [Dua hitungan](24-formasi.md#4-dari-bukti-ke-kode). Kapasitas bukan kewajiban pengisian. |
| A48 | 12337 → 12376 → 86967. Pembaca 86951 menyaring nol dari tiga daftar ID server. | Diamati pada artefak | [Pemeriksa](lampiran.md#pembaca-katalog-windows). Belum menguji daftar pemain. |
| A49 | Tujuh hasil 117026 menuju cabang 64838 bila dipakai sebagai jenis pada 84253. | Diamati pada artefak | [Dua tabel](25-nomor-dan-preset.md#4-dari-bukti-ke-kode). Belum ada bukti pemanggilan 84253 dari jendela masuk. |
| A50 | 12453 mengubah ID server Main/Support ke `UniqueId` Striker/Special melalui 8346. | Diamati pada artefak | [Posisi dan ID](25-nomor-dan-preset.md#4-dari-bukti-ke-kode). Nol juga dapat berarti pencarian gagal. |
| A51 | Gaya Support memakai panjang Striker sebagai awalan. 144675 memakai hasil 12453 untuk riwayat. 15268 juga memanggil 12338. | Diamati pada artefak | [Pemeriksa](lampiran.md#pembaca-katalog-windows). Belum ada jejak tulis aktual. |
| A52 | 144672 mengisi posisi awal dengan `null`. 144668 membandingkan jumlah dengan pembaca 63677. 144675 memanggil slot 10. | Diamati pada artefak | [Kamus](26-riwayat-preset.md#4-dari-bukti-ke-kode). Belum mengamati penulis B19. |
| A53 | 144677 membandingkan gaya hingga panjang terbesar, menganggap posisi yang hilang bernilai nol. | Diamati pada artefak | [Pemeriksa](lampiran.md#pembaca-katalog-windows). Tidak mencakup kesamaan preset penuh. |
| A54 | 41956 memakai `startIndex` atau pembaca 144810. 41922 bisa menulis ulang indeks nol saat daftar berisi satu tim. | Diamati pada artefak | [Fokus](28-fokus-tim.md#4-dari-bukti-ke-kode). Belum mengamati layar. |
| A55 | 41935 memberikan indeks ke 144805 dan indeks + 1 ke inisialisasi tim. Pada tipe 6748, slot 13 → 41637 → 41761 → 12350. | Diamati pada artefak | [Penelusuran](28-fokus-tim.md#4-dari-bukti-ke-kode). Belum mengamati penerima aktual. |
| A56 | 144437 memilih kamus pengurutan per jenis untuk `WeekDungeonSchoolBuff` 56. | Diamati pada artefak | [Pemeriksa](lampiran.md#pembaca-katalog-windows). B20 tidak memperlihatkan aturan 56 aktif. |
| R01 | Astralis `b1f25ea` memisahkan layanan dan pembuatan data. Asterism `a35533a` melakukan integrasi klien Stella Sora. | Diamati pada artefak | Hanya bukti sumber Stella Sora. [Perbandingan](03-arsitektur.md). |
| R02 | K-01 dan K-02 tidak memerlukan Arisu. Evaluasi lagi jika ada hambatan khusus klien saat menguji transaksi. | Keputusan desain lokal | [Kriteria proyek terpisah](03-arsitektur.md). Belum ada bukti bahwa integrasi diperlukan untuk U01. |
| R03 | K-03 juga berjalan mandiri. Saya memisahkan pekerjaan luring, kontrak startup dan bukti masing-masing fitur. | Keputusan desain lokal | [Ketergantungan antarfitur](03-arsitektur.md#ketergantungan-antarfitur), [roadmap](roadmap.md). Hubungan domain masih perlu diuji. |
| K-01 | Memeriksa struktur katalog, lokasi berkas tabel, dan nilai pembanding tanpa menjalankan klien. | Keputusan desain lokal | [Kontrak](kontrak/katalog-lokal.md) `de488af` → [implementasi](../src/main.zig) `84a753f`. |
| K-02 | Memasangkan status aplikasi setelah pembaruan yang sesuai atau meringkas penanda teks tanpa isi sekitarnya. | Keputusan desain lokal | [Kontrak](kontrak/jejak-startup.md) `79cbe2a` → [implementasi](../src/trace.zig) `d455bcc`, koreksi pembanding `d524524`. |
| K-03 | Menggabungkan per kunci untuk dua konfigurasi valid, meringkas tiga tabel dan menyamarkan pilihan server serta region. | Keputusan desain lokal | [Kontrak](kontrak/prioritas-konfigurasi.md) `eeabe8b` → [implementasi dan lima tes](../src/config.zig) `a27e34f`. Cabang dua objek A18 saja. |
| K-04 | Memeriksa struktur dan relasi CCDB lalu membandingkan katalog, penanda mentah dan teks. | Keputusan desain lokal | [Kontrak](kontrak/katalog-windows.md) `8c358fa` → [kode dan lima tes](../src/ccdb.zig) `4047e41`. |
| K-05 | Memeriksa keunikan nama akhir `Includes` dan mencocokkan direktori pusat per ZIP, tanpa ekstraksi. | Keputusan desain lokal | [Kontrak](kontrak/anggota-tabel.md) `3c29d4b` → [iterator](../src/catalog.zig) dan [pemeriksa](../src/members.zig) `4b46cf1`. |
| K-06 | Mengukur jalur media langsung dan kandidat `.molru` per lokasi. | Keputusan desain lokal | [Kontrak](kontrak/jalur-media.md) `f5e146a` → [inventaris](../src/media.zig) `c07f545`. |
| K-07 | Mengukur pasangan nama dan ukuran bundle per grup. | Keputusan desain lokal | [Kontrak](kontrak/bundle-windows.md) `ef71fd8` → [inventaris](../src/bundles.zig) `1f19794`. |
| K-08 | Mengukur posisi riwayat, keadaan APC dan selisih bentuk per ekstensi. | Keputusan desain lokal | [Kontrak](kontrak/riwayat-preset.md) `b604943` → [pemeriksa](../src/preset.zig) `fa95a9f`. |
| T01 | Zig lokal 0.17.1; salah versi ditolak, Zig default 0.16.0. | Diamati saat dijalankan · pemilih | [Pemilih](../zig.ps1) `ccf6aa4`, [uji](04-toolchain.md). |
| T02 | 6/6 tes, ReleaseSafe 3/3 langkah, ringkasan katalog dan uji direktori sementara sesuai pembanding. | Diamati saat dijalankan · Kei | [Hasil](05-pemeriksa-katalog.md), [tes parser](../src/catalog.zig), [tes CRC](../src/main.zig). Bukan kompatibilitas game. |
| T03 | Sesudah K-02: format lulus, Debug dan ReleaseSafe masing-masing 11/11 tes, build ReleaseSafe 5/5 langkah, 13 kasus CLI lulus. | Diamati saat dijalankan · Kei | [Lima tes jejak](../src/trace.zig), [uji CLI dan koreksi penghitung](07-jejak-startup.md). Mode `klien` diuji dengan data sintetis. |
| T04 | K-02 pada B10–B11: enam pasangan, 18 `CoInitalize` dan `250 GalatNegara`; 19 label. | Diamati saat dijalankan · Kei | [Pembanding log asli](08-sesi-diagnostik.md), [kode](../src/trace.zig) dan [kontrak](kontrak/jejak-startup.md). Hitungan label tidak mengukur jumlah panggilan. |
| T05 | K-03 pada dua konfigurasi B14: 20 kunci teks, 5 angka dan 11 boolean. Kedua pilihan terisi dari lokal. SHA-256 masing-masing masukan tetap sama. | Diamati saat dijalankan · Kei | [Hasil dan pembanding](10-prioritas-dan-regresi.md#dengan-sumber-lokal-build-yang-cocok). Kunci khusus global hanya ada pada contoh sintetis. Tidak mengukur `configs` selama sesi 6. |
| T06 | Regresi: 8 tes K-01, 7 K-02 dan 5 K-03 lulus di Debug dan ReleaseSafe. Build 7/7 langkah; 35 kasus CLI sintetis lulus. B05, B10–B11 dan B14 cocok. | Diamati saat dijalankan · Kei | [Tes katalog](../src/catalog.zig) dan [jejak](../src/trace.zig) `6e5d875`, [CLI](../tests/regresi_cli.py) `cb7e2a2`, [koreksi kompilasi](10-prioritas-dan-regresi.md#5-kesalahan-dan-koreksi). |
| T07 | K-04 cocok dengan B15. Empat SHA-256 masukan tetap. Debug dan ReleaseSafe masing-masing 25 tes termasuk cache, build 9/9 langkah, 60 kasus CLI lulus. | Diamati saat dijalankan · Kei | [Bab 12](12-pemeriksa-ccdb.md), [CLI](../tests/regresi_cli.py) `d6818d8`. Tidak menghitung ulang nilai `.hash`. |
| T08 | K-05 cocok dengan B16, K-01 dengan B05. 29 tes per mode termasuk cache, build 9/9 langkah, 85 kasus CLI lulus. | Diamati saat dijalankan · Kei | [Bab 14](14-anggota-tabel.md), [CLI](../tests/regresi_cli.py) `3078939`. SHA-256 pasangan katalog tabel dan `Excel.zip` tetap sama. |
| T09 | K-06 cocok dengan B17. Lima hash tetap. 32 tes per mode termasuk cache, build 9/9 langkah, 114 kasus CLI lulus. | Diamati saat dijalankan · Kei | [Bab 16](16-inventaris-media.md), [CLI](../tests/regresi_cli.py) `8bedf44`. |
| T10 | K-07 cocok dengan B18, K-04 cocok dengan B15. Empat hash tetap. 35 tes per mode termasuk cache, build 9/9 langkah, 143 kasus CLI lulus. | Diamati saat dijalankan · Kei | [Bab 18](18-inventaris-bundle.md), [CLI](../tests/regresi_cli.py) `6881d3e`. |
| T11 | K-08 cocok dengan enam baris B19, tiga hash tetap. 37 tes per mode termasuk cache, build 11/11 langkah, 172 kasus CLI lulus. | Diamati saat dijalankan · Kei | [Bab 27](27-pemeriksa-preset.md), [CLI](../tests/regresi_cli.py) `24fd6b9`. |
| U01 | **Terbuka.** Saat klien mulai berjalan, data apa yang dibacanya secara lokal, dan pada titik mana ia membutuhkan balasan server? | Belum diketahui · sebagian jalur lokal terpetakan | REA U1–U3; [bukti yang diperlukan](progres.md#titik-lanjut-sesudah-sesi-6). B11 membatasi syarat keberhasilan `GetCountry`. T05 tidak membuktikan asal `ServerInfoData`. |

## REA

Saya mengekspor ke `.opencode/evidence/27374523/`. Berkas tidak masuk
Git. Ini kunci penelusuran hasil pada mesin analisis; untuk mengulang
dari nol gunakan nama operasi dan lokasi pada bab 01–02. ID baru dapat
berbeda menurut versi alat dan profil. Bundle `exe.json` memuat 10
rekaman termasuk pemeriksaan PE UnityPlayer, `player.json` satu rekaman
pertanyaan terbuka, `assembly.json` satu pemeriksaan PE, `excel.json`
tiga rekaman. `u01-assembly.json` memuat satu pertanyaan, dan
`u01-localize.json` dua pemeriksaan SQLite. Ekspor `u01-cache.json`
memuat U3 dan dua rekaman L1–L2 dengan ID yang sama seperti sebelumnya.
Saya mencatat U3 saat tidak ada target terbuka. Semua target yang saya
buka ditutup setelah ekspor.

| Kunci | Lokasi dan operasi | ID |
|---|---|---|
| P1 | `exe.json`, `inspect_pe_resources` EXE | `ev_bbbc0137357879234a60c063ab07bf22c9ae8cde53f9298a2f2e04531f15f532` |
| P2 | `exe.json`, `inspect_pe_resources` UnityPlayer | `ev_3e3dd6c12abbfb5cb2ecf543ac87f09663f412d9b9f8b45dd359b5658f8ac0b2` |
| P3 | `assembly.json`, `inspect_pe_resources` GameAssembly | `ev_3ee68cdf3757d5e209d2e3cc66020894553617bfd9ef4495d59e60d8422b0fbd` |
| E1 | `exe.json`, `binary_overview` | `ev_53550d4f5781a6d0e4c53e16b224b900f555a56d1f752a3eba30539f53776753` |
| E2 | `search_procedures` | `ev_f6df4a9a00fd498c7050081337f7ff68fb93e2683d335d667aa1115d17d4e239` |
| E3 | `xrefs` `0x140001000` | `ev_49ac0b5ae2c1db9e968538d8b9868ad691c3052ef6951ddc36290ce1b030e54f` |
| E4 | `analyze_function` `entry` | `ev_7ab1480912c89e7b57d7cb242de29ad72777d4e6dfcd76675ad7dc26962be546` |
| E5 | `analyze_function` `__scrt_common_main_seh` | `ev_72e86930b78088d343860dc6e4e74e091e5243f409455c96fa24ec1158e65568` |
| E6 | `analyze_function` `UnityMain` (perantara) | `ev_ac7e3edd996afb5c4d329f631e1657f3714d70a500da106f52ae25c5fabd9f6f` |
| Z1 | `excel.json`, `inventory_artifact` | `ev_06507a95ac436ce8c842e3dbf19a3054488b345995e4c69421fad564ca7ddcfd` |
| Z2 | `inspect_artifact` lengkap | `ev_121dd03e09814e062cb9b70e962a16f9370808bb97d2471619ac6932d7450497` |
| Z3 | `inspect_analysis_view` ringkasan | `ev_01e9cf08c4dc7a0849d3f84a7b6b7c3210b9eaf8659c677dfdbb7e35f2700a85` |
| U1 | `player.json`, `record_unknown` | `ev_78a8d9929908f18720da52ba4f7a3519b741fcea7c6c7d74f3a09621c37f207c` |
| U2 | `u01-assembly.json`, `record_unknown` tentang transisi logo dan ketersediaan `Data` | `ev_ff7cee3263898502a3bfdb4a5e47c3a64da6c5e141d615de6724e78e4d19efa7` |
| U3 | `u01-cache.json`, `record_unknown` tentang `DisableCache`, asal hasil dan kelanjutan bila tidak tersedia | `ev_f908d4ccee5ebd4fad6ff213fc961b8527e00946adbe2cb5de7a200f4ae27541` |
| L1 | `u01-localize.json`, `inspect_sqlite_database`, `schema_scope=inventory` | `ev_51f0a94075b9777c8a5d6a3f65907f1a9b708cdb399206cc18217000dc07f71d` |
| L2 | `inspect_sqlite_database`, tabel `LocalizeCodeInBuildDBSchema`, `columns=["Key"]`, `row_limit=1` | `ev_b5dbb9896367579a40fd47586008128f5db8e0a68c211892986cc73de1309289` |

Manifest ZIP: `agm_eecdf67b5eb4947cdca9d219f8d17dd0c40ceb5910e430e0b248bf4823801dd9`.
SHA-256 `Excel.zip`: `0c3e723a1b9214ff67d7fae6a5cbb029aeb25fe9908cfa64225ce65c68f33b98`.
Pertanyaan U1: `unk_6e45a88bf3b6008c1ad12bf1aa8a4878164d6af07415e1155b2ca9b4090ac06d`.
Pertanyaan U2: `unk_8635649c9fe5bd434298b199f738aca189a18a41b2363eea6e7914e92fc1b436`.
Pertanyaan U3: `unk_4f15442b239485b51f729ffcc465e70983d46438f09d897365a8c863e613e75f`.

L1–L2: SQLite 3.53.0 melalui REA 6.7.0, `LocalizeCodeInBuildDBSchema`
49.152 byte, SHA-256 `ce7e47cd6db08c9f3251f57b1df0d08e91414a5acf28da6b6511f0eace6f281e`,
tanpa `-wal`. Skema `Key INTEGER`, `Bytes BLOB`. Sampel satu baris
tidak menetapkan urutan. Saya memakai SQLite 3.49.1 di Python untuk
menghitung kunci secara terpisah.

P1–P3 tidak membaca semantik kode, Z1–Z3 hanya memeriksa direktori
pusat, E1–E6 hanya mencakup EXE. U1–U3 bukan bukti eksekusi. Alamat
`GameAssembly.dll` dan uji katalog berasal dari pemeriksaan lokal
terpisah di [lampiran](lampiran.md), tanpa mengatribusikannya ke REA.
