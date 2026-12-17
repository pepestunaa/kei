# Kei

Proyek penelitian emulator server lokal Blue Archive Steam Windows.
Lima pemeriksa luring dapat diuji tanpa menjalankan game: `kei-katalog`
untuk katalog, CRC basis data, anggota ZIP dan jalur media, `kei-jejak` untuk sesi Steam dan
penanda log, `kei-konfig` untuk prioritas konfigurasi, `kei-ccdb`
untuk membandingkan katalog Windows dengan profil atau mengukur bundle,
dan `kei-preset` untuk riwayat formasi. U01 tentang
titik wajib balasan server masih terbuka.

## Menjalankan pemeriksa

PowerShell, Windows x64, dari akar proyek:

```powershell
.\zig.ps1 setup
.\zig.ps1 build test
.\zig.ps1 build -Doptimize=ReleaseSafe
```

`setup` memasang Zig 0.17.1 ke `.tools` tanpa mengubah PATH.
Tes unit memakai data sintetis. Untuk menguji hasil build tanpa
instalasi game, jalankan `python .\tests\regresi_cli.py` dengan Python
3.12 dan `xxhash` 4.0.2. Lihat [regresi CLI](docs/27-pemeriksa-preset.md#6-verifikasi-dan-cara-mengulang).

Contoh dengan berkas asli sesudah game ditutup (App ID `3557620`,
build `27374523`). Setiap perintah dapat dijalankan sendiri:

```powershell
$assets = 'D:\SteamLibrary\steamapps\common\BlueArchive\BlueArchive_Data\StreamingAssets'
$resource = "$assets\PUB\Resource"
.\zig-out\bin\kei-katalog.exe $resource
.\zig-out\bin\kei-katalog.exe anggota $resource
.\zig-out\bin\kei-katalog.exe media $assets
.\zig-out\bin\kei-jejak.exe steam 'C:\Program Files (x86)\Steam\logs\content_log.txt'
$profil = Join-Path $HOME 'AppData\LocalLow\Nexon Games\Blue Archive'
.\zig-out\bin\kei-konfig.exe $profil
.\zig-out\bin\kei-ccdb.exe $resource $profil
.\zig-out\bin\kei-ccdb.exe bundle $resource
Get-ChildItem -LiteralPath $profil -File -Filter '*FormationPresetSaveData.save' |
    ForEach-Object { .\zig-out\bin\kei-preset.exe $_.FullName }
```

[Bab 07](docs/07-jejak-startup.md) menjelaskan cara memeriksa pembanding
proses dan menggunakan mode `klien` tanpa mencetak isi log. [K-03](docs/kontrak/prioritas-konfigurasi.md)
membaca `GlobalConfig.json` dan `LocalConfig.json` lalu melaporkan
hitungan dan asal dua pilihan tanpa mencetak nilainya.
[K-04](docs/kontrak/katalog-windows.md) membedakan isi katalog, byte
mentah `.hash` dan teks penanda. Status 0 mencakup dua katalog sah
yang berbeda; baca baris `Perbandingan`.
[K-05](docs/kontrak/anggota-tabel.md) mencocokkan `Includes` dengan
nama anggota tiap ZIP tanpa mengekstrak berkas.
[K-06](docs/kontrak/jalur-media.md) menghitung jalur langsung dan
kandidat `.molru` dari `StreamingAssets`. Periksa `keduanya`, `tanpa`
dan `sisa` meskipun statusnya 0.
[K-07](docs/kontrak/bundle-windows.md) mencocokkan nama dan ukuran bundle
per grup tanpa profil. Selisih dilaporkan di baris `Berkas` dengan status 0.
[K-08](docs/kontrak/riwayat-preset.md) menghitung posisi kosong dan
terisi per berkas. `berbeda` mengukur selisih bentuk dari sampel lokal.

- [Buku teknis dan langkah reproduksi](docs/README.md)
- [Tutorial membangun Kei dari nol](docs/tutorial/README.md)
- [Progres](docs/progres.md) · [Roadmap](docs/roadmap.md) · [Bukti](docs/temuan.md)
- [Astralis, Asterism dan keputusan tentang Arisu](docs/03-arsitektur.md)
