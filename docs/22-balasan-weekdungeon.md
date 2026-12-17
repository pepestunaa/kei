# 22 · Dari balasan WeekDungeon ke riwayat dan awal pertempuran

## 1. Pertanyaan dan hasil

**Daftar mengganti riwayat, sedangkan hasil pertempuran memperbarui
entri menurut ID tahap.** Saya juga menemukan asal empat argumen
`StartBattle`: dua dari pilihan yang tersimpan di klien dan dua dari
objek balasan. Ketiga penangan dapat mengembalikan `1` setelah
menangani galat. Nilai itu saja tidak cukup untuk menyatakan bahwa
server menerima permintaan.

## 2. Kondisi awal

Saya melanjutkan [pemeriksaan biaya](21-biaya-masuk.md) dari `7c1cb08`
di `D:\coding\Kei`, Steam Windows x64 `3557620`, build `27374523`.
Saya mencocokkan [19 SHA-256](bukti/27374523.sha256) dan memakai
`GameAssembly.dll` [P3](temuan.md#rea), metadata IL2CPP 31 dan
[log B11](08-sesi-diagnostik.md). REA 6.7.0 tidak memiliki target
terbuka. Saya memakai kembali pemetaan lokal setelah batas waktu
Ghidra, dengan PowerShell 5.1, Python 3.12.10, `pefile` 2024.8.26
dan Capstone 5.0.7. Alamat adalah RVA, relatif terhadap awal citra DLL.

## 3. Pekerjaan yang dilakukan

1. Dari pembaca `histories` dan `additionalStages` di A37, saya
   mencari penulisnya. Pencarian panggilan langsung di bagian kode PE
   dengan [batas fungsi](19-sinkronisasi-akun.md#3-pekerjaan-yang-dilakukan)
   mengarah ke penangan daftar dan hasil. Untuk `StartBattle` 21472
   saya juga menemukan `CheckContinueWeekDungeon` 20723 di `0x2308026`.
   Saya membatasi penelusuran berikut ini pada jalur masuk 18745.
2. Saya mencocokkan setiap `ProcessSession` dengan iterator, pembentukan
   objek permintaan, rujukan penangan dan `SendRequest` 71757. Saya
   membandingkan angka di kedua `get_Protocol` dengan konstanta yang
   diuji penangan setelah `ParseReceivedString` 71762.
3. Saya memeriksa argumen generik `Deserialize` 71580 seperti pada
   [A32](19-sinkronisasi-akun.md), lalu mengikuti pemakaian field.
   Saya mencari nama fitur di B11 sebagai pemeriksaan terpisah.

## 4. Dari bukti ke kode

**Diamati pada artefak.** Setiap baris di bawah adalah satu jalur
kode. Urutan baris bukan rekaman urutan pesan.

| Alur | Protokol | `MoveNext` → lokasi kirim | Penangan → tipe balasan |
|---|---:|---|---|
| Daftar | 23000 | 18764 → `0x228d082` | 18760 → 13111 |
| Masuk | 23001 | 18753 → `0x228cbc2` | 18745 → 13113 |
| Hasil | 23002 | 18738 → `0x228c60b` | 18731 → 13115 |

### A40 · Daftar dan riwayat

Pada jalur 23000, `WeekDungeonListResponse` menyediakan
`WeekDungeonStageHistoryDBList` (`+0x60`) untuk `SyncHistories`
21469. Metode itu mengosongkan `histories` **sebelum** menguji
apakah daftar masukan `null`. Jika ada entri, `StageUniqueId`
(`+0x18`) menjadi kunci `Add`. Kunci inilah yang dicari A37.

`AdditionalStageIdList` (`+0x58`) masuk `AddAdditionalStages` 21459.
Meski namanya berarti menambahkan, metode ini menulis nol ke panjang
`additionalStages` di `0x232fa6c` sebelum menguji argumen dan
memanggil `AddRange` bila ada daftar. Saya membedakan argumen `null`
di dalam metode dari field yang tidak dikirim di jaringan.

### A41 · Contoh 23001

`0x59d9` di `0x228c86c` sama dengan 23001 pada permintaan dan balasan.
Jika cocok, rujukan 628866 memilih `WeekDungeonEnterBattleResponse`.

| Nilai | Pemakaian yang saya periksa |
|---|---|
| `SelectedStageId` (`Int64`) | Masuk `StageUniqueId` permintaan. Penangan mengambilnya lagi dari tugas untuk `stageId`. |
| `SelectedEchelon` (`Int32`) | `movsxd` memperluas bilangan bertanda ke `EchelonIndex` (`Int64`) permintaan. `echelonNumber` tetap berasal dari pilihan 32 bit. |
| `ParcelResultDB` (`+0x58`) | Diteruskan ke `MXAccount.SyncParcelResultDB` 8316 di `0x228c9a8`. [A33](19-sinkronisasi-akun.md) menunjukkan jalur ke cache mata uang bila ada data. |
| `Seed` dan `Sequence` (`Int32`, `+0x60` dan `+0x64`) | Bersama dua pilihan tadi masuk `StartBattle` di `0x228ca06`. Iterator 3373 menyimpan keduanya di `+0x38` dan `+0x3c`. |

Saya mengikuti iterator sampai `MonoBehaviour.StartCoroutine`.
Lokasi pemanggilan 8316 sebelum 21472 belum membuktikan besaran
atau waktu pemotongan AP.

### A42 · Hasil dan pembaruan sebagian

Pada 18738, `BattleSummary.StageId` menjadi `StageUniqueId` dan
rujukan ringkasan menjadi `Summary`. Saya melihat field Boolean
`PassCheckCharacter` di `+0x48`, tetapi dua penulisan langsung
lewat `rbx` yang saya temukan mengisi `+0x40` dan `+0x50`.
Nilai yang diserialisasi belum diketahui.

| Asal pada `WeekDungeonBattleResultResponse` | Pemakaian di 18731 |
|---|---|
| `WeekDungeonStageHistoryDB` | `SyncHistory` 21470 melewati argumen `null`. Untuk ID yang sudah ada, ia mencari entri dengan ID sama, menghitung bintang lama dan menghapus entri lama. Nilai pembanding awal nol bila ID belum ada. Bila hitungan sama, `LatestClearStageId` diisi nol; bila berbeda, diisi ID. Jalur itu kemudian menambahkan entri baru. |
| `PrevStageHistoryDBs` | `SyncAutoClearHistories` 21471 melewati daftar `null` atau tanpa entri. Ia memakai `set_Item` dengan ID setiap tahap, bukan `Clear` seperti 21469. |
| `ParcelResultDB` | Ada jalur ke konversi untuk tampilan 19869, sinkronisasi akun 8316 dan pembentukan data konfirmasi hadiah 19858. |
| `LevelUpCharacterDBs` | `CharacterInventoryObject.Sync` 6020 menerima daftar sebelum pemeriksaan `BattleSummary.get_IsPlayerWin` 101917. |

Bila `IsPlayerWin` salah, `0x228c336` melewati `OnStageCleared`
60814 dan menuju blok yang memuat 19858. Ini belum membuktikan
bahwa ada hadiah ketika kalah.

## 5. Kesalahan dan koreksi

Pemeriksa berhenti di `0x2330e44`. Tujuan sudah benar, tetapi sesudah
pemulihan register, instruksinya `jmp`, bukan `call`. Saya memperbaiki
jenis instruksi yang diuji dan memastikan `rdx` membawa iterator.

Saya juga memeriksa cabang protokol berbeda. Ketiganya memanggil
slot 7 (`SessionTask.HandleWebAPIError` 71588), lalu mencapai
`al = 1` jika panggilan kembali normal. Ini berbeda dari hasil nol
pada [penangan sinkronisasi akun](19-sinkronisasi-akun.md).

## 6. Verifikasi dan cara mengulang

Setelah [verifikasi build](01-identifikasi-klien.md), jalankan blok
[pemeriksa DLL](lampiran.md#pembaca-katalog-windows). Saya mendapat
`WeekDungeon 23000, 23001 dan 23002 cocok`. Jika angka tidak cocok,
bandingkan kedua pembaca protokol dahulu, kemudian konstanta penangan
dan tipe argumen deserialisasi.

Jika salinan B11 tersedia, saya juga menjalankan:

```powershell
$p = '.opencode/evidence/27374523/startup-01.log'
if ((Get-FileHash $p).Hash -ne '028c11362da442852cc6722aa37f85c70f8002f622958b47fee601047a5514ed') { throw 'B11' }
(Select-String -Path $p -Pattern 'WeekDungeon').Count
```

Hasil saya `0` baris. Pencarian hanya mencakup nama tersebut di satu
log. B11 tidak memberikan pembanding transaksi ini.

## 7. Batas kesimpulan

Saya belum menyaksikan satu urutan dari tindakan pemain sampai hasil,
isi pesan, perubahan saldo, pemberian hadiah atau penanganan pengulangan.
Saya belum menetapkan kontrak jaringan dari struktur objek ini. U01
tetap terbuka dan belum ada bukti baru yang mengharuskan Arisu.
