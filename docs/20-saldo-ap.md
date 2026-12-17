# 20 · Saldo AP, jam klien dan batas pengisian

## 1. Pertanyaan dan hasil

**Pembaca AP bisa menghasilkan nilai berbeda dari saldo di cache.**
Saya mengikuti kunci 5 (`ActionPoint`, disingkat AP) dari data akun
ke salinan saldo pada satu waktu. Klien mempunyai jalur untuk menghitung
pengisian berdasarkan waktu, level akun dan definisi mata uang. Jika
tidak ada kunci 5 dalam kamus hasil yang sah, pembacanya memberi nol.
Hal ini belum menentukan saldo atau biaya yang disahkan server.

## 2. Kondisi awal

Saya melanjutkan [A33](19-sinkronisasi-akun.md) dari `fc8493f` di
`D:\coding\Kei`, Windows x64, Steam `3557620` build `27374523`.
`GameAssembly.dll` dan metadata IL2CPP 31 cocok dengan [acuan](bukti/27374523.sha256).
Saya memakai PowerShell 5.1, Python 3.12.10, `pefile` 2024.8.26 dan
Capstone 5.0.7 pada artefak [P3](temuan.md#rea). Alamat adalah RVA.

## 3. Pekerjaan yang dilakukan

1. Saya memeriksa tipe kunci kamus dan nilai enum, lalu membandingkan
   pembaca bernama `get_ActionPoint` dengan cabang pembaca umum. Ini
   memisahkan nilai kunci dari urutan field di metadata.
2. Saya mengikuti `MXAccount.GetCurrentCurrency` 8313 ke pembentukan
   `CurrencySnapshot`, yaitu salinan keadaan pada waktu tertentu.
   Saya memeriksa apa yang terjadi ketika jam belum tersinkron.
3. Saya mengikuti argumen pada pemanggil `CurrentValueWithAutoCharge`,
   lalu memeriksa percabangan di dalamnya. Saya tidak menemukan teks
   `accountlevel` atau `currency` lewat pencarian byte ASCII tanpa
   membedakan kapital pada `TableCatalog.bytes`. Pemeriksaan tersebut
   tidak menjangkau isi basis data atau anggota ZIP.

## 4. Dari bukti ke kode

### A34 · Dua cara membaca kunci 5

**Diamati pada artefak.** `CurrencyTypes` 10436 memiliki field
46840 `ActionPoint`, nilai positif tersimpan `0a` → 5. Pembaca khusus
84903 memakai 5 pada `ContainsKey` dan `get_Item`. Jalur umum 8313
memanggil 8311, lalu meneruskan jenis mata uang ke `CurrencySnapshot.GetValue`
84930 dan `CurrencyValue.GetValue` 85025.

Di `0x118ac75` kode mengurangi kunci dengan satu. Entri keempat
(mulai nol) di tabel `0xb0ae3f4` menunjuk `0x118aec8`. Saya menemukan
rujukan 594453 dan 594457, keduanya untuk `Dictionary<CurrencyTypes,Int64>`,
dengan kunci 5. Bila `ContainsKey` salah, `0x118af10` menuju
`0x118b8f0` yang menghasilkan nol. Kamus yang tidak ada sama sekali
mengikuti cabang lain. Saya tidak menyamakan kedua keadaan itu.

### A35 · Dari mana waktunya?

| Sumber | Jalur yang saya temukan |
|---|---|
| `ClientTimeWatch.get_CurrentTime` 21498 | Bila `lastSyncedServerTimeInTick` (`+0x20`) nol, ambil `DateTime.Now.Ticks`. Bila tidak, tambahkan `elapsedSinceLastSync` (`+0x38`) dan `roundTripOffsetTicks` (`+0x28`) ke nilai itu. Keduanya menuju pembentukan `DateTime` di `0x232fcd8`. |
| `Update` 21500 | Jika `+0x20` tidak nol, `Time.unscaledDeltaTime` dikalikan 10.000.000, diubah menjadi bilangan bulat dan ditambahkan ke `+0x38`. Satu tick mewakili 100 nanodetik. |
| 21502, 21503 dan 21504 | Ketiganya menulis `+0x20`. Saya belum mengamati penulis mana yang terakhir aktif pada sesi tertentu. |
| `MXAccount` 8311 | `0x199b238` memanggil 21498. `0x199b24b` meneruskan `DBCache` dan hasil waktu ke 84224. Konstruktor 84926 menyimpan keduanya, lalu meminta perhitungan 84226. |

Argumen bernama `serverTime` dengan demikian bisa berasal dari jam
lokal. Nama parameter saja tidak membuktikan penerimaan pesan waktu.

### A36 · Mengikuti satu nilai hingga batasnya

`AccountCurrencyDB` 13407 memiliki `AccountLevel` dan
`AcademyLocationRankSum` bertipe `Int64`, `CurrencyDict` dengan nilai
`Int64` serta `UpdateTimeDict` dengan nilai `DateTime`. Kedua kamus
memakai kunci `CurrencyTypes`.

| Titik | Arti untuk kunci 5 |
|---|---|
| `GetMaxChargeAndRefill` 84227 | Jalur berhasil `AccountExpInfoData.TryGetValue` menyediakan baris untuk `AccountLevelExcel.get_APAutoChargeMax`. `0x11587de` memilih 5, lalu menambahkan hasil ke kamus batas. Pemeriksaan `ContainsKey` di jalur berikutnya dapat melewati pembacaan `ChargeLimit` umum. |
| `GetCurrentCurrencyValues` 84226 | Mengiterasi `CurrencyDict` dan menyimpan pasangan ke kamus kerja setelah penyaringan. Masker `0x40000011` tidak menyingkirkan bit 5. Ada syarat lain sebelum pencarian definisi mata uang 113770. |
| `0x1158173` sampai `0x11581d6` | Mencari batas, saldo kerja dan waktu pembaruan untuk jenis yang sama. Jika saldo atau waktu tidak ditemukan pada cabang ini, kontrol kembali ke iterasi berikutnya. Jika batas tidak ditemukan, ada cabang lain di `0x115824e`. |
| `0x1158230` | 84221 menerima saldo, waktu pembaruan, waktu saat ini, `AutoChargeMsc`, `AutoChargeAmount`, batas pengisian dan `OverChargeLimit`. Hasil kembali ke kamus kerja di `0x1158249`. |
| `0x118a6a5` | Konstruktor 85022 menerima kamus hasil. Objek `CurrencyValue` menjadi field `+0x18` pada salinan yang dibaca A34. |

Saya membedakan dua batas. Pada cabang saldo sudah mencapai atau
melebihi `autoChargeLimit`, 84221 mengembalikan saldo lama jika
`maxLimit` nol, atau `Math.Min` antara saldo lama dan `maxLimit`.
Pada cabang saldo lebih rendah, interval tidak positif mengembalikan
saldo lama. Jalur interval positif memiliki pembagian bulat dengan
`autoChargeAmount`, pembentukan durasi ditambah satu hari, pembatasan
selisih waktu, lalu pembagian milidetik dan pemotongan menuju nol.
Sesudah perkalian dan penambahan ada dua pemanggilan `Math.Min`
bersyarat. Saya belum menguji kasus jumlah pengisian nol, waktu mundur
atau luapan. Ada pula jalur pengisian harian di 84226.

## 5. Kesalahan dan koreksi

Menelusuri pemanggil 84903 saja membawa saya ke `CheckNegativeAsset`
84932. Pemeriksaan biaya memakai 8313 dan tabel lompatan. Saya
mencocokkan rujukan generik serta kunci pada kedua pembaca. Saya
juga semula mencari definisi biaya lewat nama anggota arsip. Hasil
negatif pada katalog tidak meniadakan pembaca yang ditemukan di DLL.

## 6. Verifikasi dan cara mengulang

Setelah [memastikan build](01-identifikasi-klien.md), jalankan blok
[pemeriksa instruksi](lampiran.md#pembaca-katalog-windows). Hasil
aktual untuk A34–A36:

```text
AP 5, waktu dan batas cocok
```

Jika pemeriksaan tabel lompatan gagal, periksa instruksi pengurangan
sebelum indeks. Jika tipe tidak cocok, periksa argumen kedua setiap
kamus: waktu dan jumlah mempunyai ukuran penyimpanan yang sama.

## 7. Batas kesimpulan

Saya belum memiliki baris level dan mata uang, saldo awal, waktu
pembaruan serta hasil pengisian yang dapat dibandingkan bersama.
Saya belum menetapkan rumus server atau interval tetap. Tidak ada
pengamatan perubahan akun, eksekusi klien atau transaksi baru.
