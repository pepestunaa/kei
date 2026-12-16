# 01 · Mengidentifikasi klien Steam

## 1. Pertanyaan dan hasil

Saya memeriksa apakah instalasi ini memang Blue Archive Windows build
`27374523`. **Ya untuk 19 berkas yang saya bandingkan**: semuanya cocok
dengan catatan depot lokal Steam. Klien menggunakan Unity `2021.3.56f2`
dan IL2CPP. Saya menemukan string versi aplikasi `1.96.485453`. Nilai
region terakhir `asia` berasal dari profil lokal; tidak melekat pada
semua salinan build. Pada pemeriksaan lanjutan B06 saya mencocokkan satu
berkas tambahan untuk mengetahui skrip yang terpasang pada objek scene.
Lihat [daftar bukti](temuan.md).

## 2. Kondisi awal

Pada 16 Desember 2026 saya mulai dari `D:\coding\Kei` yang hanya berisi
`PROMPT.md`. Saya menggunakan Windows x64, PowerShell Desktop
5.1.26100.10248, Git 2.49.0.windows.1, Python 3.12.10, DUMPBIN
14.43.34809.0, MCP REA 6.7.0 dan Ghidra 12.1.4. Analisis dilakukan atas
berkas di disk tanpa meluncurkan game. Tidak diperlukan login.

```powershell
Set-Location D:\coding\Kei
$steamApps = 'D:\SteamLibrary\steamapps'
$game = Join-Path $steamApps 'common\BlueArchive'
$data = Join-Path $game 'BlueArchive_Data'
$local = Join-Path $HOME 'AppData\LocalLow\Nexon Games\Blue Archive'
$acf = Join-Path $steamApps 'appmanifest_3557620.acf'
Select-String -Path $acf -Pattern '"(appid|installdir|buildid|TargetBuildID|3557621|manifest|language)"'
```

## 3. Pekerjaan yang dilakukan

### Tiga identitas yang berbeda

Steam menyimpan App ID `3557620` (produk), Build ID `27374523` (rilis)
dan `InstalledDepots → 3557621 → manifest = 3683023932222267880`
(daftar distribusi berkas). `installdir = BlueArchive`, `TargetBuildID`
juga `27374523`. `lastupdated = 1797263822` berarti 14 Desember 2026
15:57:02 UTC di mesin ini. Bahasa Steam `english` tidak menyatakan region.

**Mengapa dua hash?** Hash adalah sidik jari dari byte berkas. Saya
membandingkan SHA-1 dengan kolom isi milik Steam, lalu menyimpan SHA-256
untuk membandingkan sesi Kei secara mandiri. Manifest lokal sendiri
memiliki SHA-256 `b98737027b6ef76d1b806d056fd0010479e954cd8386dec44b410582ee7cfd16`.
Ini pemeriksaan kesesuaian dengan cache, bukan autentikasi tanda tangan
Valve. Contoh `BlueArchive.exe`: 664.560 byte, SHA-1
`fbd5658cfd29127556204885bf495d7a320b2d26`.

```mermaid
flowchart LR
    A[App manifest ACF] -->|depot dan nomor manifest| B[Manifest depot di depotcache]
    B -->|nama dan SHA-1 isi| C{Sama?}
    D[19 berkas instalasi] -->|SHA-1 aktual| C
    D -->|SHA-256 aktual| E[Daftar bukti Kei per build]
    C -->|ya| F[Gunakan bukti untuk build ini]
    C -->|tidak| G[Catat varian dan teliti perbedaan]
```

### Isi instalasi, bukan tebakan dari ekstensi

| Berkas atau kelompok | Yang saya baca | Makna dan batasnya |
|---|---|---|
| `BlueArchive.exe`, `UnityPlayer.dll` | REA memberi PE32+, machine `34404` = `0x8664`. EXE mengimpor `UnityMain`. | PE adalah format program Windows. Keduanya x86-64; launcher menyerahkan kendali ke Unity. |
| `GameAssembly.dll` | 248.248.256 byte; ekspor `il2cpp_init`, `il2cpp_domain_get`, `il2cpp_runtime_invoke`, `il2cpp_shutdown`. | IL2CPP mengubah kode terkelola menjadi kode native. Tabel nama assembly tidak dengan sendirinya berisi badan metode C#. |
| `il2cpp_data\Metadata\global-metadata.dat` | 36.302.904 byte. Awalan `AF 1B B1 FA 1F 00 00 00`: penanda `0xFAB11BAF`, versi 31. | Menyediakan nama, tipe, field dan token metode. Alamat kode harus dicocokkan dengan DLL build yang sama. |
| `app.info`, `boot.config` | `Nexon Games` / `Blue Archive`; `gc-max-time-slice=3`, `single-instance=`, `nolog=`. | Menjelaskan kandidat lokasi data dan konfigurasi awal. `nolog=` saja tidak memastikan alasan ketiadaan log. |
| `globalgamemanagers`, `level0`, `level1` | Versi Unity di offset 48, string aplikasi di 4644. Ada tiga nama scene: `LogoVideo`, `GameMain`, `EmptyScene`. `level0` memuat `UILogo`, `level1` memuat `GameMain`. | Scene adalah satu susunan objek Unity. Daftar build memberi kandidat urutan, bukan rekaman pemuatan. |
| `RuntimeInitializeOnLoads.json` | 42 deklarasi, termasuk `BootstrapEntrypoint.OnBeforeSceneLoad`, `ExternalPlatformSteamForUnity.SignUpPlatform`, `GraphicsManager.OnRuntimeMethodLoad`. | Menunjukkan titik masuk yang didaftarkan. Jumlah deklarasi bukan jumlah callback yang dijalankan. |
| `ScriptingAssemblies.json` | 144 nama, antara lain `BlueArchive.dll`, `Unity.Addressables.dll`, `FlatBuffers.dll`. | Daftar komponen. Keberadaan FlatBuffers tidak menentukan format lalu lintas. |
| `StreamingAssets\aa\settings.json` | `StandaloneWindows64`, Addressables `1.19.19`, `m_DisableCatalogUpdateOnStart=true`. | Addressables memetakan kunci aset ke lokasi. Dua kunci hash menunjuk ke `persistentDataPath/catalog_Remote.hash`, katalog ke `catalog_Remote.bytes`. Pembaruan khusus game masih mungkin. |
| `StreamingAssets\PUB\Resource\Catalog` | Pasangan `.bytes`/`.hash` untuk `TableBundles`, `MediaResources`, `Windows`. Berkas Windows mulai `CCDB`, pembandingnya 32 karakter heksadesimal. | Katalog memberi indeks, bukan data pemain. Bentuk Windows berbeda dari dua katalog di [K-01](kontrak/katalog-lokal.md). |
| `Preload\TableBundles`, `GameData\TableBundles` di bawah `Resource` | Empat `.db` dan 16 ZIP di Preload, 6.445 ZIP di GameData. Keempat `.db` tidak berawalan `SQLite format 3`. | CRC dapat diperiksa tanpa menafsirkan isinya. Belum ada dasar membaca skema sebagai SQLite biasa. |
| `Preload\TableBundles\Excel.zip` | REA: satu akar dan 64 anggota direktori pusat. Python `zipfile` menemukan bit enkripsi pada 64/64 entri. | Nama dapat dibandingkan dengan `Includes`. Saya tidak menggunakan isi anggota. |

### B06 · Dari objek scene ke skrip

Nama `GameMain` saja tidak memberi tahu saya skrip mana yang aktif.
Saya mencocokkan `BlueArchive_Data/globalgamemanagers.assets` (2.091.760
byte) dengan SHA-1 depot `8835e629adbc344e80d0506f1e2dee589728b616`.
SHA-256 tambahannya `539977e806486d6292d11c44d8e511c0c877c3f99dc1f34922aeca5c84b752cb`.
Saya mempertahankan daftar awal 19 berkas sebagai acuan tersendiri.

Pada kedua scene, `fileID=1` menunjuk ke entri eksternal pertama, yaitu
berkas tambahan tadi. `pathID` memilih objek di berkas itu. Saya membaca
referensi `m_Script` pada komponen `MonoBehaviour`, memeriksa daftar
komponen balik di `GameObject` pemilik, lalu membaca nama kelas dari
`MonoScript`. Angka sebelum `@` adalah ID desimal, sesudahnya offset
berkas heksadesimal.

| Scene | Pemilik | Komponen | Skrip di berkas eksternal | Kelas di `BlueArchive.dll` |
|---|---|---|---|---|
| `level0` | 6 `UILogo` | 35 @ `0x1c68` | 1299 @ `0x68a60` | `UILogoVideoPlayer` |
| `level1` | 10 `Persistent` | 178 @ `0x5920` | 2322 @ `0x84a20` | `Persistent` |
| `level1` | 6 `GameMain` | 175 @ `0x5718` | 6738 @ `0xfeda8` | `GameMain` |

Ketiga komponen berstatus `m_Enabled=1`. Pemilik dan semua induknya
berstatus `m_IsActive=1` pada disk. Referensi induk `Transform` di
`level1` adalah `77 → 81 → null`: `GameMain` anak `Persistent`.
Ini menghubungkan [pemicu startup](06-pemicu-dan-region.md) dengan
susunan objek yang disimpan, belum dengan urutan callback saat bermain.

### Cache dan log

Saya hanya mengambil properti yang relevan. `LocalConfig.json` dan
`GlobalConfig.json` memiliki `NumberTable`, `StringTable`, `BoolTable`.
`LocalConfig.StringTable.LastRegion` dan `LastConnectSaveData.Region`
sama-sama `asia`. `DeviceOption.Language` = `En`. Hasil persisten bisa
berasal dari sesi atau build lain. Tidak ada `Player.log` atau
`Player-prev.log` di akar profil saat diperiksa. Tujuh `.log` di bawah
profil berada di WebCache, sembilan `.log` instalasi di bawah plugin.
Saya tidak mempunyai urutan pesan game dari log-log tersebut. Tidak
perlu membagikan seluruh konfigurasi atau log untuk mengulang pemeriksaan.

## 4. Dari bukti ke kode

Saya mengikuti `catalog_Remote.bytes` dari `m_CatalogLocations` ke disk.
Panjang cache dan `Catalog\Windows\catalog_Windows.bytes` sama,
72.746.683 byte, dan SHA-256 keduanya
`493b14adad60d018c1ee6197df7d0d7cae001109856fdfcfcf8f0f75d5772b3a`.
Isi `.hash` juga sama setelah mengabaikan akhir baris (34 vs 32 byte).
Nama **Remote** tidak membuktikan ada unduhan. Sebaliknya, data sudah
tersedia secara lokal pada saat saya mengukurnya. Untuk pemeriksa pertama
saya memilih dua pasangan lain yang mempunyai rumus pembanding teruji.

## 5. Kesalahan dan koreksi

Saya menemukan berkas pendamping analisis dan catatan patch lama di
samping DLL serta metadata. Menyimpulkan bahwa DLL sekarang dimodifikasi
dari nama berkas itu akan keliru. Saya menguji dugaan tersebut dengan
manifest depot: `GameAssembly.dll`, `global-metadata.dat` dan 17 berkas
lain cocok. Saya tidak memasukkan pendamping tadi ke daftar rujukan dan
tidak mengubahnya. Demikian pula versi PE `2021.3.56.6715685` adalah
versi komponen Unity, bukan Build ID Steam.

## 6. Verifikasi dan cara mengulang

Jalankan blok awal, kemudian:

```powershell
$list = Get-Content .\docs\bukti\27374523.sha256
foreach ($row in $list) {
    $hash, $file = $row -split '  ', 2
    $path = Join-Path $game $file
    if ((Get-FileHash -LiteralPath $path -Algorithm SHA256 -ErrorAction Stop).Hash -ne $hash) {
        throw "Berbeda: $file"
    }
}
"Cocok: $($list.Count)"
Get-Content "$data\app.info", "$data\boot.config"
(Get-Content "$data\RuntimeInitializeOnLoads.json" -Raw | ConvertFrom-Json).root.Count
(Get-Content "$data\ScriptingAssemblies.json" -Raw | ConvertFrom-Json).names.Count
$aa = Get-Content "$data\StreamingAssets\aa\settings.json" -Raw | ConvertFrom-Json
$aa.m_CatalogLocations | Select-Object m_Keys,m_InternalId
```

Hasil aktual: `Cocok: 19`, 42, 144. Untuk pembanding kedua, lihat
[pemeriksaan depot](lampiran.md#depot) dan untuk B06 ulangi
[pemeriksaan scene](lampiran.md#scene). Bila Visual Studio
Developer PowerShell tersedia, periksa juga:

```powershell
dumpbin /imports "$game\BlueArchive.exe" | Select-String 'UnityPlayer|UnityMain'
dumpbin /exports "$game\GameAssembly.dll" | Select-String 'il2cpp_(init|domain_get|runtime_invoke|shutdown)$'
```

Di MCP REA saya memeriksa `binary_session({})`, lalu `open_binary`
untuk target native secara bergiliran. `inspect_pe_resources` memakai
path absolut; khusus `GameAssembly.dll` saya beri `max_file_bytes=268435456`.
Hasilnya tidak ada direktori resource PE pada DLL itu. Untuk `Excel.zip`
saya memakai `open_binary`, `inspect_artifact({detail:"summary"})`.
Saya mengekspor lewat `export_evidence_bundle` ke nama baru di
`.opencode/evidence/27374523/` sebelum setiap `close_binary`. Lihat
[ID dan batas REA](temuan.md#rea). Panduan berikutnya:
[alur awal](02-alur-awal.md).

## 7. Batas kesimpulan

Tidak semua 35.909 catatan manifest diperiksa satu per satu terhadap disk.
Identitas build ini juga tidak membuktikan versi backend, lokasi fisik
pemain, asal cache, atau keberhasilan login. Jika satu hash berbeda, buka
catatan terpisah sebelum menggunakan alamat dari bab berikutnya.
