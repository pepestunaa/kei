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
| A01 | EXE `entry` → `__scrt_common_main_seh` → `UnityMain`. | Diamati pada artefak | Lintas modul berhenti di perantara impor. [Bab 02](02-alur-awal.md), REA E1–E6. |
| A02 | `GameConfig.Load` (`0x229eb90`) merujuk dua nama JSON, memeriksa path dan memiliki jalur pembacaan teks. | Diamati pada artefak | Urutan nilai tertimpa dan penulisan bawaan belum diuji. [Jejak](02-alur-awal.md). |
| A03 | `ResourcePatcher.LoadLocalCatalog` → `TablePatchStrategy.LoadLocalCatalog` → pembantu → `UnityFileHelper.LoadBytes`. | Diamati pada artefak | Waktu relatif terhadap jaringan belum diketahui. [Panggilan](lampiran.md#panggilan), [pembaca](../src/catalog.zig). |
| A04 | `TableBundle` memuat `Name`, `Crc`, `IsPrologue`, `Includes`. `Deserialize` memanggil `MemoryPackReader`. `TableBundleCRC` memanggil `CRCService.Compute`. | Diamati pada artefak | Profil K-01 terbatas; lihat [kode](../src/catalog.zig) dan [tes](../src/main.zig). |
| A05 | `InitGameData.MoveNext`, RVA `0xe16b14` → `DownloadServerInfoDataHttp2`, lalu penyimpanan keadaan 1. | Diamati pada artefak | Ada pula jalur lokal. Tidak membuktikan permintaan terkirim. [Diagram](02-alur-awal.md). |
| A06 | Slot yang diuji di `0xe16988` dapat menampung informasi untuk pilihan server. | Dugaan | Perlu bukti asal nilai dan konsumsi respons. Belum menjadi spesifikasi pesan. |
| A07 | `Persistent.<GameStart>d__9.MoveNext` memanggil `GameMain.InitApp` di `0x24a23e8` dan menyimpan keadaan 1. | Diamati pada artefak | [Bab 06](06-pemicu-dan-region.md), melengkapi A02. Penjadwalan aktual belum diamati. |
| A08 | Cabang SDK memuat pembentukan `GetCountry`, callback dengan `result`, `countryCode` dan jalur ke locale lokal. | Diamati pada artefak | [Slot dan panggilan](06-pemicu-dan-region.md). Kewajiban jaringan dan pemilihan objek runtime belum teruji. |
| R01 | Astralis `b1f25ea` memisahkan layanan dan pembuatan data. Asterism `a35533a` melakukan integrasi klien Stella Sora. | Diamati pada artefak | Hanya bukti sumber Stella Sora. [Perbandingan](03-arsitektur.md). |
| R02 | Evaluasi Arisu sebagai proyek terpisah bila ada kebutuhan integrasi yang terbukti. | Keputusan desain lokal | Kebutuhan Arisu belum terbukti; lihat [kriteria](03-arsitektur.md). |
| K-01 | Memeriksa struktur katalog, lokasi berkas tabel, dan nilai pembanding tanpa menjalankan klien. | Keputusan desain lokal | [Kontrak](kontrak/katalog-lokal.md) `de488af` → [implementasi](../src/main.zig) `84a753f`. |
| T01 | Zig lokal 0.17.1; salah versi ditolak, Zig default 0.16.0. | Diamati saat dijalankan · pemilih | [Pemilih](../zig.ps1) `ccf6aa4`, [uji](04-toolchain.md). |
| T02 | 6/6 tes, ReleaseSafe 3/3 langkah, ringkasan katalog dan uji direktori sementara sesuai pembanding. | Diamati saat dijalankan · Kei | [Hasil](05-pemeriksa-katalog.md), [tes parser](../src/catalog.zig), [tes CRC](../src/main.zig). Bukan kompatibilitas game. |
| U01 | Balasan pertama yang diperlukan, format, kondisi kegagalan dan kelanjutan startup. | Belum diketahui | REA U1; [bukti yang diperlukan](progres.md). |

## REA

Saya mengekspor ke `.opencode/evidence/27374523/`. Berkas tidak masuk
Git. Ini kunci penelusuran hasil pada mesin analisis; untuk mengulang
dari nol gunakan nama operasi dan lokasi pada bab 01–02. ID baru dapat
berbeda menurut versi alat dan profil. Bundle `exe.json` memuat 10
rekaman termasuk pemeriksaan PE UnityPlayer, `player.json` satu rekaman
pertanyaan terbuka, `assembly.json` satu pemeriksaan PE, `excel.json`
tiga rekaman. Semua target ditutup setelah ekspor.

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

Manifest ZIP: `agm_eecdf67b5eb4947cdca9d219f8d17dd0c40ceb5910e430e0b248bf4823801dd9`.
SHA-256 `Excel.zip`: `0c3e723a1b9214ff67d7fae6a5cbb029aeb25fe9908cfa64225ce65c68f33b98`.
Pertanyaan terbuka: `unk_6e45a88bf3b6008c1ad12bf1aa8a4878164d6af07415e1155b2ca9b4090ac06d`.

P1–P3 tidak membaca semantik kode, Z1–Z3 hanya memeriksa direktori
pusat, E1–E6 hanya mencakup EXE. U1 bukan bukti eksekusi. Alamat
`GameAssembly.dll` dan uji katalog berasal dari pemeriksaan lokal
terpisah di [lampiran](lampiran.md), tanpa mengatribusikannya ke REA.
