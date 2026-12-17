# 19 · Dua jalur ke cache mata uang

## 1. Pertanyaan dan hasil

**Klien punya dua jalur statis untuk mengganti data mata uang akun.**
Saya mengikuti `AccountLoginSyncResponse` dan `ParcelResultDB` sampai
penulisan `AccountCurrencyInfo.DBCache`. Jika argumen data kosong
(`null`), metode itu melewati penulisan. Jadi saya tidak bisa menyimpulkan
bahwa saldo menjadi nol ketika satu bagian balasan tidak ada.

## 2. Kondisi awal

Saya berangkat dari `6fc3279` di `D:\coding\Kei`. App ID `3557620`,
build `27374523`, Windows x64. [19 hash](bukti/27374523.sha256) cocok,
termasuk `GameAssembly.dll` dan `global-metadata.dat` versi 31. Saya
memakai PowerShell 5.1, Python 3.12.10, `pefile` 2024.8.26 dan Capstone
5.0.7. REA 6.7.0 tidak memiliki target terbuka. Saya memakai kembali
[P3](temuan.md#rea) dan pembaca lokal karena [batas waktu Ghidra](01-identifikasi-klien.md).
Semua alamat di bawah adalah RVA, relatif terhadap awal citra DLL.

## 3. Pekerjaan yang dilakukan

1. Saya berangkat dari pembacaan `MXAccount.CurrencyInfo` dan mencari
   pemanggil langsung `SyncCurrency` 8075. Saya memeriksa tujuan `call`
   dan `jmp` relatif di bagian kode PE, lalu mencocokkan batas instruksi
   dari awal fungsi yang tercatat pada direktori pengecualian Windows.
   Saya memilih dua pemanggil dari 23 lokasi yang ditemukan. Cakupan
   ini melewatkan panggilan tidak langsung dan fungsi tanpa batas itu.
2. Saya mengikuti tipe masukan ke arah sebaliknya, dari penangan balasan
   ke pengirim. Untuk memeriksa subkelas yang bisa membentuk permintaan,
   saya mengikuti rujukan generik `CreateTask` sampai antrean `LoginTask`.
3. Saya membandingkan konstanta yang ditambahkan ke daftar permintaan
   dengan hasil `get_Protocol` pada setiap tipe balasan yang terkandung
   di `AccountLoginSyncResponse`. Ini membandingkan dua bagian kode
   yang berbeda tanpa mencocokkan nama berdasarkan kemiripan.

## 4. Dari bukti ke kode

### A31 · Daftar permintaan

**Diamati pada artefak.** `LoginTask.<co_RelayPacketsProcess>d__50.MoveNext`
20775 memiliki rujukan 627357 di `0x230b5eb`. Metode 71535
`NetworkTaskManager.CreateTask` memakai argumen kelas 2009
`AccountLoginSyncNoPartNetworkTask`. Di `0x230b60a` hasilnya menjadi
argumen untuk panggilan dengan rujukan `Queue<SessionTask>.Enqueue`.
Ini belum menunjukkan kapan antrean diambil.

Kelas 2009 mewarisi 2011. Slot 8 memilih `get_SyncProtocols` 12986.
Saya menghitung 28 angka berbeda pada penambahan langsung ke
`List<Protocol>` dan urutan yang sama pada cabang saat kapasitas
tidak cukup. Contoh kedua: `0x3eb` di `0x21d8993` dan `0x21d89af`
berarti 1003. Di metadata, field 56401 `Account_CurrencySync`
memuat `87 d6`: setelah melepas penanda panjang dua byte, `0x07d6`
dibagi dua untuk nilai positif, menghasilkan 1003.

| Nilai | Sumber permintaan | Pembanding di balasan |
|---:|---|---|
| 1019 | `AccountLoginSyncRequest.get_Protocol` 77082 | `AccountLoginSyncResponse.get_Protocol` 77096 |
| 1003 | Urutan 2 dalam daftar 12986 | Field 56258, tipe 12088, pembaca 76850 |
| 2000 | Urutan 3 | Field 56259, tipe 12336, pembaca 78441 |
| 4000 | Tidak ada dalam 28 nilai itu | Field 56262, tipe 12725 `ItemListResponse`, pembaca 80973 |

Semua 28 angka punya pasangan di 29 tipe balasan, field 56257–56285.
Tipe luar memiliki 36 field seluruhnya. Keberadaan field tambahan
tidak menetapkan isinya atau kewajiban mengirimnya.

### A32 · Dari pengirim ke penangan balasan

`ProcessSession` 12991 membentuk iterator 2010. Pada keadaan 0,
`MoveNext` 12996 membuat objek permintaan di `0x21db45a`. Hasil slot 8
masuk `SyncProtocols` (`+0x40`). Hasil `Enum.ToString` masuk
`SkillCutInOption` (`+0x48`). Di `0x21db504`, `NetworkSender.SendRequest`
71757 menerima objek dan dua penangan: 12990 untuk balasan dan 12988
untuk galat. Iterator menunggu `SessionFinished` (`+0x30`) melalui
12992 dan `WaitUntil`, lalu memiliki jalur ke `Finish` 71531.
Saya belum menghubungkan penulis tanda selesai dengan hasil transaksi.

`HandleMessage` 12990 meneruskan argumen teks ke `ParseReceivedString`
71762. Tipe hasilnya `Tuple<Protocol,String>`. Kode membandingkan
anggota pertama dengan 1019. Jika berbeda, jalur di `0x21d9432`
memanggil slot 7 (`HandleWebAPIError` pada tipe 2011) lalu mengembalikan
nol. Jika sama, anggota kedua diteruskan ke `SessionTask.Deserialize`
71580 dengan tipe 12122. Saya belum mengamati bentuk pesan di jaringan.

### A33 · Dua jalur penulisan

| Asal | Jalur pada artefak |
|---|---|
| `HandleMessage` | Hasil deserialisasi `+0x68` → `AccountCurrencySyncResponse`. Jika kosong, `0x21d955b` melompat ke `0x21d9679`. Jika ada, `+0x58` memberi `AccountCurrencyDB` untuk 8075 di `0x21d95e7`. |
| `MXAccount.SyncParcelResultDB` 8316 | `resultDB` → `+0x20`, field 60287 bertipe 13407 yang sama → 8075 di `0x199ca09`. |
| `SyncCurrency` 8075 | `0x1993f5d` menguji argumen. Bila tidak kosong, `0x1993f62` menyimpan rujukan di `+0x10` sebelum pengujian `triggerUpdateMessage`. |
| Pembacaan berikutnya | `MXAccount.get_CurrentCurrencySnapshot` 8311 mengambil `CurrencyInfo` di `+0x68` lalu `DBCache` di `+0x10`. |

`+0x68` pada akun dan `+0x68` pada balasan luar adalah field berbeda.
Saya melacak tipe objek sebelum menggunakan offset.

## 5. Kesalahan dan koreksi

- Mencari `get_SyncProtocols` 12989 sebagai fungsi langsung gagal.
  Deklarasinya abstrak. Saya mengikuti slot 8 pada subkelas 2009.
- Dua daftar argumen generik memberi angka 2009. Pada 6856 jenisnya
  `0x13` (parameter generik), pada 34869 `0x12` (kelas). Saya memakai
  yang kedua. Rujukan 628540 untuk deserialisasi juga tidak muncul
  sebagai badan tersendiri. Baris 560234 menunjuk kode bersama untuk
  `Object`, sementara rujukan di pemanggil menentukan tipe 12122.
- Membaca tipe hasil 71762 sebagai indeks kelas biasa melampaui metadata.
  Jenis `0x15` menunjuk deskripsi tipe generik. Saya mengikuti argumennya.

## 6. Verifikasi dan cara mengulang

Sesudah [verifikasi build](01-identifikasi-klien.md), jalankan blok
[pemeriksa DLL](lampiran.md#pembaca-katalog-windows) di PowerShell
tanpa opsi optimasi Python agar `assert` aktif. Hasil aktual A31–A33:

```text
NoPart 28 tipe balasan 29 tambahan 4000
pengirim, dua jalur ke cache dan pembaca cocok
```

Jika perbandingan himpunan gagal, periksa lebih dahulu tipe konkret
di antrean, lalu urutan konstanta dan nilai pembaca tiap tipe.

## 7. Batas kesimpulan

Saya belum mengamati satu transaksi yang menghubungkan antrean,
permintaan, balasan dan pembaruan saldo. Cabang `null` pada objek
tidak menjelaskan perlakuan deserialisasi terhadap field yang hilang.
Saya belum menetapkan kontrak jaringan. Alur sinkronisasi akun ini
berbeda dari pencarian informasi server pada U01. Belum ada bukti
baru yang mengharuskan Arisu.
