# Progres Kei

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
