# Membangun Kei dari nol

Mulai dengan satu pertanyaan: **bagaimana saya tahu bahwa hasil program saya benar?**
Kita akan menghitung nilai yang sudah kita ketahui, sengaja membuat masukan
yang menipu, lalu memakai cara yang sama untuk membaca program yang lebih besar.
Tujuan akhirnya: bisa menjelaskan keputusan di lima pemeriksa Kei, merakitnya
di ruang kerja terpisah dan menemukan baris pertama yang menghasilkan nilai keliru.

## Mulai di sini

Gunakan Windows x64, PowerShell dan editor teks. Semua perintah berangkat
dari folder yang memuat `zig.ps1`. Jika letak proyek berbeda, sesuaikan
baris pertama. Unduhan awal memerlukan internet jika compiler belum ada.

```powershell
Set-Location 'D:\coding\Kei'
.\zig.ps1 setup
.\zig.ps1 version
```

Angka yang dicari **0.17.1**. Jika PowerShell menolak skrip lokal, buka
`powershell.exe -NoProfile -ExecutionPolicy Bypass` untuk sesi praktik,
lalu ulangi dari folder proyek. Tidak perlu mengubah `PATH` atau Zig global.
Latihan inti tidak membaca instalasi game, profil, token atau log pribadi.

## Urutan belajar

| Tahap | Pertanyaan yang akan kita jawab | Hasil yang bisa diperiksa |
|---|---|---|
| T01 · Dasar Zig | Bagaimana beralih dari berkas kosong ke fungsi yang teruji? | Hitungan sederhana, tes dan koreksi satu kesalahan |
| T02 · Membaca bukti | Bisakah dua jalur memberi hasil akhir yang sama? | Identitas berkas, alamat relatif, percabangan dan batas arsitektur |
| T03 · Jejak | Bagaimana mengubah baris teks menjadi satu sesi? | `kei-jejak` · K-02 |
| T04 · Peta | Mengapa kunci baru tetap ditulis saat `continue`? | `fetchPut`, optional, galat dan masa hidup memori |
| T05 · Konfigurasi | Apakah nilai kosong menghapus kunci? | `kei-konfig` · K-03 |
| T06 · Preset | Apa beda kunci hilang, `null` dan larik kosong? | `kei-preset` · K-08 |
| T07 · Katalog | Bagaimana membaca angka dari byte tanpa keluar batas? | `kei-katalog` · K-01 |
| T08 · Anggota dan media | Apakah dua daftar dengan jumlah sama pasti cocok? | `anggota` dan `media` · K-05 dan K-06 |
| T09 · CCDB | Bagaimana mengikuti rujukan antartabel? | `kei-ccdb` · K-04 |
| T10 · Bundle | Bagaimana mencocokkan katalog dengan berkas? | `bundle` · K-07 |
| T11 · Akun dan misi | Apa beda saldo tersimpan, biaya dan hasil transaksi? | Membaca cabang dan perubahan data |
| T12 · Student | Mengapa satu karakter dan satu tim memiliki beberapa nomor? | Memisahkan identitas, posisi dan tampilan |
| T13 · Debug | Bagaimana merakit versi lengkap dan melacak regresi? | Lima program dan pembanding dari luar proses |

Jika baru mengenal Zig, baca berurutan. Jika sudah nyaman membaca fungsi,
pilih satu jalur berikut. Nomor K adalah urutan kontrak teknis; nomor T
adalah urutan belajar.

```text
T01 → T02 → T03                    teks, sesi, bukti
        └─→ T04 → T05 → T06        memori, JSON dan prioritas
                → T07 → T08        katalog dan berkas
                    └─→ T09 → T10  indeks biner dan ukuran
T02 + T04 + T06 → T11 → T12        membaca temuan program
T03 + T05 + T06 + T08 + T10 → T13  rakitan lengkap
```

## Cara menggunakan satu pelajaran

1. Sebelum menjalankan perintah, catat tebakan untuk satu nilai. Sertakan
   satu masukan yang akan membuat tebakan itu salah.
2. Buka program di `praktik/` berdampingan dengan materi. Ketik ulang
   bagian yang sedang dipelajari di salinan pribadi dalam `.opencode/tmp/`.
   **Cuplikan** menjelaskan satu langkah; berkas `.zig` adalah unit lengkap.
3. Bandingkan nilai per langkah, kemudian jalankan tes. Bila berbeda,
   simpan masukan terkecil yang masih gagal sebelum mengubah kode.
4. Baru buka fungsi produksi dan bab teknis yang ditautkan. Cari satu
   pemeriksaan tambahan dan jelaskan masalah apa yang dicegahnya.

Contoh kecil sengaja memiliki cakupan lebih sempit daripada program akhir.
Lulus tes contoh membuktikan perilaku contoh, bukan kompatibilitas dengan game.
Untuk bukti asli, gunakan [buku teknis](../README.md), [daftar temuan](../temuan.md)
dan [roadmap](../roadmap.md). U01 tentang titik wajib balasan server tetap terbuka.
