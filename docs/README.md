# Buku teknis Kei

Baru mulai? [Buku praktik](tutorial/README.md) mengajarkan langkahnya dari
nol. [Peta 28 bab](tutorial/peta.md) membantu menemukan latihan pendamping.

Saya memulai dari pertanyaan: **data apa yang sudah dimiliki klien,
dan kapan ia harus menunggu pihak lain?** Klien memiliki jalur pembacaan
konfigurasi, katalog dan video lokal. Bila kedua konfigurasi berhasil
dimuat, nilai lokal menggantikan nilai global untuk kunci yang sama.
Ketika `Data` kosong, ada jalur yang menunggu pengambilan informasi
server. Pada sesi keenam SDK mencatat galat negara dan pengguna mencapai
lobi. Saya belum melihat kapan `Data` terisi atau balasan mana yang wajib.
U01 tetap terbuka. [Lima pemeriksa](27-pemeriksa-preset.md)
dapat diuji tanpa game dengan masukan sintetis.

| Urutan | Bab | Yang dapat diulang |
|---|---|---|
| 01 | [Identifikasi klien](01-identifikasi-klien.md) | Cocokkan Steam, SHA-256, Unity, IL2CPP, profil, katalog dan skrip scene. |
| 02 | [Alur awal](02-alur-awal.md) | Ikuti pembacaan lokal, titik tunggu `Data`, pembaca respons dan pemeriksaan grup. |
| 03 | [Arsitektur dan keputusan Arisu](03-arsitektur.md) | Bedakan referensi Astralis/Asterism dari kebutuhan Blue Archive dan lihat [ketergantungan antarfitur](03-arsitektur.md#ketergantungan-antarfitur). |
| 04 | [Toolchain Windows](04-toolchain.md) | Pasang compiler, periksa versi, format, tes dan build. |
| K-01 | [Kontrak katalog lokal](kontrak/katalog-lokal.md) | Baca profil format, pembanding, dan syarat lulus sebelum kode. |
| 05 | [Pemeriksa katalog](05-pemeriksa-katalog.md) | Ikuti satu nilai CRC dari byte sampai keluaran, termasuk kasus gagal. |
| 06 | [Pemicu `InitApp` dan informasi negara](06-pemicu-dan-region.md) | Telusuri `GetCountry`, jalur locale, pemilihan logo dan video judul sampai UI patch. |
| K-02 | [Kontrak jejak startup](kontrak/jejak-startup.md) | Tentukan batas sesi, aturan penyamaran dan kasus penolakan. |
| 07 | [Empat sesi Steam dan titik tunggu startup](07-jejak-startup.md) | Cocokkan proses, waktu cache dan keluaran `kei-jejak`; uji 13 kasus dari baris perintah. |
| 08 | [Galat negara dalam sesi yang mencapai lobi](08-sesi-diagnostik.md) | Bedakan sesi 5 dan 6, dua callback SDK, sumber region, kemungkinan penulis profil dan galat akhir proses. |
| 09 | [Prioritas konfigurasi saat startup](09-konfigurasi-startup.md) | Ikuti `LastServer` dari dua berkas ke memori, periksa cabang nilai bawaan dan bedakan waktu baca dari waktu simpan. |
| K-03 | [Kontrak prioritas konfigurasi](kontrak/prioritas-konfigurasi.md) | Bedakan kunci absen, kosong dan terisi pada dua JSON valid. |
| 10 | [Prioritas dan regresi tiga pemeriksa](10-prioritas-dan-regresi.md) | Uji `kei-konfig`, bandingkan dengan B14 dan ulangi [35 kasus CLI sintetis](../tests/regresi_cli.py) tanpa instalasi. |
| 11 | [Katalog Windows dan salinan profil](11-katalog-windows.md) | Ikuti `file://`, penulisan `.hash` dan pembacaan empat blok CCDB hingga satu daftar dependensi. |
| K-04 | [Kontrak perbandingan CCDB](kontrak/katalog-windows.md) | Pisahkan perubahan byte, penanda teks dan akhir baris. |
| 12 | [Menguji `kei-ccdb`](12-pemeriksa-ccdb.md) | Bandingkan dua katalog, uji dependensi dan reproduksi 25 kasus CLI tambahan. |
| 13 | [Dari `Includes` sampai `CharacterDB.Level`](13-definisi-karakter.md) | Ikuti nama, konteks generik, pembaca tabel serta pemakaian `CharacterId` dan `Level`. |
| K-05 | [Kontrak anggota tabel](kontrak/anggota-tabel.md) | Cocokkan nama setiap ZIP tanpa membaca isi anggota. |
| 14 | [Memeriksa pasangan nama di setiap ZIP](14-anggota-tabel.md) | Uji anggota tertukar, nama ambigu, struktur rusak dan 6.976 kecocokan di instalasi. |
| 15 | [Lokasi dan jenis media](15-jalur-media.md) | Telusuri kedua enum, kecocokan nama logo dan pembentukan nama `.molru`. |
| K-06 | [Kontrak inventaris media](kontrak/jalur-media.md) | Hitung jalur langsung, kandidat dalam lokasi yang sama dan berkas sisa. |
| 16 | [Menghitung jalur dan berkas media](16-inventaris-media.md) | Bedakan 75.461 rujukan dari 1.180 nama kandidat dan uji kasus ambigu. |
| 17 | [Dari ID katalog ke ukuran bundle Windows](17-bundle-windows.md) | Ikuti dua akar properti dan cocokkan 27.567 nama dan ukuran. |
| K-07 | [Kontrak pasangan bundle](kontrak/bundle-windows.md) | Bedakan berkas hilang, ukuran berbeda dan berkas sisa. |
| 18 | [Memeriksa bundle tanpa membuka isinya](18-inventaris-bundle.md) | Uji indeks ID terbalik, opsi JSON dan pergantian halaman direktori Windows. |
| 19 | [Dua jalur ke cache mata uang](19-sinkronisasi-akun.md) | Ikuti antrean sinkronisasi akun, 28 pilihan protokol dan percabangan saat data kosong. |
| 20 | [Saldo AP, jam klien dan batas pengisian](20-saldo-ap.md) | Bedakan nilai tersimpan, saldo pada satu waktu dan dua jenis batas. |
| 21 | [Riwayat, jadwal dan biaya masuk WeekDungeon](21-biaya-masuk.md) | Ikuti kunci tiket dan bandingkan dua cara memeriksa saldo. |
| 22 | [Dari balasan WeekDungeon ke riwayat dan awal pertempuran](22-balasan-weekdungeon.md) | Bedakan penggantian daftar, pembaruan per tahap dan arti hasil penangan. |
| 23 | [Dua ID untuk inventaris dan kepemilikan Student](23-inventaris-student.md) | Ikuti daftar akun dan hasil misi sampai kunci kamus dan pemeriksaan layar detail. |
| 24 | [Nomor tim, kapasitas dan ID anggota](24-formasi.md) | Bandingkan indeks tiga metode dan bedakan daftar tim dari tempat anggota. |
| 25 | [Nomor tim dan ID dalam preset](25-nomor-dan-preset.md) | Cocokkan tujuh jenis WeekDungeon dan ikuti perubahan ID Main/Support menjadi Striker/Special. |
| 26 | [Riwayat preset di profil lokal](26-riwayat-preset.md) | Bandingkan dua kamus dan tiga berkas, termasuk perbedaan antara APC absen dan `null`. |
| K-08 | [Kontrak riwayat preset](kontrak/riwayat-preset.md) | Hitung posisi dan selisih bentuk tanpa mencetak ID atau label. |
| 27 | [Memeriksa satu berkas riwayat preset](27-pemeriksa-preset.md) | Cocokkan enam baris hasil dan tiga hash serta ulangi regresi CLI. |
| 28 | [Indeks fokus, nomor tim dan pilihan urutan](28-fokus-tim.md) | Ikuti indeks dari layar ke nomor tim dan bandingkan dua jenis berkas profil. |
| Lampiran | [Pemeriksaan independen](lampiran.md) | Ulangi uji depot, scene, panggilan, tipe, kunci popup, ZIP, log, cache HTTP dan rekaman galat. |

Mulai sesi lanjutan dari [progres](progres.md), [daftar bukti](temuan.md)
dan [roadmap](roadmap.md). Alamat kode berlaku untuk build `27374523`
setelah [19 hash acuan](bukti/27374523.sha256) cocok. B06 mencatat
hash tambahan. Profil dan log dapat berubah tanpa pergantian build.
