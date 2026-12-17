# Latihan Zig

Pilih satu file di bawah. Dari folder utama Kei, jalankan contoh lalu
tesnya. Ganti `basics.zig` sesuai latihan yang kamu pilih.

```powershell
$file = 'docs/tutorial/praktik/basics.zig'
.\zig.ps1 run $file
.\zig.ps1 test $file
```

Untuk `basics.zig`, hasilnya `terisi=2/3`. Coba ikuti `countFilled`:
`filled` berubah dari 0 ke 1, tetap 1 saat membaca 0, lalu naik ke 2.
Tes kedua memastikan function berhenti kalau menemukan angka selain 0 dan 1.

| Materi | File | Mulai dari |
|---|---|---|
| T01 | [basics.zig](basics.zig) | `countFilled` |
| T02 | [evidence.zig](evidence.zig) | `relativeAddress`, `open` |
| T03 | [trace.zig](trace.zig) | `isIdentifierChar`, `containsName` |
| T04 | [map.zig](map.zig) | `fill` |
| T05 | [config.zig](config.zig) | `parse`, `merge` |
| T06 | [preset.zig](preset.zig) | `measure` |
| T07 | [catalog.zig](catalog.zig) | `verifyHash`, `readDatabase` |
| T08 | [members-media.zig](members-media.zig) | `checkZip`, `measure` |
| T09 | [ccdb.zig](ccdb.zig) | `parse`, `compare` |
| T10 | [bundle.zig](bundle.zig) | `splitId`, `compare` |
| [T11 · Akun dan misi](../T11-accounts-missions.md) | [accounts-missions.zig](accounts-missions.zig) | `record`, `snapshot`, `compare`, `edit` |
| T12 | [student.zig](student.zig) | `lookup`, `index`, `makeCard` |

Khusus T03, `main` perlu dua argumen: mode dan path log. Untuk mencoba
`containsName` tanpa log asli, jalankan `.\zig.ps1 test docs/tutorial/praktik/trace.zig`.
`InitApp` cocok, sedangkan `InitApp2` tidak. Angka `2` masih bagian dari
identifier. Di CLI, nama mode tetap `klien` dan `steam`.

[Kurikulum](../README.md) · [Peta bab](../peta.md) · [Checklist](../progres.md)
