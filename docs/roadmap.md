# Roadmap Kei

Saya menentukan urutan dari ketergantungan bukti. Nomor bab adalah urutan
baca; nomor tahap mengacu ke `PROMPT.md`. Lihat [progres](progres.md) untuk
hasil eksekusi terakhir.

| Tahap | Keluaran | Syarat untuk maju |
|---|---|---|
| 01 · Identitas | Manifest, hash, format, region, versi dan inventaris | Cocokkan artefak dengan build yang sedang dianalisis. |
| 01 · Alur awal | Jejak lokal dan diagram urutan | Pisahkan nama, panggilan statis, pengamatan runtime dan titik yang belum diketahui. |
| 02–03 · Data lokal | Kontrak dan pemeriksa katalog luring | Ada masukan, pasangan pembanding dan kasus gagal. Tidak memerlukan server. |
| 02 · Interaksi jaringan | Kontrak pertama yang dapat diuji | Ada pemicu, contoh masukan/hasil tersamarkan untuk build yang sama, konsumsi hasil dan kriteria gagal. |
| Keputusan integrasi | Tinjauan kebutuhan **Arisu** | Tunjukkan kebutuhan di sisi klien yang tak dapat dipenuhi Kei atau konfigurasi yang didukung. Jika terbukti, buat spesifikasi dan proyek terpisah. |
| 03 · Server Kei | Satu alur lokal lengkap | Uji sesuai kontrak; verifikasi dengan klien dicatat terpisah. Ulangi per alur. |
| 04 · Buku teknis | Indeks, bukti, koreksi, reproduksi dan progres | Perbarui di setiap tahap; commit dokumentasi terpisah dari kode. |

Astralis dan Asterism menjadi pembanding pembagian kerja sepanjang tahapan,
bukan sumber urutan pesan Blue Archive. Profil Sensei, lobi, Student,
formasi, inventaris, level, AP, misi dan hadiah adalah kandidat setelah
prasyarat masing-masing diketahui. Build baru membuka pemeriksaan identitas
baru; jangan menimpa catatan lama.
