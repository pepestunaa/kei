# 23 · Dua ID untuk inventaris dan kepemilikan Student

## 1. Pertanyaan dan hasil

**Klien mencari entri inventaris dengan `ServerId`, tetapi layar
detail memeriksa kepemilikan lewat `UniqueId`.** Pada jalur ini,
klien dapat mengganti ID yang dicari dengan `MainCombatStyleId`
positif dari definisi karakter. Menemukan baris definisi saja belum
menunjukkan bahwa pemain memiliki Student tersebut.

## 2. Kondisi awal

Saya melanjutkan dari `8b073fd` di `D:\coding\Kei`, Windows x64,
Steam `3557620` build `27374523`. Saya memakai `GameAssembly.dll`
[P3](temuan.md#rea), `global-metadata.dat` versi 31 dan log B11
yang identitasnya [sudah saya cocokkan](22-balasan-weekdungeon.md).
Alat: PowerShell 5.1, Python 3.12.10, `pefile` 2024.8.26 dan
Capstone 5.0.7. Alamat adalah RVA dalam DLL.

## 3. Pekerjaan yang dilakukan

1. Saya membandingkan dua pemanggil metode 6020 dari [sinkronisasi
   akun](19-sinkronisasi-akun.md) dan [hasil misi](22-balasan-weekdungeon.md).
   Saya periksa tipe daftar, posisi argumen dan nilai Boolean `bClear`.
2. Saya mengikuti pembentukan satu `CharacterObject` sampai penulisan
   kedua ID. Saya membandingkan jalur ini dengan pembaruan objek lama.
3. Dari `CharacterDetailData`, saya mengikuti pemilihan metode melalui
   tabel virtual dan konteks generik IL2CPP. Konteks ini menentukan
   operasi yang dipakai satu badan kode bersama untuk tipe tertentu.

## 4. Dari bukti ke kode

### A43 · Kapan daftar lama dihapus?

**Diamati pada artefak.** Pada 12990, field 56259 (`+0x70`) memilih
`CharacterListResponse` dengan protokol 2000. Jika rujukan itu
`null`, `0x21d97c5` melewati blok hingga `0x21d996c`. Jika ada,
saya menemukan perbedaan berikut pada dua pemanggil:

| Masukan untuk `CharacterInventoryObject.Sync` 6020 | Lokasi panggilan | `bClear` |
|---|---|---|
| `CharacterDBs` (`+0x58`) dari daftar akun | `0x21d9851` | 1 |
| `LevelUpCharacterDBs` (`+0x68`) dari hasil WeekDungeon | `0x228c31b` | 0 |

Keduanya menuju `MXAccount.CharacterInventory` (`+0x48`).
`TSSCharacterDBs` juga bertipe `List<CharacterDB>`, tetapi ada di
`+0x60`. Untuk senjata dan kostum saya menemukan dua pembaca lain,
11158 dan 10739.

Pada 6020, jika `bClear` benar, `Clear` pada kamus mendahului
penulisan nol ke `NeedResync` dan pemeriksaan `IsNullOrEmpty`.
Ini berbeda dari melewati seluruh blok saat objek luar tidak ada.
Pada iterasi, `ContainsKey` memeriksa `CharacterDB.ServerId`.

| Keadaan saat entri dibaca | Cabang |
|---|---|
| Kunci belum ada | `0x10de73c` → `0x10de760`. Simpan kunci, buat objek lewat 6208, lalu `Add`. |
| Kunci sudah ada, `bClear` benar | `0x10de740` → `0x10de6f5`. Lanjut ke indeks berikutnya. |
| Kunci sudah ada, `bClear` salah | `0x10de759` → 6021. Jalur kunci ditemukan mengambil objek dan memanggil `Update` 6213. |

### A44 · Penyalinan karakter

Konstruktor 6208 meneruskan kontrol ke `Create` 6211. Saya mengikuti
empat nilai ke field yang diwarisi dari `AssetObjectBase` 1289.
`SecureLong` dan `SecureInt` di tabel ini adalah tipe pembungkus klien.

| Field `CharacterDB` | Lokasi pembacaan → penulisan | Field objek |
|---|---|---|
| 60786 `ServerId` (`Int64`) | `0x10e62b7` → `0x10e62e5` | 6028 `+0x10`, `SecureLong` |
| 60787 `UniqueId` (`Int64`) | `0x10e62f4` → `0x10e6322` | 6029 `+0x18`, `SecureLong` |
| 60789 `Level` (`Int32`) | `0x10e6dcb` → `0x10e6df7` | 6033 `+0x38`, `SecureInt` |
| 60790 `Exp` (`Int64`) | `0x10e6e03` → `0x10e6e31` | 6034 `+0x40`, `SecureLong` |

`CopyPropertyFromDB` 6215 menyalin dua nilai terakhir. `Create`
memanggilnya di `0x10e65bc`. `Update` dapat memanggilnya di
`0x10dea9c` setelah perbandingan ID; bila berbeda, `0x10dea75`
melewati panggilan itu. [A25](13-definisi-karakter.md) menunjukkan
asal lain `CharacterDB.Level` dari definisi bawaan. Tipe yang sama
tidak menentukan sumber sebuah objek.

### A45 · Bagaimana layar menentukan kepemilikan?

Di konstruktor 33448, `isDefaultInfo` benar memilih `DefaultInfo`
(2) untuk `State`. Pada cabang lain, `0x2679ed3` memanggil slot 7
dengan `_showCharacterId`. Untuk tipe 920, slot itu menunjuk
`HasObjectWithSameUniqueId` 6033.

1. `TryGetCharacterExcel` 113337 gagal → pertahankan ID masukan.
   Jika berhasil, baca `MainCombatStyleId` 121154. Hanya nilai
   positif yang menggantikan ID di `0x10e0174`.
2. Rujukan 235086 memilih 8255 untuk tipe 928 `CharacterObject`.
   Baris 226253 menunjuk kode bersama `0x5d3de20`. Entri 12, 13
   dan 16 konteks tipe 1302 menghubungkan nilai kamus, fungsi
   penguji 8279 dan `Enumerable.Any`.
3. Penguji membaca `+0x18`, mengubah `SecureLong` menjadi angka
   dan membandingkannya dengan ID pencarian di `0x4c1c99c`.
   Bila sama, ia memakai slot 10. Pada tipe 928, `get_IsValid`
   6237 mengembalikan 1.
4. Hasil benar dibalik menjadi 0 lalu dikalikan dua dan ditambah
   satu: `Owned` (1). Hasil salah memberi `ExchangeCharacterByGoods`
   (3). Di `0x2679ff5` slot yang sama memisahkan dua daftar
   `OwnedCharacterIds` dan `NotOwnedCharacterIds`. Pembaca
   `get_HasCharacter` 33452 juga mengambil slot 7.

## 5. Kesalahan dan koreksi

Saya tidak dapat menganggap kunci kamus selalu sama dengan ID akhir
pada objek. Di 6020, `0x10de77a` menyimpan kunci sebelum pembuatan
objek. Pada cabang `AssistCharacterDB` di 6211, `0x10e657f` membaca
`AssistCharacterServerId` (`+0x88`) dan `0x10e65a8` dapat menulis
ulang `ServerId` objek. Saya belum mengamati apakah daftar akun
memakai subkelas ini.

## 6. Verifikasi dan cara mengulang

Setelah [memeriksa build](01-identifikasi-klien.md), jalankan
[pemeriksa DLL](lampiran.md#pembaca-katalog-windows). Hasil saya
`dua mode sinkronisasi, ServerId dan UniqueId cocok`. Bila hasil
berbeda, periksa `r8b` saat masuk 6020, lalu `+0x10` pada kunci
dan `+0x18` pada penguji. Nomor field 6033 dan nomor metode 6033
berasal dari tabel berbeda.

Dengan `$p` dari [bab 22](22-balasan-weekdungeon.md#6-verifikasi-dan-cara-mengulang),
saya mendapat nol baris untuk pencarian berikut:

```powershell
(Select-String -Path $p -Pattern 'CharacterListResponse|CharacterInventoryObject|CharacterDetailData|LevelUpCharacterDBs').Count
```

## 7. Batas kesimpulan

Saya belum memiliki daftar akun sebelum dan sesudah misi, contoh
perubahan level, isi baris gaya atau pembanding kepemilikan di layar.
Nilai tampilan 3 belum membuktikan bahwa pertukaran dapat dilakukan.
Saya belum menetapkan aturan pemberian Student atau kontrak jaringan.
