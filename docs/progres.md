# Progres Kei

## 17 Desember 2026 · indeks fokus dan pengurutan

**[Bab 28](28-fokus-tim.md).** Dari `d978b90`, A54–A56 lulus
pemeriksaan DLL. Cabang `startIndex = −1` mengambil fokus tersimpan.
`OnOpened` dapat menulis nol bila hanya ada satu tim. Pada jalur
41935 → 41637 → 41761 → 12350, indeks bertambah satu lalu berkurang
satu. B20 menunjukkan kamus fokus dan pengurutan yang berbeda.
Kedua hash stabil; B11 tidak memuat lima nama yang dicari.

Belum ada dua keadaan profil yang terikat pada satu perubahan
pilihan. Jika tersedia, periksa indeks sebelum dan sesudah `OnOpened`
serta perubahan K-08 pada berkas yang sama. Untuk definisi karakter
masih perlu penerima dan contoh baris; untuk asal katalog perlu
pilihan aktual dan jejak tulis. [U01](#titik-lanjut-sesudah-sesi-6)
tetap terbuka. B19 dan B20 belum memberi alasan baru untuk Arisu.

## 17 Desember 2026 · K-08 teruji

**[Bab 27](27-pemeriksa-preset.md).** `fa95a9f` dan `24fd6b9`
menambahkan `kei-preset` dan 29 kasus CLI. Kompilasi pertama gagal
karena nama lokal `main`. Setelah saya ganti menjadi `main_slots`,
kedua mode tes lulus (dua baru dan 35 dari cache), build 11/11,
172 kasus CLI lulus. Enam baris cocok dengan B19, tiga hash tetap.
Larik APC hanya teruji secara sintetis. Saya lanjutkan ke indeks
fokus tim yang muncul pada berkas profil terpisah.

## 17 Desember 2026 · pembanding riwayat preset

**[Bab 26](26-riwayat-preset.md).** Dari `5e06ba9`, A52–A53
dan B19 lulus. Saya memperbaiki `KeyError` pada sampel 428 byte
dengan memisahkan `ApcUniqueIds` absen dari `null`. Tiga berkas
memberi 11 objek dan 19 posisi kosong. Hash masing-masing stabil
selama pengukuran. Belum ada bukti build penulis atau contoh larik
APC di disk. [K-08](kontrak/riwayat-preset.md) siap diuji secara lokal.

## 17 Desember 2026 · nomor tim dan ID preset

**[Bab 25](25-nomor-dan-preset.md).** Dari `c3be319`, 19 SHA-256,
manifest dan B11 cocok. A49–A51 lulus. Ketujuh jenis WeekDungeon
memilih satu pembaca batas pada 84253, tetapi pencarian langsung
belum memperlihatkan pemanggilnya. 12453 mengubah ID Main/Support
ke `UniqueId` Striker/Special. Saya menemukan tiga berkas riwayat
di profil. Saya lanjutkan dengan membandingkan bentuknya secara
luring. U01 tetap terbuka; pemeriksaan ini tidak memerlukan Arisu.

## 17 Desember 2026 · indeks dan kapasitas formasi

**[Bab 24](24-formasi.md).** Dari `cea7b53`, A46–A48 lulus.
Saya mengikuti fungsi per entri `ForEach` dan membaca 86935 sampai
`ret` karena potongan awal terhenti sebelum syarat ekstensi.
Jumlah objek awal terpisah dari kapasitas tiap tim. Pencarian anggota
memakai tiga daftar ID server pada DB. B11 tidak memuat empat nama
yang diperiksa. Saya lanjutkan ke pemeriksaan nomor dan pemetaan
preset tanpa menganggap kapasitas sebagai aturan penerimaan.

## 17 Desember 2026 · dua ID Student

**[Bab 23](23-inventaris-student.md).** Dari `8b073fd`, A43–A45
lulus pemeriksaan statis. Pada 6020, daftar akun mengaktifkan
`bClear`, hasil WeekDungeon tidak. Kunci `ServerId` diambil sebelum
konstruktor yang dapat mengganti ID objek bantuan. Pemeriksaan
kepemilikan di detail memakai `UniqueId` dan dapat memilih ID gaya
utama. B11 tidak memuat empat nama yang dicari. Belum ada pembanding
perubahan level atau daftar aktual. Saya lanjutkan ke formasi.

## 17 Desember 2026 · tiga penangan WeekDungeon

**[Bab 22](22-balasan-weekdungeon.md).** Dari `7c1cb08`, setelah
19 hash cocok, saya memeriksa protokol 23000–23002. A40–A42 lulus
sesudah koreksi `call` menjadi `jmp` menuju `StartCoroutine`. Daftar
mengganti riwayat, hasil memperbarui entri per ID. Ketiga penangan
bisa memberi 1 setelah galat protokol. B11 cocok dengan hash acuan
dan tidak memuat teks `WeekDungeon`. Belum ada pembanding transaksi
atau alasan baru untuk Arisu. U01 tetap terbuka. Saya lanjutkan
dari dua pemanggil 6020 ke inventaris karakter.

## 17 Desember 2026 · dua jalur pemeriksaan biaya

**[Bab 21](21-biaya-masuk.md).** A37–A39 lulus pemeriksaan statis
setelah `5e6fcae`. Saya menemukan dua pemanggil langsung 21464,
tetapi tidak menemukan pemanggil langsung 21463 dalam batas pencarian.
Jalur jendela masuk dan `CanPlayStage` berbeda ketika menguji mata
uang selain AP. Saya memeriksa fungsi 116978 dari alamat metode sampai
`ret` karena direktori pengecualian tidak memberi batas. Berikutnya
saya mengikuti asal riwayat, tahap tambahan, hasil dan jalur parcel.

## 17 Desember 2026 · saldo AP

**[Bab 20](20-saldo-ap.md).** Dari `fc8493f` saya memeriksa kunci 5
di dua pembaca. Hanya mengikuti `get_ActionPoint` melewatkan pembaca
umum 8313. Waktu untuk salinan saldo bisa berasal dari jam lokal.
`APAutoChargeMax` dan `OverChargeLimit` diteruskan terpisah. A34–A36
lulus pemeriksaan statis. Pencarian teks ASCII pada katalog tabel tidak
memberi contoh baris. Saya lanjutkan ke biaya masuk dan tiket, tanpa
menetapkan kontrak pengisian dari nama field.

## 17 Desember 2026 · dua penulis cache mata uang

**[Bab 19](19-sinkronisasi-akun.md).** Dari `6fc3279` saya menguji
A31–A33 pada DLL dan metadata yang sama. Saya membedakan tipe generik
dari indeks kelas dan menemukan kode bersama untuk `Deserialize`.
Sebanyak 28 nilai pada `NoPart` cocok dengan pembaca tipe balasan.
`ItemListResponse` bernilai 4000 ada di tipe luar tanpa pasangan dalam
daftar ini. `SyncCurrency` menerima data dari jalur sinkronisasi akun
dan hasil parcel. Pemeriksa instruksi lulus. Saya lanjutkan dari
`DBCache` ke waktu dan biaya masuk. Asal data suatu sesi dan jawaban
U01 masih terbuka. Belum ada dasar baru untuk Arisu.

## 17 Desember 2026 · K-07 teruji

**[Bab 18](18-inventaris-bundle.md).** `ef71fd8` → `1f19794` → `6881d3e`.
Sesudah 19 hash acuan cocok, saya mendapat 27.567 pasangan seperti B18.
K-04 tetap sesuai B15, empat hash tetap. Pembacaan satu berkas per
`statFile` melewati 120 detik. Pemasangan sempat gagal `AccessDenied`
selama versi lama aktif. Pembacaan per halaman selesai dalam 492 ms
pada percobaan berikutnya. Format, 35 tes per mode termasuk cache,
build ReleaseSafe 9/9 langkah dan 143 kasus CLI lulus.

Saya lanjutkan jalur statis AP dan biaya masuk. Saya belum mempunyai
contoh saldo, perubahan akun atau hasil transaksi. U01 dan keputusan
Arisu tetap terbuka.

## 17 Desember 2026 · nama dan ukuran bundle

**[Bab 17](17-bundle-windows.md).** Saya mengikuti B15 dari dua lokasi
dependensi ke nama properti dan `m_BundleSize`. Setelah memperbaiki
pemisah dan melepaskan pola nama yang menolak 141 berkas, saya mendapat
27.567 pasangan dan 17.824.373.034 byte. Pemeriksa A29–A30 dan Python
B18 lulus. `ComputeSize` punya cabang yang menghasilkan nol; ukuran
fisik bukan pengukuran jaringan. Saya menetapkan [K-07](kontrak/bundle-windows.md)
untuk menguji inventaris tanpa profil. U01 tetap terbuka.

## 17 Desember 2026 · K-06 teruji

**[Bab 16](16-inventaris-media.md).** `f5e146a` → `c07f545` → `8bedf44`.
Build, 19 hash acuan, `Excel.zip` dan tiga sampel B17 cocok. Saya
mendapat 505 jalur langsung, 75.461 rujukan ke 1.180 nama kandidat
serta delapan berkas sisa. K-01 dan K-05 tetap cocok. Format lulus,
32 tes per mode termasuk cache, build ReleaseSafe 9/9 langkah dan 114
kasus CLI lulus. Uji leluhur jauh, kapital, lokasi berbeda dan akhiran
ganda membedakan entri tanpa pasangan dari katalog rusak.

Saya lanjutkan B15. Jumlah berkas di dua direktori Windows sama
dengan jumlah lokasi bundle. Saya menguji pasangan ID dan ukuran
sendiri karena pemeriksaan pendamping mencapai batas penggunaan.
U01 dan keputusan Arisu tetap memerlukan bukti transaksi.

## 17 Desember 2026 · lokasi dan jenis media

**[Bab 15](15-jalur-media.md).** Setelah `0da7267` saya mencocokkan
dua bilangan A26 dengan tipe `StorageType` dan `MediaType`. A27
menjelaskan pemilihan direktori dan A28 memperlihatkan pembentukan nama
`.molru`. Pemeriksa instruksi dan [pembanding B17](lampiran.md#jalur-katalog-media)
lulus. Pencarian jalur langsung hanya memberi 505 nama. Mencoba seluruh
leluhur menghasilkan kandidat ganda pada 23.795 rujukan. Membatasi
pencarian ke induk langsung dan lokasi yang sesuai memberi 75.461
kecocokan nama tambahan. Delapan berkas `.mp4.mp4` yang tersisa memiliki
SHA-256 yang sama dengan pasangan `.mp4`.

Saya belum menemukan jumlah anggota yang bisa dibaca langsung pada
posisi 4–28 semua berkas `.molru`. Saya lanjutkan [K-06](kontrak/jalur-media.md)
sebagai inventaris nama saja. Kecocokan kedua logo dengan A08 tidak
menentukan penerima aktual, asal `Data` atau jawaban U01. Pemeriksaan
ini belum memberi alasan untuk memulai Arisu.

## 17 Desember 2026 · K-05 teruji

**[Bab 14](14-anggota-tabel.md).** `3c29d4b` → `4b46cf1` → `3078939`.
Saya mencocokkan build `27374523`, 19 SHA-256 dan `Excel.zip`.
K-05 memberi 84 anggota Preload dan 6.892 GameData dalam 6.461 ZIP.
K-01 tetap sesuai B05. Tiga SHA-256 sampel tetap sama. Saya mengoreksi
pemilihan mode tanpa direktori (status 1 → 2) dan pemuatan tes dari
modul akar (9 → 12 tes katalog). Format berhasil, 29 tes tiap mode
termasuk 17 dari cache, build ReleaseSafe 9/9 langkah. Kelima kelompok
CLI lulus, 85 kasus termasuk 25 untuk K-05. U01 dan keputusan Arisu
tetap menunggu bukti transaksi.

Saya melanjutkan bagian media B05. Dari 75.966 jalur, hanya 505 cocok
langsung dengan berkas. Saya menguji hubungan sisanya dengan nama
`.molru` serta dua bilangan dalam katalog. Empat `.db` Preload K-01
tidak diawali penanda standar SQLite; belum ada pembanding baris untuk
`DefaultSettingData`. Saya tidak mengulangi peluncuran diagnostik.

## 17 Desember 2026 · pemakai definisi karakter

**[Bab 13](13-definisi-karakter.md).** Saya mengikuti anggota nomor
25 di `Excel.zip` dari rujukan tunggal B16 sampai pembentukan nama
dari tipe 10077. Saya memeriksa cache dan pencarian lewat `_bundleMap`,
dua rujukan konteks generik dan pembaca refleksi. Pemeriksa instruksi
sempat berhenti di `0x1629f4b` karena mengharapkan `call`. Setelah
koreksi ke `jmp`, pemeriksaan lulus sampai penyimpanan `Level` pada
`CharacterDB`. Di 122 rujukan tugas pemuatan yang diperiksa, saya belum
menemukan argumen langsung tipe 17176. `EchelonDBCreate` mengambil
objek itu tetapi belum menunjukkan pendaftarannya.

Saya membandingkan 6.976 nama pada 6.461 direktori pusat, termasuk
pembagian Preload dan GameData. Semua cocok. Saya menetapkan
[K-05](kontrak/anggota-tabel.md) untuk menguji hubungan nama di Zig.
Isi anggota, kepemilikan pemain, sumber katalog sesi 6 dan U01 masih
memerlukan pembanding masing-masing.

## 17 Desember 2026 · K-04 teruji

**[Bab 12](12-pemeriksa-ccdb.md).** `8c358fa` → `4047e41` → `d6818d8`.
`kei-ccdb` cocok dengan B15. Katalog sama, penanda mentah berbeda,
teks sama. Empat SHA-256 masukan tetap. Data sintetis membedakan
perubahan isi berukuran sama dari perubahan penanda. Setelah koreksi
`**` dan tipe indeks opsional, format lulus. Lima tes K-04 lulus
per mode, 20 tes sebelumnya dari cache. Build ReleaseSafe 9/9 langkah,
60 kasus CLI lulus. Pemeriksaan ini tidak membutuhkan Arisu.

Saya melanjutkan [jalur definisi lokal](roadmap.md#dapat-dilanjutkan-tanpa-u01)
dengan `DefaultCharacterExcelTable`. Saya memeriksa penghubung generik,
penggunaan `Level` dan batas pembuktian dari nama ZIP. U01 tetap terbuka.

## 17 Desember 2026 · katalog Windows sesudah `68fef94`

**[Bab 11](11-katalog-windows.md).** Saya mencatat kelanjutan mandiri
di `6015f09`, memeriksa manifest dan tujuh SHA-256 terkait. REA 6.7.0
tidak memiliki target terbuka; saya memakai P3 dan pembacaan langsung
DLL serta metadata. Dua [pemeriksa](lampiran.md#pembaca-katalog-windows)
lulus: alamat `file://` mungkin dipakai untuk `RemoteCatalogURL`, penulis
teks memakai `WriteLine`, pembaca menghapus CR/LF. Pencarian panggilan
langsung saja melewatkan slot 2 strategi. MD5 atas seluruh katalog tidak
cocok dengan penanda. Saya mengoreksi pembacaan panjang string dan
memeriksa keempat blok sampai tepat akhir berkas. B15 memberi 265.742
lokasi dan 353.201 kunci.

Saya menetapkan [K-04](kontrak/katalog-windows.md) sebelum kode. Berikutnya
uji isi dan penanda secara terpisah, lalu verifikasi rantai `Includes`
sampai pemakai definisi lokal. Asal salinan sesi 6 dan U01 masih terbuka.
Pemeriksaan luring ini tidak memerlukan Arisu.

## 17 Desember 2026 · K-03 dan regresi selesai

**[Bab 10](10-prioritas-dan-regresi.md) · U01 tetap terbuka.** Saya
menambahkan `kei-konfig` untuk cabang A18 yang memuat kedua objek.
[Kontrak](kontrak/prioritas-konfigurasi.md) `eeabe8b` → [kode dan tes](../src/config.zig)
`a27e34f`. Dengan masukan B14 saya mendapat 20, 5 dan 11 kunci akhir
untuk teks, angka dan boolean. Kedua pilihan terisi dari lokal. SHA-256
masukan sama sebelum dan sesudah. Profil asli tidak membedakan
penggantian seluruh objek dari penggabungan; pada data sintetis kunci
khusus global bertahan, sedangkan `""`, `0` dan `false` lokal menang
pada konflik. Lima baris contoh kontrak cocok dengan keluaran program.

**Verifikasi dan koreksi.** Di `6e5d875` saya menambah empat regresi:
syarat DB, ZIP Preload, batas pembaruan kedua dan CR tunggal pada baris
LF. K-01 dan K-02 lulus 8 dan 7 tes di kedua mode. Kompilasi K-03
sempat gagal saat `inline for` memakai `std.meta.fieldNames`. Setelah
saya memakai `@typeInfo` langsung, lima tes K-03 lulus di setiap mode
dan Zig memakai cache untuk 15 tes lain. Format lulus, Debug dan
ReleaseSafe masing-masing 20 tes, build ReleaseSafe 7/7 langkah.
[Pembanding CLI](../tests/regresi_cli.py) `cb7e2a2`: 6 + 13 + 16 kasus
sintetis lulus. Saya juga mengulang 13 kasus bab 07 dengan log Steam.
Pada sumber asli, K-01 cocok dengan B05, K-02 memberi enam pasangan
dan 19 label seperti T04. Hasil T05–T06 menguji alat luring.

**Arsitektur.** [Peta ketergantungan](03-arsitektur.md#ketergantungan-antarfitur)
memisahkan prasyarat penelitian dari urutan pesan yang belum terbukti.
Saya memeriksa tipe dua `.init` yang dihubungkan graf ke modul katalog:
di kedua sumber ini merupakan pembuat `Io.File.Writer`. HEAD Astralis
kini `92155ff`; delapan berkas rujukan sama dengan `b1f25ea` pada kedua
revisi. Asterism tetap `a35533a`. K-03 juga tidak memerlukan Arisu.
Saya memeriksa 317 tautan lokal, tujuh bagian pada masing-masing dari
sepuluh bab, sintaks 33 blok PowerShell, 15 contoh Python dan dua
contoh JSON. Saya memeriksa sumber diagram; `mmdc` dan modul Mermaid
tidak tersedia di proyek untuk pratinjau visual.

**Titik lanjut.** Setelah mencocokkan identitas, ikuti [jalur mandiri](roadmap.md#dapat-dilanjutkan-tanpa-u01):
telusuri pembaca katalog Windows B04 dan pasangan cache B12, kemudian
hubungkan satu nama `Includes` B05 dengan pembaca definisi. Bila muncul
diagnostik baru, ikuti [titik lanjut sesudah sesi 6](#titik-lanjut-sesudah-sesi-6).
Belum ada jejak yang menghubungkan sumber `Data`, hasil grup dan
kelanjutan dalam satu transaksi, atau pembanding gagal dengan keadaan
cache diketahui. Kontrak startup dan keputusan integrasi menunggu
bukti itu. Tidak diperlukan peluncuran ulang atau masukan pengguna
untuk melanjutkan pemeriksaan luring.

## 17 Desember 2026 · jalur luring sesudah `9fd96fe`

**U01 tetap terbuka.** Saya mencocokkan App ID `3557620`, BuildID dan
TargetBuildID `27374523`, manifest `3683023932222267880`, 19/19 SHA-256,
B06 dan B11. Pembanding Python memberi lagi angka B14, enam sesi Steam,
18 frame dan galat baris LF 250, serta 6.465 tabel, 6.461 ZIP, 6.976
anggota dan 75.966 entri media. Saya memakai PowerShell 5.1 secara
eksplisit karena terminal pembungkus membuka Bash. Zig lokal `0.17.1`.

Saya menetapkan [K-03](kontrak/prioritas-konfigurasi.md) untuk menguji
prioritas per kunci tanpa menunggu jejak jaringan. Kedua berkas profil
memiliki tepat tiga tabel, berukuran 539 dan 1.234 byte. Tidak ada
kunci khusus global pada sampel ini. Saya akan memakai contoh sintetis
untuk membedakan penggabungan dari penggantian seluruh tabel, menguji
kembali K-01/K-02 dan mencatat ketergantungan fitur di [roadmap](roadmap.md).

## 16 Desember 2026 · prioritas konfigurasi sesudah `d38e74e`

**[Bab 09](09-konfigurasi-startup.md) · U01 masih terbuka.** Sesudah
mencocokkan build `27374523`, 19 hash acuan, B06 dan hash B11, saya
melanjutkan A02. `LastServer` dan `LastRegion` kosong di berkas global
dan terisi di berkas lokal (B14). Pada jalur yang memuat kedua objek,
klien menetapkan nilai lokal per kunci di memori. Sesudahnya `InitGameData`
dapat mengganti `LastServer` dengan grup bawaan (A18–A19). Saya belum
mengamati isi saat pembacaan. Pilihan yang tersimpan sesudah bermain
belum memberi kontrak jaringan atau membuktikan kebutuhan Arisu.

**Pemeriksaan dan koreksi.** Tiga rujukan pembaca tidak berarti tiga
pembacaan berurutan. Satu rujukan hanya dipakai pada jalur alternatif
dalam pemeriksaan ini. Saya mencocokkan tujuh titik panggilan atau
lompatan langsung ke `SaveLocal` dan dua ke `SaveGlobal`, termasuk
perbedaan `LoadOrDefault` dan `LoadDefault`. Waktu berkas tidak
mengidentifikasi pemanggil. Pencatat tambahan A13 menyaring pesan biasa
juga. Pemeriksa awal menolak `0xff06b5` karena mengharapkan `call`;
setelah saya memeriksa tujuan dan membetulkan jenis menjadi `jmp`,
keempat kelompok pemeriksaan instruksi lulus. Perbandingan profil memberi
8, 5 dan 2 kunci bersama pada tabel teks, angka dan boolean. Saya
memeriksa struktur sembilan bab, 29 blok PowerShell dan 15 contoh Python.

**Titik lanjut:** ikuti langkah di bawah untuk bukti baru dari build
yang sama. Bedakan `configs` hasil baca dari `Data` sebelum percabangan
unduhan. Jika saat pemakaian biasa muncul kegagalan sebelum lobi,
catat waktu lokal mulai–selesai, layar terakhir, ada tidaknya popup
dan apakah percobaan ulang biasa mencapai lobi. Contoh tersamarkan:
`20:10–20:12, setelah logo, popup, belum masuk lobi, cache dipertahankan`.
Waktu dan layar membantu saya menemukan sesi pembanding di Steam,
memeriksa build, perubahan profil serta diagnostik yang tersedia, lalu
mencari perbedaan pertama dari sesi 6. Popup sendiri belum membuktikan
penyebab kegagalan. Tidak perlu memicu kegagalan atau mengirim log.

## 16 Desember 2026 · peluncuran 22:11, sesudah `0bab9b0`

**Peluncuran diagnostik selesai. U01 masih terbuka.** [Bab 08](08-sesi-diagnostik.md)
mengikat bukti B10–B13, A13–A17 dan T04. Pengguna mencapai lobi dengan cache
dipertahankan, keluar lewat cara biasa dan memulihkan opsi Steam. Saya
mencocokkan App ID `3557620`, build dan target `27374523`, manifest
`3683023932222267880`, 19/19 hash serta B06. Dari enam sesi sesudah
pembaruan, hanya yang terakhir di antara dua sesi baru memakai opsi
yang diminta (`gameprocess_log.txt:9406`, `22:10:56–22:12:11` UTC+7).
Saya mempertahankan empat sesi di bab 07 sebagai pengukuran sebelumnya.

`startup-01.log` berisi 77.486 byte. K-02 menghasilkan 18 label
`CoInitalize` dan satu `GalatNegara` pada baris LF 250. Callback SDK
mencatat `errorCode=-2`. Saya membedakan hasil itu dari `GetAppDetails`,
keadaan `Data` dan dua laporan galat Windows pada akhir proses.
Saya mencocokkan filter Unity, dua sumber negara, pemilihan grup dan
jalur penulisan `LastConnectSaveData`. Nilai `asia` tidak mengidentifikasi
negara asal. Jalur unduhan informasi server menyetel `DisableCache` pada
`WebRequest`. Indeks `Library` di akar profil memuat nol entri saat
diperiksa; cache katalog merupakan mekanisme lain. Lihat
[jalur cache HTTP](02-alur-awal.md#cache-http-pada-jalur-unduhan).

**Temuan yang mengubah langkah berikutnya.** Keberhasilan permintaan
negara yang tercatat bukan syarat untuk lobi sesi 6. Cetakan `{}` pada
`GetAppDetails` berasal dari pemformatan objek. Tidak ada urutan teramati
dari penerima logo hingga penulisan `Data`. `LastConnectSaveData.Update`
memiliki syarat grup, tetapi waktu penulisan profil tidak menentukan
penulis. Keluar lewat cara biasa dan akhir proses `0xc000041d` sama-sama
tercatat. Hubungan sebab akibat dengan galat SDK belum diketahui.

**Koreksi dan verifikasi.** Tiga CR tunggal menggeser nomor bila saya
memakai `splitlines()` pada log klien. Pemisahan LF memberi baris 250
untuk galat dan 253 untuk callback. `ReadAllLines` gagal pada log Steam
yang sedang dibuka; `Get-Content` dan pemeriksaan ID proses berhasil.
Pemeriksa alamat biasa tidak menemukan 144935 dan 238006; saya memakai
slot konkret dan spesifikasi generik. [Pembanding](lampiran.md#sesi-steam)
untuk enam pasangan, log, profil, MDMP, dua kejadian Windows serta
[instruksi](lampiran.md#pembanding-sesi-keenam) cocok. Zig 0.17.1:
`build test` Debug dan ReleaseSafe serta `build -Doptimize=ReleaseSafe`
masing-masing 5/5 langkah, dengan cache. K-02 berhasil pada dua log
asli. Saya mencocokkan 17 ID bukti dan tiga ID pertanyaan dengan tujuh
ekspor [REA](temuan.md#rea). Dua rekaman SQLite dalam `u01-cache.json`
memiliki ID yang sama dengan ekspor sebelumnya.

Pada revisi bab 08, 215 tautan lokal, 28 blok PowerShell dan 14
contoh Python lulus pemeriksaan struktur atau sintaks. Tiga bab lama
memakai judul berbeda untuk bagian 4. Setelah saya selaraskan dengan
`PROMPT.md`, kedelapan bab memiliki ketujuh bagian yang diminta.

**Batas pencarian.** Saya tidak menemukan sembilan teks kelanjutan
dalam log diagnostik, 11 teks pilihan pada 156 berkas di akar profil,
log terpisah `toy-*-log.txt` di lokasi yang diperiksa atau rekaman
transaksi terkait. Prefetch menolak akses. Kanal Kernel-File, DNS-Client
dan WinINet tidak aktif; kanal Sysmon dan WinHttp yang dicari tidak
ditemukan. REA tidak membaca dump Windows; pembanding lokal hanya
memeriksa struktur dan identitas [akhir proses](lampiran.md#akhir-proses).

### Titik lanjut sesudah sesi 6

1. Periksa kembali build dan hash. Pertahankan `startup-01.log` sebagai
   pembanding B11. Jangan mengulangi peluncuran yang sama hanya untuk
   mencari penanda yang tidak dicetak. Pengguna sudah memulihkan opsi.
2. Jika tersedia diagnostik baru pada build yang cocok, cari keadaan
   `Data` sebelum `InitGameData` memutuskan mengunduh. Bila kosong, ikuti
   permintaan yang sama dari `DisableCache` aktual sampai status, sumber
   teks, pengisian `Data` dan pemeriksaan grup. Jika sudah terisi,
   cari penulis sebelumnya. Bedakan pemeriksaan prolog dari login dan
   jalur `Co_Logout`.
3. Bandingkan dengan sesi ketika hasil informasi server tidak tersedia,
   dengan kondisi cache diketahui. Catat perbedaan pertama hingga layar
   berikutnya. Bukti ini belum ada; popup tunggal dan waktu modifikasi
   tidak memisahkan cabang. Belum ada kontrak jaringan yang memenuhi
   syarat. [Arisu](03-arsitektur.md) tetap bersyarat karena keterbatasan
   log belum membuktikan kendala integrasi.

## 16 Desember 2026 · K-02 dan batas pengamatan U01

**U01 masih terbuka.** Saya memeriksa ulang build `27374523`, manifest
`3683023932222267880` dan 19/19 SHA-256. [K-02](kontrak/jejak-startup.md)
(`79cbe2a` → `d455bcc`, koreksi `d524524`) menghasilkan empat pasangan
sesi Steam. Akhir proses utama terakhir ada di `gameprocess_log.txt:9376`.
Saya mengoreksi rujukan `console_log.txt:11558` yang ternyata milik
proses pendamping.
Pada baris yang memuat App ID sejak pembaruan saya tidak menemukan delapan
teks yang dicari. Belum ada log diagnostik baru.

Di `694573b` saya mengikat objek scene ke skripnya, menelusuri `errorCode`
SDK dan pemilihan video, lalu mencocokkan slot `Data` dengan `ServerInfoData`.
Angka `6` pada metadata `Finished` adalah byte tersandi untuk nilai `3`.
Tabel cabang dan argumen generik mempersempit jalur pembacaan hasil.
Belum ada pembanding transaksi yang membenarkan kontrak jaringan atau
kebutuhan Arisu.

Saya memperbaiki pemeriksa agar mengenali jenis `Object` pada tabel
generik, lalu menguji ulang contoh. Tiga rantai objek aktif pada disk,
empat slot platform, enam tujuan instruksi, dua tipe JSON, tabel cabang
dan empat kunci popup sesuai pembanding.
Pemeriksaan [SQLite](lampiran.md#kunci-popup) menemukan 33 kecocokan
untuk 82 kunci terhadap 29.309 literal. Bukti REA [U2, L1 dan L2](temuan.md#rea)
telah diekspor dan tidak ada target yang masih terbuka.

[Bab 07](07-jejak-startup.md) mencatat jendela proses, waktu modifikasi
profil dan uji `kei-jejak`. Zig 0.17.1: format lulus, 11/11 tes Debug
dan 11/11 ReleaseSafe, build ReleaseSafe 5/5 langkah, 13 kasus CLI lulus.
Penghitung mula-mula berbeda di ReleaseSafe. Sesudah `count` dipisahkan
dari `last`, kedua mode sepakat; penyebab dasar belum ditetapkan.
Mode `klien` baru diuji dengan teks sintetis. K-01 dan K-02 berjalan
mandiri; [evaluasi Arisu](03-arsitektur.md) tetap bersyarat.

Saya memeriksa tautan lokal, tujuh bagian tiap bab, sintaks blok
PowerShell yang terkait dan contoh Python. Pemeriksa sesi, profil,
pencatatan Unity dan kasus CLI menghasilkan keluaran yang dicatat di
bab 07. Saya memeriksa sumber diagram; pratinjau visual belum diuji
karena `mmdc` dan paket Mermaid tidak tersedia di proyek.

**Batas pencarian.** Pemeriksaan awal atas 21 berkas profil dan 17
artefak instalasi, dilanjutkan dengan dua nama log standar, direktori
bukti, log di folder `Crashes`, nama dump Blue Archive dan log Windows
`Application` (ID 1000–1002, empat jendela) belum memberi jejak startup.
Di tiga log Steam hanya 15, 24 dan 78 baris yang memuat App ID sejak
pembaruan masuk pencarian delapan teks. `nolog=` dan jalur `FilterLog`
adalah petunjuk statis. Saya belum mengetahui penyebab log tidak tersedia.

### Peluncuran diagnostik

**Riwayat instruksi, sudah dilakukan.** Saya memerlukan satu pengamatan pengguna di
Steam karena waktu proses tidak menunjukkan layar terakhir atau urutan
callback. Nama log berikut tersedia ketika saya periksa dan diabaikan
Git melalui `.gitignore:1`. Direktori induk sudah ada di mesin ini.

1. Ketika game tertutup, buka **Steam → Library → Blue Archive →
   Properties → General → Launch Options**. Simpan opsi lama. Untuk
   satu peluncuran, tambahkan opsi berikut (jangan gandakan `-logFile`):

   ```text
   -logFile D:\coding\kei\.opencode\evidence\27374523\startup-01.log
   ```

2. Jalankan build `27374523` sekali seperti biasa tanpa membersihkan
   cache. Catat jam lokal mulai dan selesai. Setelah mencapai lobi,
   popup penghambat atau titik terakhir yang bisa dicapai, keluar
   normal bila memungkinkan. Pulihkan opsi Steam semula. Jika Steam
   memperbarui game, tandai **build berubah**.
3. Cukup sampaikan rentang waktu lokal dan hasil, misalnya
   `19:10–19:12, lobi` atau `19:10–19:11, popup setelah logo`.
   Jika gagal mulai atau berhenti, sebutkan tahap terakhir yang terlihat.
   Saya akan memeriksa sendiri keberadaan dan ukuran berkas. Tidak perlu
   mengirim log, tangkapan layar, alamat atau data akun.

### Pemeriksaan sesudah peluncuran (riwayat)

1. Periksa `git status`, lalu [build dan hash](01-identifikasi-klien.md).
   Jika berbeda, buka catatan build baru sebelum menggunakan RVA lama.
   Bandingkan keadaan profil dengan [acuan sebelum percobaan](07-jejak-startup.md#bandingkan-profil-dengan-sesi-terakhir).
   Waktu modifikasi saja tidak membuktikan pembacaan.
2. Setelah pengguna keluar, cocokkan waktu mulai dan selesai dengan
   [proses Steam](lampiran.md#sesi-steam). Dari akar Kei, gunakan:

   ```powershell
   $log = 'C:\Program Files (x86)\Steam\logs\content_log.txt'
   $jejak = '.\.opencode\evidence\27374523\startup-01.log'
   .\zig-out\bin\kei-jejak.exe steam $log
   if (Test-Path -LiteralPath $jejak -PathType Leaf) {
       $info = Get-Item -LiteralPath $jejak
       $info | Select-Object Length,CreationTime,LastWriteTime
       if ($info.Length -gt 0) { .\zig-out\bin\kei-jejak.exe klien $jejak }
   } else { 'Berkas belum ada' }
   ```

3. Tanda pencatatan berhasil: berkas baru berisi teks dengan waktu yang
   sesuai. Bedakan **tidak ada**, **kosong**, **ditolak alat** dan
   **tanpa penanda**. Bila bukti tidak cukup, catat hasil, periksa apakah
   argumen tercatat di log Steam dan cari diagnostik baru pada
   jendela yang sama. Jangan mengulangi percobaan identik tanpa petunjuk baru.
4. Jika ada penanda, bedakan laporan peristiwa dari nama di jejak galat.
   Cocokkan callback negara → transisi logo → `InitGameData` → unduhan
   atau keadaan yang sudah tersedia → pemeriksaan grup → layar terakhir.
   Tandai bagian yang tidak tampak. Sebelum menetapkan kontrak server,
   perlu pembanding hasil sukses dan gagal pada build yang sama, termasuk
   kondisi cache dan efek hasil yang tidak tersedia. Evaluasi ulang Arisu
   hanya jika ada hambatan integrasi khusus sisi klien.

## 16 Desember 2026 · lanjutan U01 dari `31c6d42`

Saya mencocokkan lagi App ID `3557620`, build dan `TargetBuildID`
`27374523`, manifest `3683023932222267880` serta 19/19 SHA-256 acuan.
Saya melanjutkan dari A05–A08 dengan dua pertanyaan: apa isi slot yang
diuji `InitGameData`, dan jejak sesi mana yang dapat membedakan waktu
registrasi callback negara dari pemakaian hasilnya? [Pedoman kerja](../AGENTS.md)
kini mewajibkan pemeriksaan sumber alternatif, pekerjaan independen
dan lima rincian bila diperlukan bantuan pengguna.

Saya menemukan empat jendela proses yang cocok di tiga log Steam, tetapi
belum memperoleh catatan callback dari baris yang diperiksa. `Persistent.FilterLog` mempunyai
jalur penghapusan dua nama log standar. A06 cocok dengan `ServerInfoData`:
`PreCheckForEnterGame` juga menguji `DefaultConnectionGroup`. Pemeriksaan
Ghidra pada `GameAssembly.dll` mencapai batas 330 detik; saya beralih ke
metadata, instruksi dan cache terjemahan. Saya menetapkan
[K-02](kontrak/jejak-startup.md) untuk meringkas bukti sesi dan menyaring
teks sebelum membandingkan pengamatan berikutnya.

## 16 Desember 2026 · pembaruan alur startup

Setelah `77d5c2c`, saya menemukan pemanggil `InitApp` yaitu
`Persistent.GameStart`. [Bab 06](06-pemicu-dan-region.md) mempersempit
pertanyaan negara ke SDK `GetCountry` dan jalur pembacaan locale lokal.
Standar bukti belum terpenuhi untuk kontrak jaringan atau implementasi
Arisu. Lanjutkan dari langkah di bawah dengan hasil A07–A08.

## 16 Desember 2026 · K-01 terverifikasi

**Posisi terakhir:** tahap 01 terpetakan sebagian untuk startup, tahap
02–03 selesai untuk [pemeriksa lokal K-01](kontrak/katalog-lokal.md).
Belum ada kontrak jaringan yang lolos syarat implementasi. Baca
[indeks buku](README.md), [bukti per build](temuan.md) dan
[roadmap](roadmap.md).

- `666e666`, `cc136c4`, `4e822ab`: isolasi bukti, pedoman awal, lalu
  pembaruan konteks Astralis/Asterism dan nama **Arisu**. Hasil analisis
  sebelumnya tetap berlaku. [Keputusan](03-arsitektur.md): tidak perlu
  integrasi klien untuk K-01; kebutuhan untuk alur server belum terbukti.
- `ccf6aa4`: Zig 0.17.1 lokal terpasang; PATH identik dan Zig default
  0.16.0. [Cara mengulang](04-toolchain.md).
- `de488af` → `84a753f`: kontrak mendahului kode. Format berhasil,
  6/6 tes lulus, build ReleaseSafe 3/3. [Eksekusi](05-pemeriksa-katalog.md)
  pada instalasi menemukan 6.465 tabel, 75.966 entri media, 6.461 ZIP
  dan empat CRC cocok. Uji negatif pada data sementara memberi status
  yang diharapkan. Hasil ini hanya berlaku untuk alat Kei.
- Bukti REA diekspor, target ditutup. Pemeriksaan depot, enam panggilan
  native dan pembanding katalog di [lampiran](lampiran.md) cocok.

### Rencana setelah K-01 (riwayat)

1. Baca `PROMPT.md`, pastikan `git status` dan ulangi [verifikasi
   identitas](01-identifikasi-klien.md). Jangan pakai ulang RVA bila
   identitas berbeda.
2. Lanjutkan [A05](02-alur-awal.md) dan [A08](06-pemicu-dan-region.md):
   cocokkan urutan `GetCountry`, pemakaian locale dan asal slot yang
   diperiksa `InitGameData`. Dahulukan pembandingan dengan jejak lokal berlabel
   build, jika tersedia. Dua log standar Unity tidak ditemukan pada
   pemeriksaan awal. Ketiadaan log tidak membuktikan tidak ada lalu lintas.
3. U01 tetap terbuka: perlu bukti yang menghubungkan satu permintaan,
   hasil sukses/gagal tersamarkan, kondisi cache dan kelanjutan startup.
   Tetapkan kapan hasil wajib dan apa yang dibaca sebelum menyusun
   kontrak server. Jangan mengasumsikan HTTP/JSON atau rute Astralis.
4. Evaluasi ulang Arisu hanya jika ada kebutuhan yang tersisa di sisi
   klien. Simpan data mentah di `.opencode/evidence/`, bukan di Git.

## 16 Desember 2026 · sebelum implementasi K-01

Zig 0.17.1 lokal terverifikasi (`ccf6aa4`). Pengamatan statis
`InitGameData` memperlihatkan cabang yang mengembalikan iterator
`DownloadServerInfoDataHttp2` dan cabang yang memilih konfigurasi lokal.
Belum ada contoh transaksi berlabel build. Saya menetapkan
[kontrak K-01](kontrak/katalog-lokal.md) dari pembanding lokal: 6.465
entri tabel, 75.966 entri media dan empat CRC basis data. Sasaran pertama
adalah memeriksa angka ini secara independen di Zig.

## 16 Desember 2026 · pemeriksaan awal

Saya mencocokkan App ID `3557620`, build `27374523` dan 19 berkas dengan
manifest depot `3557621` / `3683023932222267880`. Saya menyimpan hasil REA
lokal di `.opencode/evidence/27374523/`. Batas sementara: `UnityMain`
terlihat dari EXE; Ghidra mencapai batas 330 detik untuk `UnityPlayer.dll`.
Belum ada bukti runtime atas titik wajib balasan. Dua katalog memiliki
pembanding lokal. Gunakan [roadmap](roadmap.md) untuk memeriksa syarat
sebelum beralih dari analisis ke implementasi.

Saya juga meninjau sumber Astralis `b1f25ea` dan Asterism `a35533a`
secara baca saja. Nama calon integrasi adalah **Arisu**. Kebutuhannya
belum terbukti. Langkah berikutnya: hubungkan metadata dengan pembacaan
lokal, tulis keputusan arsitektur dan uji pasangan katalog yang terukur.
