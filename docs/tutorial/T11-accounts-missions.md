# T11 · Akun dan misi: dari mana angka di layar berasal?

Di papan percetakan tertulis **1**. Lampu “ada kertas” menyala, lampu
“cukup untuk tiga lembar” padam. Keduanya benar. Saya memakai papan ini
untuk belajar membaca dua cabang program yang tampaknya menjawab
pertanyaan yang sama.

## Tujuan dan bekal membaca

Sesudah praktik, kamu bisa mengikuti satu angka dari penulis ke pembaca,
memilih masukan yang membedakan dua dugaan, lalu menunjukkan di mana
bukti berhenti. Hasil akhirnya berupa program kecil dan empat catatan
penelitian: jalur login, pembacaan AP, biaya masuk, serta pemakaian balasan.

Bekal: [T01 · fungsi dan tes](README.md#urutan-belajar), [T02 · bukti statis dan
RVA](README.md#urutan-belajar), [T04 · kunci dan nilai opsional](README.md#urutan-belajar) dan
[T06 · absen atau null](README.md#urutan-belajar). Dari [T10](drafts/T10-bundle.md) kita
bawa kebiasaan membandingkan dua sumber secara terpisah.

## Siapkan dua berkas dan satu terminal

Buka Windows PowerShell dari akar proyek. [Pemilih Zig](../../zig.ps1)
memeriksa versi sebelum menjalankan perintah. Jika belum terpasang,
ikuti [persiapan buku](README.md#mulai-di-sini).

```powershell
Set-Location 'D:\coding\Kei'
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 version
$l = Get-Content -Encoding UTF8 docs/lampiran.md
```

Keluaran: `0.17.1`. `$l` menyimpan baris teks untuk dicari nanti.
Di editor, sandingkan [program lengkap](praktik/accounts-missions.zig) dengan
[pemeriksa di lampiran](../lampiran.md#pembaca-katalog-windows).
Semuanya bisa diikuti dengan teks itu dan data yang tertanam di `main`.
Zig menjalankan percobaan; PowerShell hanya mencari baris pemeriksa Python.

## Langkah 1 · Bedakan kertas yang tidak datang dari kolom kosong

**Contoh sintetis.** Papan mencatat lembar putih dan warna, berturut-turut
`[1,8]`. Petugas pagi dan sore boleh menyerahkan kertas baru ke pencatat
yang sama. Jika tak ada kertas, ia mempertahankan papan. Jika ada kertas
dengan kolom putih kosong, ia menyalin kekosongan itu juga.

Ilustrasi Zig dari `record`:

```zig
const Board = [2]?u8;
fn record(old: Board, sheet: ?Board) Board {
    return sheet orelse old;
}
```

`[2]` menetapkan dua tempat. `?u8` berarti satu tempat bisa memuat angka
0–255 atau `null`. Pada `?Board`, tanda tanya membungkus **seluruh**
larik. `orelse` memilih `old` hanya bila pembungkus luar kosong.
Angka nol tetap angka. Tipe kecil ini keputusan saya untuk contoh.

Di `main`, `.{ 1, 8 }` mendapat tipe dari `const initial: Board`. Dua
panggilan `record` sama-sama berangkat dari `initial`. Larik diterima dan
dikembalikan sebagai nilai. Tidak ada rujukan yang mengubah papan asal.

```text
awal [1,8] ── tanpa kertas ───────→ tetap  [1,8]
           └─ kertas [null,8] ────→ kosong [null,8]
```

## Langkah 2 · Potret satu nilai beserta waktunya

*Cache* ialah data yang disimpan untuk dibaca lagi. *Snapshot* ialah
potret pada satu waktu. Dalam latihan, petugas memotret kolom pertama
dan memberi keterangan menit. Ia menampilkan nol bila kolomnya kosong.

Ilustrasi Zig dari `snapshot`:

```zig
fn snapshot(board: Board, minute: u16) struct { white: u8, time: u16 } {
    return .{ .white = board[0] orelse 0, .time = minute };
}
```

`struct` mengelompokkan hasil bernama. Di sini tipenya langsung ditulis
sesudah `)`. `u16` menampung menit yang lebih besar daripada `u8`.
`board[0]` ialah kolom pertama. `.white =` mengisi field; `a.white`
membacanya kembali. Waktu berasal dari argumen, bukan jam komputer.

| Langkah di `main` | Masukan kolom 0 | Hasil | Kolom sesudah dibaca |
|---|---|---|---|
| `a = snapshot(unchanged, 12)` | `1` | putih 1, waktu 12 | `1` |
| `b = snapshot(empty, 13)` | `null` | putih 0, waktu 13 | `null` |
| Pembanding di kertas: `snapshot(.{ 0, 8 }, 13)` | `0` | putih 0, waktu 13 | `0` |

Dua baris terakhir memberi tampilan sama. Kalau hanya menyimpan hasil
`snapshot`, kita kehilangan bukti yang membedakan keduanya. Untuk menguji
pengaruh waktu, pertahankan papan yang sama dan ubah menit saja.

## Langkah 3 · Pisahkan ada, cukup dan tidak dapat dibandingkan

Ilustrasi Zig dari `compare`:

```zig
const required = target orelse return error.MissingTarget;
return .{ .positive = available > 0, .enough = available >= required };
```

Masukan `available: u8` sudah berupa angka. `target: ?u8` boleh hilang.
`!struct` pada tanda tangan fungsi berarti hasilnya dua `bool` (benar
atau salah) **atau** galat. Jika target absen, `return` langsung keluar.
Mengganti `return error.MissingTarget` dengan `0` akan membuat semua
angka `u8` tampak cukup saat target justru tidak diketahui.

Saya pilih pasangan yang memisahkan kedua uji, lalu satu kasus batas:

| `available` | `target` | `positive` | `enough` |
|---:|---:|---|---|
| 1 | 3 | `true` | `false` |
| 3 | 3 | `true` | `true` |
| 0 | 0 | `false` | `true` |

Di `main`, `try compare(a.white, 3)` memberikan hasil pertama ke
`check`, atau meneruskan galat dari `main() !void`. Tidak ada pengurangan
jumlah kertas. Perbandingan dan perubahan data adalah dua operasi berbeda.

## Langkah 4 · Uji penggantian dengan satu kolom yang tidak disentuh

Petugas menerima `[4,null]`. Jika ia mengganti seluruh papan, kolom
warna hilang. Jika ia hanya menyalin koreksi yang terisi, warna tetap 8.
Kolom putih menjadi 4 pada kedua cara. **Kolom kedua** yang perlu kita
amati untuk membedakannya.

Ilustrasi Zig dari `edit`:

```zig
if (mode == .replace) return input;
var result = old;
for (input, 0..) |value, i| {
    if (value) |n| result[i] = n;
}
return result;
```

`Mode = enum { replace, patch }` memberi nama bagi dua pilihan.
`.replace` cukup ditulis pendek karena tipe `mode` sudah diketahui.
Pada `.patch`, `var` membuat salinan lokal yang boleh diubah.
`0..` memberi indeks pendamping untuk setiap kolom. `if (value) |n|`
membuka angka bila ada, termasuk `0`; hanya `null` yang dilewati.

| Putaran koreksi | `value` | `result` |
|---|---|---|
| Sebelum iterasi | — | `[1,8]` |
| `i = 0` | `4` | `[4,8]` |
| `i = 1` | `null` | `[4,8]` |

`main` memanggil `edit` dua kali dengan masukan sama. Keempat fungsi
pembantu hanya mengembalikan nilai. Tak ada alokasi dinamis atau berkas
yang ditulis. `std.debug.print` di `main` menulis ke aliran galat standar
(`stderr`), termasuk ketika berhasil. `{d}` mencetak desimal, `{}`
Boolean, `{?d}` angka opsional atau teks `null`; `\n` mengakhiri baris.

## Jalankan program dan periksa empat tes

Jalankan berkas utuh, bukan cuplikan. `fmt` merapikan kode, `run`
memanggil `main` tanpa argumen, `test` menjalankan blok `test`.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 fmt docs/tutorial/praktik/accounts-missions.zig
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 run docs/tutorial/praktik/accounts-missions.zig
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 test docs/tutorial/praktik/accounts-missions.zig
```

Pada berkas yang sudah rapi, `fmt` diam. Keluaran `run` saya:

```text
putih@12=1 putih@13=0
positif=true cukup=false
warna: ganti=null koreksi=8
```

Keluaran `test`:

```text
1/4 accounts-missions.test.kertas absen berbeda dari kolom kosong...OK
2/4 accounts-missions.test.nilai positif belum tentu cukup dan batas termasuk...OK
3/4 accounts-missions.test.target hilang bukan target nol...OK
4/4 accounts-missions.test.koreksi mempertahankan kolom lain dan menerima nol...OK
All 4 tests passed.
```

Tes ketiga sengaja memanggil `compare(1, null)`. `expectError`
memeriksa **jenis** galat. Tes lulus karena fungsi menolak masukan itu
dengan `error.MissingTarget`; pemeriksaan berikutnya menerima target nol.

## Membaca pemeriksa: bedakan baris kode dari hasil eksekusi

Sekarang kita beralih ke catatan Steam Windows build `27374523`.
Gunakan [lampiran](../lampiran.md#pembaca-katalog-windows) dan
[daftar temuan](../temuan.md). Nomor A menunjuk bukti **diamati pada
artefak**. Yang **diamati saat dijalankan** di praktik ini hanya program
Zig sintetis. Kita membaca ulang syarat pemeriksa yang dipakai peneliti.

Di bagian *Pembaca katalog Windows*, cari `def direct(`. Baca dari
`target =` sampai `assert`: pemeriksa menghitung alamat dari tabel metode,
lalu membandingkannya dengan tujuan instruksi pada RVA yang diberikan.
`assert` adalah syarat yang harus benar ketika pemeriksa dijalankan.
`op` membaca satu instruksi, `operands` mengambil daftar operand (nilai
atau lokasi yang dipakai), `branches` memeriksa jenis dan tujuan lompatan.

Perintah berikut menyaring **teks**. `-match` memilih baris, `^` berarti
awal baris, `\(` mencari kurung literal, dan `\w+` mencocokkan satu atau
lebih karakter kata. Keluaran di tiap bagian adalah baris sumber, bukan
laporan keberhasilan menjalankan pemeriksa DLL.

## Penelitian 19 · Dari daftar login sampai penulis cache

**Percobaan kecil.** Formulir menyediakan kolom A, B, C. Lembar kerja
hanya meminta A dan B. Apakah semua yang diminta bisa ditampung? Ya.
Apakah C pasti diisi? Belum tahu. Bandingkan isi kedua himpunan, lalu
cari siapa yang menulis ke papan. Menghitung kolom saja akan melewatkan
kasus permintaan A dan D.

```powershell
$l -match '^assert set\(requested\)'
$l -match '^direct\(0x\w+,ba,8075\)$'
```

```text
assert set(requested) <= responses.keys() and responses.keys()-set(requested) == {4000}
direct(0x21d95e7,ba,8075)
direct(0x199ca09,ba,8075)
```

1. **A31.** Cari `def constants` lalu `requested[:3]`. Dua cara
   menambahkan angka menghasilkan daftar yang sama. Baca `<=` sebagai
   “himpunan bagian”; `-` menyisakan anggota yang tak ada di sisi kanan.
   Pembandingnya berasal dari `protocol(i)`, yang membaca nilai balik
   `get_Protocol` tiap tipe. Ada 28 angka berbeda dan 29 tipe balasan
   yang diperiksa. `4000` tambahan pada sisi tipe, bukan bukti pengiriman.
2. **A32.** Pisahkan `1003` (mata uang, kedua dalam daftar) dari
   `0x3fb` = `1019` (protokol luar). Ikuti `slot(2009,8)` ke `12986`,
   lalu `SyncProtocols`, `SendRequest` 71757, penangan `12990` dan
   `params(35636) == [12122]`. Slot adalah posisi metode yang dipilih
   menurut tipe penerima. Mencari badan deklarasi abstrak `12989`
   saja akan memutus jejak. Masuk antrean belum berarti tugas berjalan.
3. **A33.** Di atas kedua `direct`, cocokkan tiga `field_type` dengan
   `13407`. Di bawahnya baca `test`, `je`, `mov`: uji rujukan, lompat
   jika nol, atau simpan. Lanjutkan ke `0x199b209` untuk melihat
   pembaca mengambil kembali field `+0x10`.

```text
Login: balasan 12122 +0x68 → bagian mata uang +0x58 ─┐
ParcelResultDB +0x20 ────────────────────────────────┴→ SyncCurrency 8075
                                                        ├─ null → lewati tulis
                                                        └─ ada  → DBCache +0x10
```

**Koreksi.** `+0x68` pada akun menunjuk `CurrencyInfo`, sedangkan pada
balasan luar menunjuk bagian mata uang. Tulis nama pemilik di samping
setiap offset. Seperti `record`, argumen `null` bisa melewati penulisan;
di sini yang disimpan rujukan, bukan salinan larik Zig. [Bab 19](../19-sinkronisasi-akun.md)
memilih dua dari 23 lokasi. Belum diketahui bagaimana field yang absen
di jaringan akan diterjemahkan menjadi objek.

## Penelitian 20 · Uji sumber waktu dan cara membaca AP

**Percobaan kecil.** Bayangkan foto diberi label “jam pusat”. Tutup
sumber waktu pusat, lalu lihat apakah pencetak masih punya jam dinding.
Jika ada dua sumber, label yang sama tidak menentukan asal waktu. Pada
`snapshot`, ubah menit tanpa mengubah `board`: hanya waktu yang berubah.
Sekarang cari apakah pembaca asli juga memakai waktu untuk perhitungan.

```powershell
$l -match '^enum_value\(10436,46840'
```

```text
enum_value(10436,46840,'ActionPoint',5)
```

1. **A34.** AP singkatan `ActionPoint`. `5` adalah kunci, bukan saldo.
   Cari `entry(85025)` dan `tab+read`. `dec` mengurangi satu:
   `5 → indeks 4 → 0x118aec8`. Cocokkan `edx, 5` di dua jalur
   `ContainsKey` dan `get_Item`. Jika kunci hilang dalam kamus hasil
   yang sah, cabang `0x118b8f0` menolkan hasil. Kamus yang tidak ada
   punya cabang lain. Pembaca khusus `84903` saja melewatkan jalur
   umum `8313` yang dipakai pemeriksaan biaya.
2. **A35.** Cari `lastSyncedServerTimeInTick`. Jika nol, jalurnya
   memakai `DateTime.Now.Ticks`; jika ada, ia menambahkan waktu berlalu
   dan koreksi perjalanan pesan. Cari `direct(0x199b238,ba,21498)`:
   waktu diteruskan bersama cache ke pembentukan snapshot. Nama argumen
   `serverTime` tidak cukup untuk memilih salah satu sumber.
3. **A36.** Pada `m = method(84221)`, baca tujuh nama argumen. Bedakan
   `autoChargeLimit` dari `maxLimit`. Untuk saldo yang sudah mencapai
   batas pengisian, `maxLimit` nol mempertahankan saldo; bila tidak nol,
   ada pemilihan nilai terkecil. Telusuri `dictionary(0x1158235,181946)`
   kembali ke nama `set_Item` di A34. Hasil masuk **kamus kerja**.

**Koreksi.** [Bab 20](../20-saldo-ap.md) menunjukkan kemungkinan nilai
baca berbeda dari cache. Menyamakan `Int64` jumlah dengan `DateTime`
karena ukurannya sama akan menukar dua kamus. Periksa `params(2440)`
dan `params(2438)`: tipe nilai keduanya berbeda. Kita belum punya baris
level, waktu awal dan saldo hasil untuk menguji rumus nyata.

## Penelitian 21 · Pilih kasus yang memisahkan dua pemeriksaan biaya

**Percobaan kecil.** Dengan tiga lembar untuk target tiga, dua lampu
menyala. Contoh itu tak menguji dugaan “keduanya memeriksa kecukupan”.
Turunkan jumlah menjadi satu, pertahankan target tiga. Hasil tes kedua
di Zig membedakannya. Angka ini milik percetakan.

```powershell
$l -match '^assert op\(0x2330777\)'
```

```text
assert op(0x2330777).mnemonic == 'setge' and op(0x233077a).op_str == 'eax, ebx'
```

1. **A37.** Sebelum biaya, cari pasangan `21465` dan `21466` serta
   lompatan di `0x23302d0`. Pada jalur `CanPlayStage`, bila definisi
   tahap sebelumnya ditemukan, yang diuji ialah keberadaan ID di
   `histories`. Baru kemudian ada hari yang disesuaikan dan pemeriksaan
   jenis dalam jadwal atau ID tahap tambahan. ID tambahan tidak
   menghapus pemeriksaan riwayat sebelumnya.
2. **A38.** Ikuti `enterCostTables`: jenis, ID dan jumlah berasal
   dari indeks yang sama. `TryGetCostAmount` dapat gagal sesudah
   menyiapkan keluaran nol. Kembali ke `0x233066e`: untuk `FindGift`,
   jenis tahap 4 memetakan tiket 10. `edi` menahan kunci tiket.
   `edx, 5` menandai biaya dan saldo AP, lalu `edx, edi` pasangan
   tiket. `jl` menolak AP kurang; `setge` menghasilkan benar bila
   saldo tiket **≥** biaya. Pencarian biaya juga harus berhasil.
3. **A39.** Cari `0xd5a3ea` lalu `0xd5a403`. Pada jendela masuk,
   AP dibandingkan dengan `Amount` satu entri. Untuk mata uang lain
   pada cabang ini, `test` atas nilai itu sendiri diikuti `jg` menguji
   **> 0**. Perhatikan operand kedua: jumlah yang diminta atau angka
   yang sama dengan operand pertama?

**Koreksi.** [Bab 21](../21-biaya-masuk.md) menemukan pemanggil
antarmuka menuju `21464`, bukan bukti tombol memanggil `CanPlayStage`
`21463`. Perbedaan syarat dapat dibuktikan tanpa menganggap harga tiket
tertentu. Belum diketahui apakah ada data nyata yang memisahkan hasil
keduanya, atau kapan saldo dipotong.

## Penelitian 22 · Ikuti efek penangan, bukan hanya nilai kembali

**Percobaan kecil.** Dua petugas sama-sama mencentang “sudah ditangani”.
Yang satu mengganti seluruh papan, yang lain mengoreksi satu kolom.
Untuk mengetahui tindakannya, baca kolom warna. Petugas juga bisa
mencentang sesudah mencatat kesalahan. Coba gugurkan dugaan “centang
berarti berhasil” dengan menelusuri jalur galat sampai ujung.

```powershell
$l -match '^assert operands\(0x228cf19'
```

```text
assert operands(0x228cf19,0x228ca0b,0x228c43f) == ['al, 1']*3
```

Di `def check_task`, cocokkan `protocol(request)`, pembaca balasan
dan konstanta penangan. `*3` di Python mengulang daftar satu elemen
tiga kali. Ikuti `mismatch` ke `error_call`, kemudian dua `jmp` di atas
baris hasil. Bila penangan galat kembali normal, ketiga jalur dapat
mencapai `al, 1`. Di A32 jalur protokol berbeda justru mencapai
`xor eax, eax` (nol). Satu angka tidak punya arti universal.

| Cari di A40–A42 | Pembanding dan perubahan yang perlu dicatat |
|---|---|
| Daftar `23000` → `21469` | `181951` bernama `Clear`, mendahului uji daftar `null`. `21459` juga menolkan panjang sebelum `AddRange`, walau namanya `AddAdditionalStages`. |
| Masuk `23001` → `21472` | Cocokkan `SelectedStageId` dan `SelectedEchelon` dari tugas dengan `Seed` dan `Sequence` dari balasan. Empat argumen menuju `StartBattle`; `ParcelResultDB` punya jalur tersendiri ke `8316` pada A33. |
| Hasil `23002` → `21470`, `21471` | Cari `Remove`, `Add`, `set_Item`. Pembaruan memakai ID tahap. Entri tunggal `null` dilewati; daftar tahap sebelumnya dapat memperbarui per kunci. Tidak ada alasan menghapus semua entri seperti pada `21469`. |

**Koreksi.** Di `0x2330e44` pemeriksa perlu menguji `jmp`, bukan
`call`: tujuan sama tidak menjamin jenis instruksinya sama. Di jalur
hasil, lihat `0x228c336`: melewati `OnStageCleared` masih dapat menuju
blok konfirmasi. Itu belum membuktikan pemberian hadiah. [Bab 22](../22-balasan-weekdungeon.md)
mencatat nol baris `WeekDungeon` di satu log B11. Tiga jalur di tabel
adalah bukti statis, bukan urutan transaksi yang disaksikan.

## Temukan perbedaan pertama dan ulangi percobaan

Eksperimen opsional berikut cukup ditelusuri di kertas atau pada salinan
program. Ulangi `run` pada salinan setelah satu perubahan, lalu pulihkan
masukan sebelum percobaan berikutnya.

| Perubahan | Patokan untuk memeriksa jawaban |
|---|---|
| Beri `b` masukan `snapshot(unchanged, 13)` | `putih@13=1`. Jika masih 0, periksa argumen pertama sebelum menyelidiki waktu. |
| Ganti target 3 di `main` menjadi `null` | Baris pertama tercetak, lalu `error: MissingTarget`. `try` menghentikan `main` sebelum dua baris selanjutnya. Pulihkan 3; jangan mengganti galat dengan nol. |
| Ganti `input` di `main` menjadi `.{ 4, 0 }` | `warna: ganti=0 koreksi=0`. Jika koreksi masih 8, periksa apakah kode menguji `n > 0` alih-alih hadirnya nilai. |
| Di atas kertas, tukar urutan `Clear` dan uji `null` A40 | Jejak mulai berbeda pada daftar masukan `null` dengan riwayat lama terisi. Dengan daftar lama kosong, perbedaan ini tak terlihat. |

## Simpulan dan langkah berikutnya

Saya menulis catatan hasil dengan pola **asal → syarat → efek → batas**.
Contoh: “A33, data dari `8316` → argumen ada → penulisan rujukan ke
cache → saldo sesi belum diketahui.” Empat tes memeriksa analogi saja.
Bab 19–22 belum memberi kontrak jaringan untuk login, biaya atau hadiah.
Lihat [peta penelitian](peta.md) untuk kembali ke laporan per build.

Di [T12 · Student](drafts/T12-student.md), kita mulai dari panggilan `6020`
pada A42 dan menguji apakah ID yang dipakai untuk menyimpan objek juga
dipakai untuk menemukannya di layar.
