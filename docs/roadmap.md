# Roadmap Kei

Saya menentukan urutan dari ketergantungan bukti. Nomor bab adalah urutan
baca; nomor tahap mengacu ke `PROMPT.md`. Lihat [progres](progres.md) untuk
hasil eksekusi terakhir.

| Tahap | Keluaran | Syarat untuk maju |
|---|---|---|
| 01 · Identitas | [19 berkas acuan dan tambahan B06 cocok](01-identifikasi-klien.md) | Cocokkan artefak dengan build yang sedang dianalisis. |
| 01 · Alur awal | [Titik tunggu `Data` dan cache HTTP](02-alur-awal.md), [negara dan video](06-pemicu-dan-region.md), [prioritas konfigurasi](09-konfigurasi-startup.md) | U01 terbuka. Sesi 6 mencapai lobi meski ada galat negara. `LastServer` dapat berubah setelah dimuat. Periksa asal `Data`, flag cache aktual, hasil pemilihan grup dan pembanding gagal. |
| 02–03 · Data lokal | [K-01 teruji](05-pemeriksa-katalog.md) | Ada masukan, pasangan pembanding dan kasus gagal. Tidak memerlukan server. |
| 02–03 · Jejak lokal | [K-02 teruji](07-jejak-startup.md) | [Peluncuran diagnostik selesai](08-sesi-diagnostik.md): enam sesi Steam, 19 label pada log klien asli. Pasangkan hasil berikutnya dengan bukti proses terpisah. |
| 02 · Interaksi jaringan | Kontrak pertama yang dapat diuji | Ada pemicu, contoh masukan/hasil tersamarkan untuk build yang sama, konsumsi hasil dan kriteria gagal. |
| Keputusan integrasi | [Arisu bersyarat](03-arsitektur.md) | K-01 dan K-02 berfungsi mandiri. Filter log dan flag cache belum membuktikan hambatan integrasi. Evaluasi lagi bila ada kendala khusus klien setelah pembandingan transaksi. Jika terbukti, buat spesifikasi dan proyek terpisah. |
| 03 · Server Kei | Satu alur lokal lengkap | Uji sesuai kontrak; verifikasi dengan klien dicatat terpisah. Ulangi per alur. |
| 04 · Buku teknis | Indeks, bukti, koreksi, reproduksi dan progres | Perbarui di setiap tahap; commit dokumentasi terpisah dari kode. |

Astralis dan Asterism menjadi pembanding pembagian kerja sepanjang tahapan,
bukan sumber urutan pesan Blue Archive. Profil Sensei, lobi, Student,
formasi, inventaris, level, AP, misi dan hadiah adalah kandidat setelah
prasyarat masing-masing diketahui. Build baru membuka pemeriksaan identitas
baru; jangan menimpa catatan lama.
