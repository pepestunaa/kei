# Roadmap Kei

**U01 tetap terbuka.** Saat klien mulai berjalan, data apa yang dibacanya
secara lokal, dan pada titik mana ia membutuhkan balasan server? Saya
memisahkan pekerjaan berdasarkan bukti yang diperlukan tiap alur. Lihat
[ketergantungan antarfitur](03-arsitektur.md#ketergantungan-antarfitur)
dan [progres terbaru](progres.md). Acuan: Steam Windows `3557620`, build
`27374523`, 17 Desember 2026.

## Teruji tanpa U01

| Tahap | Hasil | Prasyarat untuk mengulang |
|---|---|---|
| 01 · Identitas | [19 hash dan B06 cocok](01-identifikasi-klien.md). | Manifest dan berkas instalasi. Jika berbeda, buka catatan build baru sebelum memakai alamat lama. |
| 02–03 · K-01 | [Katalog dan CRC](05-pemeriksa-katalog.md) cocok dengan B05. | `Resource` untuk instalasi nyata; pasangan sintetis untuk regresi. |
| 02–03 · K-02 | [Empat sesi awal](07-jejak-startup.md) lalu [enam sesi dan 19 label](08-sesi-diagnostik.md). | Satu log per pemeriksaan. Periksa asal log dan proses terpisah sebelum mengaitkannya dengan sebuah sesi. |
| 02–03 · K-03 | [Prioritas per kunci](10-prioritas-dan-regresi.md) cocok dengan B14 dan kasus khusus global sintetis. | Dua JSON valid; [A18–A19](09-konfigurasi-startup.md) membatasi arti hasilnya. |
| 01 · Katalog Windows | [B15 dan A20–A22](11-katalog-windows.md) memperlihatkan cabang lokal, pembacaan, kandidat penulis dan indeks CCDB. | Profil sesudah sesi 6, katalog instalasi, metadata dan DLL. |
| 03 · Regresi | [20 tes per mode dan 35 kasus CLI sintetis](10-prioritas-dan-regresi.md#6-verifikasi-dan-cara-mengulang). | Zig 0.17.1 untuk tes unit. Tambahkan Python dan `xxhash` untuk pembanding CLI. Tidak perlu instalasi atau profil. |

## Dapat dilanjutkan tanpa U01

1. **Katalog Windows dan salinan profil.** Implementasikan [K-04](kontrak/katalog-windows.md)
   dan bandingkan hasilnya dengan [pengukuran B15](lampiran.md#pasangan-ccdb).
2. **Sumber definisi lokal.** Mulai dari nama anggota `Includes` yang
   cocok dengan direktori ZIP B05. Pilih satu rujukan, telusuri pembaca
   dan pemakai nilainya. Utamakan definisi Student atau item jika ada
   bukti. Jangan menetapkan format isi atau data pemain dari nama.
3. **Regresi dan buku teknis.** Bila ada perubahan alat atau contoh
   berbeda, rekam perbedaan pertama, bentuk kasus sintetis lalu
   bandingkan lagi. Perbarui [daftar bukti](temuan.md), bab, indeks
   dan progres. Pertahankan pengukuran lama beserta koreksinya.

Untuk setiap alur yang punya masukan, pembanding dan kriteria gagal,
saya bisa langsung menulis kontrak lalu mengimplementasikan dan
mengujinya secara lokal. Nomor tahap mengikuti `PROMPT.md`.

## Menunggu bukti khusus fitur

| Pekerjaan | Yang perlu dibuktikan di alurnya sendiri |
|---|---|
| Asal katalog dalam sesi 6 | Kaitkan pilihan `UseDownloadAssets`, alamat terpilih, pembacaan dan penulisan dalam satu sesi. B15 tidak membuktikan sumber. |
| Profil Sensei dan lobi | Kaitkan identitas sesi, sumber data pemain dan bagian yang benar-benar dibaca tampilan. Lobi sesi 6 memberi hasil layar saja. |
| Koleksi → formasi; inventaris dan Student → level | Bedakan definisi dan kepemilikan. Cari contoh diterima/ditolak dan perubahan data sebelum menetapkan batas slot atau biaya. |
| AP, misi dan hadiah | Periksa sumber nilai AP, kondisi mulai/selesai misi serta perubahan dan pengulangan hadiah. Buktikan hubungan satu per satu. |

Panah adalah urutan penelitian yang diusulkan. Menjawab U01 saja belum
menyediakan pembanding untuk fitur-fitur ini.

## Terhambat oleh U01

| Pekerjaan | Syarat untuk melanjutkan |
|---|---|
| 01 · Menetapkan titik wajib balasan | Hubungkan [logo dan negara](06-pemicu-dan-region.md) dengan keadaan awal [`Data`](02-alur-awal.md), sumber hasil, flag cache aktual bila ada unduhan, pemakaian grup dan layar berikutnya. Bandingkan dengan hasil tidak tersedia pada cache yang diketahui. |
| 02 · Kontrak jaringan startup | Satu transaksi berlabel build, pemicu, contoh permintaan dan hasil tersamarkan, field yang benar-benar dipakai serta kegagalan yang dapat dibedakan. |
| 03 · Implementasi startup dan uji menyeluruh | Tunggu kontrak di atas; uji format, hasil dan konsistensi secara lokal sebelum membandingkan dengan klien. |
| [Keputusan Arisu](03-arsitektur.md#keputusan-desain-lokal-jika-integrasi-kelak-diperlukan) | Setelah ada transaksi pembanding, tentukan apakah ada kendala khusus klien. Bila terbukti, baru buat proyek, kontrak dan tes sendiri. K-01–K-03 tidak memerlukannya. |

Sesi 6 mencapai lobi meski ada galat negara. `LastServer` bisa berubah
setelah dimuat. Keduanya belum mengungkap asal `Data`. Ikuti
[titik lanjut sesudah sesi 6](progres.md#titik-lanjut-sesudah-sesi-6)
jika muncul bukti baru. Astralis dan Asterism tetap referensi pembagian
kerja saja.
