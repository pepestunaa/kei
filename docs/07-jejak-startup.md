# 07 · Empat sesi Steam dan titik tunggu startup

## 1. Pertanyaan dan hasil

**Kapan klien harus menunggu balasan server?** Saya bisa menunjukkan
kondisi yang diperiksa klien, tetapi belum bisa menunjuk balasan pertama
yang wajib tiba. Pada build `27374523`, `InitGameData` dapat menyerahkan
pekerjaan ke iterator unduhan bila objek `Data` kosong. Pada jalur prolog,
`PreCheckForEnterGame` juga memerlukan `DefaultConnectionGroup` yang
tidak kosong. Pilihan `LastServer` yang tersimpan di disk belum menjawab
apakah kedua syarat itu terpenuhi.

Sebelum [peluncuran diagnostik](08-sesi-diagnostik.md), saya menemukan
**empat sesi lengkap** di Steam. Semuanya mencatat awal
dan akhir proses utama, tetapi tidak menunjukkan kapan `Data` terisi.
Saya membuat [K-02](kontrak/jejak-startup.md) untuk mencari bukti
tambahan tanpa menyalin isi log ke laporan. **U01 tetap
terbuka** dan belum ada pembanding untuk menguji balasan server Kei.

## 2. Kondisi awal

Saya bekerja pada 16 Desember 2026 di `D:\coding\Kei`, Windows x64,
PowerShell 5.1 dan Zig 0.17.1. Saya mencocokkan App ID `3557620`,
`BuildID` dan `TargetBuildID` `27374523`, manifest `3683023932222267880`,
[19 SHA-256 acuan](bukti/27374523.sha256) serta berkas tambahan B06.
Log Steam berada di `C:\Program Files (x86)\Steam\logs`. Profil Unity
berada di `AppData\LocalLow\Nexon Games\Blue Archive` di bawah `$HOME`.
Semua waktu pada tabel memakai jam lokal mesin saat pemeriksaan (UTC+7).

Saya menetapkan kontrak di `79cbe2a`, menambahkan [alat dan tes](../src/trace.zig)
di `d455bcc`, lalu mengoreksi pembanding di `d524524`. Pemeriksaan statis
`694573b` memakai Python 3.12.10, `pefile` 2024.8.26, Capstone 5.0.7,
`xxhash` 4.0.2 dan ekspor [REA 6.7.0](temuan.md#rea). Saya menganalisis
log yang sudah ada. Saya belum meluncurkan game untuk percobaan ini.

## 3. Pekerjaan yang dilakukan

### Pasangkan proses sebelum menafsirkan waktu

Saya mulai di `content_log.txt:6533`. Pembaruan selesai pada
14 Desember pukul `22:57:02`, sesuai `LastUpdated=1797263822` di
manifest aplikasi Steam. Saya memakai waktu ini sebagai batas, lalu
membandingkan setiap pasangan status aplikasi dengan dua log lain.
Nomor baris dimulai dari satu. Pada kolom proses, dua angka pertama
menunjukkan awal dan akhir `BlueArchive.exe` dengan ID proses yang sama.
Angka setelah garis miring menunjukkan pelepasan **aplikasi**.

| Tanggal 2026 | Awal–akhir lokal | `content_log.txt` | `gameprocess_log.txt` | `console_log.txt` |
|---|---|---|---|---|
| 14 Des | 23:04:21–23:24:18 | 6568, 6570 | 9323, 9331 / 9332 | 11376, 11382 |
| 15 Des | 15:03:21–15:03:59 | 6591, 6592 | 9337, 9343 / 9344 | 11414, 11419 |
| 15 Des | 15:04:41–15:05:13 | 6593, 6594 | 9345, 9351 / 9352 | 11434, 11439 |
| 15 Des | 19:10:32–19:35:31 | 6617, 6618 | 9364, 9376 / 9377 | 11494, 11558¹ |

¹ `11558` mencatat proses pendamping. Lihat koreksi di bagian 5.
Keempat proses utama memiliki kode keluar 0. Ketiga log berasal dari
Steam. Ini pembanding independen untuk cara **alat Kei** memasangkan
baris, bukan tiga sumber independen tentang aktivitas dalam game.

Pada baris bertanggal sejak batas tersebut yang memuat `3557620`,
saya mencari delapan potongan teks tanpa membedakan kapital:
`GetCountry`, `LocatedCountry`, `DownloadServerInfoDataHttp2`,
`PreCheckForEnterGame`, `InitGameData`, `UILogoVideoPlayer`, `-logFile`
dan `-nolog`. Saya mendapat nol kecocokan dari 15 baris `content`,
24 `gameprocess` dan 78 `console`. Pencarian ini tidak mencakup baris
tanpa App ID. Angka nol tidak membuktikan bahwa suatu metode dilewati.

### Bandingkan profil dengan sesi terakhir

Saya membaca waktu modifikasi terakhir, yaitu waktu yang tercatat untuk
perubahan berkas, hingga ketelitian detik. Keempat waktu berada di dalam
jendela `19:10:32–19:35:31` pada 15 Desember.

| Waktu | Berkas | Yang bisa saya periksa lagi |
|---|---|---|
| 19:10:51 | `LocalizeCodeInBuildDBSchema` | [B07](lampiran.md#kunci-popup): 82 kunci unik, termasuk empat kunci UI yang diperiksa. |
| 19:11:02 | `catalog_Remote.bytes` dan `.hash` | [B04](01-identifikasi-klien.md): byte katalog cocok dengan salinan instalasi. |
| 19:11:53 | `LastConnectSaveData` | Ada pilihan region tersimpan. |
| 19:35:28 | `LocalConfig.json` | `StringTable.LastServer` terisi. Kunci yang sama kosong di `GlobalConfig.json`. |

Waktu modifikasi tidak menunjukkan siapa yang menulis, kapan klien
membaca, atau isi berkas **sebelum** peluncuran. Saya tidak menganggap
selisih waktu tersebut sebagai lama permintaan jaringan.

Untuk membandingkan keadaan sebelum dan sesudah sesi baru, saya memakai
daftar berkas yang sama. Blok ini hanya menampilkan nama, waktu dan
apakah pilihan server berupa string yang terisi:

```powershell
$profil = Join-Path $HOME 'AppData\LocalLow\Nexon Games\Blue Archive'
$berkas = 'LocalizeCodeInBuildDBSchema','catalog_Remote.bytes','catalog_Remote.hash',
          'LastConnectSaveData','LocalConfig.json','GlobalConfig.json'
foreach ($nama in $berkas) {
    $path = Join-Path $profil $nama
    if (!(Test-Path -LiteralPath $path -PathType Leaf)) {
        "$nama : tidak ada"
        continue
    }
    $waktu = (Get-Item -LiteralPath $path).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')
    "$nama : $waktu"
    if ($nama.EndsWith('Config.json')) {
        $cfg = Get-Content -LiteralPath $path -Raw -Encoding UTF8 | ConvertFrom-Json
        $nilai = $cfg.StringTable.LastServer
        "LastServer terisi: $($nilai -is [string] -and $nilai.Length -gt 0)"
    }
}
```

### Cari sumber lain bila log standar tidak ada

Pencarian awal pada 21 berkas profil dan 17 artefak instalasi belum
memberi jejak startup. Saya memeriksa lagi `Player.log`, `Player-prev.log`
dan direktori bukti build. Ketiganya tidak menyediakan log baru.
Di `%LOCALAPPDATA%\Temp\Nexon Games\Blue Archive\Crashes` saya tidak
menemukan `.log`; di `%LOCALAPPDATA%\CrashDumps` tidak ada kecocokan
`BlueArchive.exe.*.dmp`. Saya juga menyaring log Windows `Application`
dengan `Get-WinEvent`, ID 1000, 1001 dan 1002 untuk tiap jendela di atas
hingga satu detik setelah akhir. Keempat kueri memberi
`NoMatchingEventsFound`. Cakupan ini terbatas pada catatan galat Windows.

Saya memeriksa [dua jalur pencatatan](lampiran.md#pencatatan-unity):

- `boot.config` memuat `nolog=`. Pada `UnityPlayer.dll`, fungsi
  `0x560e20` merujuk `logfile` kemudian `nolog` dan memeriksa keduanya
  lewat `0x55ab80`. Urutan pemeriksaan belum menentukan opsi mana yang
  berlaku saat peluncuran Steam.
- Di `GameAssembly.dll`, `Persistent.Awake` memanggil `FilterLog` di
  `0x24a19ef`. Metode itu menyusun dua nama log standar dari direktori
  persisten. Ada pemeriksaan keberadaan berkas dan panggilan `File.Delete`
  di `0x24a1bfe` dan `0x24a1c16`. Saya belum mengamati penghapusan.

Karena itu percobaan berikutnya memakai nama berkas tersendiri. Tidak
ada dasar untuk menjanjikan bahwa berkas akan dibuat atau berisi penanda.

## 4. Dari bukti ke kode

**Keputusan desain lokal.** Saya memisahkan dua pertanyaan: kapan Steam
mencatat sesi dan apakah log pilihan memuat penanda. [build.zig](../build.zig)
memasang `kei-jejak` di samping `kei-katalog`. Dalam [src/trace.zig](../src/trace.zig),
`main` memilih mode, `inspect` memeriksa berkas biasa dengan batas 16 MiB,
dan `report` menolak byte nol serta melepas penanda awal UTF-8 bila ada.

| Langkah dalam `steam` | Contoh pada log ini |
|---|---|
| Lintasan pertama memilih pembaruan terakhir aplikasi. | Baris 6533. Jika build di baris ini berbeda, hentikan pemeriksaan. |
| Lintasan kedua mencocokkan status persis dan memeriksa waktu lewat `Stamp.parse`. | Baris 6617 membuka pasangan pada `19:10:32`. Saat itu sudah ada tiga pasangan lengkap. |
| `Fully Installed,` menutup pasangan bila ada awal yang belum ditutup. | Baris 6618 menaikkan penghitung menjadi 4. `last` menyimpan kedua waktu dan nomor baris. |
| `report` mencetak jumlah dan pasangan terakhir. | Tidak ada pembacaan otomatis atas dua log pembanding atau profil. |

Dalam mode `klien`, `client` mencari 17 nama tetap dengan batas huruf,
angka dan garis bawah ASCII. Contohnya, `GameMainConfig` tidak cocok
dengan `GameMain`. Awalan galat negara mempunyai aturan tersendiri:
baris sintetis `loadLocatedCountry result(failed): <contoh>` pada baris
2 menjadi `2 GalatNegara`. Satu baris bisa menghasilkan beberapa label
menurut urutan daftar program. Hitungan akhir adalah **jumlah label**,
bukan jumlah baris atau jumlah panggilan.

Saya memilih penanda berdasarkan batas yang perlu dibedakan:

| Bukti statis | Apa yang masih perlu dibuktikan pada satu sesi |
|---|---|
| [B06](01-identifikasi-klien.md) dan [A08](06-pemicu-dan-region.md): komponen logo terpasang dan dapat memilih video dari disk. Ada jalur locale lokal ketika `errorCode` bukan nol. | Apakah callback benar terjadi dan apakah klien lalu mencapai `GameMain`? |
| [A05–A06](02-alur-awal.md): `Data` kosong membuka jalur unduhan. `LastServer` dan `Data` berbeda. | Apakah `Data` tersedia sebelum unduhan? Apa yang berubah sebelum pemeriksaan ulang? |
| [A09–A10](lampiran.md#tipe-dan-cabang): `Finished=3`, pembaca status menerima 200–299 atau 304, dua tipe JSON memakai kode bersama. | Apakah ada permintaan, hasil yang bisa dibaca dan objek yang memenuhi syarat? `completed` saja tidak cukup. |
| [A11](lampiran.md#kunci-popup): dua pembentuk popup memakai kunci 26378. | Apakah penyebabnya kegagalan unduhan atau konfigurasi yang belum bisa dipakai? |

## 5. Kesalahan dan koreksi

**Detik yang sama, proses berbeda.** Saya semula memasangkan baris
`11494` dan `11558` di konsol sebagai satu proses. Setelah saya cocokkan
`ProcID` dengan `adding PID`, baris kedua ternyata milik
`UnityCrashHandler64.exe`, yang mulai di `gameprocess_log.txt:9367`.
Bukti akhir proses utama adalah `9376`. Saya memperbaiki kontrak
di `d524524`. Jumlah dan waktu pasangan K-02 tetap cocok karena Zig
memasangkan **status aplikasi**. Nama proses pendamping sendiri tidak
membuktikan game mengalami kerusakan.

**Perbedaan ReleaseSafe.** Pada uji awal dengan dua pasangan sintetis,
hasilnya `expected 2, found 12297829382473034412`. Perbedaan pertama
ada pada penghitung sesi. Saya memisahkan `count` dari penyimpanan
opsional `last` dan menaikkannya hanya saat pasangan ditutup. Uji yang
sama kemudian menghasilkan 2, awal baris 7 dan akhir baris 9, baik di
Debug maupun ReleaseSafe. Penyebab dasar hasil lama belum saya tetapkan.

## 6. Verifikasi dan cara mengulang

Dari akar proyek, sesudah [memeriksa build](01-identifikasi-klien.md)
dan [menyiapkan Zig](04-toolchain.md):

```powershell
.\zig.ps1 version
.\zig.ps1 fmt --check build.zig src\trace.zig
.\zig.ps1 build test --summary all
.\zig.ps1 build test -Doptimize=ReleaseSafe --summary all
.\zig.ps1 build -Doptimize=ReleaseSafe --summary all
$log = 'C:\Program Files (x86)\Steam\logs\content_log.txt'
.\zig-out\bin\kei-jejak.exe steam $log
```

**Diamati saat dijalankan · Kei.** Versi `0.17.1`, format lulus.
Untuk memeriksa hasil kompilasi baru, saya juga memberi kedua perintah
`build test` argumen `--cache-dir` dengan direktori berbeda di
`.opencode\tmp`. Debug dan ReleaseSafe masing-masing lulus 11/11 tes:
enam katalog dan lima jejak. Pemasangan ReleaseSafe berhasil 5/5 langkah.
Hasil `steam` pada log pengukuran:

```text
Steam 3557620: sesi setelah pembaruan 27374523=4
Terakhir (waktu lokal): 2026-12-15 19:10:32 - 2026-12-15 19:35:31, baris 6617-6618
```

Ulangi [pembanding proses](lampiran.md#sesi-steam) untuk memeriksa tabel.
Sesi baru dapat mengubah angka. Jika log sudah berganti dan batas
pembaruan hilang, `MissingUpdate` lebih tepat daripada memakai sesi lama.

Berikut uji antarmuka baris perintah. Saya memakai berkas sementara
untuk kasus batas ukuran dan contoh sintetis; satu kasus memakai log
Steam asli. Jalankan dengan Python 3.12 tanpa `-O` agar `assert` aktif.

```powershell
@'
from pathlib import Path
from subprocess import run
from tempfile import TemporaryDirectory

exe = Path('zig-out/bin/kei-jejak.exe').resolve()
root = Path('.opencode/tmp')
root.mkdir(parents=True, exist_ok=True)
steam = Path(r'C:\Program Files (x86)\Steam\logs\content_log.txt')
def check(code, *args):
    result = run([exe,*args], capture_output=True)
    assert result.returncode == code
    out = result.stdout + result.stderr
    assert b'contoh-privat' not in out
    return out.replace(b'\r\n',b'\n')

assert b'27374523=' in check(0,'steam',steam)
check(2)
check(2,'lain',steam)
with TemporaryDirectory(dir=root) as tmp:
    p = Path(tmp)/'contoh-privat.txt'
    check(1,'klien',p)
    check(1,'klien',tmp)
    p.write_bytes(b'GameMainConfig\nloadLocatedCountry result(failed): contoh-privat')
    assert check(0,'klien',p).startswith(b'2 GalatNegara\nPenanda teks=1 ')
    p.write_bytes(b'\xef\xbb\xbf<initapp> InitApp\r\nGameMain.InitGameData')
    assert check(0,'klien',p).startswith(b'1 InitApp\n2 GameMain\n2 InitGameData\nPenanda teks=3 ')
    p.write_bytes(b'tanpa penanda')
    assert b'Penanda teks=0 ' in check(0,'klien',p)
    assert b'MissingUpdate' in check(1,'steam',p)
    p.write_bytes(b'InitApp\0')
    assert b'NotTextLog' in check(1,'klien',p)
    p.write_bytes(b'[2026-12-16 10:00:00] AppID 3557620 finished update, 1 mounted depots (BuildID 1)')
    assert b'UnconfirmedBuild' in check(1,'steam',p)
    p.write_bytes(b'\n'*(16*1024*1024))
    assert b'Penanda teks=0 ' in check(0,'klien',p)
    with p.open('ab') as stream:
        stream.write(b'x')
    check(1,'klien',p)
print('13 kasus CLI lulus')
'@ | python -
```

Hasil aktual: `13 kasus CLI lulus`. Status 0 berarti ringkasan
berhasil, 1 berarti pembacaan atau validasi gagal, 2 berarti pemakaian
salah. Status 0 dengan nol penanda bukan bukti keberhasilan startup.

## 7. Batas kesimpulan

Pemeriksa dapat menemukan nama metode yang hanya disebut dalam jejak
galat. Sebaliknya, metode yang berjalan mungkin tidak mencetak nama
sama sekali. Proses yang selesai, waktu modifikasi, dan teks popup
belum menghubungkan permintaan dengan pemakaian hasil.

**Sesudah pengukuran ini** pengguna menjalankan [peluncuran diagnostik](progres.md#peluncuran-diagnostik).
Saya mempertahankan empat sesi di atas sebagai acuan sebelum percobaan.
[Bab 08](08-sesi-diagnostik.md) mencocokkan dua sesi tambahan, log klien,
keadaan cache dan layar terakhir. Saya masih memerlukan pembanding ketika
informasi server tidak tersedia. [Arisu](03-arsitektur.md) tetap bersyarat.
