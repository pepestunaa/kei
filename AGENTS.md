# Kei — aturan kerja proyek

`PROMPT.md` adalah pedoman utama. Baca seluruhnya pada awal sesi, lalu
`.opencode/todos.md`, `docs/progres.md` dan `docs/temuan.md` jika ada.
Periksa status Git dan cocokkan build **serta hash artefak** sebelum
menggunakan hasil lama. Pertahankan catatan koreksi lintas build.

- Kerjakan mandiri sampai batas bukti dan alat. Tanyakan hanya penghambat
  nyata setelah memeriksa sumber lokal. Jangan menunggu latihan atau
  persetujuan untuk langkah rutin. Perbarui progres sepanjang pekerjaan.
- Gunakan Windows dan PowerShell di `D:\coding\Kei`. Target awal: Blue
  Archive Steam Windows, App ID `3557620`, build `27374523`, direktori
  `D:\SteamLibrary\steamapps\common\BlueArchive`. Perlakukan instalasi,
  log, cache, `D:\coding\Astralis` (server) dan `D:\coding\asterism`
  (integrasi klien) sebagai sumber baca saja. Kedua proyek Stella Sora
  hanya referensi arsitektur; sebutkan berkas/fungsi, alasan
  adaptasi dan bukti independen di klien ini. Jangan menyalin protokol.
- Bedakan klien Blue Archive, server Kei dan calon integrasi **Arisu**.
  Evaluasi ulang kebutuhan Arisu berdasarkan bukti per build. Bila perlu,
  rancang di proyek terpisah dengan kontrak dan tes sendiri. Catat alasan
  dan hipotesis di bab arsitektur, `docs/roadmap.md` dan `docs/progres.md`.
  Remote Kei: `https://github.com/pepestunaa/kei.git`.
- Mulai dari artefak lokal: identitas, region, format, SHA-256, konfigurasi,
  metadata, tabel, log. Gunakan skill `reverse-engineer-anything` dan MCP
  REA jika tersedia: `binary_session`, alat sesuai format, `open_binary`
  dan referensi fungsi untuk native. Ekspor bukti sebelum `close_binary`
  untuk target yang dibuka sendiri. Simpan bukti mentah hanya di
  `.opencode/evidence/` (diabaikan Git). Jangan commit klien, aset,
  dekompilasi, identitas pemain, alamat pribadi, data akun atau token.
- Urutan kerja: telusuri pemicu → pembacaan lokal → permintaan → pemakaian
  balasan, bandingkan dengan bukti build yang sama, tulis kontrak, baru
  implementasikan, uji, dan telusuri perbedaan pertama. Nama dan referensi
  statis bukan bukti eksekusi. Tandai **diamati pada artefak**, **diamati
  saat dijalankan**, **dugaan**, **belum diketahui**, atau **keputusan
  desain lokal**. Catat sumber, ID, batas cakupan dan pengamatan terakhir.
- Jangan buat kerangka server, API, nilai, aturan, atau respons rekaan.
  Buat `docs/kontrak/<nama-alur>.md` sebelum kode terkait. Tetapkan
  prasyarat, urutan, asal data (lokal/pemain/server), field, tipe, opsi,
  kegagalan, contoh tersamarkan, pembanding independen dan syarat lulus.
  Lanjutkan alur yang memenuhi syarat; pisahkan format dari aturan permainan.
- Hanya Zig **0.17.1** stabil untuk Kei. Pakai `.\zig.ps1` yang memeriksa
  versi persis sebelum meneruskan argumen. Jangan ubah PATH global, pilihan
  ZVM atau Zig 0.16.0 milik Astralis. Verifikasi SHA-256 unduhan dengan
  indeks resmi. Minimum di `build.zig.zon` bukan pengunci versi.
  Jalankan `fmt` pada berkas Zig yang berubah, `build test` dan
  `build -Doptimize=ReleaseSafe` lewat pemilih proyek. Uji kegagalan dan
  konsistensi data. Bedakan uji lokal, bukti kompatibilitas dan uji tertunda.
- Tulis dalam bahasa Indonesia dari sudut pandang pelaksana. Ikuti tujuh
  bagian bab di `PROMPT.md` §04: simpulan, kondisi awal, langkah beserta
  alasan dan alat, jejak nilai ke kode/diagram, kesalahan dan koreksi,
  verifikasi aktual dan reproduksi, batas. Mulai dari `docs/01-identifikasi-klien.md`
  dan `docs/02-alur-awal.md`. Rawat indeks `docs/README.md`, daftar bukti
  `docs/temuan.md`, `docs/progres.md`, dan `.opencode/todos.md`.
- Periksa perintah, tautan, kecocokan dengan kode, dan diff sebelum commit.
  Commit kecil per pekerjaan terverifikasi; `docs:` khusus dokumentasi.
  Stage hanya berkas yang dimaksud. Laporkan hasil, tautan bab, tes,
  commit dan penghambat secara singkat dalam bahasa Indonesia.
