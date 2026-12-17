# 24 · Nomor tim, kapasitas dan ID anggota

## 1. Pertanyaan dan hasil

**Jumlah tim berbeda dari jumlah tempat dalam satu tim.** Klien
menyimpan tim berdasarkan jenis, ekstensi dan nomor. Di dalam tim
ia menyalin ID anggota ke tiga larik. Pencarian anggota memakai ID
server dan melewati nilai nol. Saya belum menguji formasi mana yang
diterima server.

## 2. Kondisi awal

Saya melanjutkan dari `cea7b53` di `D:\coding\Kei`, Windows x64,
Steam `3557620` build `27374523`. Saya memakai `GameAssembly.dll`
[P3](temuan.md#rea) dan metadata IL2CPP 31 yang cocok dengan
[acuan](bukti/27374523.sha256). Alat: PowerShell 5.1, Python
3.12.10, `pefile` 2024.8.26 dan Capstone 5.0.7. Alamat adalah RVA.

## 3. Pekerjaan yang dilakukan

1. Saya mengikuti angka kelima dari [A31](19-sinkronisasi-akun.md).
   Untuk memahami penulisan per tim, saya menelusuri fungsi yang
   diteruskan ke `List.ForEach`, lalu membandingkan dua pembaca.
2. Saya membandingkan inisialisasi daftar tim dengan alokasi larik
   di konstruktor satu tim. Saya periksa juga metode penghitung
   pada `EchelonDB` dan `EchelonSlotCount`.
3. Saya mengikuti pemeriksaan anggota kembali ke daftar asal pada
   `EchelonDB` untuk menentukan ID mana dari [A44](23-inventaris-student.md)
   yang dicari.

## 4. Dari bukti ke kode

### A46 · Dari protokol 5000 ke indeks

**Diamati pada artefak.** `EchelonListResponse.get_Protocol` 79638
memberi `0x1388` atau 5000. `AccountLoginSyncResponse` menyimpan
rujukan ini di `+0x90`. Jika `null`, `0x21d9a11` melewati blok.
Jika ada, 12990 meneruskannya ke `MXAccount.EchelonInfo.Sync`
12338. `EchelonDBs` (`+0x58`) menjadi penerima `ForEach`. Rujukan
12374 di `0x21b37ae` menunjuk fungsi yang melompat ke 12339.

| Operasi | Kunci pada `container` (`+0x10`) | Indeks di daftar terpilih |
|---|---|---|
| `Sync` 12339 | Pasangan `EchelonType` dan `ExtensionType` dari `EchelonDB` | `EchelonNumber` dikurangi satu di `0x21b38e8`, dikonversi ke `Int32`, lalu `set_Item` |
| `GetEchelon` 12350 | Pasangan argumen dengan tipe sama | `entityId` dikurangi satu di `0x21b5277`, konversi, lalu `get_Item` |
| `TryGetEchelon` 12351 | `TryGetValue` dengan pasangan itu | Pengurangan di `0x21b5391`. Ada cabang salah saat pencarian gagal, indeks negatif atau indeks mencapai panjang daftar. |

Untuk jenis nol, 12339 menuju akhir sebelum membentuk objek. Untuk
jenis lain pada jalur ini, 12446 membuat objek sebelum penyimpanan.
Saya belum mengamati nomor pilihan pemain atau hasil konversi yang
meluap.

### A47 · Dua hitungan yang tidak dapat dipertukarkan

`Initialize` 12336 mengiterasi nilai `EchelonType`, melewati nol
dan menyiapkan daftar untuk `Base` (0) dan `Extension` (1). Ada
35 nilai dari 0 sampai 34 pada build ini. Setelah mengurangi jenis
dengan 3, kode menguji dua masker bit untuk memilih argumen
`baseCount` dan `extensionCount` pada 12373. Metode tersebut memakai
**konstruktor 12445** dalam dua pengulangan.

| Pilihan pada 12336 | Banyak objek awal Base / Extension |
|---|---|
| Bit menyala pada `0xc0700ef7` | 1 / 1 |
| Bit menyala pada `0x3e000000` (jenis 28–32) | 5 / 0 |
| Cabang lain yang mencapai `0x21b3095` | 4 / 4 |

Sebaliknya, **konstruktor 12446** menerima satu `EchelonDB`.
Saya mengikuti panjang larik keluaran dan memeriksa penghitung
86933–86935, lalu membandingkan metode 95531–95534.

| Kondisi objek | Main | Support | APC | Jumlah |
|---|---:|---:|---:|---:|
| Base, jenis selain 28–32 | 4 | 2 | 0 | 6 |
| Base, jenis 28–32 | 4 | 2 | 2 | 8 |
| Extension | 6 | 4 | 0 | 10 |

Contoh: jenis 28 `TacticalRelayExplosion` memilih bit 25 pada
masker kedua. Inisialisasi meminta lima objek Base. Untuk satu
objek Base jenis itu, `28 − 28` kurang dari 5 pada perbandingan
tak bertanda. Dengan ekstensi nol, penghitung APC menghasilkan dua.
Hasil delapan tempat tidak menyatakan bahwa semuanya wajib terisi.

### A48 · Menyalin dan mencari ID

| Daftar `Int64` pada `EchelonDB` | Larik `Int64` pada `EchelonObject` |
|---|---|
| `MainSlotServerIds` (`+0x38`) | `MainServerId` (`+0x30`) |
| `SupportSlotServerIds` (`+0x40`) | `SupportServerId` (`+0x38`) |
| `APCSlotServerIds` (`+0x48`) | `APCServerId` (`+0x40`) |

Setiap pengulangan dalam 12446 memeriksa batas larik dan jumlah
entri sumber sebelum membaca indeks. Bila daftar lebih pendek,
jalur itu berhenti menyalin. Daftar `null` mempunyai cabang berbeda.

`AnyoneContainsTargetCharacter` 12337 memakai `Any` dengan fungsi
12376. Fungsi itu mengambil `DB` pada objek dan menuju `ContainsCharacter`
86967. Saya mengikuti `get_AllCharacterWithoutTSSServerIds` 86951:
tiga `Where` dengan penguji 86974–86976 menyaring nilai nol dari
daftar asal, dua `Concat` menggabungkan hasil, lalu `ToList`
menyediakan daftar untuk `Contains`. Jadi pencarian ini memakai
daftar pada DB. Saya belum membuktikan bahwa panjang sumber selalu
sama dengan panjang salinan pada objek.

## 5. Kesalahan dan koreksi

Pencarian panggilan langsung dari 12338 tidak mengungkap 12339.
Saya mengikuti argumen fungsi `ForEach` dan lompatan 12374. Pada
86935, membaca 20 byte awal saja berhenti sebelum penggabungan dua
syarat. Saya melanjutkan dari alamat metode sampai `ret` di
`0x11b444a`. Ini penting untuk syarat ekstensi nol.

## 6. Verifikasi dan cara mengulang

Sesudah [verifikasi build](01-identifikasi-klien.md), jalankan
[pemeriksa DLL](lampiran.md#pembaca-katalog-windows). Saya mendapat
`formasi 5000, indeks, kapasitas dan ID nonnol cocok`. Bila ada
selisih, periksa jenis dan ekstensi sebelum membandingkan panjang.
Dengan `$p` dari [bab 22](22-balasan-weekdungeon.md#6-verifikasi-dan-cara-mengulang),
hasil pemeriksaan B11 berikut nol baris:

```powershell
(Select-String -Path $p -Pattern 'EchelonListResponse|EchelonObject|EchelonDB|EchelonSlotCount').Count
```

## 7. Batas kesimpulan

Jumlah objek awal, kapasitas larik dan kelayakan nomor tim adalah
tiga pertanyaan berbeda. Saya belum mempunyai contoh diterima atau
ditolak untuk formasi, susunan pemain, aturan posisi atau transaksi
penyimpanan. Saya belum menetapkan batas server dari hitungan ini.
