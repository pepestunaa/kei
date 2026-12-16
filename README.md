# Kei

Proyek penelitian emulator server lokal Blue Archive Steam Windows.
Hasil pertama adalah `kei-katalog`, pemeriksa luring untuk dua katalog
dan CRC basis data. Alur server masih dalam tahap pembuktian.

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
Pengujian unit memakai data sintetis; hanya langkah terakhir memerlukan
instalasi game. Target acuan: App ID `3557620`, build `27374523`.

- [Buku teknis dan langkah reproduksi](docs/README.md)
- [Progres](docs/progres.md) · [Roadmap](docs/roadmap.md) · [Bukti](docs/temuan.md)
- [Astralis, Asterism dan keputusan tentang Arisu](docs/03-arsitektur.md)
