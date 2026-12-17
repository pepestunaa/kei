# 28 · Indeks fokus, nomor tim dan pilihan urutan

## 1. Pertanyaan dan hasil

**Klien menyimpan fokus sebagai indeks. Untuk membuka tim, ia
menambahkan satu.** Pada jalur `InitEchelon` yang saya ikuti,
pembaca daftar kemudian mengurangi nomor itu dengan satu. Posisi
riwayat preset dan pilihan urutan karakter disimpan terpisah.
Fokus yang tersimpan belum membuktikan tim mana yang dimainkan.

## 2. Kondisi awal

Saya melanjutkan dari `d978b90`, Windows x64 di `D:\coding\Kei`.
Saya memakai DLL [P3](temuan.md#rea), metadata IL2CPP 31 dan log
[B11](08-sesi-diagnostik.md) yang cocok dengan acuan Steam `3557620`
build `27374523`. Alat: PowerShell 5.1, Python 3.12.10,
`pefile` 2024.8.26 dan Capstone 5.0.7. Alamat adalah RVA.
Asal build kedua berkas profil di bawah belum diketahui.

## 3. Pekerjaan yang dilakukan

1. Saya menelusuri referensi `GetFocusEchelonIndex` dan
   `SaveFocusEchelonIndex` dengan [batas pencarian relatif](25-nomor-dan-preset.md#3-pekerjaan-yang-dilakukan).
   Saya menemukan pemanggil langsung 41956 dan 41935.
2. Saya mengikuti satu indeks dari perubahan pilihan ke metode
   virtual. Saya periksa objek yang menyimpan pekerjaan tertunda
   dan `MoveNext` yang menjalankan bagian berikutnya.
3. Saya membandingkan dua kamus fokus dan satu kamus pengurutan
   dengan JSON di akar profil, lalu mencari nama terkait di B11.

## 4. Dari bukti ke kode

### A54 · Sumber pilihan awal

**Diamati pada artefak.** Di `UIFormation.Init` 41956, argumen
keenam `startIndex` dimuat di `0x28f3c69`. Enam register yang
disimpan dan ruang `0x38` menggeser posisi tumpukan sebesar `0x68`.
Argumen di `+0x38` saat masuk terbaca di `+0xa0`.

| Kondisi | Jalur ke `UIFormation.indexDic`, field 28849 (`+0x188`) |
|---|---|
| `startIndex` bukan −1 | `0x28f3cc2` memilih `set_Item` dengan indeks yang diberikan. |
| `startIndex` = −1 | `0x28f3c7d` → `0x28f3ce4`. Rujukan `Get` untuk tipe 21542, lalu 144810 di `0x28f3d83`. Hasilnya menjadi nilai `set_Item` di `0x28f3ddc`. |

Di `FormationEchelonFocusSaveData`, 144810 memilih
`FocusEchelonIndexDic_Base` (`+0x10`) atau
`FocusEchelonIndexDic_Extension` (`+0x18`). Kuncinya `EchelonType`,
nilainya `Int32`. Ruang hasil mula-mula nol; `TryGetValue` menerima
alamatnya. Metode mengembalikan isi ruang itu tanpa menguji Boolean
hasil pencarian. Angka nol saja tidak membedakan kunci hilang dari
indeks nol yang tersimpan.

### A55 · Satu indeks, dua tujuan

`OnToggleChanged` 41935 keluar saat `value` salah atau `current + 1`
sama dengan `FormationModel.CurrentEchelonId`. Bila dilanjutkan,
klien menyimpan `current` ke `indexDic` dengan kunci jenis tim.
Berikut contoh **sintetis** untuk `current = 0`, bila setiap
prasyarat jalur terpenuhi.

| Titik | Nilai yang diikuti |
|---|---|
| `0x28f9bdd` → `0x28f9be0` | Nilai kamus UI adalah 0. |
| `0x28f9d2e` → `0x28f9d48` | Pembacaan menghasilkan 0. `inc` mengubahnya menjadi 1 sebelum slot 13. |
| `UIEchelonInfo` 6748, slot 13 → `InitEchelon` 41637 | `0x28dee21` menyimpan 1 ke `echelonEntityId` pada objek 6727. `StartCoroutine` dipanggil di `0x28f9d69`. |
| `MoveNext` 41761 | `0x28eb7ae` menulis nomor ke `CurrentEchelonId`. `0x28eb918` membaca nomor untuk `GetEchelon` 12350 di `0x28eb925`. |
| [A46](24-formasi.md) | `0x21b5277` mengurangi 1 menjadi indeks 0 pada daftar jenis dan ekstensi yang dipilih. |
| Jalur penyimpanan pada 41935 | Pembacaan baru di `0x28f9e2d` mengambil indeks kamus. Bila masih 0, 144805 menerima 0 di `0x28f9e60`, memilih kamus ekstensi dan memanggil slot 10 `Save`. |

Jalur tim tetap juga menambahkan satu (`0x28f9ccf`), tetapi 41624
memakai objek 6721. `MoveNext` 41731 menuju `GetFixedEchelon`
12352, bukan 12350. Saya tidak mengasumsikan kapan pekerjaan
tertunda selesai relatif terhadap penyimpanan fokus.

### A56 · Jenis tim juga dipakai untuk pengurutan

Pada 42252, `InitializeCharacterSort` mengambil tipe 21472 dan
memanggil 144438 dengan jenis tim. `CurrentEchelonType` (`+0x20`)
menjadi kunci `SavedSubSortingRule` (`+0x18`). Nilai kamus
adalah `SortingRuleWrapper` 3144. Bila kunci belum ada, 144438
menuju slot 9 `SetDefaultData` pada tipe ini.

`UICharacterSort.Sort` 55384 memanggil 144437 lalu
`get_HasSubSortingValue` 19714. Di 144437, pemeriksaan
`sortingRule == 56` (`WeekDungeonSchoolBuff`) memilih pembacaan
kamus. Jika kunci tidak ditemukan, `0x1fd56da` menyiapkan hasil
nol 16 byte. Untuk aturan lain, `0x1fd56c7` menyalin nomor aturan
ke hasil. Pada 55378 saya menemukan pemanggilan pembaca 144437
dan penulis 144436. Pengurutan ini tidak memilih nomor tim.

## 5. Kesalahan dan koreksi

Saya semula hanya mengikuti `Init`. Di `OnOpened` 41922, pembaca
12330 di `0x28f861e` juga memberi daftar. Saat jumlahnya satu,
`0x28f8683` menyiapkan nol untuk memperbarui `indexDic`. Jadi
nilai dari profil bisa berbeda dari pilihan sesudah layar terbuka.
Posisi nol [riwayat preset](26-riwayat-preset.md) juga punya arti
lain: kunci dalam kamus `Int32 → EchelonPresetDB`.

## 6. Verifikasi dan cara mengulang

Jalankan [pemeriksa DLL](lampiran.md#pembaca-katalog-windows)
sesudah [verifikasi build](01-identifikasi-klien.md). Hasil saya
`fokus, indeks + 1 dan pilihan pengurutan cocok`. Bila hasil
berbeda, periksa tipe penerima slot 13 sebelum mengikuti `MoveNext`.

**B20 · Diamati pada artefak.** Setelah game ditutup, saya membaca
hanya dua jenis berkas di akar profil. Perintah berikut membandingkan
kunci dengan nama enum build ini tanpa mencetak pilihan atau nama
berkas. Jalankan dari akar proyek.

```powershell
@'
from hashlib import sha256
from pathlib import Path
from struct import unpack_from
import json

root = Path.home()/'AppData/LocalLow/Nexon Games/Blue Archive'
game = Path('D:/SteamLibrary/steamapps/common/BlueArchive')
b = (game/'BlueArchive_Data/il2cpp_data/Metadata/global-metadata.dat').read_bytes()
h = unpack_from('<64I',b)
assert h[:2] == (0xfab11baf,31)
def label(j):
    start = h[6]+unpack_from('<I',b,h[24]+12*j)[0]
    return b[start:b.index(0,start)].decode()
names = [label(i) for i in range(45752,45787)]
def samples(suffix):
    for f in root.glob('*'+suffix+'.save'):
        data = f.read_bytes()
        yield json.loads(data)
        assert sha256(data).digest() == sha256(f.read_bytes()).digest()
for d in samples('FormationEchelonFocusSaveData'):
    for ext in ('Base','Extension'):
        g = d['FocusEchelonIndexDic_'+ext]
        assert type(g) is dict and all(k in names and type(v) is int for k,v in g.items())
        print(ext,len(g),'nol',sum(v == 0 for v in g.values()))
for d in samples('CharacterEchelonWeekDungeonSortingSaveData'):
    g = d['SavedSubSortingRule']
    i = d['CurrentEchelonType']
    assert type(g) is dict and all(k in names and type(v) is dict for k,v in g.items())
    assert type(i) is int and 0 <= i < len(names)
    print('aturan',len(g),'kunci aktif ada',names[i] in g,'aturan 56',d['SortingRule']==56)
'@ | python -
```

Saya menemukan satu berkas per jenis. Base memiliki dua kunci,
satu bernilai nol. Extension kosong. Kamus pengurutan berisi satu
kunci, berbeda dari jenis aktif. `SortingRule` bukan 56. Ini
menunjukkan mengapa satu nilai tersimpan tidak cukup untuk
menyimpulkan jalur pengurutan. Kedua SHA-256 stabil selama pembacaan.

Dengan `$p` dari [bab 22](22-balasan-weekdungeon.md#6-verifikasi-dan-cara-mengulang),
saya memperoleh nol baris:

```powershell
(Select-String -Path $p -Pattern 'FormationEchelonFocus|CurrentEchelonId|SavedSubSortingRule|UIFormation|UICharacterSort').Count
```

## 7. Batas kesimpulan

Saya belum mengamati pilihan sebelum dan setelah perubahan layar,
penulis berkas B20, penerima virtual aktual, penyimpanan berhasil
atau hasil server. Belum ada pembanding perilaku saat pembacaan
gagal. Dua berkas itu tidak memberi contoh perubahan pilihan yang
dapat dikaitkan dengan satu sesi atau dengan transaksi startup.
