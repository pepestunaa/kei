# 04 · Zig 0.17.1 khusus Kei

## 1. Pertanyaan dan hasil

Saya memasang Zig stabil **0.17.1** di dalam folder Kei dan menjalankan
semua perintah Zig proyek melalui [zig.ps1](../zig.ps1). Pengujian
menunjukkan bahwa pemilih menolak 0.16.0. Perintah biasa `zig version`
tetap mengembalikan `0.16.0` di mesin ini.

## 2. Kondisi awal

Windows x64, PowerShell 5.1, `curl.exe`, `tar.exe`, Git 2.49.0.windows.1.
Di komputer ini `Get-Command zig` menunjuk ke `.zvm\bin\zig.exe`.
Direktori `bin` terhubung ke 0.16.0. Salinan 0.17.1 juga ada di ZVM.
Saya memilih instalasi mandiri yang dapat dibuat ulang di komputer
tanpa ZVM dan tidak terpengaruh pergantian versi global.
Revisi pemilih: `ccf6aa4`; build pemeriksa: `84a753f`.

## 3. Pekerjaan yang dilakukan

Di PowerShell, dari salinan proyek yang sudah ada:

```powershell
Set-Location D:\coding\Kei
$awal = $env:Path
.\zig.ps1 setup
.\zig.ps1 version
.\zig.ps1 env | Select-Object -First 6
$awal -ceq $env:Path
```

Untuk instalasi kosong, `setup` meminta indeks
`https://ziglang.org/download/index.json`. Saya memilih properti
`0.17.1` → `x86_64-windows` dengan URL
`https://ziglang.org/download/0.17.1/zig-x86_64-windows-0.17.1.zip`.
Ukuran pada indeks saat itu 100.343.666 byte. Pemilih memeriksa URL dan
hash yang dipatok, lalu mengunduh dan menghitung SHA-256 sebelum ekstraksi.

| Objek | SHA-256 aktual |
|---|---|
| Arsip rilis sesuai indeks | `b03f477a1943673e02aca0f570e8030dffd536ce1f45cbc4d3326ec31159562e` |
| `zig.exe` hasil ekstraksi | `8d6f248cdb0fc2ecd5e17c5282ef3f8a4b614beac12e6d27d12462cde59fe56b` |

`tar.exe` mengekstrak ke direktori kerja sementara unik di `.tools`.
Setelah berhasil, direktori paket dipindah ke
`.tools\zig-x86_64-windows-0.17.1`. Blok `finally` membersihkan direktori
sementara. Instalasi dan cache tidak diikutkan dalam Git. Pemanggilan
`setup` berikutnya memakai instalasi yang ada dan mengecek versi exe.
Hash arsip diperiksa saat pemasangan, bukan setiap kali kompilasi.

## 4. Dari bukti ke kode

`minimum_zig_version` dalam [build.zig.zon](../build.zig.zon) hanya
menentukan batas bawah. Saya perlu menolak juga versi yang lebih tinggi.
Bagian penting pemilih adalah:

```powershell
$actual = & $zig version
if ($LASTEXITCODE -ne 0 -or $actual -cne $version) {
    throw "Kei membutuhkan Zig $version, versi yang ditemukan: $actual"
}
```

`$zig` adalah path yang dibentuk dari `$PSScriptRoot`, bukan hasil
pencarian PATH. Setelah pemeriksaan, `& $zig @args` meneruskan argumen
dan `exit $LASTEXITCODE` meneruskan status compiler. Alurnya:

```text
.\zig.ps1 build test → executable lokal → version = 0.17.1?
                                           ├─ tidak → berhenti
                                           └─ ya → build test → status asli
```

## 5. Kesalahan dan koreksi

Memanggil `zig` tanpa pemilih akan menggunakan versi Astralis. Untuk
menguji penolakan, saya menyalin skrip ke direktori uji di `.opencode/tmp`,
menghubungkan lokasi paket uji ke salinan 0.16.0, lalu menjalankan
`version` lewat salinan skrip. Hasilnya `Kei membutuhkan Zig 0.17.1,
versi yang ditemukan: 0.16.0`. Saya melepas tautan uji. Tidak ada
perubahan pada versi aktif ZVM atau PATH.

Bila `setup` gagal, periksa ketersediaan `curl.exe` dan `tar.exe`, lalu
bandingkan indeks, URL serta checksum. Direktori paket lama yang tidak
lengkap harus dipindah ke lokasi cadangan sebelum mengulang `setup`;
skrip tidak menimpa instalasi lama. Jika unduhan lambat, tunggu hasil
proses pertama. Di mesin ini pemasangan pertama melewati 120 detik,
kemudian selesai dengan status 0.

## 6. Verifikasi dan cara mengulang

Hasil blok awal: versi `0.17.1`, path `zig_exe` di `.tools`, PATH
identik (`True`). Saya menjalankan `setup` lagi dan memperoleh lokasi
yang sama. Untuk menggunakan salinan yang sudah siap:

```powershell
.\zig.ps1 fmt build.zig build.zig.zon src\main.zig src\catalog.zig
.\zig.ps1 build test --summary all
.\zig.ps1 build -Doptimize=ReleaseSafe --summary all
Get-FileHash .\.tools\zig-x86_64-windows-0.17.1\zig.exe -Algorithm SHA256
```

Hasil aktual setelah koreksi sintaks: format berhasil, 6/6 tes lulus,
3/3 langkah build berhasil. `ReleaseSafe` mengoptimalkan program sambil
mempertahankan pemeriksaan keselamatan runtime Zig. Rincian perbaikan
sintaks dan cara menjalankan program ada di [bab 05](05-pemeriksa-katalog.md).

## 7. Batas kesimpulan

Saya menguji Windows x64. Paket untuk arsitektur lain, instalasi tanpa
jaringan dari nol, dan rilis Zig lain belum diuji. Cache global bawaan
Zig dapat digunakan oleh compiler; yang diisolasi di sini adalah pilihan
exe dan pustaka standar, bukan seluruh komputer.
