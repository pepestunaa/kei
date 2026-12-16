# Daftar temuan Kei

## Steam 3557620 · build 27374523 · 16 Desember 2026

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
| A01 | EXE `entry` → `__scrt_common_main_seh` → `UnityMain`. | Diamati pada artefak | Lintas modul berhenti di perantara impor. [Bab 02](02-alur-awal.md), REA E1–E6. |
| A02 | `GameConfig.Load` (`0x229eb90`) merujuk dua nama JSON, memeriksa path dan memiliki jalur pembacaan teks. | Diamati pada artefak | Urutan nilai tertimpa dan penulisan bawaan belum diuji. [Jejak](02-alur-awal.md). |
| A03 | `ResourcePatcher.LoadLocalCatalog` → `TablePatchStrategy.LoadLocalCatalog` → pembantu → `UnityFileHelper.LoadBytes`. | Diamati pada artefak | Waktu relatif terhadap jaringan belum diketahui. [Panggilan](lampiran.md#panggilan), [pembaca](../src/catalog.zig). |
| A04 | `TableBundle` memuat `Name`, `Crc`, `IsPrologue`, `Includes`. `Deserialize` memanggil `MemoryPackReader`. `TableBundleCRC` memanggil `CRCService.Compute`. | Diamati pada artefak | Profil K-01 terbatas; lihat [kode](../src/catalog.zig) dan [tes](../src/main.zig). |
| A05 | `InitGameData.MoveNext` menguji `Data` di `0xe16988`. Kosong → jalur `0xe16b14` menuju iterator unduhan, keadaan 1 dan pemeriksaan ulang. Terisi → pemilihan menurut flag `+0x28`. | Diamati pada artefak | `InitApp` menulis nol; cabang itu meneruskan `DefaultConnectionGroup` ke `SetLastServer`. [Diagram](02-alur-awal.md). |
| A06 | Tipe 9765, field 43138 `+0x18` cocok dengan `get_Data` dan `set_Data`. Tipe nilainya `ServerInfoData` (9760). `PreCheckForEnterGame` juga menguji isi `DefaultConnectionGroup`. | Diamati pada artefak | Koreksi dugaan awal tentang identitas slot. [Pembanding](lampiran.md#tipe-dan-cabang). `LastServer` di disk belum membuktikan ketersediaan objek. |
| A07 | `Persistent.GameStart` memanggil `InitApp` di `0x24a23e8`. Rujukan `OpenAsync` 630078 dan 629818 mengikat video judul dan `UIPatchDownload`; 26793 meneruskan `isFirstInstall=true`. | Diamati pada artefak | [Bab 06](06-pemicu-dan-region.md). Flag milik pemanggil ini; waktu callback dan riwayat instalasi belum diketahui. |
| A08 | Slot 100 `NPAccountSteam` menunjuk 189412 milik `NPAccountWindow`. Callback negara menguji `NXPResult.errorCode`. Cabang bukan nol dapat memakai locale; `OnLocatedCountryResponded` memilih video lokal. | Diamati pada artefak | [Slot dan panggilan](06-pemicu-dan-region.md). Belum terbukti objek mana yang aktif atau apakah perlu balasan `GetCountry` yang sukses. |
| A09 | `OnRequestFinished`: `Finished=3` → `0x1007d7b`, pemeriksaan 200–299 atau 304. Rujukan 622508 dan 622505 memilih `ServerInfoData` dan `ServerInfoConnectionGroupData[]`. | Diamati pada artefak | [Tabel dan tipe](lampiran.md#tipe-dan-cabang). `completed`, status HTTP dan hasil pembacaan teks adalah tiga hal berbeda. |
| A10 | String dari `PlatformUtils` → kandidat GET → pembacaan teks → `Data`, atau jalur galat dengan pengosongan hasil. | Dugaan | [Jejak instruksi](02-alur-awal.md) menghubungkan blok secara statis. Belum ada satu eksekusi lengkap, URL aktual, syarat field atau contoh respons. |
| A11 | `ShowDownloadFailedPopup` dan `ShowServerConfigNotReceivedErrorPopup` merujuk literal 26378, berbeda dari 26377 untuk jaringan. | Diamati pada artefak | [Cabang UI](02-alur-awal.md) dan B07. Kunci pesan dasar tidak mengidentifikasi penyebab tunggal. |
| A12 | `UnityPlayer.dll:0x560e20` merujuk `logfile` dan `nolog`. `Persistent.Awake` → `FilterLog` dengan dua jalur `File.Delete` untuk nama log standar. | Diamati pada artefak | [Pemeriksaan instruksi](lampiran.md#pencatatan-unity). Penghapusan aktual dan hasil opsi Steam belum diamati. |
| R01 | Astralis `b1f25ea` memisahkan layanan dan pembuatan data. Asterism `a35533a` melakukan integrasi klien Stella Sora. | Diamati pada artefak | Hanya bukti sumber Stella Sora. [Perbandingan](03-arsitektur.md). |
| R02 | K-01 dan K-02 tidak memerlukan Arisu. Evaluasi lagi jika ada hambatan khusus klien saat menguji transaksi. | Keputusan desain lokal | [Kriteria proyek terpisah](03-arsitektur.md). Belum ada bukti bahwa integrasi diperlukan untuk U01. |
| K-01 | Memeriksa struktur katalog, lokasi berkas tabel, dan nilai pembanding tanpa menjalankan klien. | Keputusan desain lokal | [Kontrak](kontrak/katalog-lokal.md) `de488af` → [implementasi](../src/main.zig) `84a753f`. |
| K-02 | Memasangkan status aplikasi setelah pembaruan yang sesuai atau meringkas penanda teks tanpa isi sekitarnya. | Keputusan desain lokal | [Kontrak](kontrak/jejak-startup.md) `79cbe2a` → [implementasi](../src/trace.zig) `d455bcc`, koreksi pembanding `d524524`. |
| T01 | Zig lokal 0.17.1; salah versi ditolak, Zig default 0.16.0. | Diamati saat dijalankan · pemilih | [Pemilih](../zig.ps1) `ccf6aa4`, [uji](04-toolchain.md). |
| T02 | 6/6 tes, ReleaseSafe 3/3 langkah, ringkasan katalog dan uji direktori sementara sesuai pembanding. | Diamati saat dijalankan · Kei | [Hasil](05-pemeriksa-katalog.md), [tes parser](../src/catalog.zig), [tes CRC](../src/main.zig). Bukan kompatibilitas game. |
| T03 | Sesudah K-02: format lulus, Debug dan ReleaseSafe masing-masing 11/11 tes, build ReleaseSafe 5/5 langkah, 13 kasus CLI lulus. | Diamati saat dijalankan · Kei | [Lima tes jejak](../src/trace.zig), [uji CLI dan koreksi penghitung](07-jejak-startup.md). Mode `klien` diuji dengan data sintetis. |
| U01 | Balasan pertama yang diperlukan, format, kondisi kegagalan dan kelanjutan startup. | Belum diketahui | REA U1, U2; [bukti yang diperlukan](progres.md). |

## REA

Saya mengekspor ke `.opencode/evidence/27374523/`. Berkas tidak masuk
Git. Ini kunci penelusuran hasil pada mesin analisis; untuk mengulang
dari nol gunakan nama operasi dan lokasi pada bab 01–02. ID baru dapat
berbeda menurut versi alat dan profil. Bundle `exe.json` memuat 10
rekaman termasuk pemeriksaan PE UnityPlayer, `player.json` satu rekaman
pertanyaan terbuka, `assembly.json` satu pemeriksaan PE, `excel.json`
tiga rekaman. `u01-assembly.json` memuat satu pertanyaan, dan
`u01-localize.json` dua pemeriksaan SQLite. Semua target yang saya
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
| L1 | `u01-localize.json`, `inspect_sqlite_database`, `schema_scope=inventory` | `ev_51f0a94075b9777c8a5d6a3f65907f1a9b708cdb399206cc18217000dc07f71d` |
| L2 | `inspect_sqlite_database`, tabel `LocalizeCodeInBuildDBSchema`, `columns=["Key"]`, `row_limit=1` | `ev_b5dbb9896367579a40fd47586008128f5db8e0a68c211892986cc73de1309289` |

Manifest ZIP: `agm_eecdf67b5eb4947cdca9d219f8d17dd0c40ceb5910e430e0b248bf4823801dd9`.
SHA-256 `Excel.zip`: `0c3e723a1b9214ff67d7fae6a5cbb029aeb25fe9908cfa64225ce65c68f33b98`.
Pertanyaan U1: `unk_6e45a88bf3b6008c1ad12bf1aa8a4878164d6af07415e1155b2ca9b4090ac06d`.
Pertanyaan U2: `unk_8635649c9fe5bd434298b199f738aca189a18a41b2363eea6e7914e92fc1b436`.

L1–L2: SQLite 3.53.0 melalui REA 6.7.0, `LocalizeCodeInBuildDBSchema`
49.152 byte, SHA-256 `ce7e47cd6db08c9f3251f57b1df0d08e91414a5acf28da6b6511f0eace6f281e`,
tanpa `-wal`. Skema `Key INTEGER`, `Bytes BLOB`. Sampel satu baris
tidak menetapkan urutan. Saya memakai SQLite 3.49.1 di Python untuk
menghitung kunci secara terpisah.

P1–P3 tidak membaca semantik kode, Z1–Z3 hanya memeriksa direktori
pusat, E1–E6 hanya mencakup EXE. U1 dan U2 bukan bukti eksekusi. Alamat
`GameAssembly.dll` dan uji katalog berasal dari pemeriksaan lokal
terpisah di [lampiran](lampiran.md), tanpa mengatribusikannya ke REA.
