# 02 · Dari eksekusi Unity sampai menunggu informasi server

## 1. Pertanyaan dan hasil

Saya menemukan **satu titik tunggu bersyarat**. Di `InitGameData`, bila
slot informasi server kosong, klien dapat menghasilkan iterator
`DownloadServerInfoDataHttp2` dan menunda kelanjutan inisialisasi. Ketika
dilanjutkan, ia memeriksa kembali slot tersebut. Jika sudah ada isinya,
salah satu cabang memanggil `FindLastServer`. Belum terbukti bahwa ini transaksi
pertama, bahwa selalu ada unduhan, atau bahwa respons sukses tertentu
wajib diterima. Rangkaian di bawah adalah analisis statis, bukan rekaman
sesi pemain.

**Pembaruan A05–A08:** saya mengidentifikasi slot sebagai `Data` bertipe
`ServerInfoData`. Klien memeriksa keberadaan objek dan, di jalur UI,
isi `DefaultConnectionGroup`. Itu dua syarat berbeda. [Bab 06](06-pemicu-dan-region.md)
menghubungkan hasil negara dengan video lokal dan `Persistent.GameStart`
dengan pemanggilan `InitApp`.

**Pembaruan sesi 6:** [bab 08](08-sesi-diagnostik.md) mengonfirmasi
galat SDK negara pada sesi yang mencapai lobi. Saya juga menelusuri
[cache HTTP](#cache-http-pada-jalur-unduhan) pada jalur unduhan.
Log tersebut belum memperlihatkan kapan `Data` tersedia.

## 2. Kondisi awal

Saya memakai hasil [identifikasi](01-identifikasi-klien.md) build
`27374523`. Untuk EXE saya menggunakan MCP REA 6.7.0 dan Ghidra 12.1.4.
Untuk DLL besar saya menggunakan Python 3.12.10, `pefile` 2024.8.26
dan Capstone 5.0.7. `pefile` membaca struktur PE, sementara Capstone
menerjemahkan byte kode mesin menjadi instruksi. Saya mencocokkan hasil
dengan metadata versi 31 dan konfigurasi instalasi. Tidak ada pengamatan
eksekusi klien pada tahap ini.

**Cara membaca alamat:** VA adalah alamat dalam citra yang dimuat menurut
alat; RVA adalah jarak dari awal citra modul. Offset berkas dihitung
dari byte pertama di disk. Tiga besaran ini tidak dapat dipertukarkan.
Contoh: basis EXE `0x140000000`, VA `0x1400011ed` berarti RVA `0x11ed`.
Semua alamat `GameAssembly.dll` di bawah merupakan **RVA**.

## 3. Pekerjaan yang dilakukan

### A01 · Menemukan batas launcher

Setelah `open_binary` pada `BlueArchive.exe`, saya memakai `binary_overview`,
`search_procedures` dengan pola `UnityMain|WinMain|^entry$` dalam mode
`regex`, dan `xrefs` pada `0x140001000`. Dari tiga referensi, saya
memastikan mana yang benar-benar instruksi panggilan. `analyze_function`
pada `0x140001260`, `0x1400010ec`, `0x140001000` menghasilkan rantai:

```text
entry → __scrt_common_main_seh → CALL pada 0x1400011ed
      → perantara impor 0x140001000 → UnityPlayer.dll!UnityMain
```

Perantara impor (*thunk*) hanya memindahkan kendali ke DLL. Saya tidak
menafsirkan dua rujukan di header EXE sebagai dua pemanggil tambahan.

### A02 · Mesin, scene dan konfigurasi

Pada `UnityPlayer.dll`, saya mencari referensi langsung ke teks lokal
melalui instruksi yang menghitung alamat relatif terhadap penunjuk
instruksi. Saya menemukan `boot.config` pada RVA `0x4b4383` dan
`0x6a69dd`, `app.info` pada `0x55fa16`, serta
`RuntimeInitializeOnLoads.json` pada `0xbaa37a`. Ini membuktikan rujukan
ke nama, belum membuktikan pembukaan berkas saat boot.

Di `globalgamemanagers`, bilangan 3 di offset 559104 diikuti tiga teks
dengan awalan panjang. `LogoVideo.unity`, `GameMain.unity` dan
`EmptyScene.unity` mulai di 559112, 559152, 559188. Saya kemudian
menelusuri fungsi yang sesuai di `GameAssembly.dll`:

| Titik statis | Bukti | Batas |
|---|---|---|
| `UILogoVideoPlayer.Awake` | Rujukan tipe 93648 milik `<CoInitalize>d__2` dan panggilan `StartCoroutine` pada `0xe21126`. | Ejaan `CoInitalize` mengikuti metadata. |
| `CoInitalize.MoveNext` | `InitializePersistent` di `0xe211e2`, keadaan 1 di `0xe211fa`, pendaftaran `LocatedCountryResponded` di `0xe21277`, lalu panggilan tidak langsung. | SDK memiliki jalur locale lokal. Registrasi belum membuktikan pemanggilan penerima. |
| `OnLoopPointReached` | Literal 8640 = `GameMain` di `0xe20e1e`; `SceneManager.LoadScene` di `0xe20f0f`. | Nama dan pemanggilan ada pada fungsi yang sama; waktu dan urutan aktual belum direkam. |
| `GameMain.Awake` | Lompatan ke `SetEnviormentPath` di `0xe149f0`. Ada pembacaan `persistentDataPath`, `streamingAssetsPath`, `dataPath`. | Belum terbukti bahwa `Awake` langsung memanggil `InitApp`. |
| `<InitApp>d__138.MoveNext` | Panggilan `ResourceService.Initalize` di `0xe1614d`, `GameConfig.LoadOrDefault` di `0xe16201`, lalu rujukan tipe 81935 (`<InitGameData>d__139`) di `0xe1642e` dan penyimpanan iterator. | Pembuatan objek iterator belum berarti setiap cabangnya dijalankan. |

Saya mengikuti konfigurasi satu tingkat lebih dalam. `LoadOrDefault`
memiliki jalur ke `Load`, serta ke `WriteDefaultValues`, `SaveGlobal` dan
`SaveLocal`. Di `GameConfig.Load` (`0x229eb90`), literal 8891
`GlobalConfig.json` dan 10836 `LocalConfig.json` dirujuk pada `0x229ed0f`
dan `0x229ed6f`. Masing-masing diikuti `Path.Combine` dan `File.Exists`.
Fungsi pembantu `0x2eacf20` memuat jalur ke `UnityFileHelper.Load`, yang
meneruskan kendali ke `File.ReadAllText` lewat `JMP` di `0x22e009d`.
Pada pemeriksaan pertama saya belum tahu nilai mana yang dipilih jika
kunci yang sama muncul di kedua berkas.

**Pembaruan A18–A19.** [Bab 09](09-konfigurasi-startup.md) menelusuri
`LastServer`. Pada jalur yang berhasil memuat kedua objek, tiap kunci
lokal memperbarui tabel hasil pembacaan global di memori. Pemeriksaan
keberadaan berkas lokal yang gagal justru mengarahkan `LoadOrDefault`
ke penulisan nilai bawaan, meskipun objek global tersedia. Ini dua
cabang kode; saya belum mengamati cabang yang diambil saat sesi 6.

### A03–A04 · Jalur katalog yang dapat diperiksa terpisah

`ResourcePatcher.Initialize` membuat strategi Addressables, tabel dan
media. Konstruktor `TablePatchStrategy` merujuk literal 16147 dan
16148 (`TableCatalog.bytes`, `TableCatalog.hash`); strategi media
merujuk 11182 dan 11183. Pada `ResourcePatcher.LoadLocalCatalog`
(`0x1633aa0`) ada `CALL` ke strategi tabel di `0x1633af0` dan
`JMP` ke strategi media di `0x1633b04`.

Saya mengikuti cabang tabel: `TablePatchStrategy.LoadLocalCatalog`
memeriksa keberadaan, memanggil `AssetBundleService.LoadLocalHash`
di `0x16320ba` dan fungsi pembantu `0x2ead1c0` di `0x16320e9`.
Pembantu itu memanggil `UnityFileHelper.LoadBytes` di `0x2ead21e`;
ujungnya `File.ReadAllBytes`. Secara terpisah, `TableBundle.Deserialize`
memanggil `MemoryPackReader.ReadUtf8` dan pengecekan jumlah properti.
`TableBundleCRC` menggunakan `GetFilePath` dan `CRCService.Compute`.
Korelasi format dan nilai dibuktikan di [K-01](kontrak/katalog-lokal.md).
Belum ada rantai pemanggil lengkap yang menetapkan kapan jalur ini
dijalankan relatif terhadap pengambilan informasi server.

## 4. Dari bukti ke kode

### A05 · Ikuti satu perubahan keadaan: `0 → 1 → periksa kembali`

Coroutine adalah fungsi yang dapat menyerahkan pekerjaan, berhenti
sementara, kemudian melanjutkan pekerjaan. Metode `MoveNext` menentukan
langkah selanjutnya. Saya menggunakan token `0x0600efcc` untuk menemukan
`<InitGameData>d__139.MoveNext`, RVA `0xe16520`, lalu mengikuti cabang
yang membaca keadaan dan menyimpan hasil:

1. `0xe16613` membaca keadaan. Keadaan `1` menuju `0xe16920`, lalu ke
   jalur pemeriksaan bersama. `0xe16988` membandingkan `Data` dengan
   nol. Saya memeriksa bagaimana objek ini berbeda dari konfigurasi di disk.
2. Jika kosong, salah satu jalur menuju `0xe16b14`, panggilan langsung ke
   `DownloadServerInfoDataHttp2` (`0xddcc90`). Pembentuk iterator merujuk
   tipe 86995. Metadata kelas turunannya memperlihatkan state, current,
   objek pemilik dan tempat penyimpanan `request`.
3. `0xe16b1d` menyimpan hasil sebagai objek saat ini; `0xe16b29` menyimpan
   keadaan 1. Fungsi mengembalikan nilai benar. Ini titik tunggu yang
   dapat ditunjukkan, bukan bukti transaksi berhasil.
4. Lanjut atau tidaknya pekerjaan bergantung pada pemeriksaan berikutnya.
   Bila `Data` tetap kosong, cabang unduhan masih dapat dipilih.
   Ini tidak menetapkan jumlah percobaan, jeda atau hasil sesi.
5. Bila terisi, `0xe1698f` memeriksa `isInitOnlyServerData` (field 43589
   pada iterator 9881, `+0x28`). `InitApp` menulis **0** di `0xe16466`.
   Pada cabang nol, `0xe16b91` membaca ulang `Data`; `0xe16b9a` mengambil
   `DefaultConnectionGroup` bila objek masih ada. Nilai itu dikirim ke
   `GameConfig.SetLastServer` di `0xe16be1`. Pada cabang bukan nol,
   `0xe16ab0` memanggil `FindLastServer`, lalu langsung menuju akhir.
   Saya tidak melihat nilai kembalian itu disalin ke `Data` di sini.

### A06 · Membedakan objek, pilihan lokal dan permintaan

Saya menelusuri penunjuk objek sebelum membaca offset. Nomor yang sama
dapat berarti hal berbeda pada tipe berbeda. Misalnya, `+0x18` pada
iterator menyimpan pekerjaan saat ini, sedangkan pada tipe 9765 ia
menyimpan hasil. Tipe 9765 saya sebut **pengelola** karena nama aslinya
tidak menjelaskan tugasnya.

| Pemilik | Bukti bidang di metadata dan badan metode |
|---|---|
| Pengelola 9765 | `get_Instance` di `0xddd000`. Field 43137 `+0x10` bertipe `String`. Field 43138 `+0x18` bertipe 9760, cocok dengan `get_Data` di `0xddd060` dan `set_Data` di `0xddcb40`. `get_DataHash` membaca `+0x20`, `get_LastErrorMessage` membaca `+0x28`. |
| `ServerInfoData` 9760 | Field 43119 `+0x10` adalah `DefaultConnectionGroup` (`String`, pembaca `0xdc6890`). Berikutnya `ConnectionGroupsJson` dan `DefaultConnectionMode` (`String`), lalu `ConnectionGroups` (larik `ServerInfoConnectionGroupData`). |
| Iterator unduhan 9763 | `+0x20` menunjuk pengelola 9765; `+0x28` menyimpan `request` bertipe `Http2DownloadMessage` (11308). `0xddcce1` memasang referensi pemilik. |

`SetLastServer` dan `FindLastServer` memakai kunci `LastServer`
(literal 10639). Saya memeriksa **hanya keberadaan, tipe dan kekosongan**
di `StringTable`: nilai ini string terisi di `LocalConfig.json` dan
kosong di `GlobalConfig.json`. Saya tidak menemukan tiga kunci
`ServerInfoData`, `DefaultConnectionGroup`, `ConnectionGroupsJson`
di dua `StringTable` itu. Temuan terbatas ini tidak menyingkirkan
cache lain. Pilihan tersimpan sendiri tidak membuktikan `Data` tersedia.

**Sebelum pemeriksaan bersama.** Pada jalur non-editor, `0xe166aa` dan
`0xe166af` menulis `TeenVersion=false` dan `StoreType=6` (`STEAM`)
pada `GameMain`. Instruksi di `0xe166f6` dan `0xe166fb` membaca keduanya.
`PlatformUtils`, metode 26299 di `0xe1671b`, menerima kedua nilai dan
menghasilkan string. `0xe1673a` meneruskannya ke metode 60479 yang
menulis `+0x10` pengelola di `0xddcc73`. Jalur berikut juga merujuk
`ResourceService.Load<TextAsset>` dan literal `GameMainConfig`
(`0xe16754`, `0xe1675b`), `TextAsset.get_bytes` dan pembacaan opsi
`SkipTutorial` serta `ToyLogin`. Nama opsi ini tidak menunjukkan asal
`ServerInfoData`. Keadaan 1 kembali ke pemeriksaan tanpa mengulangi
seluruh jalur persiapan itu.

### Dari string sampai hasil yang diuji

Saya memeriksa `MoveNext` unduhan (60491, token `0x0600ec4c`, rentang
`0xddd130` sampai sebelum `0xde2b51`). Untuk menelusuri lompatan tidak
langsung saya catat alamat relatif yang disimpan ke tabel dan pilihan
instruksi bersyarat. Saya ikuti kedua tujuan bila nilai syarat tidak
diketahui. **Diamati pada artefak:** rujukan,
operasi dan tipe dalam tabel berikut. **Dugaan:** gabungannya merupakan
satu perjalanan permintaan. Jalur yang tersambung pada peta instruksi
belum tentu dapat ditempuh dalam satu eksekusi.

| Tahap | Jejak dan batas |
|---|---|
| Bentuk | `0xddf5b4` membaca string pengelola. `0xddf96e` memanggil konstruktor `Http2DownloadMessage`. Konstruktor induk mengisi `URL` dan `MethodType` (`0x100794a`, `0x1007956`), lalu memakai slot 8 `Init`. |
| Pilih metode | Jumlah 32 bit `0x83564a04 + 0x7ca9b5fc` menjadi nol. Angka kedua adalah isi awal `.data` di `0xdaa0634`. Nol cocok dengan `HttpMethodType.GET`. Cabang nol di `0x1007aa5` menuju konstruktor `0x1007b83`, yang meneruskan `HTTPMethods.Get` di `0x4fee72–0x4fee78`. **Kandidat GET**: memori dapat berubah dan saya belum mengamati permintaan. |
| Tunggu | `Init` merujuk callback 71880 di `0x1007b4e`. Di iterator unduhan, `0xddfc29` cocok dengan slot 9 `Send`, `0xddfd76` menyimpan hasil sebagai pekerjaan saat ini. Dalam `<Send>d__24.MoveNext`, `0x1008533` memanggil `HTTPRequest.Send` bila ada permintaan. `0x1008549–0x1008557` menguji `completed` dan keberadaan permintaan. |
| Periksa | `OnRequestFinished` memiliki cabang `Finished=3` ke `HTTPResponse.get_IsSuccess` di `0x1007d89`. Pembaca menerima status 200–299 atau 304. Jika respons lolos dan `WebRequest` masih ada, `0x1007da5` mengisi `WebResponse`. Instruksi `completed=true` di `0x10080f0` juga dapat dicapai tanpa pengisian itu. |
| Baca | `0xde0342` cocok dengan slot 4 `get_Error`. `String.IsNullOrEmpty` di `0xde0421` memilih arah `0xde043a` bila benar atau `0xde0496` bila salah. Di jalur pertama `0xde09d4` cocok dengan slot 6 `get_DownloadText`. Pembaca ini memanggil `get_DataAsText` di `0x10077bf` atau mengembalikan string kosong bila objek atau hasilnya tidak ada. |
| Simpan | `0xde0a59` memanggil metode 60475 (`String → ServerInfoData`). `0xde0a6f` menulis hasil ke `Data`. Metode 60476 menerima teks yang sama di `0xde0b5d`, lalu `0xde0b73` mengisi `DataHash`. Nama properti tidak menetapkan algoritma hash. |
| Galat | Jalur `0xde0496` memiliki penulisan nol ke `Data` di `0xde2888`, ke `DataHash` di `0xde0cdd` dan pengisian `LastErrorMessage` di `0xde11b4`. Ini cabang lain dari pembacaan teks. |

**Dua tingkat pembacaan JSON.** Satu metode generik dapat membaca
beberapa tipe data. Di metode 60475, rujukan generik
622508 (`0xdda9d8`) memilih `JsonConvert.DeserializeObject<ServerInfoData>`.
Saya mencocokkan penyimpanan sementara `+0xa0` dengan pembacaan di
`0xdda92c` dan panggilan `0xdda937`. Hasil pada `+0x38` dibaca untuk
panggilan ke metode 60438 di `0xddb7d3` dan untuk pengembalian di
`0xddb854`. Di 60438 saya menemukan jalur dari `ConnectionGroupsJson`
(`0xdd31d3`, `0xdd68d1–0xdd68dc`) ke pembaca untuk larik
`ServerInfoConnectionGroupData[]` (622505, `0xdd2f4a`), lalu ke
`ConnectionGroups` (`0xdd2f57`, `0xdcaa3b`). Kedua pemanggil memakai
alamat native `0x2d3cc20`. Argumen tipe yang berbeda menjelaskan
mengapa alamat saja tidak cukup. Saya belum memiliki contoh teks
masuk, aturan nilai kosong atau bukti field wajib di jaringan.

**Pengecualian dan pembersihan.** Tabel pengecualian PE menunjuk struktur
di `0xcd218d0`. Penangan `0xde2b60` mengembalikan alamat kelanjutan
`0xde1374` di `0xde3136`. Dari sana, bila pemilik ada, `0xde146b`
menghitung alamat `Data` dan `0xde146f` mengosongkannya. Saya tidak
menyamakan ini dengan penghapusan setiap hasil sukses. Secara terpisah,
`<>m__Finally1` di `0xde3340` membaca `request` dan merujuk `IDisposable`.
Slot 12 tipe 11308 menunjuk `Dispose` (71887). Jalur pembersihan
71888 memiliki panggilan pelepasan `HTTPRequest` dan `HTTPResponse`.
`0xde2218` mengosongkan **request iterator**, bukan `Data` pengelola.
Belum semua perpindahan lewat pengecualian dan pemanggilan virtual teruji.

### Cache HTTP pada jalur unduhan

**A17 · Diamati pada artefak.** Apakah katalog di disk bisa menjelaskan
hasil dari `get_DownloadText`? Saya memisahkan tiga keadaan: objek `Data`
dalam memori, katalog aset di profil dan cache respons milik pustaka
BestHTTP. Saya mengikuti satu nilai, **`DisableCache=1`**, dari pembentuk
permintaan sampai pemeriksaan cache.

| Langkah | Jejak instruksi dan akibat |
|---|---|
| Temukan objek | Dalam `Http2DownloadMessage.Init` (71877), dua cabang konstruktor di `0x1007b18` dan `0x1007b83` bertemu di `0x1007b88`. `0x1007b8c` menyimpan `HTTPRequest` sebagai `WebRequest` (field 53492, `+0x60`). |
| Atur flag sesudah konstruktor | Sesudah `AddHeader`, `0x1007bb7` membaca `WebRequest` lagi. `0x1007bc0` memberi 1 dan `0x1007bcf` melompat ke `HTTPRequest.set_DisableCache` (151679). Bila keadaan `+0xe4` bukan `Processing=2`, `0x4fddac` menulis byte itu ke field 87418 `disableCache`, `+0x161`. Keadaan 2 menuju `NotSupportedException`. Nilai awal dari konstruktor saja tidak cukup. |
| Temukan pembaca | `<Send>d__24.MoveNext` membaca `+0x60` di `0x1008522` dan memanggil `HTTPRequest.Send` di `0x1008533`. `0x502668` meneruskan ke `HTTPManager.SendRequest` (151616), yang memiliki jalur ke `HTTPCacheService.IsCachedEntityExpiresInTheFuture` di `0x4fb90f`. |
| Periksa cache yang masih berlaku | Bila pemeriksaan dukungan cache lolos, `0x9488ee–0x9488fe` menghitung `3 × (disableCache XOR 1)`. Untuk 1, hasilnya 0, berbeda dari 3. `0x948a8d` mengembalikan salah sebelum pencarian entri. Untuk 0, pemeriksaan dapat berlanjut; belum berarti ada entri. |
| Ikuti hasil salah | `0x4fb916 → 0x4fb97a`, lalu keadaan `Queued=1` di `0x4fb987` dan antrean peristiwa `Resend=5` di `0x4fb9af`, `0x4fb9ee`. Nama peristiwa ini tidak menghitung percobaan sebelumnya. Cabang lain merujuk callback 151623 yang dapat memanggil `TryLoadAllFromCache` di `0x4fcdf5`. |

Saya menguji dua kemungkinan lain dalam pustaka. `ConnectionHelper.HandleResponse`
membaca `Response.StatusCode` di `0x91cb05`. Untuk 304, indeksnya
`304 − 301 = 3`. Bit 3 pada **kedua** masker `0xc3` dan `0x34` nol.
Jalur ini mencapai `0x91cc13`. Bila `disableCache` masih 1, percabangan
di `0x91cc1a` melewati `LoadFromCache` di `0x91cc31`. Jadi penerimaan
status 304 oleh `get_IsSuccess` tidak menjamin adanya teks yang dapat
dipakai. Secara terpisah, di `TryStoreInCache` (`0x91d5fb–0x91d602`),
flag yang sama dapat melewati `Store` di `0x91d6d6`.

**Pembanding disk.** `SetupCacheFolder` menggabungkan hasil
`GetRootCacheFolder` dengan literal 9086 `HTTPCache` dan 10724 `Library`
(`0x9447c6`, `0x944a2b`). Ada jalur ke `persistentDataPath` di
`0x4fc623`. `SaveLibrary` menulis versi, `NextNameIDX` dan jumlah entri
kamus. `LoadLibrary` membaca versi, membaca indeks bila versi ≥ 2, lalu
membandingkan penghitung dengan jumlah entri di `0x945de3`. Untuk berkas
`Library` di akar [profil sesi 6](lampiran.md#profil-sesi-keenam), versi 3
dan jumlah 0 sesuai dengan panjang 16 byte. Itu satu keadaan **sesudah**
sesi. Saya tidak menganggap semua berkas bernama `Library` sebagai cache ini.

**Batas pencarian asal `Data`.** Saya mencocokkan rujukan tipe langsung
9760 dan 9765 pada field, parameter dan nilai kembali di metadata.
Saya menemukan tiga field (43136, 43138, 43143) serta empat metode
(60475, 60477, 60486, 60488). Konstruktor 60478 dan 60484 menyiapkan
string `+0x10`; saya tidak melihat keduanya memulihkan `Data` dari
`LastServer`. Pencarian ini tidak mencakup semua instansiasi generik,
refleksi, penulisan langsung atau perubahan sesudah inisialisasi.
Saya belum mengamati nilai flag, status, cache perantara lain, atau
asal teks pada satu eksekusi. Lihat [pemeriksa A17](lampiran.md#pembanding-sesi-keenam).

### Pemeriksaan sebelum masuk

`UIPatchDownload.OnOpened` menguji `_isFirstInstall` di `0xe3f50c`.
Nilai 1 memilih iterator `PatchForPrologue` (`0xe3f549`), selain itu
`PatchForInGame` (`0xe3f586`). Dalam `PatchForPrologue.MoveNext`,
`0xe6fa08` mengambil rujukan tipe 93937 (definisi 9944,
`PreCheckForEnterGame`); slot sementara `+0x738` dibaca di `0xe6a40d`
sebelum alokasi. Ini hubungan statis, bukan panggilan langsung dari tombol.

Pada `PreCheckForEnterGame.MoveNext` (`0xe70850`), saya mengikuti
hasil hingga tiga keluaran yang dapat dibedakan:

| Syarat lokal | Cabang |
|---|---|
| `Application.get_internetReachability` mengembalikan nol (`0xe70902`) | `ShowInternetNotReachableErrorPopup` di `0xe70948`. Ini indikator perangkat, bukan uji koneksi ke server. |
| `Data` kosong (`0xe709a2`) atau `String.IsNullOrEmpty(DefaultConnectionGroup)` benar (`0xe70a3e`) | `ShowServerConfigNotReceivedErrorPopup` di `0xe70a47`. |
| Lolos kedua pemeriksaan dan tindakan `isComplete` tersedia | `0xe70a5f–0xe70a61` memanggil tindakan dengan nilai benar. Ini kelanjutan lokal, bukan bukti masuk lobi. |

**Mengapa satu popup belum cukup?** Saya mengikuti tiga fungsi pembentuk
pesan sampai ke `LocalizeInBuildData.GetText`. `ShowDownloadFailedPopup`
dan `ShowServerConfigNotReceivedErrorPopup` merujuk literal **26378**
di `0xe7163a` dan `0xe7180a`. Yang kedua juga memanggil `String.Concat`
di `0xe71826`, sehingga keseluruhan teks belum tentu identik. Cabang
jaringan memakai **26377** di `0xe719ea`. Saya menemukan angka pembanding
untuk kedua kunci ini, judul dan tombol di [cache lokal](lampiran.md#kunci-popup).
Pesan dasar yang sama tidak menentukan apakah unduhan gagal atau grup
bawaan tidak tersedia setelah hasil dibaca.

```mermaid
sequenceDiagram
    participant L as Launcher
    participant U as Unity dan game
    participant D as Disk
    participant P as Platform
    participant S as Layanan belum dipastikan
    L->>U: UnityMain (A01)
    U->>P: Daftar callback negara (A02)
    Note over P: Sesi 6 mencatat galat SDK -2 (B11)
    P-->>U: Hasil akhir untuk logo belum diketahui
    U->>U: Pilih video logo dari string negara
    Note over U: Urutan aktual antar-scene belum lengkap
    U->>U: Persistent.GameStart memanggil InitApp (A07)
    U->>D: GameConfig.Load, periksa dua path
    D-->>U: Teks lokal bila tersedia
    Note over U: Bila kedua objek dimuat, terapkan nilai lokal per kunci (A18)
    Note over U,D: Jalur katalog ada, urutan relatif belum diketahui
    U->>U: InitApp menulis isInitOnlyServerData = 0
    alt Data kosong dan jalur unduhan dipilih
        U->>U: Simpan iterator unduhan dan state 1
        U->>U: Init menyetel DisableCache pada permintaan (A17)
        U-->>S: Kandidat GET, tujuan aktual belum diketahui
        S-->>U: Hasil aktual belum diketahui
        U->>U: Jalur pembaca teks atau galat, periksa lagi Data
    else Data terisi
        U->>U: Flag nol memanggil SetLastServer, selain itu FindLastServer
    end
    Note over U: Pada jalur prolog, periksa jaringan, Data dan grup
```

Garis utuh menggambarkan langkah kode, bukan pengukuran waktu. Garis
putus-putus menandai bagian yang belum dipastikan. Saya belum mendefinisikan
endpoint, protokol, nilai default server atau balasan. `Http2` pada nama
metode belum membuktikan versi HTTP yang dinegosiasikan.

## 5. Kesalahan dan koreksi

Ghidra gagal menyelesaikan impor `UnityPlayer.dll` dalam batas awal
330.000 ms. Kueri `search_strings` dan `search_procedures` berakhir
`provider_timeout`; ini bukan hasil pencarian kosong. Saya menandai
pertanyaan terbuka di REA lalu mengekspor bukti. Pada pemeriksaan
lanjutan, impor `GameAssembly.dll` melalui Ghidra juga mencapai
`provider_timeout` pada 330.000 ms. Saya menyimpan [pertanyaan U2](temuan.md#rea).
Hasil `open_binary` dan pemeriksaan resource PE tidak memberi badan
metode. Saya mencocokkan sendiri metadata, tabel kode dan instruksi
terpilih. Temuan RVA DLL berasal dari pemeriksaan mandiri.

Saya juga sempat membaca `Finished` sebagai 6. Nilai 6 adalah byte
tersandi dari `Int32` positif 3. Hasil dekode sesuai dengan pengurangan
3 di `0x1007d5f` dan [tabel cabang](lampiran.md#tipe-dan-cabang).
Sebaliknya, `HTTPMethods.Post` disimpan sebagai `Byte` bernilai 2;
membagi semua nilai dengan dua akan salah.

Kesalahan interpretasi kedua: pembacaan linear setelah `FindLastServer`
bisa memberi kesan bahwa unduhan selalu menyusul. Instruksi setelah
panggilan itu langsung menuju akhir metode. Kedua tindakan berada pada
cabang berbeda. Pemeriksaan berdasarkan urutan baris saja tidak cukup.

Awalnya A06 hanya dugaan karena offset `+0x18` dipakai banyak tipe.
Saya mengoreksinya dengan pemilik, deklarasi field, pembaca dan penulis.
Saya juga menarik dugaan bahwa `OnClickTouchToStart` langsung memulai
`PreCheckForEnterGame`: rujukan di `0xe41862` adalah 93935
(`PatchForInGame`), bukan 93937. Pencarian panggilan langsung mula-mula
hanya mencakup `.text` dan bahkan melewatkan pembanding `0xe16b14`.
Sesudah menyertakan bagian `il2cpp` dan memeriksa batas instruksi,
saya juga menemukan panggilan unduhan di `0x230daed` pada iterator
`Co_Logout`. Nama metode unduhan saja tidak mengidentifikasi startup.

## 6. Verifikasi dan cara mengulang

1. Ulangi pemeriksaan SHA-256 di [bab 01](01-identifikasi-klien.md).
2. Pada EXE ulangi operasi A01 dan bandingkan **instruksi panggilan**,
   bukan hanya daftar referensinya. Ekspor sebelum menutup target.
3. Ikuti [lampiran pemeriksaan statis](lampiran.md#panggilan) untuk
   membandingkan token, nama, batas fungsi dan tujuan panggilan. Hasil
   aktual untuk `0xe16b14` adalah `0xddcc90`. Cocokkan pula operasi
   file dan referensi literal; pembaca yang menghasilkan alamat lain
   harus diperiksa sebelum memakai kesimpulan bab ini.
4. Ulangi [pemeriksaan tipe dan cabang](lampiran.md#tipe-dan-cabang).
   Hasil pembanding: field 43138 bertipe 9760, slot teks 6, status
   `Finished` menuju `0x1007d7b`, dua argumen tipe JSON berbeda.
5. Periksa log setempat dengan `Test-Path` pada `Player.log` dan
   `Player-prev.log` di direktori profil bab 01. Di mesin ini keduanya
   `False`. Saya tidak menempatkan hasil tes pemeriksa Zig dalam kategori
   runtime game.
6. Untuk A17, ulangi [pembanding sesi keenam](lampiran.md#pembanding-sesi-keenam).
   Hasil `cache HTTP cocok` membandingkan instruksi di disk. Periksa
   jumlah entri di [profil](lampiran.md#profil-sesi-keenam) secara terpisah.

## 7. Batas kesimpulan

Pertanyaan pertama `PROMPT.md` baru **terjawab sebagian**. Untuk
membedakan informasi negara, cache, dan informasi server, saya masih
memerlukan jejak awal tersamarkan dari build yang sama: urutan waktu,
kondisi cache, transisi keadaan, hasil berhasil/gagal dan satu pasangan
masukan-keluaran yang dapat dihubungkan dengan konsumennya. Jejak perlu
menunjukkan apa yang terjadi ketika hasil tidak ada; nama field saja
tidak membuktikan kewajiban. Keputusan [Arisu](03-arsitektur.md) tetap
bersyarat sampai batas tersebut jelas.
