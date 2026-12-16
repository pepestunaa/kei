# 03 · Pembagian kerja Astralis, Asterism, Kei dan Arisu

## 1. Pertanyaan dan hasil

Saya menyimpulkan **Arisu belum diperlukan untuk pekerjaan yang telah
dibuktikan**. Kei dapat memeriksa data instalasi dan log secara mandiri. Kebutuhan
komponen sisi klien untuk menguji transaksi dengan server lokal masih
terbuka. Saya memakai nama **Arisu** untuk calon proyek itu, bukan untuk
`kei-katalog`, `kei-jejak` atau klien resmi.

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
        B[Klien Steam] --> L[Konfigurasi dan katalog lokal]
        K[kei-katalog] -->|baca saja| L
        J[kei-jejak] -->|baca satu berkas| H[Log Steam atau log klien pilihan]
        B -. kebutuhan belum terbukti .-> A[Arisu: opsi integrasi]
        A -. kontrak belum tersedia .-> V[Kei: calon layanan lokal]
    end
```

Bagian Stella Sora menggambarkan pembagian fungsi, bukan urutan paket.
Untuk Blue Archive, garis putus-putus berarti hipotesis. Alat katalog
membaca dua pasangan katalog serta berkas tabel, tanpa membuka profil.
`kei-jejak` hanya membaca berkas yang disebut saat dipanggil.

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

## 7. Batas kesimpulan

Pemisahan tanggung jawab adalah pola desain yang dapat dipakai ulang.
Kebutuhan integrasi harus diputuskan ulang jika bukti startup, dukungan
konfigurasi atau kontrak berubah. Lihat [roadmap](roadmap.md).
