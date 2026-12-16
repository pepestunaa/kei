# Buku teknis Kei

Saya memulai dari pertanyaan: **data apa yang sudah dimiliki klien,
dan kapan ia harus menunggu pihak lain?** Temuan pertama adalah satu
titik tunggu bersyarat dan dua katalog yang dapat diperiksa mandiri.
Belum ada transaksi server yang terverifikasi pada klien.

| Urutan | Bab | Yang dapat diulang |
|---|---|---|
| 01 | [Identifikasi klien](01-identifikasi-klien.md) | Cocokkan Steam, SHA-256, Unity, IL2CPP, profil dan katalog. |
| 02 | [Alur awal](02-alur-awal.md) | Telusuri `UnityMain`, pembacaan lokal dan cabang iterator informasi server. |
| 03 | [Arsitektur dan keputusan Arisu](03-arsitektur.md) | Bedakan referensi Astralis/Asterism dari kebutuhan Blue Archive. |
| 04 | [Toolchain Windows](04-toolchain.md) | Pasang compiler, periksa versi, format, tes dan build. |
| K-01 | [Kontrak katalog lokal](kontrak/katalog-lokal.md) | Baca profil format, pembanding, dan syarat lulus sebelum kode. |
| 05 | [Pemeriksa katalog](05-pemeriksa-katalog.md) | Ikuti satu nilai CRC dari byte sampai keluaran, termasuk kasus gagal. |
| 06 | [Pemicu `InitApp` dan informasi negara](06-pemicu-dan-region.md) | Periksa `Persistent.GameStart`, pemilihan platform, `GetCountry` dan jalur locale lokal. |
| Lampiran | [Pemeriksaan independen](lampiran.md) | Ulangi pemeriksaan depot, panggilan native dan direktori pusat ZIP. |

Mulai sesi lanjutan dari [progres](progres.md), [daftar bukti](temuan.md)
dan [roadmap](roadmap.md). Semua alamat dan hasil angka pada edisi ini
berlaku untuk [19 berkas acuan](bukti/27374523.sha256) build `27374523`.
