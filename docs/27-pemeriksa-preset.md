# 27 · Memeriksa satu berkas riwayat preset

## 1. Pertanyaan dan hasil

**`kei-preset` menghasilkan enam baris yang sama dengan Python
untuk tiga berkas B19.** Jumlahnya 19 posisi kosong dan 11 terisi.
Seluruh SHA-256 tetap. Dengan pemeriksa ini saya bisa mengenali
perubahan bentuk profil tanpa mencetak ID karakter atau label.

## 2. Kondisi awal

Saya memakai [K-08](kontrak/riwayat-preset.md) `b604943`,
[implementasi](../src/preset.zig) `fa95a9f` dan
[regresi CLI](../tests/regresi_cli.py) `24fd6b9` di `D:\coding\Kei`,
Windows x64. Alat: PowerShell 5.1, Zig 0.17.1, Python 3.12.10
dan `xxhash` 4.0.2 untuk rangkaian CLI. Acuan statis: Steam
`3557620` build `27374523`. [B19](26-riwayat-preset.md) adalah
pengamatan profil terpisah.

## 3. Pekerjaan yang dilakukan

1. Saya menambahkan modul kelima di [build.zig](../build.zig).
   Berbeda dari dua konfigurasi [K-03](10-prioritas-dan-regresi.md),
   saya hanya memerlukan satu berkas dan tidak menggabungkan sumber.
2. Saya memakai `parse_numbers = false` lalu `integer` untuk memeriksa
   rentang per field langsung dari token angka. Dengan cara ini `1e2`
   tidak lolos sebagai bilangan bulat dan ID besar tidak dibulatkan.
3. Saya menguji masukan sintetis dan membandingkan hasil pada profil
   dengan [pembaca Python](lampiran.md#riwayat-preset-lokal). Saya
   periksa status proses, kedua saluran keluaran dan keutuhan masukan.

## 4. Dari bukti ke kode

Contoh berkas 428 byte:

| Langkah | Hasil |
|---|---|
| `inspect` → `parse` | `RecentPresets` berisi dua kelompok. Kamus setiap kelompok memiliki lima kunci. |
| `Counts.measure` | Mencari `"0"` sampai `"4"` berdasarkan banyaknya kunci. Posisi `null` dihitung kosong; kunci hilang memicu `InvalidPosition`. |
| `Counts.add` | Pada satu objek Base, panjang 4, 2 dan 6 cocok. `row.get("ApcUniqueIds")` tidak menemukan kunci. |
| `Counts.report` | Jumlah terisi adalah jumlah ketiga keadaan APC. Laporan baru dimulai setelah kedua kelompok selesai diperiksa. |

```text
Base: posisi=5, kosong=4, terisi=1, apc-absen=1, apc-null=0, apc-larik=0, berbeda=0
Extension: posisi=5, kosong=5, terisi=0, apc-absen=0, apc-null=0, apc-larik=0, berbeda=0
```

Pada satu objek sintetis saya mengganti ekstensi dan beberapa panjang
sekaligus. `berbeda` bertambah satu. Indikator ini menghitung objek,
bukan banyaknya field yang berubah. Status tetap 0 bila pengukuran
selesai. Galat validasi menghasilkan status 1 tanpa ringkasan.

## 5. Kesalahan dan koreksi

Percobaan pertama berhenti di kompilasi. Konstanta lokal `main`
menutupi nama fungsi masuk program. Saya menggantinya dengan
`main_slots`, menjalankan format dan mengulangi kedua mode tes
serta build. Untuk mencegah terulangnya kesalahan pembaca awal
[B19](26-riwayat-preset.md#5-kesalahan-dan-koreksi), satu uji CLI
memuat APC absen, `null` dan larik pada kelompok yang sama.

## 6. Verifikasi dan cara mengulang

```powershell
.\zig.ps1 fmt --check build.zig src/preset.zig
.\zig.ps1 build test --summary all
.\zig.ps1 build test -Doptimize=ReleaseSafe --summary all
.\zig.ps1 build -Doptimize=ReleaseSafe --summary all
python -B .\tests\regresi_cli.py
```

**Diamati saat dijalankan · Kei.** Format lulus. Debug dan ReleaseSafe
masing-masing lulus 11/11 langkah: dua tes baru berjalan dan empat
modul lain memakai cache (35 tes sebelumnya). Build ReleaseSafe
lulus 11/11 langkah. Dengan `sys.setprofile` saya menghitung 172
panggilan `check`, termasuk 29 untuk K-08: dua sukses, 25 kegagalan
masukan dan dua kesalahan argumen. Kasus batas termasuk BOM dalam
65.536 byte, kelebihan satu byte, kunci duplikat sesudah dekode,
angka meluap, dan kesalahan pada Extension sesudah Base yang sah.

Sesudah game ditutup, jalankan [pembanding Python](lampiran.md#riwayat-preset-lokal)
lalu bandingkan dengan hasil berikut dari akar proyek:

```powershell
$p = Join-Path $HOME 'AppData\LocalLow\Nexon Games\Blue Archive'
$files = @(Get-ChildItem -LiteralPath $p -File -Filter '*FormationPresetSaveData.save' | Sort-Object Length)
if (!$files.Count) { throw 'Tidak ada sampel' }
$before = Get-FileHash -LiteralPath $files.FullName
foreach ($file in $files) {
    "$($file.Length) byte"
    .\zig-out\bin\kei-preset.exe $file.FullName
    if ($LASTEXITCODE) { throw 'K-08 gagal' }
}
$after = Get-FileHash -LiteralPath $files.FullName
if (Compare-Object $before $after -Property Path,Hash) { throw 'Masukan berubah' }
```

Saya membandingkan urutan baris secara persis untuk ketiga ukuran
174, 428 dan 3.076 byte. Semua cocok, `berbeda=0` pada keenam baris.
Jika hasil berbeda, periksa lebih dahulu apakah kedua pengukuran
membaca berkas yang sama dan apakah jumlah posisi berubah.

## 7. Batas kesimpulan

K-08 tidak menguji `Save` klien, kesamaan preset menurut game,
keabsahan ID atau penyimpanan tim pada layanan. Larik APC terisi
baru diuji secara sintetis. Aturan bentuk yang lebih ketat daripada
pembanding gaya A53 memungkinkan perubahan panjang tetap terlihat.
