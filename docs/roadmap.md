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
| 02–03 · K-04 | [Perbandingan CCDB](12-pemeriksa-ccdb.md) cocok dengan B15. | Dua pasang berkas `.bytes` dan `.hash` untuk membandingkan instalasi dengan profil. |
| 01 · Definisi karakter | [B16 dan A23–A25](13-definisi-karakter.md) menghubungkan `Includes`, pembaca dan pemakaian `Level` secara statis. | Katalog, direktori ZIP, metadata dan DLL build yang sama. |
| 02–03 · K-05 | [6.976 pasangan nama](14-anggota-tabel.md) cocok dengan B16. | Katalog tabel beserta penanda dan direktori pusat ZIP. |
| 01 · Jalur media | [B17 dan A26–A28](15-jalur-media.md) menjelaskan lokasi, jenis dan nama kandidat. | Katalog media, empat direktori, DLL dan metadata. |
| 02–03 · K-06 | [Inventaris per lokasi](16-inventaris-media.md) cocok dengan B17. | Katalog media, penanda dan empat direktori di bawah `StreamingAssets`. |
| 01 · Bundle Windows | [B18 dan A29–A30](17-bundle-windows.md) menghubungkan ID internal dan ukuran fisik. | Katalog Windows, DLL, metadata dan dua direktori bundle. |
| 02–03 · K-07 | [27.567 ukuran cocok](18-inventaris-bundle.md) dengan B18. | Katalog dan penanda instalasi serta dua direktori Windows. |
| 01 · Sinkronisasi akun | [A31–A33](19-sinkronisasi-akun.md) menghubungkan pilihan protokol dan dua jalur penulisan cache mata uang. | DLL dan metadata. Pemeriksaan statis, belum menguji transaksi. |
| 01 · AP | [A34–A36](20-saldo-ap.md) menghubungkan kunci 5, jam klien dan batas pengisian. | DLL dan metadata. Nilai saldo belum teruji. |
| 01 · Biaya masuk | [A37–A39](21-biaya-masuk.md) membedakan pemeriksaan jadwal dan dua pemakai biaya. | DLL dan metadata. Harga dan hasil aktual belum diketahui. |
| 01 · Balasan WeekDungeon | [A40–A42](22-balasan-weekdungeon.md) menghubungkan tiga penangan dengan riwayat, parcel dan awal pertempuran. | DLL dan metadata. B11 tidak memberikan pembanding transaksi. |
| 01 · Koleksi Student | [A43–A45](23-inventaris-student.md) membedakan dua mode sinkronisasi dan dua ID. | DLL dan metadata. Kepemilikan aktual belum teruji. |
| 01 · Formasi | [A46–A48](24-formasi.md) memisahkan nomor tim, kapasitas dan pemeriksaan anggota. | DLL dan metadata. Belum menguji penerimaan formasi. |
| 01 · Nomor dan preset | [A49–A51](25-nomor-dan-preset.md) menghubungkan ID anggota dengan preset. | DLL dan metadata. Batas nomor aktual belum diketahui. |
| 01–02 · Riwayat preset | [B19 dan A52–A53](26-riwayat-preset.md) memberi bentuk masukan dan pembanding [K-08](kontrak/riwayat-preset.md). | Profil lokal atau data sintetis. |
| 03 · K-08 | [Enam baris ringkasan](27-pemeriksa-preset.md) cocok dengan B19. | Satu berkas riwayat per pemeriksaan. |
| 01 · Fokus tim | [B20 dan A54–A56](28-fokus-tim.md) membedakan indeks UI, nomor tim, riwayat dan pengurutan. | DLL, metadata dan dua jenis berkas profil. Belum mengamati perubahan pilihan. |
| 03 · Regresi | [37 tes per mode dan 172 kasus CLI sintetis](27-pemeriksa-preset.md#6-verifikasi-dan-cara-mengulang). | Zig 0.17.1 untuk tes unit. Tambahkan Python dan `xxhash` untuk pembanding CLI. Tidak perlu instalasi atau profil. |

## Dapat dilanjutkan tanpa U01

**Regresi dan buku teknis.** Bila ada perubahan alat atau contoh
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
| Definisi karakter bawaan | Buktikan pendaftaran dan penerima `DefaultSettingData`, pilihan pembaca dan contoh baris yang dapat dibandingkan. [Batas A25](13-definisi-karakter.md#7-batas-kesimpulan). |
| Profil Sensei dan lobi | Kaitkan identitas sesi, sumber data pemain dan bagian yang benar-benar dibaca tampilan. Lobi sesi 6 memberi hasil layar saja. |
| Koleksi → formasi; inventaris dan Student → level | Bedakan definisi dan kepemilikan. Cari contoh diterima/ditolak dan perubahan data sebelum menetapkan batas slot atau biaya. |
| Fokus dan riwayat | Kaitkan satu pilihan dengan dua keadaan profil. [B19](26-riwayat-preset.md) dan [B20](28-fokus-tim.md) hanya potret lokal. Periksa `startIndex`, ekstensi dan perubahan sesudah `OnOpened` sebelum mengaitkan pilihan dengan transaksi. |
| AP, misi dan hadiah | Periksa sumber nilai AP, kondisi mulai/selesai misi serta perubahan dan pengulangan hadiah. Buktikan hubungan satu per satu. |

Panah adalah urutan penelitian yang diusulkan. Menjawab U01 saja belum
menyediakan pembanding untuk fitur-fitur ini.

## Terhambat oleh U01

| Pekerjaan | Syarat untuk melanjutkan |
|---|---|
| 01 · Menetapkan titik wajib balasan | Hubungkan [logo dan negara](06-pemicu-dan-region.md) dengan keadaan awal [`Data`](02-alur-awal.md), sumber hasil, flag cache aktual bila ada unduhan, pemakaian grup dan layar berikutnya. Bandingkan dengan hasil tidak tersedia pada cache yang diketahui. |
| 02 · Kontrak jaringan startup | Satu transaksi berlabel build, pemicu, contoh permintaan dan hasil tersamarkan, field yang benar-benar dipakai serta kegagalan yang dapat dibedakan. |
| 03 · Implementasi startup dan uji menyeluruh | Tunggu kontrak di atas; uji format, hasil dan konsistensi secara lokal sebelum membandingkan dengan klien. |
| [Keputusan Arisu](03-arsitektur.md#keputusan-desain-lokal-jika-integrasi-kelak-diperlukan) | Setelah ada transaksi pembanding, tentukan apakah ada kendala khusus klien. Bila terbukti, baru buat proyek, kontrak dan tes sendiri. Pemeriksa luring tidak memerlukannya. |

Sesi 6 mencapai lobi meski ada galat negara. `LastServer` bisa berubah
setelah dimuat. Keduanya belum mengungkap asal `Data`. Ikuti
[titik lanjut sesudah sesi 6](progres.md#titik-lanjut-sesudah-sesi-6)
jika muncul bukti baru. Astralis dan Asterism tetap referensi pembagian
kerja saja.
