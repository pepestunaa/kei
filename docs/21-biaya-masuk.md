# 21 · Riwayat, jadwal dan biaya masuk WeekDungeon

## 1. Pertanyaan dan hasil

**`CanPlayStage` dan jendela masuk tidak memakai pemeriksaan biaya
yang sama.** Pada jalur `CanPlayStage` saya menemukan perbandingan
AP lalu tiket dengan biaya masing-masing. Pada jendela masuk saya
menemukan perbandingan AP dengan jumlah pada satu entri, tetapi untuk
mata uang lain cabang itu hanya menguji apakah saldo positif. Saya
belum melihat keputusan server atau pemotongan saldo.

## 2. Kondisi awal

Saya melanjutkan [A34–A36](20-saldo-ap.md) dari `5e6fcae` di
`D:\coding\Kei`. Windows x64, Steam `3557620` build `27374523`,
PowerShell 5.1, Python 3.12.10, `pefile` 2024.8.26, Capstone 5.0.7.
Saya memakai DLL [P3](temuan.md#rea) dan metadata IL2CPP 31 yang
[hashnya cocok](bukti/27374523.sha256). Alamat adalah RVA.

## 3. Pekerjaan yang dilakukan

1. Saya mengikuti pemanggil `MXAccount.GetCurrentCurrency` 8313 dengan
   argumen 5. Di `WeekDungeonTask.IsCostAvailable` 21466 ada pemanggilan
   kedua dengan argumen hasil pemetaan jenis tahap.
2. Saya mencari asal biaya dari `TryGetEnterCost` ke penulis
   `enterCostTables`, lalu memeriksa cara memakainya pada 21466.
3. Saya mencari pemanggil langsung `CanPlayStage` 21463 dan `IsStageOpen`
   21464 dengan [batas pencarian bab 19](19-sinkronisasi-akun.md#3-pekerjaan-yang-dilakukan).
   Saya mendapat dua lokasi untuk 21464 dan tidak mendapat lokasi
   untuk 21463. Saya memeriksa sendiri jalur UI yang ditemukan.

## 4. Dari bukti ke kode

### A37 · Kapan tahap dinyatakan terbuka?

**Diamati pada artefak.** `CanPlayStage(stageId)` meminta definisi
lewat 116982. Bila ditemukan, metode ini menguji `IsStageOpen` 21465
di `0x23302c9`. Hanya hasil benar yang menuju 21466 di `0x23302e4`.

| Pemeriksaan di 21465 | Cabang yang saya ikuti |
|---|---|
| `PrevStageId` → 116982 | Bila definisi tahap sebelumnya ditemukan, ID-nya harus ada di `histories` (`+0x10`). `ContainsKey` salah menuju hasil nol. Bila definisi sebelumnya tidak ditemukan, `0x2330428` langsung menuju pemeriksaan waktu. |
| Waktu dari 21498 → `GetWeekDay` 91362 | Ada `ApplyTimeBias` sebelum `DateTime.get_DayOfWeek`. Saya tidak memakai hari kalender komputer sebagai pengganti. |
| `GetOpenWeekDungeonTypes` 116987 | Iterator 117004 mencari `WeekDay` di `openScheduleExcelTables` (`+0x40`), lalu membaca `OpenLength` dan `Open` pada `WeekDungeonOpenScheduleExcel`. |
| `Enumerable.Contains` di `0x2330559` | Bila jenis tahap termasuk, hasil benar. Jika tidak, `List<Int64>.Contains` di `0x2330582` menguji ID tahap pada `additionalStages` (`+0x28`). |

Pemeriksaan riwayat mendahului kedua cara lolos jadwal. Pada bagian
itu saya melihat pengujian keberadaan kunci, bukan jumlah bintang.

### A38 · Dari definisi biaya ke dua saldo

`WeekDungeonData.PrepareInitialData` 116977 membaca panjang
`StageEnterCostType`, melewati jenis nol dan memakai indeks yang sama
untuk jenis, ID serta jumlah. Di `0x1bfef77` ketiganya masuk konstruktor
`ParcelInfo` 85112. Di `0x1bff060` ada pembacaan `StageId` sebelum
`Dictionary.Add` pada `enterCostTables` (`+0x50`). Pembaca 116997
memakai field yang sama dengan `TryGetValue`.

`TryGetStageCostAmount` 84855 memanggil 116997 lalu
`ParcelService.TryGetCostAmount` 84672. Yang terakhir mengawali
keluaran dengan nol, memanggil `ParcelToCurrency` 84671 dan memiliki
jalur yang menambah nilai ketika kunci cocok. Ada jalur gagal sebelum
iterasi. Saya tidak menyamakan hasil gagal dengan harga nol.

| `WeekDungeonType` | `GetCurrencyTypeForWeekDungeonType` 116978 |
|---|---|
| 1, 2, 3, 6, 7 (`ChaserA`–`ChaserE`) | 22 `ChaserTotalTicket` |
| 4 `FindGift` | 10 `WeekDungeonFindGiftTicket` |
| 5 `Blood` | 11 `WeekDungeonBloodTicket` |
| Di luar pilihan ini | 0, ditolak lebih awal oleh 21466 |

Contoh: untuk `FindGift`, bit `4 − 1` pada `0x67` tidak menyala.
Perbandingan di `0x1c00066` memilih `0xa`, yaitu tiket 10.
`IsCostAvailable` menyimpan hasil ini di `edi`. Ia meminta biaya
untuk **kunci 5** dan membaca saldo lewat 8313. Jika lebih kecil,
`0x233071c` menuju hasil salah. Jika cukup, ia mengulangi pencarian
biaya dan saldo untuk **kunci 10**. `setge` di `0x2330777` menerima
nilai yang sama atau lebih tinggi. Kedua pencarian biaya harus berhasil.

### A39 · Pemakai lain pada jendela masuk

`UIWeekDungeonStageUnit.OnClickEnter` 58863 dan
`UIWeekDungeonEnterPopup.EnterWeekDungeon` 58666 memanggil 21464,
yang meneruskan definisi ke 21465. Pada 58666, sebelum pemeriksaan
tersebut, ada jalur membaca daftar biaya dengan 116997. Untuk setiap
entri yang sampai ke `0xd5a382`, `MXAccount.GetCurrentAssetCount`
8333 meneruskan pasangan jenis dan ID ke 8334.

Untuk `ParcelType.Currency` (2), 8334 membaca salinan saldo. ID 5
melewati penanganan khusus ID 2–4 dan diteruskan ke 84930. Kembali
di 58666, `0xd5a3ea` membandingkan saldo AP dengan `Amount` (`+0x20`).
Cabang kurang mengarah ke `OpenApPopup` di `0xd5a661`. Untuk mata
uang selain AP, `0xd5a400` menguji saldo terhadap nol. Perilaku ini
tidak memberi tahu saya apakah biaya tiket pada data asli selalu satu.

## 5. Kesalahan dan koreksi

Pencarian batas fungsi 116978 di direktori pengecualian gagal. Saya
memakai alamat awal dari tabel metode dan berhenti di `ret` pertama
`0x1c00071`. Menebak alur tombol dari nama `CanPlayStage` juga akan
melewatkan perbedaan pada A39. Nilai 5 pada jenis tahap berarti
`Blood`, sedangkan 5 pada jenis mata uang berarti AP.

## 6. Verifikasi dan cara mengulang

Sesudah [memeriksa build](01-identifikasi-klien.md), jalankan
[pemeriksa DLL](lampiran.md#pembaca-katalog-windows). Hasil aktual:

```text
riwayat, jadwal, biaya AP dan tiket cocok
```

Pemeriksa menguji tipe kamus, tujuan cabang, masker pemilihan tiket
dan perbandingan pada dua jalur. Untuk memeriksa beda syarat, bandingkan
`setge` setelah `cmp` pada 21466 dengan `jg` setelah `test` pada 58666.

## 7. Batas kesimpulan

Saya belum mengamati pemanggil aktual 21463, jadwal dan harga satu
baris tertentu, saldo pembanding atau keputusan mulai. Pemeriksaan
lokal ini belum menjadi kontrak penerimaan misi, hasil atau hadiah.
