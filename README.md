# Kei

Proyek penelitian emulator server lokal Blue Archive Steam Windows.
Ada dua pemeriksa luring: `kei-katalog` untuk katalog dan CRC basis data,
serta `kei-jejak` untuk sesi Steam dan penanda log klien. Alur server
masih dalam tahap pembuktian.

## Menjalankan pemeriksa

PowerShell, Windows x64, dari akar proyek:

```powershell
.\zig.ps1 setup
.\zig.ps1 build test
.\zig.ps1 build -Doptimize=ReleaseSafe
$resource = 'D:\SteamLibrary\steamapps\common\BlueArchive\BlueArchive_Data\StreamingAssets\PUB\Resource'
.\zig-out\bin\kei-katalog.exe $resource
```

`setup` memasang Zig 0.17.1 ke `.tools` tanpa mengubah PATH.
Pengujian unit memakai data sintetis. Perintah `kei-katalog` memerlukan
instalasi game. Target acuan: App ID `3557620`, build `27374523`.

Untuk meringkas sesi setelah pembaruan terakhir, jalankan sesudah game
ditutup:

```powershell
.\zig-out\bin\kei-jejak.exe steam 'C:\Program Files (x86)\Steam\logs\content_log.txt'
```

[Bab 07](docs/07-jejak-startup.md) menjelaskan cara memeriksa pembanding
proses dan menggunakan mode `klien` tanpa mencetak isi log.

- [Buku teknis dan langkah reproduksi](docs/README.md)
- [Progres](docs/progres.md) · [Roadmap](docs/roadmap.md) · [Bukti](docs/temuan.md)
- [Astralis, Asterism dan keputusan tentang Arisu](docs/03-arsitektur.md)
