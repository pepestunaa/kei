# K-02 · Ringkasan jejak startup

**Keputusan desain lokal · 16 Desember 2026.** Untuk U01 saya perlu
membedakan waktu proses Steam, teks diagnostik dari klien dan keberhasilan
suatu permintaan. Saya sudah memiliki pembanding untuk dua jenis masukan
pertama: jendela Steam dari tiga log, serta penanda yang saya uji
dengan baris sintetis dan kemudian dengan [log asli](#adendum--pembanding-sesi-6).
Belum ada pembanding transaksi jaringan.

## Masukan, urutan dan keluaran

Saya menjalankan `kei-jejak.exe <steam|klien> <berkas>` dari PowerShell
setelah sesi selesai. Alat membaca satu berkas lokal biasa, paling besar
16 MiB, dengan baris LF atau CRLF, BOM UTF-8 opsional. Tidak ada akses
jaringan, penulisan, perubahan profil atau pengambilan log otomatis.
Log dapat memuat data privat. Keluaran hanya memakai label tetap program,
waktu tervalidasi, hitungan dan nomor baris berbasis satu.

### `steam` · jendela dari `content_log.txt`

**Diamati pada artefak**, App ID `3557620`, build `27374523`:

```text
[2026-12-15 19:10:32] AppID 3557620 state changed : Fully Installed,App Running,
[2026-12-15 19:35:31] AppID 3557620 state changed : Fully Installed,
```

1. Ambil pembaruan **terakhir** `AppID 3557620 finished update, ...`
   dengan `(BuildID 27374523)` pada baris itu. Abaikan aplikasi lain
   serta sesi sebelum pembaruan. Tolak build terakhir yang berbeda,
   penanda rusak atau log terpotong tanpa penanda. Jangan mundur ke
   pembaruan lama yang kebetulan cocok.
2. Setelah pembaruan, cocokkan dua status persis seperti contoh, dalam
   urutan berkas. `Fully Installed,` tanpa sesi aktif dapat menutup
   proses pemasangan; jangan menghitungnya sebagai sesi. Tolak awal
   ganda, bentuk `App Running` lain, atau sesi terakhir yang belum
   selesai. Waktu `[yyyy-MM-dd HH:mm:ss]` harus valid dan tidak mundur
   pada penanda yang dipakai. Pertahankan waktu lokal Steam.
3. Cetak jumlah pasangan dan batas **pasangan terakhir** dengan nomor
   barisnya. Pembaruan adalah batas waktu, bukan bukti hash proses.

**Pembanding independen dari parser.** `content_log.txt:6533` sesuai
`LastUpdated` ACF. Di `gameprocess_log.txt` saya pasangkan `adding PID`
untuk `BlueArchive.exe` dengan `no longer tracking PID` untuk **proses
yang sama**, lalu periksa `from running list` untuk aplikasi. Saya
bandingkan lagi dengan `Game process added/removed` di `console_log.txt`.
Ketiga log berasal dari Steam. Saat pengukuran ada **4** pasangan.
Sesi baru akan mengubah angka ini.

**Koreksi setelah pemeriksaan ID proses.** Untuk pasangan terakhir
(contoh di atas, baris **6617–6618**), proses utama tercatat di
`gameprocess_log.txt:9364,9376`, diikuti pelepasan aplikasi di `9377`.
Konsol mencatat awal proses utama di `11494`, tetapi `11558` merujuk
ke `UnityCrashHandler64.exe` pada detik akhir yang sama. Baris tersebut
hanya mendukung waktu akhir aplikasi. Jangan memakainya sebagai bukti
keluar proses utama.

### `klien` · penanda teks pada log yang dipilih

**Diamati pada artefak** A05–A08: nama metode, scene, label galat dan
kunci terjemahan ada di metadata. Saat menetapkan kontrak saya belum
tahu mana yang dicetak klien. Saya mencari nama terbatas terkait fase logo, negara,
inisialisasi, unduhan dan pemeriksaan konfigurasi. Cocokkan tanpa
membedakan kapital ASCII, dengan batas nama agar `GameMainConfig` tidak
dianggap `GameMain`. Ganti awalan `loadLocatedCountry result(failed):`
dengan label tetap `GalatNegara`. Jangan menyalin teks sesudahnya.
Tampilkan setiap label paling banyak sekali per baris. Beberapa label
dalam satu baris tidak menentukan urutan peristiwa.

Contoh **sintetis**: `loadLocatedCountry result(failed): <disamarkan>`
pada baris 2 → `2 GalatNegara`. Tidak ada kecocokan → hitungan nol.
Penanda adalah kecocokan teks, termasuk kemungkinan jejak tumpukan
galat. Tidak ada penggabungan otomatis dengan sesi Steam atau penetapan
status sukses. Asal dan waktu log harus diperiksa terpisah.

## Kriteria lulus

- Status 0 bila ringkasan berhasil, 2 untuk pemakaian salah, 1 untuk
  kegagalan pembacaan atau validasi. Tolak NUL (termasuk UTF-16 biasa),
  masukan terlalu besar dan berkas hilang. Laporkan jenis galat tanpa
  nama berkas atau potongan isinya.
- Uji jam/tanggal tidak sah, urutan rusak, rotasi, pergantian build,
  aplikasi lain dan sesi terbuka. Cocokkan keluaran Zig dengan kedua
  log pembanding. Uji penyamaran dengan data sintetis yang mengandung
  alamat dan identitas rekaan serta baris tanpa penanda.
- Uji lokal cukup untuk menerima alat. U01 tetap memerlukan pengamatan
  klien yang mengaitkan hasil, kegagalan dan kelanjutan pada build sama.

## Adendum · pembanding sesi 6

Pada [pengukuran berikutnya](../08-sesi-diagnostik.md) jumlah pasangan
menjadi **6**, terakhir `6665–6666`. Untuk log diagnostik asli, saya
mendapat 18 `CoInitalize` dan `250 GalatNegara`. Nomor bertambah pada
LF saja; tiga CR tunggal tidak membuka baris baru. `ExecuteGetCountry`
tidak cocok dengan nama utuh `GetCountry`, dan `GetAppDetails` di luar
daftar. Saya memeriksa frame itu tersendiri. Hasil ini menambah contoh
nyata tanpa mengubah arti status 0 atau aturan penyamaran K-02.
