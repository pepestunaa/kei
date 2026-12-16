# 02 · Dari eksekusi Unity sampai menunggu informasi server

## 1. Pertanyaan dan hasil

Saya menemukan **satu titik tunggu bersyarat**. Di `InitGameData`, bila
slot informasi server kosong, klien dapat menghasilkan iterator
`DownloadServerInfoDataHttp2` dan menunda kelanjutan inisialisasi. Ketika
dilanjutkan, ia memeriksa kembali slot tersebut. Cabang lain dapat
menggunakan pilihan server terakhir. Belum terbukti bahwa ini transaksi
pertama, bahwa selalu ada unduhan, atau bahwa respons sukses tertentu
wajib diterima. Rangkaian di bawah adalah analisis statis, bukan rekaman
sesi pemain.

**Pembaruan:** [bab 06](06-pemicu-dan-region.md) menemukan pemanggil
`InitApp` di `Persistent.GameStart` dan kandidat `GetCountry` pada
jalur SDK. Diagram berikut menyertakan koreksi itu.

## 2. Kondisi awal

Saya memakai hasil [identifikasi](01-identifikasi-klien.md) build
`27374523`. Untuk EXE saya menggunakan MCP REA 6.7.0 dan Ghidra 12.1.4.
Untuk DLL besar saya menggunakan Python 3.12.10, `pefile` 2024.8.26
dan Capstone 5.0.7. `pefile` membaca struktur PE, sementara Capstone
menerjemahkan byte kode mesin menjadi instruksi. Saya mencocokkan hasil
dengan metadata versi 31 dan konfigurasi instalasi. Tidak ada pengamatan
eksekusi klien pada tahap ini.

**Cara membaca alamat:** VA adalah alamat dalam citra yang dimuat menurut
alat; RVA adalah jarak dari awal citra modul. Offset berkas dihitung
dari byte pertama di disk. Tiga besaran ini tidak dapat dipertukarkan.
Contoh: basis EXE `0x140000000`, VA `0x1400011ed` berarti RVA `0x11ed`.
Semua alamat `GameAssembly.dll` di bawah merupakan **RVA**.

## 3. Pekerjaan yang dilakukan

### A01 · Menemukan batas launcher

Setelah `open_binary` pada `BlueArchive.exe`, saya memakai `binary_overview`,
`search_procedures` dengan pola `UnityMain|WinMain|^entry$` dalam mode
`regex`, dan `xrefs` pada `0x140001000`. Dari tiga referensi, saya
memastikan mana yang benar-benar instruksi panggilan. `analyze_function`
pada `0x140001260`, `0x1400010ec`, `0x140001000` menghasilkan rantai:

```text
entry → __scrt_common_main_seh → CALL pada 0x1400011ed
      → perantara impor 0x140001000 → UnityPlayer.dll!UnityMain
```

Perantara impor (*thunk*) hanya memindahkan kendali ke DLL. Saya tidak
menafsirkan dua rujukan di header EXE sebagai dua pemanggil tambahan.

### A02 · Mesin, scene dan konfigurasi

Pada `UnityPlayer.dll`, saya mencari referensi langsung ke teks lokal
melalui instruksi yang menghitung alamat relatif terhadap penunjuk
instruksi. Saya menemukan `boot.config` pada RVA `0x4b4383` dan
`0x6a69dd`, `app.info` pada `0x55fa16`, serta
`RuntimeInitializeOnLoads.json` pada `0xbaa37a`. Ini membuktikan rujukan
ke nama, belum membuktikan pembukaan berkas saat boot.

Di `globalgamemanagers`, bilangan 3 di offset 559104 diikuti tiga teks
dengan awalan panjang. `LogoVideo.unity`, `GameMain.unity` dan
`EmptyScene.unity` mulai di 559112, 559152, 559188. Saya kemudian
menelusuri fungsi yang sesuai di `GameAssembly.dll`:

| Titik statis | Bukti | Batas |
|---|---|---|
| `UILogoVideoPlayer.Awake` | Rujukan tipe 93648 milik `<CoInitalize>d__2` dan panggilan `StartCoroutine` pada `0xe21126`. | Ejaan `CoInitalize` mengikuti metadata. |
| `CoInitalize.MoveNext` | `InitializePersistent` di `0xe211e2`, pendaftaran `LocatedCountryResponded` di `0xe21277`, lalu panggilan tidak langsung. | Asal informasi negara belum terpecahkan. Mungkin lebih awal daripada alur informasi server. |
| `OnLoopPointReached` | Literal 8640 = `GameMain` di `0xe20e1e`; `SceneManager.LoadScene` di `0xe20f0f`. | Nama dan pemanggilan ada pada fungsi yang sama; waktu dan urutan aktual belum direkam. |
| `GameMain.Awake` | Lompatan ke `SetEnviormentPath` di `0xe149f0`. Ada pembacaan `persistentDataPath`, `streamingAssetsPath`, `dataPath`. | Belum terbukti bahwa `Awake` langsung memanggil `InitApp`. |
| `<InitApp>d__138.MoveNext` | Panggilan `ResourceService.Initalize` di `0xe1614d`, `GameConfig.LoadOrDefault` di `0xe16201`, lalu rujukan tipe 81935 (`<InitGameData>d__139`) di `0xe1642e` dan penyimpanan iterator. | Pembuatan objek iterator belum berarti setiap cabangnya dijalankan. |

Saya mengikuti konfigurasi satu tingkat lebih dalam. `LoadOrDefault`
memiliki jalur ke `Load`, serta ke `WriteDefaultValues`, `SaveGlobal` dan
`SaveLocal`. Di `GameConfig.Load` (`0x229eb90`), literal 8891
`GlobalConfig.json` dan 10836 `LocalConfig.json` dirujuk pada `0x229ed0f`
dan `0x229ed6f`. Masing-masing diikuti `Path.Combine` dan `File.Exists`.
Fungsi pembantu `0x2eacf20` memuat jalur ke `UnityFileHelper.Load`, yang
meneruskan kendali ke `File.ReadAllText` lewat `JMP` di `0x22e009d`. Ini lebih kuat daripada
sekadar menemukan nama berkas. Saya belum menguji prioritas nilai yang
sama di dua berkas atau kondisi tepat penulisan nilai bawaan.

### A03–A04 · Jalur katalog yang dapat diperiksa terpisah

`ResourcePatcher.Initialize` membuat strategi Addressables, tabel dan
media. Konstruktor `TablePatchStrategy` merujuk literal 16147 dan
16148 (`TableCatalog.bytes`, `TableCatalog.hash`); strategi media
merujuk 11182 dan 11183. Pada `ResourcePatcher.LoadLocalCatalog`
(`0x1633aa0`) ada `CALL` ke strategi tabel di `0x1633af0` dan
`JMP` ke strategi media di `0x1633b04`.

Saya mengikuti cabang tabel: `TablePatchStrategy.LoadLocalCatalog`
memeriksa keberadaan, memanggil `AssetBundleService.LoadLocalHash`
di `0x16320ba` dan fungsi pembantu `0x2ead1c0` di `0x16320e9`.
Pembantu itu memanggil `UnityFileHelper.LoadBytes` di `0x2ead21e`;
ujungnya `File.ReadAllBytes`. Secara terpisah, `TableBundle.Deserialize`
memanggil `MemoryPackReader.ReadUtf8` dan pengecekan jumlah properti.
`TableBundleCRC` menggunakan `GetFilePath` dan `CRCService.Compute`.
Korelasi format dan nilai dibuktikan di [K-01](kontrak/katalog-lokal.md).
Belum ada rantai pemanggil lengkap yang menetapkan kapan jalur ini
dijalankan relatif terhadap pengambilan informasi server.

## 4. Dari bukti ke keputusan

### A05 · Ikuti satu perubahan keadaan: `0 → 1 → periksa kembali`

Coroutine adalah fungsi yang dapat menyerahkan pekerjaan, berhenti
sementara, kemudian melanjutkan pekerjaan. Metode `MoveNext` menentukan
langkah selanjutnya. Saya menggunakan token `0x0600efcc` untuk menemukan
`<InitGameData>d__139.MoveNext`, RVA `0xe16520`, lalu mengikuti cabang
yang membaca keadaan dan menyimpan hasil:

1. `0xe16613` membaca keadaan. Keadaan `1` menuju `0xe16920`.
   Pada jalur pemeriksaan bersama, `0xe16988` membandingkan satu slot
   objek dengan nol. **Dugaan:** slot ini menyimpan informasi server.
2. Jika kosong, salah satu jalur menuju `0xe16b14`, panggilan langsung ke
   `DownloadServerInfoDataHttp2` (`0xddcc90`). Pembentuk iterator merujuk
   tipe 86995. Metadata kelas turunannya memperlihatkan state, current,
   objek pemilik dan tempat penyimpanan `request`.
3. `0xe16b1d` menyimpan hasil sebagai objek saat ini; `0xe16b29` menyimpan
   keadaan 1. Fungsi mengembalikan nilai benar. Ini titik tunggu yang
   dapat ditunjukkan, bukan bukti transaksi berhasil.
4. Dalam rentang `MoveNext` milik iterator unduhan (token `0x0600ec4c`,
   RVA `0xddd130`) saya menemukan panggilan pembentuk
   `Http2DownloadMessage` di `0xddf96e` dan `String.IsNullOrEmpty` di
   `0xde0421`. Sebuah jalur melalui `0xdd9b20` mempunyai panggilan ke
   metode `ServerInfoData` di `0xddb7d3`. Banyak lompatan tidak langsung.
   Urutan blok yang dieksekusi, sumber string dan pemetaan byte balasan
   ke objek belum dapat dipastikan.
5. Ketika iterator luar dilanjutkan dalam keadaan 1, ia kembali ke
   pemeriksaan slot. Jika terisi, cabang berikutnya menguji flag pada
   objek iterator. Ada jalur ke `GameConfig.FindLastServer` di `0xe16ab0`
   atau `GameConfig.SetLastServer` di `0xe16be1`. Pada jalur kedua,
   pembacaan anggota cocok dengan bentuk `get_DefaultConnectionGroup`.
   **Dugaan:** nilai itu memasok pilihan server. Saya belum membuktikan
   bahwa nilai tersebut wajib berasal dari jaringan.

```mermaid
sequenceDiagram
    participant L as Launcher
    participant U as Unity dan game
    participant D as Disk
    participant P as Platform
    participant S as Layanan belum dipastikan
    L->>U: UnityMain (A01)
    U->>P: Daftar callback negara (A02)
    P-->>U: Asal hasil dan waktu belum diketahui
    Note over U: Urutan aktual antar-scene belum lengkap
    U->>U: Persistent.GameStart memanggil InitApp (A07)
    U->>D: GameConfig.Load, periksa dua path
    D-->>U: Teks lokal bila tersedia
    Note over U,D: Jalur katalog ada, urutan relatif belum diketahui
    alt Slot informasi kosong
        U->>U: Simpan iterator unduhan dan state 1
        U-->>S: Dugaan permintaan; bentuk pesan belum diketahui
        S-->>U: Balasan dan syarat sukses belum diketahui
        U->>U: Saat dilanjutkan, periksa lagi slot
    else Slot sudah terisi
        U->>U: Cabang FindLastServer atau SetLastServer
    end
```

Garis utuh menggambarkan langkah kode, bukan pengukuran waktu. Garis
putus-putus menandai bagian yang belum dipastikan. Saya belum mendefinisikan
endpoint, protokol, nilai default server atau balasan. `Http2` pada nama
metode belum membuktikan versi HTTP yang dinegosiasikan.

## 5. Kesalahan dan koreksi

Ghidra gagal menyelesaikan impor `UnityPlayer.dll` dalam batas awal
330.000 ms. Kueri `search_strings` dan `search_procedures` berakhir
`provider_timeout`; ini bukan hasil pencarian kosong. Saya menandai
pertanyaan terbuka di REA lalu mengekspor bukti. Untuk `GameAssembly.dll`
yang lebih besar saya memakai `open_binary` dan pemeriksaan PE REA,
kemudian mencocokkan sendiri metadata, tabel kode, serta instruksi
terpilih. Temuan dengan RVA DLL tersebut berasal dari pemeriksaan
mandiri, bukan hasil dekompilasi REA.

Kesalahan interpretasi kedua: pembacaan linear setelah `FindLastServer`
bisa memberi kesan bahwa unduhan selalu menyusul. Instruksi setelah
panggilan itu langsung menuju akhir metode. Kedua tindakan berada pada
cabang berbeda. Pemeriksaan berdasarkan urutan baris saja tidak cukup.

## 6. Verifikasi dan cara mengulang

1. Ulangi pemeriksaan SHA-256 di [bab 01](01-identifikasi-klien.md).
2. Pada EXE ulangi operasi A01 dan bandingkan **instruksi panggilan**,
   bukan hanya daftar referensinya. Ekspor sebelum menutup target.
3. Ikuti [lampiran pemeriksaan statis](lampiran.md#panggilan) untuk
   membandingkan token, nama, batas fungsi dan tujuan panggilan. Hasil
   aktual untuk `0xe16b14` adalah `0xddcc90`. Cocokkan pula operasi
   file dan referensi literal; pembaca yang menghasilkan alamat lain
   harus diperiksa sebelum memakai kesimpulan bab ini.
4. Periksa log setempat dengan `Test-Path` pada `Player.log` dan
   `Player-prev.log` di direktori profil bab 01. Di mesin ini keduanya
   `False`. Saya tidak menempatkan hasil tes pemeriksa Zig dalam kategori
   runtime game.

## 7. Batas kesimpulan

Pertanyaan pertama `PROMPT.md` baru **terjawab sebagian**. Untuk
membedakan informasi negara, cache, dan informasi server, saya masih
memerlukan jejak awal tersamarkan dari build yang sama: urutan waktu,
kondisi cache, transisi keadaan, hasil berhasil/gagal dan satu pasangan
masukan-keluaran yang dapat dihubungkan dengan konsumennya. Jejak perlu
menunjukkan apa yang terjadi ketika hasil tidak ada; nama field saja
tidak membuktikan kewajiban. Keputusan [Arisu](03-arsitektur.md) tetap
bersyarat sampai batas tersebut jelas.
