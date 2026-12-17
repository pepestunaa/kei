# 03 · Pembagian kerja Astralis, Asterism, Kei dan Arisu

## 1. Pertanyaan dan hasil

**Katalog, jejak dan konfigurasi dapat diuji mandiri.** Semua pemeriksa
mempunyai masukan dan pembanding sendiri. [U01](temuan.md) masih
terbuka: saya belum bisa menetapkan kapan balasan server pertama
dibutuhkan. Pertanyaan ini membatasi kontrak startup dan uji menyeluruh
dengan klien. **Arisu** adalah nama calon proyek integrasi sisi klien.
Saya belum menemukan kebutuhan Arisu untuk pemeriksaan luring.

## 2. Kondisi awal

Saya membaca dua repositori Stella Sora tanpa membangun atau mengubahnya:
`D:\coding\Astralis` pada `b1f25ea` dan `D:\coding\asterism` pada
`a35533a`. Keduanya menetapkan batas minimum Zig 0.16.0. Saat saya
memeriksa, ada perubahan lokal di Astralis di luar bagian yang dikutip.
Perbandingan ini merujuk ke berkas dan fungsi yang diperiksa, bukan
hasil menjalankan kedua program. Bukti Blue Archive berasal dari
[bab 01](01-identifikasi-klien.md) dan [bab 02](02-alur-awal.md).

## 3. Pekerjaan yang dilakukan

Saya membaca README kedua proyek untuk memperoleh hubungan yang
dinyatakan pembuatnya, lalu memeriksa `main`, modul build dan pemilih
penangan pesan di sumber. Pencarian simbol dan hubungan menggunakan
`search_graph`, `trace_path`, `get_code_snippet` serta pemeriksaan
`check_index_coverage`. Untuk konfigurasi `.zon` saya membaca langsung.

| Bukti sumber | Tanggung jawab yang terlihat |
|---|---|
| Astralis `README.md:18–19,90–91` dan Asterism `README.md:2,25–27,47–51` | Sisi klien Stella Sora menggunakan Asterism untuk integrasi dengan server Astralis. Asterism sendiri tidak menyediakan layanan server. |
| Astralis `tools/serve_all.zig:11–50` | Memilah argumen per proses dan mengawasi proses layanan. Ini orkestrasi, bukan aturan permainan. |
| Astralis `servers/sdk/main.zig:43–82`, `servers/sdk/routes.zig:26–57` | Layanan SDK mempunyai alamat layanan game dan penyimpanan akun. `dispatch` memilih penangan berdasarkan metode serta jalur HTTP. |
| Astralis `servers/game/main.zig:44–95`, `servers/game/messaging.zig:66–102` | Layanan game memiliki konfigurasi sendiri. Tabel penangan disusun saat kompilasi; saat berjalan `dispatch` memvalidasi ID dan memilih fungsi atau `UnhandledMessage`. |
| Astralis `build.zig:15–55,191–192` | Persiapan tabel dan alat `generate-assets` terpisah dari pemrosesan pesan. |
| Asterism `src/main.zig:75–99`, `src/Il2cpp.zig`, `src/Interception.zig` | Titik masuk program terpisah mengoordinasikan Unity dan integrasi di sisi klien. Modul yang bergantung pada runtime dan Windows berada di proyek klien. |

```mermaid
flowchart LR
    subgraph Stella["Stella Sora · referensi sumber"]
        C[Klien Stella Sora] --- I[Asterism: integrasi klien]
        I --> S[Astralis: layanan SDK]
        I --> G[Astralis: layanan game]
        T[Alat persiapan data] --> G
        O[serve_all] --> S
        O --> G
    end
    subgraph Blue["Blue Archive · bukti dan rancangan"]
        B[Klien Steam] --> L[Katalog dan berkas tabel]
        B --> P[Dua konfigurasi profil]
        K[kei-katalog] -->|baca saja| L
        J[kei-jejak] -->|baca satu berkas| H[Log Steam atau log klien pilihan]
        Cfg[kei-konfig] -->|baca saja| P
        W[kei-ccdb] -->|bandingkan| D[Katalog Windows dan salinan profil]
        W -->|bundle| BND[Katalog Windows dan panjang berkas per grup]
        PR[kei-preset] -->|baca satu berkas| RP[Riwayat preset lokal]
        B -. kontrak startup terbuka .-> V[Kei: calon layanan lokal]
        B -. kebutuhan belum terbukti .-> A[Arisu: opsi integrasi]
    end
```

Bagian Stella Sora menggambarkan pembagian fungsi, bukan urutan paket.
Untuk Blue Archive, garis penuh menunjukkan sumber yang bisa dibaca
berdasarkan kode; garis putus-putus berarti hipotesis. Saya tidak
menyimpulkan urutan eksekusi dari diagram. Arisu tidak menjadi langkah
wajib di antara klien dan calon layanan.

## 4. Dari bukti ke kode

**Perbedaan penting.** Kesamaan Unity/IL2CPP tidak menentukan jumlah
layanan, cara memilih tujuan koneksi, format data, identitas akun atau
aturan keberhasilan. Pada Blue Archive, saya melihat pendaftaran komponen
Steam dan TOYSDK, jalur `GameConfig`, strategi katalog, dan iterator
informasi server. Belum ada bukti yang mengharuskan dua proses SDK/game,
rute HTTP Astralis, ID pesan yang sama atau komponen seperti Asterism.

Contoh adaptasi: di Astralis pembuatan data dapat diperiksa terpisah
dari `dispatch`. Di Kei bukti independennya adalah angka `3410201042`
yang dapat dihitung dari `TableCatalog.bytes` sebelum ada koneksi.
Karena itu [build.zig](../build.zig) membangun alat analisis tersendiri.
`src/catalog.zig` memahami byte; `src/main.zig` memilih lokasi berkas.
Keduanya tidak memiliki kewenangan menetapkan saldo atau profil pemain.

### Evaluasi setelah K-02 dan A05–A12

**Keputusan desain lokal untuk build `27374523`.** Saya mempertahankan
kedua alat sebagai program luring. [K-02](kontrak/jejak-startup.md)
menerima berkas yang sudah ada; [src/trace.zig](../src/trace.zig)
memisahkan pembacaan berkas, pengenalan penanda, dan pencetakan ringkasan.
Pengujian tidak memerlukan layanan Kei atau komponen di dalam klien.

Saya meninjau ulang tiga kemungkinan alasan untuk membuat Arisu:

| Pengamatan | Dampak pada keputusan |
|---|---|
| [Hasil negara](06-pemicu-dan-region.md) dapat berasal dari jalur locale dan dipakai untuk video. | Keberadaan SDK belum membuktikan perlunya integrasi untuk melanjutkan logo. |
| [Pengelola `Data`](02-alur-awal.md) menerima string dari `PlatformUtils`. Klien mempunyai pembaca respons dan cabang galat. | Tujuan aktual dan pilihan konfigurasi saat berjalan belum diketahui. Saya belum bisa menunjukkan hambatan pengujian lokal yang khusus berada di sisi klien. |
| [Empat sesi](07-jejak-startup.md) belum memperlihatkan isi `Data`. Ada jalur pembersihan log standar. | Kekurangan bukti diagnostik bukan kegagalan integrasi. Saya perlu mengaitkan satu sesi dengan hasil yang dipakai klien lebih dahulu. |

Jika jejak baru memperlihatkan perbedaan, saya akan menentukan titik
pertama: pilihan konfigurasi, bentuk hasil, atau pemakaian oleh klien.
Hanya kebutuhan khusus sisi klien yang tersisa sesudah evaluasi itu
yang menjadi calon kontrak Arisu.

### Evaluasi setelah sesi 6

**Keputusan desain lokal · build `27374523`.** Saya mempertahankan
K-02 sebagai pembaca luring. Opsi Steam menghasilkan [log yang dapat
diperiksa](08-sesi-diagnostik.md). Filter Unity dapat membatasi isinya,
tetapi tidak menunjukkan kegagalan integrasi dengan layanan lokal.
Ketiadaan pesan `ServerInfo` belum memberi spesifikasi kerja untuk Arisu.

Saya juga tidak memindahkan pemetaan negara atau pemilihan grup ke Kei.
Ada dua masukan negara di sisi klien. `GetAppDetails` milik SDK dan
pengambilan `ServerInfoData` memiliki pemeriksaan hasil yang berbeda.
[Flag cache BestHTTP](02-alur-awal.md#cache-http-pada-jalur-unduhan)
milik permintaan tertentu; keberadaannya tidak menetapkan isi balasan,
keadaan cache katalog atau kebutuhan komponen klien. Saya akan meninjau
kembali Arisu bila ada transaksi pembanding dan perbedaan pertama dapat
dilokalisasi ke konfigurasi atau perilaku klien.

Pada [pemeriksaan konfigurasi](09-konfigurasi-startup.md) saya menemukan
bahwa `LastServer` dapat berubah sesudah berkas lokal dimuat. Kunci
pilihan itu belum terbukti sebagai alamat layanan atau masukan untuk
mengisi `ServerInfoData`. Saya mempertahankan keputusan di atas:
penentuan kebutuhan Arisu masih bergantung pada transaksi pembanding.

### Jalur pemeriksaan mandiri

**Keputusan desain lokal · build `27374523`.** Di [build.zig](../build.zig)
saya memakai satu modul akar per program. Semua memakai Zig 0.17.1
dan diikutkan dalam `build test`. Nomor kontrak menandai urutan pekerjaan,
bukan rantai pemanggilan. Saya dapat menguji K-03 tanpa memasang game,
memuat katalog, memiliki log atau mengetahui alamat layanan.

| Program | Masukan → pemeriksaan → keluaran | Pembanding dan batas |
|---|---|---|
| [K-01](kontrak/katalog-lokal.md) · `kei-katalog` | Direktori `Resource` → [pembaca format](../src/catalog.zig) dan [pemeriksa berkas](../src/main.zig) → hitungan, XXH32 dan kecocokan CRC. | [B05](lampiran.md#katalog). Nama ZIP dan CRC tidak menetapkan aturan permainan atau kepemilikan Student. |
| [K-02](kontrak/jejak-startup.md) · `kei-jejak` | Satu log pilihan → [pencocokan awal dan akhir sesi atau pencarian penanda](../src/trace.zig) → waktu dan baris Steam, atau label tetap. | [B10](lampiran.md#sesi-steam), [B11](08-sesi-diagnostik.md). Kaitan log dengan proses harus diperiksa terpisah. |
| [K-03](kontrak/prioritas-konfigurasi.md) · `kei-konfig` | Dua JSON → [validasi dan penggabungan](../src/config.zig) → hitungan serta keadaan dua kunci. | [B14, A18–A19](09-konfigurasi-startup.md). Hasil bersyarat tepat sesudah penggabungan, bukan keadaan saat login. |
| [K-04](kontrak/katalog-windows.md) · `kei-ccdb` | Dua katalog dan dua penanda → [validasi indeks dan perbandingan](../src/ccdb.zig) → hitungan dan tiga status kesamaan. | [B15 dan A20–A22](11-katalog-windows.md). Alamat `RemoteCatalogURL` bisa berupa `file://`. Kesamaan tidak menentukan asal. |
| [K-05](kontrak/anggota-tabel.md) · `kei-katalog anggota` | Katalog tabel dan direktori ZIP → [pasangan nama per arsip](../src/members.zig) → hitungan anggota menurut lokasi. | [B16 dan A23](13-definisi-karakter.md). Berbagi pembaca tabel dengan K-01. Tidak memerlukan berkas media, isi basis data atau profil. |
| [K-06](kontrak/jalur-media.md) · `kei-katalog media` | `StreamingAssets` → [inventaris per lokasi](../src/media.zig) → kecocokan nama, kandidat unik dan sisa. | [B17 dan A26–A28](15-jalur-media.md). Berbagi pembaca media dengan K-01. Isi paket dan pemilihan aktual belum diketahui. |
| [K-07](kontrak/bundle-windows.md) · `kei-ccdb bundle` | Katalog instalasi dan dua direktori → [pasangan nama dan ukuran](../src/bundles.zig) → hitungan per grup dan selisih. | [B18 dan A29–A30](17-bundle-windows.md). Berbagi pembaca CCDB dengan K-04 tanpa memerlukan profil atau Arisu. |
| [K-08](kontrak/riwayat-preset.md) · `kei-preset` | Satu berkas → [pemeriksaan posisi](../src/preset.zig) → dua baris hitungan tanpa label atau ID. | [B19 dan A52–A53](26-riwayat-preset.md). Tidak menentukan kepemilikan atau penerimaan tim. |

Contoh menggabungkan **bukti**, bukan keluaran program: K-02 menempatkan
sesi 6 pada `22:10:56–22:12:11`. Waktu tulis konfigurasi lokal
`22:11:59.215` ada di dalam jendela itu. K-03 dapat menghitung bahwa
`LastServer` akan terisi dari lokal untuk pasangan B14. Namun A19
memperlihatkan penulis lain sesudah pembacaan. Dua hasil yang cocok
belum menunjukkan kapan `Data` terisi atau siapa yang menulis berkas.
Simpan build, waktu pengamatan dan sumber bersama hasil setiap alat.

### Ketergantungan antarfitur

Saya membedakan **prasyarat untuk menyusun uji** dari urutan operasi
klien. Tabel ini adalah **keputusan desain lokal** untuk memecah kerja.
Kaitan fitur permainan masih **dugaan** yang harus diuji pada alur
masing-masing. Saya tidak menjadikan seluruh jawaban U01 syarat untuk
meneliti satu fitur. Misalnya, suatu pembaca tabel cukup memerlukan
format, contoh sah, contoh rusak dan pembanding isi.

| Tujuan | Masukan yang harus saya buktikan sebelum implementasi | Yang dapat diteliti tanpa U01 |
|---|---|---|
| Startup sampai pemilihan grup | Keadaan awal `Data`, sumber hasil, pemakaian grup, kelanjutan sukses dan gagal pada cache yang diketahui. | Periksa kembali katalog, profil dan log bila berubah. Hanya jalur transaksi ini langsung menunggu U01. |
| Sesi pemain dan profil Sensei | Sumber identitas sesi, data milik pemain dan pembaca profil; contoh saat data tidak tersedia. | Pisahkan preferensi perangkat dari data pemain. B14 tidak memberi profil Sensei. |
| Lobi | Bukti layar memakai hasil sesi dan bagian profil tertentu; bandingkan bila masukan belum ada. | Petakan pembaca tampilan dan sumber data. Lobi sesi 6 hanya bukti layar tercapai. |
| Koleksi Student | Hubungan definisi lokal dengan daftar milik pemain serta contoh daftar kosong. | [A43–A45](23-inventaris-student.md) memisahkan kunci `ServerId` dari pemeriksaan `UniqueId` dan gaya di layar detail. |
| Formasi Striker/Special | Masukan koleksi, batas slot dan contoh formasi yang diterima serta ditolak. | [A46–A48](24-formasi.md) memisahkan nomor dan kapasitas. [A49–A51](25-nomor-dan-preset.md) mengikuti perubahan ID untuk preset. Pemeriksaan riwayat lokal tidak membutuhkan Arisu. |
| Inventaris | Definisi item, sumber jumlah milik pemain dan dua keadaan yang bisa dibandingkan. | Bedakan referensi item dari kuantitas. Penelitian ini tidak memerlukan formasi. |
| Peningkatan level | Keadaan Student, syarat perubahan dan sumber biaya jika ada; bandingkan hasil serta kegagalan terhadap inventaris. | Cari pembaca syarat dan biaya. Jangan mengisi rumus dari nama tabel. |
| AP | Sumber jumlah dan waktu bila relevan; bukti perubahan atau penolakan. | [A33](19-sinkronisasi-akun.md) dan [A34–A36](20-saldo-ap.md) memisahkan cache dari saldo pada satu waktu. |
| Misi | Definisi misi, bukti pemeriksaan formasi atau AP bila berlaku, hasil mulai dan selesai. | [A37–A39](21-biaya-masuk.md) dan [A40–A42](22-balasan-weekdungeon.md) memisahkan pemeriksaan lokal dari pemakaian balasan. Nilai kembali penangan tidak membuktikan penerimaan. |
| Hadiah | Pemicu yang sah, tujuan perubahan seperti inventaris, hasil sebelum/sesudah dan perilaku pengulangan. | Cari hubungan hadiah dengan sumbernya. Jangan menganggap semua hadiah berasal dari misi. |

Jika satu fitur memperoleh pembanding sendiri, saya bisa menyusun
kontrak dan menguji bagian itu secara lokal. Untuk menguji rangkaian
dari peluncuran hingga fitur tersebut di klien, saya masih perlu
menunjukkan setiap transisi yang dilalui, termasuk startup. Lihat
[urutan pekerjaan dan syarat lanjut](roadmap.md).

### Keputusan desain lokal jika integrasi kelak diperlukan

| Komponen | Masukan dan keluaran | Uji penerimaan |
|---|---|---|
| Klien Blue Archive | Mengelola scene, tampilan, opsi perangkat, pembaca lokal dan pemakaian hasil sesuai bukti. | Catat transisi tampilan dan keadaan pada build yang sama. |
| Kei | Kelak menerima pesan yang sudah dispesifikasikan. Pisahkan pembaca format, aturan domain dan penyimpanan. | Uji hasil sukses, gagal dan konsistensi keadaan lewat contoh pembanding tanpa klien. |
| Arisu, bersyarat | Proyek dan proses rilis independen. Jika ada antarmuka integrasi yang didukung, validasi identitas build dan konfigurasi pengujian lokal. Laporkan cocok/tidak cocok beserta alasan, tanpa data akun. | Verifikasi build cocok, build berbeda ditolak, konfigurasi hilang dan operasi luring. Tidak boleh menjadi syarat untuk menguji logika Kei. |

Sebelum membuat Arisu, saya akan memeriksa apakah konfigurasi bawaan
cukup, apakah hambatan justru ada pada kontrak pesan Kei, dan apakah ada
kebutuhan tersisa yang khusus berada di sisi klien. Jika iya, catat
bukti, antarmuka yang tersedia, masukan, kegagalan dan pengujian dalam
spesifikasi Arisu sendiri. Bentuknya belum ditentukan. Tidak ada proyek
Arisu, dependensi biner atau mekanisme integrasi yang telah diuji.

## 5. Kesalahan dan koreksi

Referensi awal hanya mencakup Astralis. Menyimpulkan bahwa menjalankan
server saja sudah menyelesaikan integrasi Stella Sora akan melewatkan
peran Asterism. Setelah membaca kedua README dan `main`, saya menambahkan
langkah evaluasi tersendiri. Perubahan ini tidak membatalkan hash depot,
hasil analisis lokal, maupun kontrak K-01.

Saat menambah K-03 saya juga memeriksa ketergantungan di sumber. Graf
simbol menghubungkan `.init` di `inspect` milik K-02 dan K-03 dengan
`Tables.init` di modul katalog. Deklarasi variabel di kedua fungsi menunjukkan tipe
`Io.File.Writer`. Saya mengoreksi peta berdasarkan tipe, impor dan
modul akar; alat jejak dan konfigurasi bisa berjalan tanpa `Resource`.

## 6. Verifikasi dan cara mengulang

```powershell
$a = 'D:\coding\Astralis'
$i = 'D:\coding\asterism'
git -C $a rev-parse --short HEAD
git -C $i rev-parse --short HEAD
git -C $a show b1f25ea:README.md | Select-String 'Asterism|SDK server listens'
git -C $i show a35533a:README.md | Select-String 'Astralis|client-side'
git -C $a show b1f25ea:servers/game/messaging.zig | Select-String 'fn dispatch|UnhandledMessage'
git -C $i show a35533a:src/main.zig | Select-String 'pub fn main|UnityMain'
```

Saya menemukan kedua referensi silang, pemilih pesan dan titik masuk
Unity tersebut. `git show` mengacu ke revisi tertentu walaupun pohon kerja
berubah. Tidak ada uji integrasi Stella Sora atau Arisu.

Pada 17 Desember, HEAD lokal Astralis sudah `92155ff`, Asterism tetap
`a35533a`. Saya memeriksa apakah sumber perbandingan ikut berubah:

```powershell
$paths = 'README.md','tools/serve_all.zig','servers/sdk/main.zig','servers/sdk/routes.zig',
         'servers/game/main.zig','servers/game/messaging.zig','build.zig','build.zig.zon'
git -C $a diff --exit-code --stat b1f25ea 92155ff -- $paths
$LASTEXITCODE
```

Hasil 0 tanpa daftar perubahan untuk delapan berkas pada dua revisi
tersebut. Untuk memeriksa pemisahan di Kei, lihat [pengujian tanpa
instalasi](18-inventaris-bundle.md#6-verifikasi-dan-cara-mengulang).
Setiap kelompok pengujian CLI mendapat direktori sementara sendiri.

## 7. Batas kesimpulan

Pemisahan tanggung jawab adalah pola desain yang dapat dipakai ulang.
Kebutuhan integrasi harus diputuskan ulang jika bukti startup, dukungan
konfigurasi atau kontrak berubah. Lihat [roadmap](roadmap.md).
