# Progres Kei

## 16 Desember 2026 · K-02 dan batas pengamatan U01

**U01 masih terbuka.** Saya memeriksa ulang build `27374523`, manifest
`3683023932222267880` dan 19/19 SHA-256. [K-02](kontrak/jejak-startup.md)
(`79cbe2a` → `d455bcc`, koreksi `d524524`) menghasilkan empat pasangan
sesi Steam. Akhir proses utama terakhir ada di `gameprocess_log.txt:9376`.
Saya mengoreksi rujukan `console_log.txt:11558` yang ternyata milik
proses pendamping.
Pada baris yang memuat App ID sejak pembaruan saya tidak menemukan delapan
teks yang dicari. Belum ada log diagnostik baru.

Di `694573b` saya mengikat objek scene ke skripnya, menelusuri `errorCode`
SDK dan pemilihan video, lalu mencocokkan slot `Data` dengan `ServerInfoData`.
Angka `6` pada metadata `Finished` adalah byte tersandi untuk nilai `3`.
Tabel cabang dan argumen generik mempersempit jalur pembacaan hasil.
Belum ada pembanding transaksi yang membenarkan kontrak jaringan atau
kebutuhan Arisu.

Saya memperbaiki pemeriksa agar mengenali jenis `Object` pada tabel
generik, lalu menguji ulang contoh. Tiga rantai objek aktif pada disk,
empat slot platform, enam tujuan instruksi, dua tipe JSON, tabel cabang
dan empat kunci popup sesuai pembanding.
Pemeriksaan [SQLite](lampiran.md#kunci-popup) menemukan 33 kecocokan
untuk 82 kunci terhadap 29.309 literal. Bukti REA [U2, L1 dan L2](temuan.md#rea)
telah diekspor dan tidak ada target yang masih terbuka.

[Bab 07](07-jejak-startup.md) mencatat jendela proses, waktu modifikasi
profil dan uji `kei-jejak`. Zig 0.17.1: format lulus, 11/11 tes Debug
dan 11/11 ReleaseSafe, build ReleaseSafe 5/5 langkah, 13 kasus CLI lulus.
Penghitung mula-mula berbeda di ReleaseSafe. Sesudah `count` dipisahkan
dari `last`, kedua mode sepakat; penyebab dasar belum ditetapkan.
Mode `klien` baru diuji dengan teks sintetis. K-01 dan K-02 berjalan
mandiri; [evaluasi Arisu](03-arsitektur.md) tetap bersyarat.

Saya memeriksa tautan lokal, tujuh bagian tiap bab, sintaks blok
PowerShell yang terkait dan contoh Python. Pemeriksa sesi, profil,
pencatatan Unity dan kasus CLI menghasilkan keluaran yang dicatat di
bab 07. Saya memeriksa sumber diagram; pratinjau visual belum diuji
karena `mmdc` dan paket Mermaid tidak tersedia di proyek.

**Batas pencarian.** Pemeriksaan awal atas 21 berkas profil dan 17
artefak instalasi, dilanjutkan dengan dua nama log standar, direktori
bukti, log di folder `Crashes`, nama dump Blue Archive dan log Windows
`Application` (ID 1000–1002, empat jendela) belum memberi jejak startup.
Di tiga log Steam hanya 15, 24 dan 78 baris yang memuat App ID sejak
pembaruan masuk pencarian delapan teks. `nolog=` dan jalur `FilterLog`
adalah petunjuk statis. Saya belum mengetahui penyebab log tidak tersedia.

### Peluncuran diagnostik

**Belum diuji pada game.** Saya memerlukan satu pengamatan pengguna di
Steam karena waktu proses tidak menunjukkan layar terakhir atau urutan
callback. Nama log berikut tersedia ketika saya periksa dan diabaikan
Git melalui `.gitignore:1`. Direktori induk sudah ada di mesin ini.

1. Ketika game tertutup, buka **Steam → Library → Blue Archive →
   Properties → General → Launch Options**. Simpan opsi lama. Untuk
   satu peluncuran, tambahkan opsi berikut (jangan gandakan `-logFile`):

   ```text
   -logFile D:\coding\kei\.opencode\evidence\27374523\startup-01.log
   ```

2. Jalankan build `27374523` sekali seperti biasa tanpa membersihkan
   cache. Catat jam lokal mulai dan selesai. Setelah mencapai lobi,
   popup penghambat atau titik terakhir yang bisa dicapai, keluar
   normal bila memungkinkan. Pulihkan opsi Steam semula. Jika Steam
   memperbarui game, tandai **build berubah**.
3. Cukup sampaikan rentang waktu lokal dan hasil, misalnya
   `19:10–19:12, lobi` atau `19:10–19:11, popup setelah logo`.
   Jika gagal mulai atau berhenti, sebutkan tahap terakhir yang terlihat.
   Saya akan memeriksa sendiri keberadaan dan ukuran berkas. Tidak perlu
   mengirim log, tangkapan layar, alamat atau data akun.

### Tindakan berikutnya untuk agen

1. Periksa `git status`, lalu [build dan hash](01-identifikasi-klien.md).
   Jika berbeda, buka catatan build baru sebelum menggunakan RVA lama.
   Bandingkan keadaan profil dengan [acuan sebelum percobaan](07-jejak-startup.md#bandingkan-profil-dengan-sesi-terakhir).
   Waktu modifikasi saja tidak membuktikan pembacaan.
2. Setelah pengguna keluar, cocokkan waktu mulai dan selesai dengan
   [proses Steam](lampiran.md#sesi-steam). Dari akar Kei, gunakan:

   ```powershell
   $log = 'C:\Program Files (x86)\Steam\logs\content_log.txt'
   $jejak = '.\.opencode\evidence\27374523\startup-01.log'
   .\zig-out\bin\kei-jejak.exe steam $log
   if (Test-Path -LiteralPath $jejak -PathType Leaf) {
       $info = Get-Item -LiteralPath $jejak
       $info | Select-Object Length,CreationTime,LastWriteTime
       if ($info.Length -gt 0) { .\zig-out\bin\kei-jejak.exe klien $jejak }
   } else { 'Berkas belum ada' }
   ```

3. Tanda pencatatan berhasil: berkas baru berisi teks dengan waktu yang
   sesuai. Bedakan **tidak ada**, **kosong**, **ditolak alat** dan
   **tanpa penanda**. Bila bukti tidak cukup, catat hasil, periksa apakah
   argumen tercatat di log Steam dan cari diagnostik baru pada
   jendela yang sama. Jangan mengulangi percobaan identik tanpa petunjuk baru.
4. Jika ada penanda, bedakan laporan peristiwa dari nama di jejak galat.
   Cocokkan callback negara → transisi logo → `InitGameData` → unduhan
   atau keadaan yang sudah tersedia → pemeriksaan grup → layar terakhir.
   Tandai bagian yang tidak tampak. Sebelum menetapkan kontrak server,
   perlu pembanding hasil sukses dan gagal pada build yang sama, termasuk
   kondisi cache dan efek hasil yang tidak tersedia. Evaluasi ulang Arisu
   hanya jika ada hambatan integrasi khusus sisi klien.

## 16 Desember 2026 · lanjutan U01 dari `31c6d42`

Saya mencocokkan lagi App ID `3557620`, build dan `TargetBuildID`
`27374523`, manifest `3683023932222267880` serta 19/19 SHA-256 acuan.
Saya melanjutkan dari A05–A08 dengan dua pertanyaan: apa isi slot yang
diuji `InitGameData`, dan jejak sesi mana yang dapat membedakan waktu
registrasi callback negara dari pemakaian hasilnya? [Pedoman kerja](../AGENTS.md)
kini mewajibkan pemeriksaan sumber alternatif, pekerjaan independen
dan lima rincian bila diperlukan bantuan pengguna.

Saya menemukan empat jendela proses yang cocok di tiga log Steam, tetapi
belum memperoleh catatan callback dari baris yang diperiksa. `Persistent.FilterLog` mempunyai
jalur penghapusan dua nama log standar. A06 cocok dengan `ServerInfoData`:
`PreCheckForEnterGame` juga menguji `DefaultConnectionGroup`. Pemeriksaan
Ghidra pada `GameAssembly.dll` mencapai batas 330 detik; saya beralih ke
metadata, instruksi dan cache terjemahan. Saya menetapkan
[K-02](kontrak/jejak-startup.md) untuk meringkas bukti sesi dan menyaring
teks sebelum membandingkan pengamatan berikutnya.

## 16 Desember 2026 · pembaruan alur startup

Setelah `77d5c2c`, saya menemukan pemanggil `InitApp` yaitu
`Persistent.GameStart`. [Bab 06](06-pemicu-dan-region.md) mempersempit
pertanyaan negara ke SDK `GetCountry` dan jalur pembacaan locale lokal.
Standar bukti belum terpenuhi untuk kontrak jaringan atau implementasi
Arisu. Lanjutkan dari langkah di bawah dengan hasil A07–A08.

## 16 Desember 2026 · K-01 terverifikasi

**Posisi terakhir:** tahap 01 terpetakan sebagian untuk startup, tahap
02–03 selesai untuk [pemeriksa lokal K-01](kontrak/katalog-lokal.md).
Belum ada kontrak jaringan yang lolos syarat implementasi. Baca
[indeks buku](README.md), [bukti per build](temuan.md) dan
[roadmap](roadmap.md).

- `666e666`, `cc136c4`, `4e822ab`: isolasi bukti, pedoman awal, lalu
  pembaruan konteks Astralis/Asterism dan nama **Arisu**. Hasil analisis
  sebelumnya tetap berlaku. [Keputusan](03-arsitektur.md): tidak perlu
  integrasi klien untuk K-01; kebutuhan untuk alur server belum terbukti.
- `ccf6aa4`: Zig 0.17.1 lokal terpasang; PATH identik dan Zig default
  0.16.0. [Cara mengulang](04-toolchain.md).
- `de488af` → `84a753f`: kontrak mendahului kode. Format berhasil,
  6/6 tes lulus, build ReleaseSafe 3/3. [Eksekusi](05-pemeriksa-katalog.md)
  pada instalasi menemukan 6.465 tabel, 75.966 entri media, 6.461 ZIP
  dan empat CRC cocok. Uji negatif pada data sementara memberi status
  yang diharapkan. Hasil ini hanya berlaku untuk alat Kei.
- Bukti REA diekspor, target ditutup. Pemeriksaan depot, enam panggilan
  native dan pembanding katalog di [lampiran](lampiran.md) cocok.

### Rencana setelah K-01 (riwayat)

1. Baca `PROMPT.md`, pastikan `git status` dan ulangi [verifikasi
   identitas](01-identifikasi-klien.md). Jangan pakai ulang RVA bila
   identitas berbeda.
2. Lanjutkan [A05](02-alur-awal.md) dan [A08](06-pemicu-dan-region.md):
   cocokkan urutan `GetCountry`, pemakaian locale dan asal slot yang
   diperiksa `InitGameData`. Dahulukan pembandingan dengan jejak lokal berlabel
   build, jika tersedia. Dua log standar Unity tidak ditemukan pada
   pemeriksaan awal. Ketiadaan log tidak membuktikan tidak ada lalu lintas.
3. U01 tetap terbuka: perlu bukti yang menghubungkan satu permintaan,
   hasil sukses/gagal tersamarkan, kondisi cache dan kelanjutan startup.
   Tetapkan kapan hasil wajib dan apa yang dibaca sebelum menyusun
   kontrak server. Jangan mengasumsikan HTTP/JSON atau rute Astralis.
4. Evaluasi ulang Arisu hanya jika ada kebutuhan yang tersisa di sisi
   klien. Simpan data mentah di `.opencode/evidence/`, bukan di Git.

## 16 Desember 2026 · sebelum implementasi K-01

Zig 0.17.1 lokal terverifikasi (`ccf6aa4`). Pengamatan statis
`InitGameData` memperlihatkan cabang yang mengembalikan iterator
`DownloadServerInfoDataHttp2` dan cabang yang memilih konfigurasi lokal.
Belum ada contoh transaksi berlabel build. Saya menetapkan
[kontrak K-01](kontrak/katalog-lokal.md) dari pembanding lokal: 6.465
entri tabel, 75.966 entri media dan empat CRC basis data. Sasaran pertama
adalah memeriksa angka ini secara independen di Zig.

## 16 Desember 2026 · pemeriksaan awal

Saya mencocokkan App ID `3557620`, build `27374523` dan 19 berkas dengan
manifest depot `3557621` / `3683023932222267880`. Saya menyimpan hasil REA
lokal di `.opencode/evidence/27374523/`. Batas sementara: `UnityMain`
terlihat dari EXE; Ghidra mencapai batas 330 detik untuk `UnityPlayer.dll`.
Belum ada bukti runtime atas titik wajib balasan. Dua katalog memiliki
pembanding lokal. Gunakan [roadmap](roadmap.md) untuk memeriksa syarat
sebelum beralih dari analisis ke implementasi.

Saya juga meninjau sumber Astralis `b1f25ea` dan Asterism `a35533a`
secara baca saja. Nama calon integrasi adalah **Arisu**. Kebutuhannya
belum terbukti. Langkah berikutnya: hubungkan metadata dengan pembacaan
lokal, tulis keputusan arsitektur dan uji pasangan katalog yang terukur.
