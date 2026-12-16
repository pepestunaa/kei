# Buku teknis Kei

Saya memulai dari pertanyaan: **data apa yang sudah dimiliki klien,
dan kapan ia harus menunggu pihak lain?** Klien memiliki jalur pembacaan
konfigurasi, katalog dan video lokal. Ketika `Data` kosong, ada jalur
yang menunggu pengambilan informasi server. Empat sesi Steam belum
menunjukkan kapan hasil itu tersedia atau balasan mana yang wajib.

| Urutan | Bab | Yang dapat diulang |
|---|---|---|
| 01 | [Identifikasi klien](01-identifikasi-klien.md) | Cocokkan Steam, SHA-256, Unity, IL2CPP, profil, katalog dan skrip scene. |
| 02 | [Alur awal](02-alur-awal.md) | Ikuti pembacaan lokal, titik tunggu `Data`, pembaca respons dan pemeriksaan grup. |
| 03 | [Arsitektur dan keputusan Arisu](03-arsitektur.md) | Bedakan referensi Astralis/Asterism dari kebutuhan Blue Archive. |
| 04 | [Toolchain Windows](04-toolchain.md) | Pasang compiler, periksa versi, format, tes dan build. |
| K-01 | [Kontrak katalog lokal](kontrak/katalog-lokal.md) | Baca profil format, pembanding, dan syarat lulus sebelum kode. |
| 05 | [Pemeriksa katalog](05-pemeriksa-katalog.md) | Ikuti satu nilai CRC dari byte sampai keluaran, termasuk kasus gagal. |
| 06 | [Pemicu `InitApp` dan informasi negara](06-pemicu-dan-region.md) | Telusuri `GetCountry`, jalur locale, pemilihan logo dan video judul sampai UI patch. |
| K-02 | [Kontrak jejak startup](kontrak/jejak-startup.md) | Tentukan batas sesi, aturan penyamaran dan kasus penolakan. |
| 07 | [Empat sesi Steam dan titik tunggu startup](07-jejak-startup.md) | Cocokkan proses, waktu cache dan keluaran `kei-jejak`; uji 13 kasus dari baris perintah. |
| Lampiran | [Pemeriksaan independen](lampiran.md) | Ulangi uji depot, scene, panggilan, tipe, kunci popup, ZIP dan log. |

Mulai sesi lanjutan dari [progres](progres.md), [daftar bukti](temuan.md)
dan [roadmap](roadmap.md). Alamat kode berlaku untuk build `27374523`
setelah [19 hash acuan](bukti/27374523.sha256) cocok. B06 mencatat
hash tambahan. Profil dan log dapat berubah tanpa pergantian build.
