# 08 · Galat negara dalam sesi yang mencapai lobi

## 1. Pertanyaan dan hasil

**Apakah klien berhenti jika `GetCountry` gagal?** Pada sesi keenam,
callback SDK mencatat `errorCode=-2`, lalu pengguna mencapai lobi dengan
cache dipertahankan. Jadi keberhasilan **permintaan negara yang tercatat
itu** bukan syarat untuk mencapai lobi pada percobaan ini. Saya belum
tahu apakah ada percobaan lain atau nilai apa yang akhirnya dipakai.

Untuk pertanyaan awal [U01](temuan.md), saya memeriksa `Data`, tempat
klien menyimpan objek informasi server di memori. Saat `Data` kosong,
`InitGameData` dapat menunggu pengambilan informasi itu. Pada jalur
unduhan, pembentuk permintaan menyetel
[`DisableCache=true`](02-alur-awal.md#cache-http-pada-jalur-unduhan).
Setelah sesi berakhir, indeks cache HTTP di profil berisi nol entri.
Ini mempersempit dugaan tentang asal `Data`, tetapi log tidak merekam
pemeriksaan `Data` atau transaksi tersebut. **Balasan server pertama
yang wajib diterima masih belum diketahui.**

## 2. Kondisi awal

Saya melanjutkan `0bab9b0` pada 16 Desember 2026 di `D:\coding\Kei`,
Windows x64, PowerShell 5.1, Zig 0.17.1, Python 3.12.10, `pefile`
2024.8.26, Capstone 5.0.7 dan REA 6.7.0. Waktu lokal mesin: UTC+7.
Saya memeriksa [identitas instalasi](01-identifikasi-klien.md):
Steam `3557620`, build dan target `27374523`, manifest
`3683023932222267880`, 19/19 SHA-256 dan berkas tambahan B06 cocok.

Pembanding awal saya ialah [empat sesi dan profil sebelum percobaan](07-jejak-startup.md).
Pengguna mengikuti [langkah diagnostik](progres.md#peluncuran-diagnostik),
melaporkan Play → Start → lobi → keluar lewat cara biasa sekitar 22:11,
tanpa membersihkan cache, lalu memulihkan Launch Options. Laporan layar
ini tidak memberi waktu per tombol. Saya memeriksa log dan profil lokal
setelah proses berakhir.

Untuk instruksi native saya memakai `GameAssembly.dll` dan metadata
IL2CPP versi 31 dari instalasi yang sama. Angka `0x…` untuk instruksi
adalah jarak dari awal modul (RVA). Ghidra sebelumnya mencapai batas
330 detik untuk DLL ini. Saya memakai [tabel metode dan instruksi](lampiran.md#panggilan)
serta [ekspor REA](temuan.md#rea); U2 dan U3 mencatat pertanyaan terbuka.

## 3. Pekerjaan yang dilakukan

### B10 · Pilih sesi berdasarkan proses

Saya mulai dari `content_log.txt:6533`, batas pembaruan 14 Desember
`22:57:02`. Saya memasangkan awal dan akhir `BlueArchive.exe` berdasarkan
ID proses, lalu membandingkan detiknya dengan status aplikasi dan konsol.
Semua nomor baris dimulai dari satu.

| Sesi 16 Des | Waktu lokal | `content_log.txt` | `gameprocess_log.txt` utama / pelepasan aplikasi | `console_log.txt` utama |
|---|---|---|---|---|
| 5 | 22:09:22–22:10:48 | 6663–6664 | 9398, 9404 / 9405 | 11935, 11940 |
| 6 | 22:10:56–22:12:11 | 6665–6666 | 9406, 9412 / 9413 | 11953, 11958 |

Sesi 5 tidak memakai `-logFile` dan kode keluar utamanya 0. Pada sesi 6,
baris 9406 memuat opsi dan path yang diminta. Berkas
`.opencode/evidence/27374523/startup-01.log` dibuat `22:10:56.815`,
terakhir ditulis `22:12:00.918`. `LastPlayed=1797433931` cocok dengan
akhir sesi 6. Kecocokan ini membedakan dua peluncuran yang hanya berjarak
delapan detik. Saya tidak mengaitkan laporan lobi dengan sesi 5.

### B11 · Baca pesan bersama jejak pemanggilnya

**Diamati saat dijalankan · log klien sesi 6.** Satu pesan dapat diikuti
sejumlah *frame*, yaitu baris yang menyebut fungsi dalam tumpukan
pemanggil. Baris berurutan dalam tumpukan bukan panggilan baru secara
kronologis. Saya memakai waktu yang dicetak bila ada dan nomor baris LF
untuk urutan dalam berkas.

| Baris LF | Yang saya temukan | Arti terdekat |
|---|---|---|
| 19–25 | `steamInitState` sukses, `HandleSteamInitState`, `SteamInit` dan `BootstrapEntrypoint` | Inisialisasi Steam, belum login game. |
| 49–56 | `SetInfaceMode` pukul `22:11:01`, `Toy:SetInfaceMode`, `PlatformServiceNexon:LoadLocatedCountryToy`, `CoInitalize`, `InvokeMoveNext` | Menghubungkan coroutine awal dengan layanan platform. |
| 82–84 | Konstruktor `NPAccountDesktop`, `NPAccountWindow`, `NPAccountSteam` dalam satu tumpukan | Mendukung hubungan tipe di [A08](06-pemicu-dan-region.md). Belum menunjukkan objek penerima setiap panggilan virtual. |
| 228–234 | `LoadLocatedCountry` pukul `22:11:02`, `Toy:LoadLocatedCountry`, `CoInitalize` | Jalur SDK terlihat pada sesi ini. |
| 238–242 | `GetDefaultHeaderForBoltRequest`, konstruktor `NXPToyGetCountryRequest`, `ExecuteGetCountry`, `CoInitalize` | Terlihat pembentukan permintaan. Header, pengiriman dan status transport belum teramati. |
| 250–254 | `loadLocatedCountry result(failed):`, `errorCode=-2`, `result={}`, callback `<loadLocatedCountry>b__0(NXPToyCountryResult)` dan `NXPToyMainThread:Update()` | SDK melaporkan parameter hilang atau format salah. Ini isi pesan galat, belum diagnosis penyebab atau status HTTP. |
| 256–264 | `GetAppDetails Successed : {}`, callback `<GetAppDetails>b__0(INXPResponse)` dan `ExecuteAsync` | Operasi rincian aplikasi Steam yang terpisah. |
| 267–269, 290, 662 | Frame `UnityEngine.Logger:Log(LogType, Object)` terakhir, `OnApplicationFocus`, kemudian `Crash!!!` dan akhir jejak tumpukan | Baris fokus dan galat tidak memberi waktu klik keluar. |

Saya mencari tanpa membedakan kapital di seluruh log: `OnLocatedCountryResponded`,
`GameMain`, `InitGameData`, `ServerInfo`, `ConnectionGroup`, `OnRequestFinished`,
`AccountAuth`, `Lobby` dan `FilterLog` tidak ditemukan. Lobi adalah
**pengamatan pengguna**. Saya tidak mengisi bagian kosong dari log dengan
urutan yang saya harapkan dari kode.

### B12 · Pisahkan profil, katalog dan cache HTTP

Saya membandingkan waktu penulisan terakhir dengan jendela sesi 6.
Tidak ada salinan antara sesi 5 dan 6. Waktu berikut tidak menunjukkan
kapan berkas dibaca, siapa penulisnya, atau apakah isinya berubah.

| Waktu | Artefak profil | Pemeriksaan setelah sesi |
|---|---|---|
| 22:11:05.808 | `LocalizeCodeInBuildDBSchema` | SHA-256 sama dengan B07. |
| 22:11:07.255–.256 | `catalog_Remote.bytes`, `.hash` | Katalog identik dengan instalasi. Selisih berkas hash hanya CRLF di akhir, 34 lawan 32 byte. |
| 22:11:21.217 | `LastConnectSaveData` | `ServerName` terisi dan sama dengan `StringTable.LastServer` lokal. Kedua pilihan region `asia`. |
| 22:11:31.169 | Satu berkas `LobbyCharacterSelectData` | Mendukung adanya aktivitas profil dalam sesi. Nama lengkap dan isinya tidak diperlukan untuk membuktikan laporan layar. |
| 22:11:58.901 | `Library` di akar profil | 16 byte, versi 3, indeks nama berikutnya 1, jumlah entri 0. Direktori `HTTPCache` kosong saat diperiksa. |
| 22:11:59.215 | `LocalConfig.json` | `LastServer` terisi. Pada `GlobalConfig.json` kunci itu kosong; waktu modifikasinya di luar sesi. |

Saya menguji dugaan bahwa profil menyimpan `ServerInfoData` langsung.
Saya mencari 11 teks terkait dalam UTF-8 dan UTF-16LE pada 156 dari 158
berkas biasa di akar profil (maksimum 16 MiB per berkas). Tidak ada
kecocokan. [Pemeriksa profil](lampiran.md#profil-sesi-keenam) mencantumkan
daftarnya. Cakupan ini tidak membaca subdirektori atau memecahkan format
biner lain. Saya juga memeriksa hubungan `Library` dengan pembaca dan
penulis BestHTTP, terpisah dari katalog Addressables.

### B13 · Periksa akhir proses

**Pengguna memilih keluar normal. Proses utama berakhir dengan galat.**
Saya mencocokkan tiga sumber untuk membedakan keduanya:

1. Pada `22:12:01`, rekaman ringkas proses Windows (*minidump*, `MDMP`,
   437.255 byte) mencatat `0xc0000005` di `ntdll.dll+0x1a12d`. ID dan
   detik pembuatan proses cocok dengan sesi 6. Salinan log di folder
   galat identik byte demi byte dengan `startup-01.log`.
2. Dua kejadian `Application` ID 1000 milik `BlueArchive.exe` mencatat
   `c0000005` pukul `22:12:02.500` dan `c000041d` pukul `22:12:06.283`.
   Keduanya memiliki ID proses, waktu mulai `22:10:56.646`, modul dan
   offset yang sama.
3. Steam mencatat akhir proses pendamping `UnityCrashHandler64.exe`
   (`9408,9411`) dengan `-1073741819` (`0xc0000005`), lalu proses utama
   (`9406,9412`) dengan `-1073740771` (`0xc000041d`). Keduanya pada
   `22:12:11`. Saya tidak memasangkan kejadian Windows ke pendamping
   hanya karena salah satu kodenya sama.

Lokasi pengecualian belum menunjukkan penyebabnya. Saya tidak memiliki
bukti bahwa galat negara, opsi log atau tindakan keluar memicu galat ini.

## 4. Dari bukti ke kode

### A13 · Mengapa log biasa bisa berhenti

**Diamati pada artefak.** [A12](lampiran.md#pencatatan-unity)
menghubungkan `Persistent.Awake` dengan `FilterLog` dan dua nama berkas
standar. Saya mengikuti jalur lain dalam metode itu: pengaturan jenis
pesan yang diteruskan oleh pencatat Unity.

| Langkah | Pemeriksaan di `GameAssembly.dll` |
|---|---|
| Temukan pencatat | `Debug..cctor` membentuk `Logger` dan menyimpannya di `Debug.s_Logger` (`0xad663f4`, `0xad66407`, field 130474 `+8`). Konstruktor mengaktifkan log dan memberi filter awal 3 di `0xad97e23–0xad97e27`. |
| Temukan metode yang dipanggil | `FilterLog` membaca `+8` di `0x24a1a84`, memilih `ILogger` (32977) slot 2, memberi 4 di `0x24a1bac`, lalu memanggilnya di `0x24a1bb1`. Untuk `Logger` (32979), awal antarmuka 4 + slot 2 = slot 6, metode 224543 `set_filterLogType`. Ia menulis `+0x1c`. |
| Uji satu pesan biasa | `NXPToyLogger.LogWithCallInfo` memanggil `Debug.Log` di `0xa707efc`. `0xad64720` memberi `LogType.Log=3` ke slot 3 antarmuka, yaitu slot 7 `Logger.Log` (224546). |
| Terapkan filter | Jika log aktif, `0xad9804f` membedakan `Exception=4` dari jenis lain. Untuk jenis 3, `0xad9810c–0xad98112` membaca filter; bila 4, kendali menuju akhir `0xad98148`, melewati keluaran. |

**Dugaan:** bila pengaturan itu berlaku, log biasa sesudahnya dapat
hilang meski klien terus berjalan. Saya menghitung 26 frame `Logger:Log`
Unity dengan tanda tangan di tabel B11, terakhir baris 267. Saya tidak
mengamati kapan filter dipasang atau bahwa semua pencatat memakainya.
Nama berkas berbeda membantu memperoleh log, tetapi tidak menjamin
semua pesan masuk.

SDK juga memiliki jalur `NXPToyFileLogger.WriteFile` (`0xa707f33`).
Di sana `isFileLogging` (`+2`) harus bernilai 1; konstruktor statis
`NXPToyLogger` mengisinya dengan 0 di `0xa7081b1`. Dari literal 1834,
28566 dan 1640 saya mencari `toy-*-log.txt` di instalasi, profil,
direktori sementara game, direktori bukti dan `Logs` di sebelah tiap
akar tersebut. Saya tidak menemukan berkas yang cocok. Nilai flag
akhir dan lokasi lain belum diketahui.

**Pemeriksaan lanjutan.** Dalam `InitApp`, setelah `LoadOrDefault`,
`0xe16273` memanggil `KibanaLoggingConfiguration.Initialize`. Saya
memeriksa apakah ini sumber lain untuk pesan biasa. `0xff0695` merujuk
`HandleException` (71520) dan `0xff06b5` melompat ke pendaftar
`Application.add_logMessageReceived`. Sesudah `get_isPlaying`, pengujian
di `0xff0703–0xff070d` menuju akhir jika aplikasi tidak dalam keadaan
bermain atau jenis pesan bukan `Exception=4`. Jalur ini belum memberi
saya jejak pesan biasa untuk menutup celah sesudah baris 267.

### A14 · Ikuti `-2` dan dua hasil yang tampak kosong

| Yang saya ikuti | Hubungan pesan dengan instruksi |
|---|---|
| `-2` pada baris 250 | Callback 189674 menguji `NXPResult.errorCode` di `0xa9113a6`. Jika nilainya bukan nol, kode memakai literal 25033, memanggil `ToString` secara virtual, lalu `NXPToyLogger.Log` di `0xa9113f5`. |
| `result={}` pada baris yang sama | Slot 3 dan 4 tipe 29410 menunjuk `NXPResult.ToString` dan `get_resultJson`. Pencatatan mendahului `getCountry` di `0xa911409` dan `0xa911442`. Di jalur ini masih ada pengisian hasil, `JsonUtility.ToJson`, `JSON.Parse` dan pemanggilan tindakan bila terpasang. Hasil saat dicetak tidak menetapkan nilai akhirnya. |
| Pilihan lokal | Metode 189667 membaca `NXPToyCommonDataManager.commonData` (112332) → `country` (109342). Ia membandingkan dengan string kosong di `0xa91124b`. Bila sama, ada jalur `Locale.getDefault` → `Locale.getCountry`; bila berbeda, string yang ada diteruskan. Referensi null memiliki cabang galat tersendiri. |
| `GetAppDetails` pada baris 256 | Callback 187258 membaca `INXPResponse` slot 0 dan 2. Syarat cabang pesan sukses: `HttpStatusCode.OK=200` (`0xa8b03f5`) **dan** `ResponseStatus.Completed=1` (`0xa8b0457`). Cabang gagal memakai literal 20633. Ini penafsiran atas jalur kode; kedua angka tidak dicetak pada baris sukses. |
| `{}` pada baris 256 | Slot 1 `get_Content` → `NXPSteamAppDetail.Load` di `0xa8b0605` → `ToString` di `0xa8b060d` → format 20634 → log di `0xa8b0641`. `Load` memanggil `JSON.Parse`. `ToString` menyusun kamus `String → Object` (597969) dari field dan memanggil `JsonUtility.ToJson` di `0xa8b1633`. Yang tercetak ialah hasil pemformatan objek, bukan salinan badan respons. |

Saya tidak menyamakan status operasi SDK ini dengan
[`Finished=3` di BestHTTP](02-alur-awal.md). Pesan sukses rincian
aplikasi tidak mengonfirmasi keberhasilan pengambilan `ServerInfoData`.

### A15 · Mengapa `asia` tidak menjelaskan hasil negara

Saya menemukan dua masukan berbeda ke `PlatformUtils.GetServerRegion`
(26318). Berikut **jalur statis**, bukan rekonstruksi klik pengguna.

| Jalur | Asal nilai dan tujuan |
|---|---|
| Inisialisasi platform | Callback 60939 dapat mengisi `CachedLocatedCountry` (`PlatformService +0x98`, field 43444). `InitializeToy` membacanya di `0xe0a043` atau `0xe0a0e6`. Pada cabang dengan `Data`, ada panggilan ke 26318 di `0xe0a18a`, lalu pencarian grup di `0xe0a249`. |
| Login di layar judul | `UITitle.OnLoginResponded` menyimpan `RetLogin` di `+0x168` (`0xe9e6e1`). Pada cabang klik ke 20663, `0xe9ecf8` dan `0xe9ed15` mengambil `RetLogin.COUNTRY` (`+0x38`, field 16327). `0xe9ed33` → `StartLoginWithAccountCheckNexon` → `StartLogin` (`0x2303e59`). |
| Penyiapan server saat login | `StartLogin` menyalin `country` ke `+0x20` iterator 3286 di `0x23040a5`, lalu meneruskan iterator ke `StartCoroutine` di `0x23040db`. Pada `MoveNext` 20803, `Data` kosong melewati penyiapan (`0x230c815`). Bila ada, `0x230c81b` membaca grup bawaan dan `0x230c81f` membaca `country`. `0x230c83d` memanggil 26318. `SetLastServer` dan `SetLastRegion` menyusul di `0x230c8ba` dan `0x230c930`. |

Salah satu penulis `RetLogin.COUNTRY` adalah callback 61008
`GetUserInfoToy`: `result` → `npsnUserInfo` → `signUpCountry` → `COUNTRY`
(`0xe0bb1f`, `0xe0bb2c`, `0xe0bba1`, `0xe0bc99`). Ada pula penyalinan
ke `CachedCountry` (`+0x60`, `0xe11354–0xe1135c`), berbeda dari `+0x98`.
Selain itu, saat meninggalkan logo, `ReleasePersistent` dapat mengosongkan
referensi layanan (`0xe20eec → 0xe13518`). `InitializeAsync` dapat
membuat objek baru (`0xe137c9–0xe13821`). Saya tidak mengasumsikan
bahwa kedua tahap memakai objek yang sama.

**Contoh pembanding:** `GetCountryLetterCode` (26321) memiliki jalur
huruf kecil, lalu `Enum.TryParse<CountryLetterCode>` (617998). Bila
penguraian gagal, `0x2488563` memberi `0x42` = 66 (`sg`). Bila berhasil,
`0x248856c` memakai hasil penguraian. Untuk indeks 0–248,
`GetServerRegion` membaca tabel `0xb0bc640`; di luar rentang itu nilai
awal 4 (`global`) dipertahankan. Kegagalan penguraian dan indeks di
luar rentang adalah dua kondisi berbeda.

Saya mencocokkan 249 indeks: 137 `global`, 59 `na`, **49 `asia`**,
3 `tw`, 1 `kr`. Misalnya `id` (61) dan `sg` (66) sama-sama menghasilkan
2 (`asia`). Ini contoh dari tabel, bukan identifikasi pengguna. Region
tersimpan tidak membuktikan bahwa pemulihan lewat locale berjalan.

### A16 · Dari pilihan server ke kemungkinan penulisan profil

Saya menelusuri arah sebaliknya dari `LastConnectSaveData`. Saya mencari
siapa yang **dapat** menyimpannya, kemudian menguji apakah waktu
`22:11:21.217` cukup untuk mengidentifikasi penulisnya.

1. `DeviceSaveDataRepository.Initialize` merujuk `Load<LastConnectSaveData>`
   (613186) di `0x1fea028`. `GetPath` memanggil `persistentDataPath` dan
   `Path.Combine`. Rujukan muat terpisah dari penyimpanan.
2. `LoginTask.HandleAccountAuthResponseMessage` → `AccountAuthStart`
   (`0x2304838`) → `Get<LastConnectSaveData>` (613182, `0x2304a28`) →
   `Update` (144939, `0x2304a65`) bila objek tersedia. `FindLastServer`
   dan `FindLastRegion` membaca `LastServer` dan `LastRegion` (10639, 10638).
   `Update` menyimpan hasilnya di objek pada `0x1fe8c32` dan `0x1fe8cbb`,
   sebelum memeriksa grup.
3. Di `0x1fe8d57`, `Data` null menuju jalur galat. Bila ada, `0x1fe8d69`
   memanggil `GetConnectionGroupRegion(name, region)` (60441).
   `ConnectionGroups` (`+0x28`) → `FirstOrDefault` (618993) dengan
   predikat 60447 yang membandingkan `Name` dengan string pilihan.
   Bila tak ada grup yang cocok, hasil null melewati penyimpanan
   (`0x1fe8d71 → 0x1fe8dce`).
4. Untuk grup yang cocok, `0xdd796e–0xdd797a` meneruskan `region` sebagai
   argumen bernama `version` ke `GetOverrided` (60456). Metode ini
   membuat salinan grup. Predikat 60473 memakai `StartsWith` atas
   argumen itu dengan `Name` entri pengganti. Bila daftar pengganti
   null, kosong atau tidak cocok, jalur `0xdd7cf8` mengembalikan salinan
   tadi. **Kecocokan pengganti bukan syarat penyimpanan.**
5. Dengan grup dan repositori tersedia, ada rujukan
   `Save<LastConnectSaveData>` (613190, `0x1fe8d9c`) dan panggilan tidak
   langsung di `0x1fe8dca`. Badan generik bersama `Save` (`0x3602980`)
   memiliki jalur ke pembantu `0x2ead330`, `JsonConvert.SerializeObject`,
   `UnityFileHelper.Save` dan `File.WriteAllText`. Ini kemampuan menulis,
   belum bukti target panggilan virtual atau hasil tulis pada sesi 6.

Saya menguji dugaan penulis tunggal. `SetDefaultData` (144940) memasang
tiga string kosong lalu memakai 613190 juga (`0x1fe8e8e`, `0x1fe8ebc`).
Ada pula `DeviceSaveData.Save` warisan yang memakai 613189 untuk tipe
dasar. `Validate` milik `LastConnectSaveData` mengembalikan benar di
`0x1fe8ab0`, sehingga jalur pengaturan ulang akibat validasi gagal belum
menjelaskan isi yang ditemukan. Pilihan terisi berbeda dari hasil
pengosongan saja. Waktu modifikasi tetap tidak membuktikan panggilan
`AccountAuthStart` atau asal `Data`.

[Bab 09](09-konfigurasi-startup.md) menelusuri sumber `FindLastServer`
dan `FindLastRegion`. Penyimpanan konfigurasi ke `LocalConfig.json`
memiliki pemanggil tersendiri, termasuk `GameMain.OnDestroy`.

## 5. Kesalahan dan koreksi

- **Nomor baris bergeser tiga.** `splitlines()` menempatkan galat pada
  253. Berkas memiliki 665 CRLF dan tiga CR tunggal pada baris LF 27, 30
  dan 31. [Fungsi `client`](../src/trace.zig) memisah hanya pada LF.
  Dengan `read_bytes().decode('utf8').split('\n')` saya mendapat 250
  untuk pesan dan 253 untuk frame callback.
- **19 label bukan 19 panggilan.** Ke-18 baris `CoInitalize` adalah
  frame `MoveNext`, masing-masing diikuti `InvokeMoveNext`. Label ke-19
  berasal dari awalan galat. Aturan batas nama [K-02](kontrak/jejak-startup.md)
  sengaja tidak mencocokkan `GetCountry` di tengah `ExecuteGetCountry`.
  `GetAppDetails` tidak ada dalam daftar. Saya memeriksa keduanya
  terpisah pada baris asli.
- **Batas pemeriksa.** Pencarian alamat metode biasa gagal untuk
  238006 (`FirstOrDefault`) dan 144935 (`Validate` induk). Saya memeriksa
  spesifikasi generik dan slot tipe konkret, bukan menganggap metode
  tidak ada. Untuk fungsi pendek tanpa rentang pengecualian PE saya
  berhenti pada instruksi kembali.
- **Pendaftaran pencatat tambahan.** Pemeriksa semula mengharapkan
  `call` di `0xff06b5`. Setelah saya periksa kembali, tujuannya benar
  (`0xad5c760`) tetapi instruksinya `jmp`. Saya mengoreksi jenis
  instruksi dan menguji lagi pengaturan callback serta filter jenis 4.
- **Bukti Windows.** `inspect_recorded_crash` REA 6.7.0 menangani
  core ELF Linux x86-64. Saya memeriksa struktur `MDMP` Windows langsung.
  `[IO.File]::ReadAllLines` ditolak saat Steam memegang log. Saya memakai
  `Get-Content` dengan pemeriksaan kecocokan sebelum membandingkan ID.

## 6. Verifikasi dan cara mengulang

Dari akar Kei setelah [pemeriksaan build](01-identifikasi-klien.md)
dan [build ReleaseSafe](07-jejak-startup.md#6-verifikasi-dan-cara-mengulang):

```powershell
$steam = 'C:\Program Files (x86)\Steam\logs\content_log.txt'
$trace = '.\.opencode\evidence\27374523\startup-01.log'
.\zig-out\bin\kei-jejak.exe steam $steam
.\zig-out\bin\kei-jejak.exe klien $trace
```

**Diamati saat dijalankan · Kei.** Saya mendapat enam pasangan, terakhir
pada baris 6665–6666, lalu 18 `CoInitalize`, `250 GalatNegara` dan
`Penanda teks=19 (sesi dan build belum dikaitkan)`. Saya memakai
[tiga log Steam](lampiran.md#sesi-steam) untuk pengaitan itu. Log yang
sudah berotasi atau sesi baru dapat mengubah hasil `steam`.

Berikut pembanding khusus berkas asli (Python tanpa `-O`). Saya menguji
identitas sebelum menggunakan nomor baris. Keluaran hanya hitungan.

```powershell
@'
from pathlib import Path
from hashlib import sha256
import re

p = Path('.opencode/evidence/27374523/startup-01.log')
data = p.read_bytes()
assert len(data) == 77486
assert sha256(data).hexdigest() == '028c11362da442852cc6722aa37f85c70f8002f622958b47fee601047a5514ed'
r = [''] + data.decode('utf8').split('\n')
assert data.count(b'\r\n') == data.count(b'\n') == 665
assert [i for i,s in enumerate(r) if '\r' in s[:-1]] == [27,30,31]
frames = [i for i,s in enumerate(r) if '<CoInitalize>d__2:MoveNext()' in s]
assert len(frames) == 18 and frames[-1] == 241
assert all('SetupCoroutine:InvokeMoveNext' in r[i+1] for i in frames)
assert re.search(r'steamInitState.{0,5}Success', r[19])
for i,part in [(49,'SetInfaceMode'), (54,'PlatformServiceNexon:LoadLocatedCountryToy'),
               (84,'NPAccountSteam:.ctor'), (228,'LoadLocatedCountry'),
               (232,'Toy:LoadLocatedCountry'), (238,'GetDefaultHeaderForBoltRequest'),
               (239,'NXPToyGetCountryRequest:.ctor'), (240,'ExecuteGetCountry'),
               (253,'<loadLocatedCountry>b__0(NXPToyCountryResult)'),
               (254,'NXPToyMainThread:Update()'), (256,'GetAppDetails Successed : {}'),
               (259,'<GetAppDetails>b__0(INXPResponse)'), (260,'<ExecuteAsync>'),
               (290,'Crash!!!'), (662,'END OF STACKTRACE')]:
    assert part in r[i], i
errors = [i for i,s in enumerate(r) if 'loadLocatedCountry result(failed):' in s]
assert errors == [250] and re.search(r'"errorCode"\s*:\s*-2\b',r[250])
assert re.search(r'"result"\s*:\s*\{\}',r[250])
assert re.search(r'(?i)missing.+parameters?.+incorrect.+format',r[250])
logs = [i for i,s in enumerate(r) if 'UnityEngine.Logger:Log(LogType, Object)' in s]
assert len(logs) == 26 and logs[-1] == 267
missing = 'OnLocatedCountryResponded GameMain InitGameData ServerInfo ConnectionGroup OnRequestFinished AccountAuth Lobby FilterLog'
text = data.lower()
assert all(word.lower().encode() not in text for word in missing.split())
print('frame',len(frames),'galat',errors,'logger',len(logs),'terakhir',logs[-1])
'@ | python -
```

Hasil aktual: `frame 18 galat [250] logger 26 terakhir 267`. Untuk
menguji bagian lain secara terpisah, gunakan pemeriksa
[profil](lampiran.md#profil-sesi-keenam), [akhir proses](lampiran.md#akhir-proses)
dan [instruksi](lampiran.md#pembanding-sesi-keenam). Berkas mentah tetap
lokal. Bila profil berubah, catat pengukuran baru; jangan mengubah angka
dalam catatan sesi ini agar cocok.

## 7. Batas kesimpulan

Saya belum menemukan rekaman transaksi terkait dalam pencarian lokal
HAR, SAZ, PCAP atau ETL. Akses Prefetch ditolak. Saat diperiksa,
kanal Kernel-File, DNS-Client dan WinINet tidak aktif; kanal Sysmon
dan WinHttp yang dicari tidak ditemukan. Tidak ada riwayat pembacaan
berkas yang dapat saya tarik dari pemeriksaan itu.

**U01 terbuka.** Yang akan membedakan hipotesis ialah jejak satu sesi
yang memperlihatkan keadaan awal `Data`, asal hasil bila kosong,
pembacaan teks atau galat, pemilihan grup dan kelanjutannya. Perlu juga
pembanding saat hasil tidak tersedia. Popup dasar [A11](02-alur-awal.md)
dan satu peluncuran identik belum memisahkan penyebabnya. Saya belum
menetapkan kontrak jaringan atau kebutuhan [Arisu](03-arsitektur.md).
