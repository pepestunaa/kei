# 25 · Nomor tim dan ID dalam preset

## 1. Pertanyaan dan hasil

**Ketujuh jenis WeekDungeon memilih pembaca batas nomor yang sama.**
Saya belum memperoleh nilai batas itu. Saat membentuk preset, klien
mengubah ID server anggota Main menjadi `StrikerUniqueIds` dan anggota
Support menjadi `SpecialUniqueIds`. Preset dapat menyimpan nol baik
untuk posisi kosong maupun untuk karakter yang tidak ditemukan.

## 2. Kondisi awal

Saya melanjutkan dari `c3be319` di `D:\coding\Kei`, Windows x64.
Steam `3557620`, build dan target `27374523`, manifest
`3683023932222267880` dan [19 SHA-256](bukti/27374523.sha256) cocok.
Saya memakai DLL [P3](temuan.md#rea), metadata IL2CPP 31, PowerShell
5.1, Python 3.12.10, `pefile` 2024.8.26 dan Capstone 5.0.7.
Alamat adalah RVA dalam `GameAssembly.dll`.

## 3. Pekerjaan yang dilakukan

1. Dari jendela masuk [A39](21-biaya-masuk.md), saya baca tabel
   hasil pemilihan jenis. Secara terpisah saya uraikan tabel lompatan
   pada `IsEchelonNumberValid` dan cocokkan kedua himpunan angka.
2. Saya membandingkan `EchelonObject` [A48](24-formasi.md) dengan
   keluaran `ToPresetDB`. Saya periksa asal ID, kondisi gagal mencari,
   posisi tujuan dan ekstensi yang diberikan pemanggil.
3. Saya mencari `call` dan `jmp` relatif langsung di bagian DLL yang
   dapat dieksekusi. Saya pertahankan lokasi yang berada dalam rentang
   fungsi terpetakan dan cocok dengan instruksi hasil pembacaan ulang.

## 4. Dari bukti ke kode

### A49 · Dua cara memakai jenis tim

**Diamati pada artefak.** Pada 58666, pembaca `WeekDungeonType`
143140 mendahului 116980 → 117026. Nilai 1–7 dikurangi satu untuk
membaca tabel di `0xb0b8598`. Di `0xd5a27b`, hasilnya diteruskan ke
`GetFromByEchelonType` 58668.

| Jenis masukan | ChaserA | ChaserB | ChaserC | FindGift | Blood | ChaserD | ChaserE |
|---|---:|---:|---:|---:|---:|---:|---:|
| `WeekDungeonType` | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
| `EchelonType` | 5 | 8 | 9 | 10 | 7 | 33 | 34 |

Pada metode **terpisah** 84253, `EchelonType − 1` memilih satu dari
34 sel di `0xb0ae020`. Isinya selisih bertanda relatif terhadap awal
tabel. Contoh: `Blood` memberi jenis tim 7. Sel indeks 6 menunjuk
`0x115be34`, sama seperti enam hasil lainnya. Cabang ini mengambil
`EchelonNumber` (`+0x20`), lalu `StrategyData` 113682 dan
`DefaultEchelonCount` 64838. `cmp` dan `setle` di `0x115bfab` dan
`0x115bfae` menguji nomor **≤** batas secara bertanda.

Saya menemukan sembilan pembaca batas. Jenis 28–32 memakai
`TacticalRelayEchelonCount` 64866. Jenis 27 menuju jalur yang
membentuk `NotImplementedException`. Pada [A47](24-formasi.md),
ketujuh hasil WeekDungeon memilih satu objek awal per ekstensi.
Jenis 18 juga menuju 64838, tetapi bit 15 pada masker pertama
`0xc0700ef7` tidak menyala untuk jenis itu.

### A50 · Posisi yang sama, nilai berbeda

`ToPresetDB` 12453 meneruskan `extensionType` ke konstruktor 87029.
Pada `EchelonPresetDB`, `+0x58` memilih panjang 4 dan 2 untuk Base,
6 dan 4 untuk Extension. Saya mengikuti dua pengulangan:

| Sumber `EchelonObject` | Pencarian 8346 | Tujuan `EchelonPresetDB` pada indeks yang sama |
|---|---|---|
| `MainServerId` (`+0x30`) | `0x21b9fb4` | `StrikerUniqueIds` (`+0x30`), tulis `0x21b9fe6` |
| `SupportServerId` (`+0x38`) | `0x21ba154` | `SpecialUniqueIds` (`+0x38`), tulis `0x21ba18a` |

Untuk ID nonnol, `FindCharacterOrAssistCharacter` 8346 mencari
`serverId` di inventaris karakter 8253, lalu dapat mencoba bantuan
klan 9332 dan sistem 12499. Jika ditemukan, pembaca `+0x18` dan
24515 menghasilkan `UniqueId` [A44](23-inventaris-student.md).
Untuk ID nol atau hasil pencarian `null`, jalur penulisan nol
mempertahankan posisi. Kesamaan offset dalam dua objek berbeda
tidak berarti nilai cukup disalin.

### A51 · Gaya, APC dan pemakai hasil

Jika tersedia, `CombatStyleIndex` dari DB (`+0x68`) disalin ke
larik preset (`+0x48`). Ada pula jalur penulisan `get_StyleIndex`
6121: Main memakai indeksnya sendiri, Support menambahkan panjang
Striker dari 87025. Untuk Base, posisi Support pertama dengan
indeks 0 mengarah ke indeks gaya 4 jika cabang penulisan tercapai.
Untuk APC, `0x21ba231` membaca daftar pada DB (`+0x48`), lalu
ada jalur pencarian 8346 dan penambahan `UniqueId` ke `ApcUniqueIds`.

Saya menemukan dua panggilan langsung 12453: `0x21b8b87` dalam
fungsi pembantu `ApplyGroupRoutine` dan `0x1fddbb0` dalam
`SaveRecentBattleEchelon` 144675. Yang kedua memberikan grup −1
dan ekstensi dari DB. Hasil menuju `CheckSamePresetDB` 144670.
Jika hasil pemeriksaan −1, kode membaca
`FormationPresetRecentNumberOfEchelon` 63677. Kamus riwayat
menyimpan preset baru pada kunci **0**.

## 5. Kesalahan dan koreksi

Saya tidak menemukan panggilan langsung 84253 dalam cakupan langkah
ketiga. Menghubungkan 58666 langsung ke 84253 akan melampaui bukti.
Sebaliknya, pencarian untuk `Sync` 12338 menambah satu jalur selain
12990 dari [A46](24-formasi.md): `EchelonListNetworkTask.HandleMessage`
15268 memakai 5000, `Deserialize<EchelonListResponse>` dan memanggil
12338 di `0x222fc6b`. Saya belum mengamati jalur yang dipakai saat bermain.

## 6. Verifikasi dan cara mengulang

Setelah [mencocokkan build](01-identifikasi-klien.md), jalankan
[pemeriksa DLL](lampiran.md#pembaca-katalog-windows). Hasil saya
`7 jenis WeekDungeon, 34 entri tabel nomor tim dan ID preset cocok`.
Jika hasil meleset, periksa dahulu perbedaan antara angka jenis
dan selisih alamat bertanda. Dengan `$p` dari [bab 22](22-balasan-weekdungeon.md#6-verifikasi-dan-cara-mengulang),
hasil pencarian B11 berikut nol baris:

```powershell
(Select-String -Path $p -Pattern 'IsEchelonNumberValid|ToPresetDB|EchelonPresetDB|ConstStrategyExcel').Count
```

## 7. Batas kesimpulan

Pemetaan Main/Support ke Striker/Special berlaku untuk konversi
ini. Saya belum membuktikan aturan penempatan dari `SquadType`,
nilai tabel batas, pemanggilan pemeriksa nomor oleh server, atau
keberhasilan menyimpan formasi. Berkas riwayat di profil dapat
menjadi pembanding bentuk lokal tanpa menyimpulkan asal transaksinya.
