# K-08 · Pemeriksaan riwayat preset

**Keputusan desain lokal · 17 Desember 2026.** Saya memeriksa satu
berkas JSON setiap kali agar tidak menggabungkan profil. [A50–A51](../25-nomor-dan-preset.md)
dan [A52–A53, B19](../26-riwayat-preset.md) membatasi arti hasil.
DLL Steam `3557620` build `27374523` dan tiga berkas lokal adalah
pembanding terpisah. Asal build berkas belum diketahui.

## Pemicu dan urutan

Jalankan `kei-preset.exe <berkas>` pada satu berkas biasa yang selesai
ditulis, sintetis atau dari profil. Batas Kei 64 KiB termasuk BOM
UTF-8 opsional. Baca satu dokumen JSON UTF-8. Tolak nama duplikat
setelah penguraian, field asing dan tipe yang tidak sesuai. Urutan
anggota bebas, huruf besar/kecil harus cocok. Tidak ada akses jaringan,
tabel instalasi, penulisan ke profil atau pengambilan data akun lain.

1. Minta objek `RecentPresets` di akar, berisi tepat `Base` dan
   `Extension`. Masing-masing berisi objek `EchelonPresetDBs`. Jika
   ada `N` pasangan, kunci teksnya tepat desimal `0` sampai `N−1`
   tanpa tanda atau nol awal. `N` boleh nol dan berbeda antargrup.
2. Nilai `null` berarti posisi kosong. Nilai lain harus objek berikut.
   Bilangan bulat harus token angka JSON tanpa pecahan atau eksponen.
   Tipe angka bertanda. Syarat ini milik pemeriksa, bukan layanan.

| Field objek | Bentuk |
|---|---|
| `GroupIndex`, `Index`, `ExtensionType` | `Int32` |
| `Label` | Teks |
| `LeaderUniqueId`, `TSSInteractionUniqueId` | `Int64` |
| `StrikerUniqueIds`, `SpecialUniqueIds`, `MulliganUniqueIds` | Larik `Int64` |
| `CombatStyleIndex` | Larik `Int32` |
| `ApcUniqueIds` | Satu-satunya field opsional: absen, `null` atau larik `Int64` |

3. Hitung posisi, kosong, terisi dan tiga keadaan APC pada objek.
   Hitung satu `berbeda` per objek bila `ExtensionType` atau panjang
   Striker/Special/gaya berbeda dari B19: Base `0; 4/2/6`, Extension
   `1; 6/4/10`. Gunakan kelompok luar sebagai acuan. Jangan mengisi
   nol, memeriksa kepemilikan atau menilai kelayakan tim.
4. Setelah kedua kelompok lolos, keluarkan hanya dua baris agregat
   sesuai contoh. Status 0 termasuk selisih bentuk terukur. Status 2
   jika argumen salah; 1 jika pembacaan, validasi atau keluaran gagal.
   Galat masukan tidak boleh menghasilkan ringkasan sebagian. Hanya
   jenis galat atau petunjuk tetap, tanpa jalur, label, isi atau ID.

## Contoh sintetis dan syarat lulus

```json
{"RecentPresets":{"Base":{"EchelonPresetDBs":{"0":null}},"Extension":{"EchelonPresetDBs":{}}}}
```

```text
Base: posisi=1, kosong=1, terisi=0, apc-absen=0, apc-null=0, apc-larik=0, berbeda=0
Extension: posisi=0, kosong=0, terisi=0, apc-absen=0, apc-null=0, apc-larik=0, berbeda=0
```

Bandingkan dengan [Python](../lampiran.md#riwayat-preset-lokal) pada
berkas yang sama. Untuk B19 harapkan 11 terisi, 19 kosong, satu APC
absen, sepuluh `null` dan nol selisih. SHA-256 masukan harus tetap.
Uji sintetis harus mencakup larik APC, perbedaan ganda pada satu
objek, kunci hilang dan duplikat, tipe dan batas angka, kegagalan
di kelompok kedua, ukuran berlebih dan kerahasiaan kedua saluran.
