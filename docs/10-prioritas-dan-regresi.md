# 10 · Menguji prioritas konfigurasi dan regresi tiga pemeriksa

## 1. Pertanyaan dan hasil

**Bagaimana membedakan penggabungan per kunci dari penggantian seluruh
tabel?** Saya menaruh satu kunci hanya di konfigurasi global. Sesudah
menjalankan `kei-konfig`, kunci itu masih ada. Di tabel yang sama, nilai
lokal kosong menggantikan nilai global yang terisi. Tes ini membedakan
dua cara memuat konfigurasi yang memberi hitungan sama pada profil asli.

Saya juga menguji ulang katalog dan jejak startup. Ketiga pemeriksa
lulus **20 tes di masing-masing mode Debug dan ReleaseSafe** serta
**35 kasus baris perintah dengan data sintetis**. Semuanya bisa diuji
tanpa menjalankan game. Pada profil setelah sesi 6, hasil K-03 memuat
20 kunci teks, 5 angka dan 11 boolean. `LastServer` dan `LastRegion`
akan terisi dari lokal jika kedua objek itu digabungkan seperti A18.
Ini hasil perhitungan Kei. **U01 tetap terbuka.**

## 2. Kondisi awal

Pada 17 Desember 2026 saya melanjutkan dari `9fd96fe` di `D:\coding\Kei`,
Windows x64, PowerShell 5.1.26100.10248, Zig 0.17.1, Python 3.12.10
dan `xxhash` 4.0.2. Saya mencocokkan [identitas instalasi](01-identifikasi-klien.md):
App ID `3557620`, BuildID dan TargetBuildID `27374523`, manifest
`3683023932222267880`, 19/19 SHA-256 dan tambahan B06. SHA-256 log
[B11](08-sesi-diagnostik.md#6-verifikasi-dan-cara-mengulang) juga cocok.

Saya memakai dua JSON di akar profil Unity: `GlobalConfig.json`
539 byte, `LocalConfig.json` 1.234 byte. Keduanya memiliki tiga tabel
tanpa BOM, penanda awal pengodean teks. Profil dapat berubah terpisah
dari instalasi. Saya memeriksa ulang [B14](09-konfigurasi-startup.md#6-verifikasi-dan-cara-mengulang)
sebelum memakai hitungan lama. REA 6.7.0 melaporkan tidak ada target
terbuka melalui `binary_session`. Saya memakai bukti statis yang sudah
dicocokkan dengan build dan pembanding JSON terpisah.

## 3. Pekerjaan yang dilakukan

1. Saya membedakan **diamati pada artefak** dari **keputusan desain lokal**.
   Pada [A18](09-konfigurasi-startup.md) klien memasukkan setiap pasangan
   lokal ke tabel hasil baca global bila kedua objek tersedia. Untuk
   menguji cabang itu, saya mensyaratkan dua berkas valid. Saya menetapkan
   [kontrak K-03](kontrak/prioritas-konfigurasi.md) di `eeabe8b` sebelum kode.
2. Saya menambah dua regresi katalog dan dua regresi jejak di `6e5d875`.
   Regresi di sini berarti pengujian untuk mendeteksi bila perilaku yang
   pernah diperiksa berubah lagi. Saya mengambil contoh dari koreksi
   jumlah ZIP dan cara menghitung nomor baris pada log sesi 6.
3. Di `a27e34f` saya menambahkan [pemeriksa](../src/config.zig) dan
   lima tes ke [build Zig](../build.zig). Saya membandingkan nilai di
   memori dalam tes. Dari luar program saya memeriksa hanya hitungan,
   keadaan kunci dan asalnya. Saya mencocokkan kelima baris keluaran
   untuk contoh JSON persis seperti yang tertulis di kontrak.
4. Di `cb7e2a2` saya menambahkan [pembanding CLI](../tests/regresi_cli.py).
   CLI adalah antarmuka baris perintah. Python memberi tiap program
   masukan dari direktori sementara tersendiri di `.opencode\tmp`.
   Semua masukan dibuat sendiri. Saya memeriksa status keluar, keluaran
   biasa, pesan galat dan kebocoran teks uji privat. Untuk K-03 saya
   membalik isi kedua berkas dan membandingkan byte sebelum dan sesudah.

## 4. Dari bukti ke kode

### Satu kunci yang sengaja tidak saya tulis di berkas lokal

Contoh [K-03](kontrak/prioritas-konfigurasi.md#contoh-sintetis) mempunyai
dua kunci teks di tiap sumber. Satu kunci ada di keduanya. Maka jumlah
akhir harus `2 + 2 − 1 = 3`. Berikut nilai **sintetis** di memori:

| Tabel dan kunci | Global | Lokal | Hasil yang saya periksa |
|---|---|---|---|
| `StringTable.LastRegion` | `""` | absen | `""` dari global, masih ada |
| `StringTable.LastServer` | `"contoh"` | `""` | `""` dari lokal |
| `StringTable.lain` | absen | `"baru"` | `"baru"` dari lokal |
| `NumberTable.n` | `7` | `0` | `0` dari lokal |
| `BoolTable.b` | `true` | `false` | `false` dari lokal |

`inspect` membuka direktori yang disebut pengguna. `Config.read` membaca
dua nama tetap. `Config.parse` menguraikan tiga tabel JSON dan memeriksa
tipe tiap nilai. Saya meminta `parse_numbers = false` supaya bisa membaca
teks angka JSON langsung dengan `parseInt(i64, ..., 10)`. Angka dalam
tanda kutip tetap string dan ditolak pada tabel angka. Tes membedakan
`9223372036854775806` dari `9223372036854775807`. Konversi lewat bilangan
pecahan 64 bit dapat membulatkan keduanya ke angka yang sama.

`report` memanggil `Merge.apply` untuk tiap tabel. Saya menyalin peta
global dengan `global.map.clone(arena)` agar kedua sumber masih bisa
dibandingkan. Untuk setiap pasangan lokal, dua baris ini menentukan
apakah saya juga perlu membandingkan nilai lama:

```zig
const old = try result.values.fetchPut(arena, key, value) orelse continue;
result.common += 1;
```

`fetchPut` **sudah menulis nilai** sebelum mengembalikan pasangan lama
bila ada. `continue` hanya melewati perbandingan bagi kunci baru.
`LastRegion` tidak pernah dikunjungi oleh perulangan lokal sehingga
tetap ada di salinan global. `LastServer` memiliki pasangan lama,
sehingga `common` dan, setelah perbandingan, `different` bertambah.
`state` membedakan kunci absen dari string kosong. Laporan mencetak:

```text
LastServer: global=terisi, lokal=kosong, sumber=lokal, hasil=kosong
LastRegion: global=kosong, lokal=absen, sumber=global, hasil=kosong
```

Di pembanding Python saya memakai irisan kunci `x.keys() & y.keys()`
untuk menghitung konflik, lalu `len(x | y)` untuk ukuran gabungan.
Jika hanya ukuran yang diperiksa, dua arah penggabungan bisa memberi
angka sama. Karena itu saat isi berkas saya balik, saya juga menguji
bahwa hasil `LastServer` berubah menjadi `terisi` dan sumber
`LastRegion` berubah menjadi `lokal`.

### Regresi yang diikat ke bukti lama

| Sumber | Yang saya ubah pada masukan sintetis | Hasil aktual |
|---|---|---|
| [K-01 · B05](05-pemeriksa-katalog.md#5-kesalahan-dan-koreksi) | Tetapkan ZIP sebagai Preload; coba CRC bukan nol dan daftar `-1` secara terpisah. | ZIP Preload sah dengan satu anggota. Dua variasi gagal dengan `InvalidArchive`. |
| [K-01 · pembaca tabel](../src/catalog.zig) | CRC DB nol atau melewati 32 bit meski bagian bawah cocok, flag GameData, atau daftar kosong alih-alih `-1`. | Keempat bentuk ditolak dengan `InvalidDatabase`. |
| [K-02 · batas pembaruan](kontrak/jejak-startup.md) | Tambahkan pembaruan sah kedua untuk build sama tepat setelah satu sesi lengkap. | `NoSession` sampai ada pasangan baru. Setelah itu satu sesi, baris 5–6. |
| [K-02 · B11](08-sesi-diagnostik.md#5-kesalahan-dan-koreksi) | Sisipkan tiga CR tunggal sebelum galat, ulangi `CoInitalize` pada baris yang sama dan sertakan `ExecuteGetCountry`. | Hanya `2 CoInitalize` dan `3 GalatNegara`. Hanya LF yang menaikkan nomor baris. |

## 5. Kesalahan dan koreksi

- **Pembanding kurang membedakan.** B14 memiliki nol kunci khusus global
  pada ketiga tabel. Mengganti seluruh objek dengan objek lokal juga
  akan menghasilkan `20, 5, 11`. Kasus `LastRegion` di atas membedakan
  kedua cara: mengganti seluruh tabel akan menghilangkan kunci itu. Tes
  ini memeriksa implementasi Kei; arah operasi klien tetap bersumber
  pada instruksi A18.
- **Kompilasi gagal sesudah perubahan daftar tabel.** Lima tes K-03
  mula-mula lulus dengan daftar nama eksplisit. Ketika saya mengambil
  nama langsung dari tipe `Config`, `inline for (std.meta.fieldNames(Config))`
  gagal di kedua mode dan saat membangun program: `unable to resolve
  comptime value`. Perulangan ini membutuhkan daftar yang diketahui
  saat kompilasi. Saya mengikuti bentuk di pustaka Zig 0.17.1,
  `@typeInfo(Config).@"struct".field_names`. Ketiga perintah kemudian
  berhasil. Pada percobaan gagal, 15 tes yang lulus hanya mencakup
  K-01 dan K-02. Pada percobaan sesudah koreksi Zig menggunakan kembali
  hasil keduanya dan menjalankan lima tes K-03 di setiap mode.

## 6. Verifikasi dan cara mengulang

### Tanpa instalasi game

Dari akar proyek sesudah [menyiapkan Zig](04-toolchain.md), jalankan
di PowerShell. Untuk baris terakhir gunakan Python 3.12 tanpa `-O`
dengan `xxhash` 4.0.2 seperti di [lampiran](lampiran.md). `-j1`
membatasi pekerjaan serentak dalam satu perintah build.

```powershell
.\zig.ps1 version
.\zig.ps1 fmt --check build.zig src\config.zig src\catalog.zig src\trace.zig
.\zig.ps1 build test --summary all -j1
.\zig.ps1 build test -Doptimize=ReleaseSafe --summary all -j1
.\zig.ps1 build -Doptimize=ReleaseSafe --summary all -j1
python .\tests\regresi_cli.py
```

**Diamati saat dijalankan · Kei.** Versi `0.17.1`, format lulus,
7/7 langkah untuk tiap perintah build sesudah koreksi. Jumlah tes
yang dicetak Zig bisa lebih kecil bila ada hasil bertanda `cached`.

| Program | Debug | ReleaseSafe | Kasus CLI sintetis |
|---|---:|---:|---:|
| `kei-katalog` | 8 | 8 | 6 |
| `kei-jejak` | 7 | 7 | 13 |
| `kei-konfig` | 5 | 5 | 16 |
| **Lulus** | **20** | **20** | **35** |

Python mencetak `kei-katalog: lulus`, `kei-jejak: lulus`, lalu
`kei-konfig: lulus`. Pada CLI, 0 berarti ringkasan berhasil, 1
berarti gagal membaca atau memvalidasi masukan pada kasus uji,
2 berarti argumen salah. Pada setiap penolakan, keluaran biasa kosong.
K-03 menerima tepat 65.536 byte termasuk BOM dan menolak tambahan satu
spasi. Saya juga menguji berkas hilang di kedua sisi, direktori sebagai
berkas, `null`, JSON terpotong, tabel hilang, kunci ganda, angka dalam
tanda kutip, boolean tidak sah dan UTF-8 rusak.

### Dengan sumber lokal build yang cocok

Sesudah [memeriksa build](01-identifikasi-klien.md), ulangi K-01
di [bab 05](05-pemeriksa-katalog.md#6-verifikasi-dan-cara-mengulang)
dan kedua mode K-02 di [bab 08](08-sesi-diagnostik.md#6-verifikasi-dan-cara-mengulang)
jika log yang sama tersedia. Untuk K-03 saya menggunakan:

```powershell
$dir = Join-Path $HOME 'AppData\LocalLow\Nexon Games\Blue Archive'
$files = 'GlobalConfig.json','LocalConfig.json' | ForEach-Object { Join-Path $dir $_ }
$before = Get-FileHash -LiteralPath $files -ErrorAction Stop
.\zig-out\bin\kei-konfig.exe $dir
if ($LASTEXITCODE) { throw 'Pemeriksaan gagal' }
$after = Get-FileHash -LiteralPath $files -ErrorAction Stop
if (Compare-Object $before.Hash $after.Hash) { throw 'Masukan berubah' }
```

Hasil aktual pada pasangan B14, dengan SHA-256 kedua masukan tetap sama:

```text
StringTable: global=8, lokal=20, bersama=8, berbeda=3, hanya-global=0, hanya-lokal=12, hasil=20
NumberTable: global=5, lokal=5, bersama=5, berbeda=2, hanya-global=0, hanya-lokal=0, hasil=5
BoolTable: global=2, lokal=11, bersama=2, berbeda=1, hanya-global=0, hanya-lokal=9, hasil=11
LastServer: global=kosong, lokal=terisi, sumber=lokal, hasil=terisi
LastRegion: global=kosong, lokal=terisi, sumber=lokal, hasil=terisi
```

Saya mendapat enam hitungan pertama yang sama dari Python di bab 09.
Pada K-01, [pembanding independen](lampiran.md#katalog) dan Zig sepakat:
XXH32 `3410201042` dan `3487696740`, 6.465 tabel, 75.966 entri media,
4 CRC cocok, 6.461 ZIP dan 6.976 nama anggota. Hanya pembanding Python
yang membuka direktori pusat ZIP untuk memeriksa nama.

K-02 memberi [enam pasangan Steam](lampiran.md#sesi-steam), terakhir
baris 6665–6666. B11 memberi 18 `CoInitalize` dan `250 GalatNegara`.
Saya juga menjalankan kembali [13 kasus CLI bab 07](07-jejak-startup.md#6-verifikasi-dan-cara-mengulang):
semuanya lulus. Rangkaian lama memakai log Steam asli untuk satu kasus;
rangkaian baru memakai sesi sintetis. Saya tidak menjumlahkannya dua kali.

## 7. Batas kesimpulan

Pengujian ini membuktikan hasil pemeriksa lokal pada masukan tersebut.
K-03 tidak memilih jalur nilai bawaan bila berkas hilang. Belum diketahui
bagaimana klien menangani JSON rusak, kapan isi profil berubah saat
bermain atau apakah `Data` sudah tersedia ketika `InitGameData` dimulai.
Dua hash yang sama sebelum dan sesudah pemeriksaan juga tidak menjamin
pembacaan serentak bila ada proses lain yang menulis.

Jika profil berubah, bandingkan hasil kedua pemeriksa pada pasangan baru.
Jika log berganti, periksa kembali batas pembaruan. Untuk U01 saya masih
memerlukan [pembanding transaksi dan kelanjutan startup](progres.md#titik-lanjut-sesudah-sesi-6).
Pekerjaan [yang dapat dilanjutkan](roadmap.md#dapat-dilanjutkan-tanpa-u01)
memiliki prasyarat sendiri.
