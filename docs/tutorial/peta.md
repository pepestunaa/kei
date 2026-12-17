# Audit 28 bab teknis

Saya membaca buku pada revisi `b057dcb` sebagai dua jenis bahan:
cara memperoleh bukti dan cara menguji program. Kolom paling kanan
menyebut **apa yang harus bisa dibedakan** setelah praktik. Gunakan
[kurikulum](README.md) untuk memilih urutan, atau mulai dari bab yang
sedang dibaca. T13 menggabungkan kelima program.

| Bab teknis | Pelajaran | Pertanyaan pemeriksaan |
|---|---|---|
| [01 · Identitas](../01-identifikasi-klien.md) | T02 | Mengapa 19 hash cocok tidak mewakili semua berkas? |
| [02 · Alur awal](../02-alur-awal.md) | T02 | Kapan jalur tunggu dapat dilewati? |
| [03 · Arsitektur](../03-arsitektur.md) | T02, T13 | Apa yang dapat dikerjakan pembaca lokal tanpa layanan atau Arisu? |
| [04 · Toolchain](../04-toolchain.md) | T01, T13 | Apa beda versi minimum dan pemeriksaan tepat? |
| [05 · Katalog](../05-pemeriksa-katalog.md) | T07 | Apa yang diukur hash katalog dan CRC berkas? |
| [06 · Pemicu dan region](../06-pemicu-dan-region.md) | T02 | Apa beda pendaftaran penerima, pemanggilan, dan asal nilai negara? |
| [07 · Empat sesi](../07-jejak-startup.md) | T03 | Mengapa penanda awal saja belum membentuk satu sesi? |
| [08 · Diagnostik](../08-sesi-diagnostik.md) | T02, T03 | Dugaan mana yang gugur ketika ada galat tetapi lobi tercapai? |
| [09 · Konfigurasi](../09-konfigurasi-startup.md) | T04, T05 | Mengapa isi akhir disk tidak memastikan keadaan awal memori? |
| [10 · Prioritas](../10-prioritas-dan-regresi.md) | T04, T05, T13 | Masukan apa yang membedakan penggantian tabel dari penggabungan? |
| [11 · Katalog Windows](../11-katalog-windows.md) | T09 | Apakah nama `Remote` menentukan sumber byte? |
| [12 · CCDB](../12-pemeriksa-ccdb.md) | T09 | Bisakah penanda cocok sementara isi berbeda? |
| [13 · Definisi karakter](../13-definisi-karakter.md) | T08, T12 | Apa yang belum dibuktikan oleh nama anggota ZIP? |
| [14 · Anggota tabel](../14-anggota-tabel.md) | T08 | Bagaimana mendeteksi dua arsip tertukar? |
| [15 · Jalur media](../15-jalur-media.md) | T08 | Dari mana muncul nama kandidat `.molru`? |
| [16 · Inventaris media](../16-inventaris-media.md) | T08 | Mengapa hitungan rujukan berbeda dari berkas unik? |
| [17 · ID bundle](../17-bundle-windows.md) | T09, T10 | Bagaimana mendapatkan nama, grup dan ukuran dari satu rujukan? |
| [18 · Inventaris bundle](../18-inventaris-bundle.md) | T10, T13 | Bisakah ukuran sama menyembunyikan isi berbeda? |
| [19 · Sinkronisasi akun](../19-sinkronisasi-akun.md) | T11 | Bagaimana dua penulis mencapai satu tempat penyimpanan? |
| [20 · Saldo AP](../20-saldo-ap.md) | T11 | Nilai mana yang bergantung pada waktu pembacaan? |
| [21 · Biaya](../21-biaya-masuk.md) | T11 | Apakah dua pemeriksaan lokal menguji biaya yang sama? |
| [22 · Balasan](../22-balasan-weekdungeon.md) | T11 | Mengapa penangan selesai tidak memastikan transaksi sukses? |
| [23 · Inventaris](../23-inventaris-student.md) | T12 | ID mana yang dipakai kamus dan layar detail? |
| [24 · Formasi](../24-formasi.md) | T12 | Apa beda banyak tim dan kapasitas satu tim? |
| [25 · Nomor dan preset](../25-nomor-dan-preset.md) | T12 | Kapan ID berubah dan apa dua kemungkinan arti nol? |
| [26 · Riwayat](../26-riwayat-preset.md) | T06, T12 | Apakah gaya yang dianggap sama pasti memiliki panjang sama? |
| [27 · Pemeriksa preset](../27-pemeriksa-preset.md) | T06, T13 | Apa yang terjadi jika kelompok kedua rusak? |
| [28 · Fokus tim](../28-fokus-tim.md) | T12 | Kapan indeks ditambah satu, dikurangi satu, atau disimpan apa adanya? |

## Jika ingin mengikuti urutan pembangunan asli

Urutan riset dimulai dari identitas dan alur awal (01–04). Setelah
itu lihat kontrak dan **perubahan pertama yang bisa diuji**. Gunakan
`git show --stat 84a753f` untuk melihat berkas yang berubah tanpa
mengganti cabang. Ganti ID dengan salah satu di bawah. Jika riwayat
Git lokal dangkal, gunakan tautan pada [daftar bukti](../temuan.md).

| Urutan | Dari kontrak ke implementasi | Apa yang bertambah |
|---|---|---|
| K-01 | `de488af` → `84a753f` | Pembaca lokal pertama |
| K-02 | `79cbe2a` → `d455bcc` → `d524524` | Pembaca sesi dan koreksi |
| K-03 | `eeabe8b` → `a27e34f` | Penggabungan per kunci |
| K-04 | `8c358fa` → `4047e41` | Perbandingan dua katalog |
| K-05 | `3c29d4b` → `4b46cf1` | Mode anggota pada K-01 |
| K-06 | `f5e146a` → `c07f545` | Mode media pada K-01 |
| K-07 | `ef71fd8` → `1f19794` | Mode bundle pada K-04 |
| K-08 | `b604943` → `fa95a9f` | Pemeriksa riwayat setelah riset akun dan formasi |
