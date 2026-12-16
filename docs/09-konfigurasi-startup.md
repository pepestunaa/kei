# 09 · Nilai mana yang dipakai bila dua konfigurasi berbeda?

## 1. Pertanyaan dan hasil

**Pada jalur yang berhasil memuat kedua berkas, nilai lokal menggantikan
nilai global untuk kunci yang sama.** Saya mengikuti `LastServer` dari dua berkas
profil ke tabel di memori. Klien mula-mula mengambil konfigurasi global,
lalu memasukkan setiap pasangan kunci dan nilai lokal ke tabel itu.
Penggabungan ini tidak menulis berkas global.

Urutannya penting untuk [U01](temuan.md). `InitApp` memanggil
pembaca konfigurasi sebelum membentuk iterator `InitGameData`. Jika
`Data` tersedia, iterator itu dapat mengganti `LastServer` dengan
`DefaultConnectionGroup`. Jadi nilai yang saya lihat **sesudah** bermain
tidak memberi tahu saya apakah informasi server sudah ada **sebelum**
klien memutuskan untuk mengunduhnya.

## 2. Kondisi awal

Saya melanjutkan [sesi diagnostik](08-sesi-diagnostik.md) dari `d38e74e`
di `D:\coding\Kei`. Target: Steam Windows x64 `3557620`, build `27374523`.
Saya mencocokkan manifest `3683023932222267880`, [19 SHA-256](bukti/27374523.sha256),
berkas tambahan B06 dan log B11. Saya memakai PowerShell 5.1, Python
3.12.10, `pefile` 2024.8.26 dan Capstone 5.0.7.

Saya memeriksa `GameAssembly.dll` dan metadata IL2CPP 31 dari instalasi
di [bab 01](01-identifikasi-klien.md). Alamat instruksi di bawah adalah
RVA, yaitu jarak dari awal modul. Setelah batas waktu Ghidra yang dicatat
di [bab 02](02-alur-awal.md), saya memakai tabel metode dan instruksi
lokal. [U2–U3](temuan.md#rea) tetap pertanyaan terbuka.

## 3. Pekerjaan yang dilakukan

### B14 · Cari kunci yang bisa membedakan kedua sumber

Saya membaca `GlobalConfig.json` dan `LocalConfig.json` dari akar profil
Unity setelah sesi 6. Saya membandingkan kunci dengan ejaan persis dan
menghitung berapa nilai yang berbeda untuk kunci yang ada di keduanya.

| Tabel | Global | Lokal | Kunci bersama | Nilai berbeda | Hanya global | Hanya lokal |
|---|---:|---:|---:|---:|---:|---:|
| `StringTable` | 8 | 20 | 8 | 3 | 0 | 12 |
| `NumberTable` | 5 | 5 | 5 | 2 | 0 | 0 |
| `BoolTable` | 2 | 11 | 2 | 1 | 0 | 9 |

`LastServer` dan `LastRegion` adalah dua dari tiga string yang berbeda:
keduanya **ada tetapi kosong** di berkas global dan terisi di berkas
lokal. Tidak ada kunci yang hanya muncul di berkas global pada sampel
ini. Maka hasil akhir yang sama dengan berkas lokal masih cocok dengan
dua dugaan: mengganti seluruh objek atau memperbarui per kunci.

### A18 · Bedakan penggantian objek dari penulisan per kunci

**Diamati pada artefak.** Saya mengikuti objek tujuan, bukan hanya
urutan nama berkas dalam `GameConfig.Load` (19151).

1. `InitApp.MoveNext` (61381) → `LoadOrDefault` di `0xe16201` → `Load`
   di `0x229eb58`. `Load` membersihkan objek lama bila ada dan mengosongkan
   `GameConfig.configs` (field 10703, `+0x10`) di `0x229ece2`.
2. `File.Exists` memeriksa berkas global di `0x229ed29`, lalu lokal di
   `0x229ed8b`. Kedua jalur memakai `UnityFileHelper.Load<GameConfigData>`
   (630233). Untuk akhiran `.json`, `0x2eacfb1` memanggil pembaca teks
   yang meneruskan panggilan ke `File.ReadAllText` (`0x22e009d`).
3. `0x229ed45` menyimpan hasil global di `configs`. Bila objek ini ada,
   hasil lokal di `0x229edb0` masuk ke variabel sementara. Di `0x229edbe`
   saya melihat pembacaan `stringTable` **lokal** (`+0x18`). Setelah
   mengambil satu pasangan, kode membaca kembali `configs` di
   `0x229ef2c–0x229ef30`, lalu `stringTable` **tujuan** di `0x229ef5c`.
4. Saya mencocokkan antarmuka `IDictionary<String,String>` (16533).
   Slot 1 adalah `set_Item` (182042), bukan `Add` (slot 5). Pada
   `SortedDictionary` (31496), awal antarmuka 4 ditambah 1 menunjuk
   metode 213514. `0x229efcf` memanggil `set_Item` dengan kunci
   dan nilai lokal, lalu `0x229efd1` kembali ke pemeriksaan pasangan
   berikutnya. Tidak ada syarat bahwa nilai global harus kosong.
5. Pola penulisan yang sama muncul untuk angka `Int64` (`+0x10`,
   `0x229f27f`) dan boolean (`+0x20`, `0x229f543`). Sesudah ketiga
   perulangan selesai normal, `0x229f55b` mengisi penanda `0x10` dan
   `0x229f5eb` melompati pembacaan lokal kedua.

### Apa yang terjadi bila berkas tidak tersedia?

Saya membedakan keberadaan berkas, hasil pembaca dan nilai kembali
`Load`. Tabel ini hanya mengikuti jalur biasa tanpa pengecualian.

| Kondisi | Akibat yang terlihat pada instruksi |
|---|---|
| `File.Exists` lokal mengembalikan salah, walaupun ada objek global | `0x229ed76` menyiapkan nol. `0x229ed92` menuju `0x229f60e`. `Load` mengembalikan salah. |
| Berkas lokal ada, objek global null | `0x229eda0` menuju `0x229f5ed`. Hasil pembaca lokal langsung menjadi `configs` di `0x229f600`. `0x229f60b` memberi benar tanpa memeriksa ulang hasil itu. |
| Objek global tersedia, pembaca lokal mengembalikan null | `0x229edb8` menuju `0x229ee0c`, lalu kembali dengan nilai salah. |
| Kedua objek dan tabel tersedia, perulangan selesai normal | Nilai lokal ditetapkan per kunci. `0x229f5e4` memberi benar. |

Bila `Load` mengembalikan salah, `LoadOrDefault` memanggil
`WriteDefaultValues` → `SaveGlobal` → `SaveLocal` di `0x229eb6a`,
`0x229eb72` dan `0x229eb7f`. `WriteDefaultValues` membuat objek baru
dan memakai `String.Empty` untuk `LastServer` dan `LastRegion`.
Saya tidak menghapus berkas untuk menguji cabang ini.

## 4. Dari bukti ke kode

### A19 · Ikuti `LastServer` setelah pembacaan

| Titik | Nilai atau perubahan yang dapat diperiksa |
|---|---|
| Disk sesudah sesi 6 | `GlobalConfig.StringTable.LastServer` kosong, `LocalConfig.StringTable.LastServer` terisi. Nama server tidak diperlukan. |
| Tepat sesudah penggabungan, **jika** masukannya seperti B14 | Nilai terisi dari berkas lokal menggantikan string kosong untuk kunci yang sama. |
| Pembaca | `FindLastServer` memuat literal 10639 dan memanggil `GameConfig.TryGetValue` (19160) di `0x22a1318`. Ia mencari di `configs.stringTable` lewat slot 7, bukan membuka ulang berkas. `FindLastRegion` memakai 10638 dan pembaca yang sama di `0x22a1898`. |
| Penulis di memori | Pada [cabang A05](02-alur-awal.md), `InitApp` memberi flag 0. Setelah pemeriksaan `Data`, `0xe16b9a` mengambil grup bawaan dan `0xe16be1` memanggil `SetLastServer`. Saat penyiapan login ada panggilan lain di `0x230c8ba`. |
| Penulis di disk | `GameMain.OnDestroy` (61303) dapat memanggil `SaveLocal` di `0xe1494b`. `SaveLocal` mengambil `configs` di `0x22a048d`. Rujukan 630238 menuju jalur serialisasi JSON dan `File.WriteAllText` di `0x22e0063`. |

Ada jalur lain di `LoginTask.OnLoginFinish` (20645). Kode membandingkan
sebuah string dengan hasil `FindLastLoginName`. Bila sama, `0x2300e94`
melompati blok berikut. Bila berbeda, blok itu membaca server dan region
(`0x2300f0b`, `0x2300f84`), memanggil `LoadDefault` (`0x2300ffd`), lalu
memasang kembali pilihan tadi (`0x2301077`, `0x230116b`) dan memanggil
`SaveLocal` di `0x23011e1`. `LoadDefault` di sini langsung menulis nilai
bawaan dan memanggil kedua penyimpan. Ini berbeda dari `LoadOrDefault`
yang mencoba membaca lebih dahulu.

Pencarian panggilan dan lompatan langsung pada bagian PE yang dapat
dieksekusi, disaring dengan batas fungsi dan instruksi, menemukan tujuh
titik ke `SaveLocal`, dua ke `SaveGlobal`. Saya tidak menghitung panggilan
tidak langsung atau fungsi tanpa rentang pada tabel pengecualian PE.
Waktu berkas lokal `22:11:59.215` dekat akhir sesi. Berkas global terakhir
ditulis 7 Oktober. Dua waktu ini tidak mengidentifikasi pemanggil.

## 5. Kesalahan dan koreksi

Pada pembacaan awal saya melihat **tiga** panggilan pembantu untuk dua
nama berkas. Menghitungnya sebagai tiga pembacaan berurutan akan keliru.
Cabang tanpa objek global langsung menuju panggilan ketiga. Jalur
penggabungan normal justru melompatinya. Saya memeriksa penanda di akhir
perulangan untuk membedakan keduanya.

Saya juga membedakan `LastConnectSaveData` dari `LocalConfig.json`.
[A16](08-sesi-diagnostik.md) menguji grup sebelum menyimpan lewat
repositori. `SaveLocal` di sini menerima objek `GameConfigData`. Kesamaan
pilihan pada B12 tidak berarti kedua berkas ditulis oleh satu fungsi.

## 6. Verifikasi dan cara mengulang

Periksa [identitas build](01-identifikasi-klien.md), lalu jalankan dari
akar proyek tanpa opsi Python `-O`. Pemeriksa hanya menampilkan hitungan
dan status dua kunci. Hasil berubah bila profil berubah.

```powershell
@'
from pathlib import Path
import json

root = Path.home()/'AppData/LocalLow/Nexon Games/Blue Archive'
def unique(pairs):
    result = dict(pairs)
    assert len(result) == len(pairs), 'Ada kunci ganda'
    return result
def config(filename):
    return json.loads((root/filename).read_bytes(), object_pairs_hook=unique)
global_cfg = config('GlobalConfig.json')
local_cfg = config('LocalConfig.json')
for table,kind in [('StringTable',str),('NumberTable',int),('BoolTable',bool)]:
    a,b = global_cfg[table],local_cfg[table]
    assert type(a) is type(b) is dict
    assert all(type(v) is kind for t in (a,b) for v in t.values())
    both = a.keys() & b.keys()
    print(table,len(a),len(b),len(both),sum(a[k] != b[k] for k in both),
          len(a.keys()-both),len(b.keys()-both))
for key in ('LastServer','LastRegion'):
    print(key,'global kosong',global_cfg['StringTable'][key] == '',
          'lokal terisi',local_cfg['StringTable'][key] != '')
'@ | python -
```

Hasil saya sesuai B14: `8 20 8 3 0 12`, `5 5 5 2 0 0`, `2 11 2 1 0 9`.
Untuk kedua kunci saya mendapat `global kosong True lokal terisi True`.
Pada [pembanding instruksi](lampiran.md#pembanding-sesi-keenam) saya
mendapat `prioritas konfigurasi cocok`. Pemeriksaan ini mencakup
arah penyalinan dan cabang nilai bawaan. Bila perbandingan
profil berubah tetapi instruksi tetap cocok, pisahkan keadaan profil
baru dari pengamatan B14.

## 7. Batas kesimpulan

**Belum diketahui:** isi kedua berkas saat sesi 6 dimulai, cabang yang
benar-benar berjalan, dan hasil jika JSON rusak atau pembaca melempar
pengecualian. Saya belum mengamati pembacaan atau penulisan langsung
dari proses. Yang dapat saya tunjukkan ialah arah penetapan nilai di
kode. Saya belum menemukan hubungan yang membalik arah itu dari pilihan
lokal menjadi objek `ServerInfoData`. Untuk menetapkan kebutuhan balasan,
saya masih memerlukan [jejak `Data` dan pembanding gagal](progres.md#titik-lanjut-sesudah-sesi-6).
