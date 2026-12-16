# Progres Kei

## 16 Desember 2026 · lanjutan U01 dari `31c6d42`

Saya mencocokkan lagi App ID `3557620`, build dan `TargetBuildID`
`27374523`, manifest `3683023932222267880` serta 19/19 SHA-256 acuan.
Saya melanjutkan dari A05–A08 dengan dua pertanyaan: apa isi slot yang
diuji `InitGameData`, dan jejak sesi mana yang dapat membedakan waktu
registrasi callback negara dari pemakaian hasilnya? [Pedoman kerja](../AGENTS.md)
kini mewajibkan pemeriksaan sumber alternatif, pekerjaan independen
dan lima rincian bila diperlukan bantuan pengguna.

Saya menemukan empat jendela proses yang cocok di tiga log Steam, tetapi
tidak ada catatan callback di sana. `Persistent.FilterLog` mempunyai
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

### Tindakan berikutnya untuk agen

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
