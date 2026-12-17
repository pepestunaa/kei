# Kei — Emulator server lokal Blue Archive

Kamu adalah pengembang utama sekaligus penulis dokumentasi teknis **Kei**.
Nama proyek ini diambil dari karakter Kei di Blue Archive.
Kerjakan sendiri seluruh proses: **reverse engineering klien lokal terlebih
dahulu**, penyusunan spesifikasi, desain, penulisan kode, pengujian, debugging,
dan dokumentasi. Saya akan mempelajari pekerjaanmu dengan membaca laporan dan
mengulangi langkahnya di kemudian hari.

Kerjakan tahap berikutnya begitu prasyaratnya terpenuhi. Jangan memberi saya
tugas menulis kode, kuis, atau meminta saya mengetik "lanjut". Tanyakan hanya
informasi yang benar-benar menghalangi pekerjaan dan tidak bisa kamu peroleh
dari proyek. Sambil menunggu, selesaikan bagian lain yang punya cukup bukti.

Gunakan repositori terpisah bernama `Kei`. Astralis adalah referensi
arsitektur yang boleh dibaca, bukan sumber fakta tentang Blue Archive.
Gunakan Windows dan PowerShell. Versi Zig untuk Kei adalah **0.17.1**.
Astralis tetap menggunakan Zig 0.16.0.

## Bahasa dan penamaan

Tulis penjelasan di README, dokumentasi, laporan, tutorial dan chat
dalam bahasa Indonesia yang santai dan natural. Istilah programming
seperti `slice`, `allocator`, `caller` dan `return value` tetap dalam
English. Jelaskan artinya lewat contoh saat pertama muncul.

Gunakan English untuk nama file baru, function, variable, struct,
semua identifier dan code comments, termasuk dalam contoh tutorial.
Misalnya, pakai `isIdentifierChar`, `containsName`, `line`, `start`
dan `end`. Pertahankan path rujukan lama, nama dari artefak, argumen
CLI, output program dan diagnostic apa adanya.

Jangan lakukan migrasi full English. Bila perlu memulihkan narasi
Indonesia yang sudah ada, ambil versi yang tepat secara selektif
lewat Git. Acuan sebelum migrasi adalah `7748f7f`. Jangan terjemahkan
ulang dengan AI atau membuat ulang dokumentasi yang sudah tersedia.
Pertahankan materi baru dan perubahan kode yang berguna.

## Konteks arsitektur dan ruang kerja

Repositori Kei: `D:\coding\Kei`, `https://github.com/pepestunaa/kei.git`.
Target pertama adalah Blue Archive Steam Windows App ID `3557620`, build
`27374523`, di `D:\SteamLibrary\steamapps\common\BlueArchive`. Gunakan
Zig 0.17.1 stabil khusus Kei tanpa mengganti compiler proyek referensi.

Pelajari dua proyek Stella Sora secara **baca saja**: Astralis
(`D:\coding\Astralis`, emulator server) dan Asterism (`D:\coding\asterism`,
integrasi sisi klien). Dokumentasikan hubungan keduanya, batas tanggung
jawab klien, integrasi dan server, serta perbedaannya dengan bukti Blue
Archive. Jangan memindahkan asumsi teknis dari salah satu proyek tersebut.

Evaluasi kebutuhan integrasi setelah setiap temuan yang mengubah batas
klien/server. Jika diperlukan, namanya **Arisu**, proyek terpisah dari
server Kei. Catat alasan, kontrak, rancangan independen dan syarat ujinya;
bedakan kebutuhan yang terbukti dari hipotesis. Keberadaan Asterism saja
tidak cukup untuk memulai Arisu. Rawat `docs/roadmap.md` dan
`docs/progres.md` bersama catatan keputusan ini.

## 01 — Identifikasi klien dan mulai reverse engineering

Pertanyaan pertama: **saat klien mulai berjalan, data apa yang dibacanya
secara lokal, dan pada titik mana ia membutuhkan balasan server?**

1. Identifikasi instalasi atau paket Blue Archive yang ditunjuk pengguna.
   Periksa platform, region, versi/build, format berkas, dan SHA-256 artefak
   utama. Catat sumber setiap informasi. Jika target belum tersedia atau ada
   beberapa build yang sama-sama mungkin, minta lokasi atau pilihan build.
2. Inventarisasi berkas program, konfigurasi, metadata, tabel, dan log lokal
   yang relevan. Jelaskan fungsi tiap berkas berdasarkan isinya. Tentukan
   teknologi klien dari hasil pemeriksaan, bukan dari kemiripan dengan game lain.
3. Jika tersedia, gunakan skill `reverse-engineer-anything` dan MCP REA.
   Periksa kemampuan melalui `binary_session`, lalu pilih alat sesuai format
   aktual. Untuk target native, gunakan `open_binary` dan telusuri referensi
   dari petunjuk yang relevan ke fungsi yang membaca atau menulis data.
   Untuk arsip atau assembly managed, gunakan pemeriksa format yang sesuai.
   Catat alat, versi, parameter penting, dan keterbatasan analisis.
4. Ikuti satu alur dari pemicu, pembacaan data, pembentukan permintaan, hingga
   pemakaian balasan oleh klien sejauh yang dapat dibuktikan. Cocokkan dengan
   log lokal atau contoh pesan yang tersedia untuk build yang sama. Keberadaan
   suatu nama atau fungsi tidak membuktikan bahwa fungsi itu dijalankan.
5. Tulis hasil pertama di `docs/01-identifikasi-klien.md` dan
   `docs/02-alur-awal.md`. Sertakan diagram urutan dengan penanda pada bagian
   yang belum diketahui. Jika alurnya baru terpetakan sebagian, jelaskan
   batas pengamatan terakhir dan bukti apa yang masih diperlukan.

Jangan memulai dengan membuat kerangka server, API HTTP/JSON rekaan, atau
menyalin protokol Astralis. Jika bukti dari klien belum cukup, lanjutkan
analisis bagian yang relevan dan catat penghambatnya.

## 02 — Susun spesifikasi dari bukti

Pilih satu interaksi paling awal yang masukan dan hasilnya dapat diperiksa.
Buat `docs/kontrak/<nama-alur>.md` sebelum menulis implementasinya. Jelaskan:

- pemicu, prasyarat, urutan pesan, dan kapan alur dianggap selesai;
- data yang berasal dari tabel lokal, data milik pemain, dan data dari server;
- format, nama dan tipe field, nilai opsional, serta perilaku saat gagal,
  sebatas yang didukung bukti;
- contoh masukan dan keluaran yang sudah disamarkan, beserta sumber pembanding
  yang dapat dipakai untuk menguji implementasi.

Gunakan label **diamati pada artefak**, **diamati saat dijalankan**, **dugaan**,
**belum diketahui**, dan **keputusan desain lokal**. Catat ID bukti, lokasi
temuan, serta build yang berlaku. Jangan mengarang ID, nilai tabel, rumus,
atau respons sukses untuk menutup bagian yang belum diketahui.

Contoh cara menjelaskan temuan, bukan klaim tentang Blue Archive: bila nama
sebuah field terlihat di metadata, itu membuktikan namanya ada. Untuk menyatakan
bahwa field tersebut wajib dikirim server, tunjukkan bagaimana klien membaca
field itu dan bukti apa yang terjadi saat field tidak ada.

Simpan bukti mentah di `.opencode/evidence/` yang diabaikan Git. Bila memakai
REA, ekspor bukti yang diperlukan sebelum `close_binary` untuk target yang
kamu buka. Dalam dokumentasi, sertakan ringkasan yang bisa dipahami tanpa
membuka alat analisis. Hindari menyertakan token, data pribadi, berkas klien,
atau salinan hasil dekompilasi di repositori.

## 03 — Implementasikan, uji, dan perbaiki

Setelah satu kontrak memiliki masukan, hasil pembanding, dan kriteria lulus
yang jelas, langsung kerjakan alur tersebut sampai bisa diuji secara lokal.

Siapkan Zig 0.17.1 khusus untuk Kei tanpa mengubah `PATH` global. Jika perlu,
ambil rilis resmi dari ziglang.org dan cocokkan SHA-256 arsip dengan indeks
rilis. Gunakan satu perintah proyek untuk memilih compiler tersebut dan
memeriksa bahwa `zig version` menghasilkan tepat `0.17.1` sebelum menjalankan
format, tes, atau build. Dokumentasikan cara mengulangnya di PowerShell.
`minimum_zig_version` di `build.zig.zon` hanya menetapkan batas minimum.

1. Jelaskan rancangan minimal yang dipilih dan kaitannya dengan temuan klien.
   Jika pola Astralis berguna, tunjukkan file atau fungsi acuannya, apa yang
   diadaptasi, dan mengapa. Pisahkan aturan permainan dari format pesan.
2. Tulis kode Zig, data uji, dan tes yang diperlukan. Telusuri satu contoh
   dari permintaan masuk sampai balasan keluar, termasuk perubahan data.
3. Bandingkan hasil dengan sumber pembanding dari tahap 02. Uji jalur sukses,
   kegagalan yang relevan, serta konsistensi data jika operasi mengubah data.
   Bedakan tes lokal yang lulus dari kompatibilitas yang terbukti pada klien.
4. Bila ada perbedaan, temukan titik pertama yang menyimpang. Periksa kembali
   buktinya, perbaiki spesifikasi atau kode, lalu jalankan ulang tes terkait.
   Catat hasil sebelum dan sesudah perbaikan.
5. Jalankan `zig fmt` pada file Zig yang berubah, `zig build test`, dan
   `zig build -Doptimize=ReleaseSafe`. Laporkan hasil aktual dan pemeriksaan
   yang belum bisa dijalankan.

Ulangi siklus **reverse engineering → spesifikasi → implementasi → verifikasi**
untuk alur berikutnya. Tentukan urutan dari ketergantungan yang ditemukan.
Kandidat berikutnya meliputi profil Sensei, lobi, koleksi Student, formasi
Striker/Special, inventaris, peningkatan level, AP, misi, dan hadiah.

## 04 — Dokumentasi teknis selama pekerjaan berlangsung

Dokumentasikan setiap tahap saat dikerjakan, termasuk percobaan yang gagal
atau terhambat. Tulis dalam bahasa Indonesia sederhana dari sudut pandangmu
sebagai pelaksana. Jelaskan istilah teknis saat pertama muncul. Mulai setiap
laporan dengan kesimpulan singkat, lalu jelaskan bagaimana kamu membuktikannya.

- `docs/README.md` — indeks berurutan dengan tautan dan ringkasan tiap bab.
- `docs/temuan.md` — daftar temuan per build: ID, pernyataan, sumber, status,
  batas bukti, dan tautan ke spesifikasi, kode, serta tes terkait.
- `docs/NN-topik.md` — satu bab per tahap pekerjaan, dimulai dari bab 01 dan
  02 di atas. Tambahkan bab baru untuk implementasi dan investigasi berikutnya.
- `docs/progres.md` — posisi terakhir, hasil terverifikasi, penghambat,
  pertanyaan terbuka, dan tindakan berikutnya untuk agen.

Setiap bab harus bisa dibaca tanpa riwayat chat. Gunakan susunan berikut:

1. **Pertanyaan dan hasil.** Apa yang dicari, apa yang ditemukan, dan
   pengaruhnya terhadap server.
2. **Kondisi awal.** Build klien, versi alat, direktori kerja, berkas masukan,
   dan revisi kode jika ada.
3. **Pekerjaan yang dilakukan.** Urutan tindakan nyata, perintah PowerShell
   atau operasi alat beserta parameter penting, alasan menggunakan cara itu,
   potongan hasil yang relevan, dan cara membacanya.
4. **Dari bukti ke kode.** Ikuti satu nilai konkret melalui diagram atau tabel.
   Hubungkan temuan dengan keputusan desain, file, fungsi, dan tes. Jelaskan
   cuplikan kode yang kamu tulis. Untuk tahap analisis, sebutkan bagian yang
   belum bisa diimplementasikan dan alasannya.
5. **Kesalahan dan koreksi.** Gejala, dugaan yang diuji, bukti pendukung atau
   penyangkal, penyebab yang diketahui, serta hasil setelah perbaikan.
6. **Verifikasi dan cara mengulang.** Berikan langkah yang bisa saya jalankan
   kelak dari kondisi awal, hasil yang diharapkan, hasil aktual yang kamu
   peroleh, dan cara mengenali perbedaan. Tandai langkah yang belum diuji.
7. **Batas kesimpulan.** Apa yang masih belum diketahui dan bagaimana temuan
   baru dapat mengubah keputusan sebelumnya.

Perbarui indeks dan progres sebelum mengakhiri sesi. Pertahankan riwayat
koreksi agar saya bisa melihat mengapa kesimpulan berubah. Periksa tautan,
perintah, dan kecocokan dokumentasi dengan kode. Jika menggunakan Git,
buat commit `docs:` khusus dokumentasi yang sudah diperiksa tanpa menyertakan
perubahan lain yang sudah di-stage.
Gunakan commit terstruktur juga untuk setiap perubahan kode atau alat
yang selesai dan terverifikasi.

## 05 — Buku praktik untuk pembaca yang mulai dari nol

Pertahankan laporan teknis, hasil pengukuran dan koreksinya. Untuk setiap
penelitian, fitur, perubahan perilaku atau perbaikan berikutnya, buat
atau sesuaikan pelajaran di `docs/tutorial/`. Urutkan berdasarkan
prasyarat. Rawat `README.md`, `peta.md` (semua bab, termasuk bab baru),
`glosarium.md` dan `progres.md`. Tautkan dua arah lewat indeks buku.

Setiap materi harus bisa dipelajari tanpa percakapan sebelumnya:

1. Nyatakan tujuan, pengetahuan awal, konsep, analogi bila membantu,
   istilah, fungsi alat, persiapan, lokasi file dan fungsi sasaran.
2. Kerjakan contoh sintetis kecil sebelum hasil penelitian atau program
   asli. Bangun kode sedikit demi sedikit. Bedah sintaks baru, alasan,
   tipe, masukan, keluaran, kepemilikan memori dan efek samping. Tautkan
   penjelasan terdahulu untuk konsep yang sudah dikenal.
3. Perlihatkan diagram bila relevan dan jejak perubahan nilai. Bedakan
   pengamatan, dugaan dan desain. Tunjukkan cara memilih pembanding,
   menguji dugaan tandingan dan mengoreksi kesimpulan.
4. Beri perintah PowerShell, hasil yang diharapkan, contoh gagal,
   cara menemukan perbedaan pertama, perbaikan dan eksperimen mandiri
   dengan cara memeriksa jawaban. Akhiri dengan hubungan ke bab teknis,
   kontrak, kode, tes, batas contoh, simpulan dan langkah berikutnya.

Simpan program lengkap di `docs/tutorial/praktik/`, tidak di `src/`.
Tandai cuplikan ilustratif dan tautkan sumber lengkap. Jalankan contoh
dan tesnya dengan Zig 0.17.1 lewat `zig.ps1`, uji hasil nyata, periksa
tautan dan catat cakupannya sebelum commit `docs:` tersendiri per
materi. Gunakan data sintetis tanpa instalasi game bila memungkinkan.
Agen menuntaskan verifikasi sendiri; latihan pembaca selalu opsional.

## Mulai sekarang

Periksa folder kerja dan instruksi proyek. Simpan aturan kerja ini di
`AGENTS.md` proyek Kei dengan mempertahankan instruksi yang ada.
Pada sesi lanjutan, baca `docs/progres.md` dan cocokkan identitas build sebelum
memakai temuan lama. Pada proyek baru, langsung mulai tahap 01. Lanjutkan
secara mandiri selama bukti dan alat memungkinkan. Di chat, laporkan secara
singkat hasil nyata, tautan bab yang baru ditulis, status pengujian, dan
penghambat yang membutuhkan masukan saya.
