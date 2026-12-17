# 26 · Riwayat preset di profil lokal

## 1. Pertanyaan dan hasil

**Tiga berkas JSON memberi pembanding luring untuk bentuk riwayat.**
Dari 30 posisi, 19 bernilai `null` dan 11 berisi preset. Pada satu
preset, kunci `ApcUniqueIds` absen. Pada sepuluh lainnya kunci itu
ada dengan nilai `null`. Saya memisahkan kedua keadaan dalam
[K-08](kontrak/riwayat-preset.md).

## 2. Kondisi awal

Saya melanjutkan dari `5e06ba9` di `D:\coding\Kei` pada Windows x64.
DLL [P3](temuan.md#rea) dan metadata IL2CPP 31 cocok dengan
[acuan](bukti/27374523.sha256) Steam `3557620` build `27374523`.
Saya memakai PowerShell 5.1, Python 3.12.10, `pefile` 2024.8.26 dan
Capstone 5.0.7. Asal build setiap berkas profil **belum diketahui**.

## 3. Pekerjaan yang dilakukan

1. Dari [A51](25-nomor-dan-preset.md) saya ikuti penulisan kunci
   nol ke tipe kamus, lalu periksa inisialisasi dan validasinya.
2. Saya periksa cara klien membandingkan larik gaya agar dapat
   membedakan kesamaan menurut pembaca dari kesamaan bentuk di disk.
3. Dari 776 berkas profil dalam pencarian awal rekursif, tiga nama
   memuat `FormationPreset`. Ketiganya berada di akar profil.
   Saya batasi pembanding ke akhiran `FormationPresetSaveData.save`
   di akar, baca sebagai JSON dan bandingkan SHA-256 sebelum dan
   sesudah pengukuran tanpa menyimpan salinan profil.

## 4. Dari bukti ke kode

### A52 · Dua tingkat kamus

**Diamati pada artefak.** `FormationPresetSaveData` 21519 memiliki
`RecentPresets` (field 82319, `+0x10`). Kuncinya `EchelonExtensionType`,
nilainya `FormationPresetSaveInfo` 21517. Pada objek kedua, field
82320 `EchelonPresetDBs` (`+0x10`) memasangkan `Int32` dengan
`EchelonPresetDB` 13536.

| Metode | Pengamatan pada DLL, alamat RVA |
|---|---|
| `SetDefaultData` 144672 | Memakai `Enum.GetValues`, membuat objek 144678, lalu mengosongkan kamus dalam. `0x1fdd81f` membaca jumlah lewat 63677. Pengulangan menambah pasangan indeks mulai nol dan nilai `null`. |
| `Validate` 144668 | Membandingkan `Count` kamus dalam dengan hasil 63677 di `0x1fdca1b`. Ini salah satu pemeriksaan. |
| `SaveRecentBattleEchelon` 144675 | Memilih kamus berdasarkan ekstensi. Jalur pergeseran menyalin posisi `i−1` ke `i`. Setelah menulis posisi nol, `0x1fdddd7` memanggil slot 10, yaitu `ClientSaveData.Save` 144208 pada tipe 21519. |

Jadi angka lima dalam berkas di bawah adalah ukuran yang saya ukur.
Saya belum membaca baris `ConstCommonExcel` yang menghasilkan batas.

### A53 · Dua larik gaya bisa setara meski berbeda panjang

Di `0x1fdd03b`, `CheckSamePresetDB` 144670 membandingkan dua field
`+0x48` lewat `IsSameCombatStyle` 144677. Saya mengikuti `Math.Max`
171770 dan pengulangan sampai panjang terbesar. `null` menyumbang
panjang nol. Indeks yang tidak ada di satu sisi dibandingkan dengan
nol. Dua contoh sintetis yang diturunkan dari cabang ini:

| Kiri | Kanan | Hasil pembanding gaya |
|---|---|---|
| `null` | `[0,0]` | sama |
| `[1]` | `[1,2]` | berbeda pada indeks 1 |

Hasil masih digabungkan dengan pemeriksaan lain di `0x1fdd040`.
Saya tidak memakai aturan ini untuk menambah nol pada berkas,
menyamakan dua preset penuh atau mengabaikan selisih panjang.

### B19 · Bentuk di disk

| Byte | Base terisi / posisi | Extension terisi / posisi | APC absen / null / larik |
|---:|---:|---:|---:|
| 174 | 0 / 5 | 0 / 5 | 0 / 0 / 0 |
| 428 | 1 / 5 | 0 / 5 | 1 / 0 / 0 |
| 3.076 | 5 / 5 | 5 / 5 | 0 / 10 / 0 |

Di setiap kamus dalam saya mendapatkan kunci teks `"0"` sampai
`"4"`. Enam preset Base memuat 4, 2 dan 6 elemen pada larik Striker,
Special dan gaya. Lima preset Extension memuat 6, 4 dan 10.
`ExtensionType` sesuai dengan kelompoknya pada semua objek. Angka
tersebut mengukur panjang larik, bukan jumlah karakter yang dimiliki.

## 5. Kesalahan dan koreksi

Pembanding awal membaca `r["ApcUniqueIds"]` pada semua objek dan
gagal dengan `KeyError` pada sampel 428 byte. Pemeriksaan seluruh
kunci menunjukkan hanya field itu yang absen. Menggunakan `get`
saja akan mencampurnya dengan sepuluh `null`. Saya memeriksa
keberadaan kunci sebelum tipenya. Field 61159 bertipe `List<Int64>`
pada DLL, tetapi B19 belum memberi contoh larik APC.

## 6. Verifikasi dan cara mengulang

Sesudah [memeriksa identitas](01-identifikasi-klien.md), jalankan
[pemeriksa DLL](lampiran.md#pembaca-katalog-windows). Hasil saya
`dua kamus riwayat, inisialisasi dan pembanding gaya cocok`.
Saat game ditutup, jalankan [pembanding Python](lampiran.md#riwayat-preset-lokal).
Saya mendapat enam baris kelompok dengan `berbeda=0`. Untuk profil
lain, periksa ukuran, jumlah posisi dan jumlah terisi dahulu.

## 7. Batas kesimpulan

Saya belum menghubungkan panggilan `Save` dengan waktu tulis salah
satu berkas. Ketiga berkas bukan tiga tahap berurutan yang terbukti.
K-08 hanya memeriksa struktur lokal. Belum ada bukti bahwa layanan
memakai JSON yang sama atau menerima formasi tertentu.
