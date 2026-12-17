# T08 · Match ZIP members and locate media files

**Two lists can have the same length and still disagree.** In this lesson
we will read the directory of a small ZIP archive and match each name
exactly once. Then we will count media references and physical files
separately. Two references can lead to the same `.molru` file.

## Prepare the example

Review [T01](../README.md#urutan-belajar) for arrays and loops, [T04](../README.md#urutan-belajar)
for maps and optional values, and [T07](T07-catalog.md) for binary
records, slices and offsets. [T02](../README.md#urutan-belajar) explains why a possible
code path is different from a recorded event.

Use a text editor and Windows PowerShell at the repository root. The
[Zig wrapper](../../../zig.ps1) checks the compiler version before each
command. See [setup](../../04-toolchain.md) if the compiler is missing.

```powershell
Set-Location 'D:\coding\Kei'
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 version
$file = 'docs/tutorial/praktik/members-media.zig'
```

Expected version: `0.17.1`. Keep this window open for the commands below.
Open [the complete program](../praktik/members-media.zig). The Zig excerpts
are illustrations from that file. It contains a real 204-byte test ZIP,
two catalog paths, five media records and five file names. The media
records stand in for the fields decoded in T07. There is no game input.

## Start with a packing list

Suppose a box should hold a pencil and an eraser. Two pencils give the
right count but leave the eraser missing. Cross out one item each time
you find a match. Reject a second match for an item already crossed out.

A ZIP **member** is one file inside an archive. `Includes` is the list
of paths the table catalog associates with that archive. For our example:

```text
Includes path           final name        ZIP order
rawdata/a/x.bytes  →    x.bytes     ←     second: x.bytes
rawdata/b/y.json   →    y.json      ←     first:  Y.JSON
```

The last part of a path is its **base name**. Here we compare base names
without regard to ASCII letter case. The order can change. The ZIP must
still contain exactly one of each. Keep this rule local to the ZIP check:
media needs a different rule.

## Step 1 · Read the final name safely

Start in `basename`. The function takes a `[]const u8` path and returns
a slice of that path or an error. The input owns the bytes. Taking a slice
does not copy them or open a file.

Illustration:

```zig
const relative = std.mem.cutPrefix(u8, path, "rawdata/") orelse return error.InvalidMemberName;
var parts = std.mem.splitScalar(u8, relative, '/');
var result: []const u8 = "";
```

`cutPrefix` returns the rest of the path if the prefix matches. `orelse`
handles a missing prefix. `splitScalar` creates an **iterator**, a value
that returns one part at a time. `while (parts.next()) |s|` gives each
part the name `s` and stops when `next()` returns `null`.

For `rawdata/a/x.bytes`, `result` changes from `""` to `"a"` to `"x.bytes"`.
The loop checks every part. Taking only the last part would silently
accept `rawdata/../x.bytes`. The catalog must use lowercase ASCII letters,
digits, `_`, `-` or `.`. Empty parts, `.` and `..` fail. The final name
must fit in 255 bytes.

## Step 2 · Find the ZIP directory before reading any name

The **central directory** lists ZIP members. It works like the index
of a book. A short record at the end tells us where the index starts
and how long it is. This sample has no ZIP comment, so that record
occupies the last 22 bytes. I compared the embedded bytes with an archive
made by Python `zipfile` using two empty files and Deflate compression.

```text
offset   0                  77             129             182       204
         | two local files  | 46 + 6 bytes | 46 + 7 bytes | 22 bytes |
                             Y.JSON         x.bytes         end record
                             <------ 105 bytes ---------->
```

Illustration from `directory`:

```zig
if (data.len < 22) return error.TruncatedZip;
const limit = data.len - 22;
const end = std.mem.bytesToValue(std.zip.EndRecord, data[limit..][0..22]);
```

`limit` is 182. Check the length **before** subtraction because a slice
length cannot be negative. `data[limit..][0..22]` selects exactly 22
bytes. `bytesToValue` reads them as the standard library's ZIP record
on our Windows x64 target. It does not check that the record makes sense.

`directory` checks the signature (the identifying bytes `PK 05 06`),
disk numbers, comment length, size format and both member counts.
The stored offset `start` is 77. We require `start <= limit` and
`limit - start == 105` for this archive. Only then do we return
`data[77..182]`. The caller gets directory bytes, not member contents.

## Step 3 · Cross off the names in `checkZip`

`includes: [2][]const u8` is an array of exactly two slices. The array
is passed by value; the path bytes remain in the original strings.
`[_][]const u8{ ... }` lets Zig infer the array length from the entries.
`checkZip` rejects equal base names before looking at the ZIP. Otherwise
we would not know which path a member represents.

For each member, read a 46-byte header, then the number of bytes given
by `filename_len`. Check the available space before both reads. This
example rejects extra fields and comments so the next header immediately
follows the name.

Illustration from the inner loop:

```zig
for (names, 0..) |target, i| {
    if (!std.ascii.eqlIgnoreCase(member, target)) continue;
    if (matched[i]) return error.DuplicateMember;
    matched[i] = true;
    break;
} else return error.UnexpectedMember;
```

`0..` supplies the index of each target. `continue` tries the next one.
`break` leaves this search as soon as it finds a match. A `for` loop's
`else` runs if the loop finishes **without** `break`. That is how we
detect a name that was never on the list.

| Step | `remaining.len` after the read | `member` | `matched` for x, y |
|---|---:|---|---|
| Open the directory | 105 | — | `false, false` |
| Read 46 + 6 bytes | 53 | `Y.JSON` | `false, true` |
| Read 46 + 7 bytes | 0 | `x.bytes` | `true, true` |

Two records, two distinct matches and no bytes left: `checkZip` returns
`2` as a `usize`, the unsigned type used for lengths and indexes.

## Step 4 · Derive two media names from one record

Consider `Audio/B/x.ogg`. A file might have that exact name. A package
named `Audio/B.molru` might also exist. A **candidate** is a matching
package name. We have not opened it to check what it contains.

`Row` stores a key (`key`), path (`path`), location (`location`) and
type (`kind`). The first two fields are byte slices. The last two are
signed `i32` values, as in the catalog. `File` represents a file in
our simulated inventory. It needs only a location and a path.

| Number | Location field | Media type field |
|---|---|---|
| 1 | InBuild: `Audio/` or `Video/` under `StreamingAssets` | Audio: `.ogg` |
| 2 | Preload: `PUB/Resource/Preload/MediaResources` | Video: `.mp4` |
| 3 | GameData: `PUB/Resource/GameData/MediaResources` | Texture: `.png` or `.jpg` |

The two columns are independent. `2,1` means Preload audio. In `parent`,
`findScalarLast` gives the position of the last dot or slash. `orelse`
rejects a missing delimiter. The function checks the path components,
then uses `switch` to select the extension test for the media type.

Illustration:

```zig
const valid = switch (b.kind) {
    1 => equalIgnoreCase(ext, "ogg"),
    2 => equalIgnoreCase(ext, "mp4"),
    3 => equalIgnoreCase(ext, "png") or equalIgnoreCase(ext, "jpg"),
    else => return error.InvalidMediaType,
};
```

`switch` returns the chosen branch's value. Here `equalIgnoreCase` is a short name
for `std.ascii.eqlIgnoreCase`, so `valid` is a `bool`. A known type
with the wrong extension gives `MediaTypeMismatch`. `parent` also checks
that the key is the full path without its extension, in lowercase ASCII.
It returns the immediate parent with its original case.

```text
Audio/B/x.ogg   →   Audio/B/x   →   audio/b/x   compare with the key
      │                  └──────→   Audio/B     compare with the package stem
      └─────────────────────────→   Audio/B/x.ogg   compare with a direct file
```

For a package, `measure` removes `.molru` from the inventory name before
comparison. Both file searches use exact case and the same location.
`Audio/B/C/x.ogg` needs `Audio/B/C.molru`, not `Audio/B.molru`.

## Step 5 · Count rows and files separately

`measure` takes a slice of rows and returns a `Summary` summary or an error.
It rejects an empty catalog and duplicate keys. Each valid row starts
with two flags set to `false`: `direct` for a direct file and `package`
for a package. Check both before choosing a category.

Illustration:

```zig
var used: [disk.len]bool = @splat(false);
var result: Summary = .{};
```

`@splat(false)` fills one flag per physical file. `.{}` uses the default
field values: all counters start at zero except `remaining` (unused files),
which starts at five. `used[j]` stays set across rows. Only the first
match for file `j` reduces `remaining`. Only the first match for a package
increases `unique`. This state belongs to one call. No file is modified.

| Row | Direct? | Package? | Counter changed | `unique` | `remaining` |
|---|---|---|---|---:|---:|
| `Video/a.mp4` | Yes | No | `direct` → 1 | 0 | 4 |
| `Audio/B/x.ogg` | No | Yes | `candidates` → 1 | 1 | 3 |
| `Audio/B/y.ogg` | No | Yes, same file | `candidates` → 2 | 1 | 3 |
| `UIs/p.PNG` | Yes | Yes | `both` → 1 | 2 | 1 |
| `Video/hilang.mp4` | No | No | `neither` → 1 | 2 | 1 |

Check the result by hand. The four row counts add up to `1 + 2 + 1 + 1 = 5`.
Two direct files and two distinct packages account for four of the five
files. `lain.bin` is the only unused file. The row with both matches
uses two files but adds just one to the row counts.

## Run the program and its tests

`main` calls `checkZip(archive, expected_names)` and `measure(&entries)`. `&entries` takes
the array's address so Zig can pass a slice without copying all the rows.
Both checks finish before `std.debug.print` writes the summary.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 fmt $file
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 run $file
```

`fmt` was silent. Observed program output:

```text
ZIP: anggota cocok=2
Jalur: langsung=1, kandidat=2, keduanya=1, tanpa=1, molru-unik=2, sisa=1
```

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 test $file
```

Observed test output:

```text
1/5 members-media.test.nama akhir dan urutan terbalik...OK
2/5 members-media.test.dua nama belum tentu pasangan yang tepat...OK
3/5 members-media.test.satu paket untuk dua rujukan dan empat kategori...OK
4/5 members-media.test.lokasi lain dan leluhur jauh tidak cocok...OK
5/5 members-media.test.jenis salah dan kunci ganda ditolak...OK
All 5 tests passed.
```

## Find the first mismatch and test an alternative

The tests isolate one change at a time. To repeat an experiment by hand,
use a private copy, set `$file` to that path and repeat `run`. Undo each
change before the next one.

| Change | First difference | How to check or fix it |
|---|---|---|
| Replace `rawdata/b/y.json` with `rawdata/z.bin` | `UnexpectedMember` at `Y.JSON` | Both counts are still two. Restore the missing target. |
| Use `rawdata/b/x.bytes` instead | `AmbiguousMember` before the ZIP read | Compare the final names, not just the folder names. |
| Set the type of `Video/a.mp4` to `1` | `MediaTypeMismatch` | The extension indicates video. Restore type `2`. |
| Move only the `Audio/B/x.ogg` row to location `3` | No error. One more row has no match. | Expect `kandidat=1`, `tanpa=2`, `molru-unik=2`. The other audio row still uses the Preload package. |

The last case distinguishes an invalid record from a valid record with
no matching file. If the result still shows two candidates, check the
location comparison before changing the path logic.

## What the four investigations established

These are results from the technical chapters for Steam build `27374523`.
Our small tests exercise the rules, not the original installation.

### Chapter 13 · Trace a name to a possible reader

[Chapter 13](../../13-definisi-karakter.md) follows `Includes` entry 25 in
`Excel.zip` to `defaultcharacterexceltable.bytes` (B16). A23 shows two
ways to look up data: a cache can use the base name, while a map can
use the full path to find the archive. A cache is a saved result that
can avoid a second read. A matching name alone cannot identify the route.

A24 checks the actual type supplied to a generic loader, a function
that works with several types. It also finds a transformation before
parsing and a method selected by name at runtime. A25 follows `CharacterId`
to a lookup. Only the successful branch passes `Level` to `CharacterDB.Level`.
This is a static trace. It does not establish the row value, the active
reader in a session or ownership of a character.

### Chapter 14 · Test membership per archive

[Chapter 14](../../14-anggota-tabel.md) tests a competing explanation:
could two swapped ZIPs pass if the total count and combined names still
matched? [K-05](../../kontrak/anggota-tabel.md) registers names one archive
at a time and marks each match. Earlier names stay marked. Later names
are not available yet. The swap fails. The measured totals were 84
Preload members and 6,892 GameData members in 6,461 ZIPs. These are
6,976 member names, not 6,976 archives.

### Chapter 15 · Find the location and the package rule

[Chapter 15](../../15-jalur-media.md) checks the reader and writer to
establish the order of the two integers (A26). A27 follows the key to
the selected root directory. A28 finds a path operation that appends
`.molru` to the parent directory name. This suggested a test on disk.
Trying every ancestor produced multiple candidates for 23,795 entries.
Using only the immediate parent removed that ambiguity. Files with the
same relative name in Preload and GameData can have different contents.

### Chapter 16 · Compare the inventory with an independent count

[Chapter 16](../../16-inventaris-media.md) compares [K-06](../../kontrak/jalur-media.md)
with the independent Python count B17. Of 75,966 entries, 505 matched
directly and 75,461 matched 1,180 distinct package names. Neither the
both nor the missing category had entries. Eight files remained unused:
`1,693 - 505 - 1,180 = 8`. A match tells us where to look. It cannot
confirm package contents or a client's choice between two sources.

## Assemble the full modes and check the command line

1. [src/main.zig](../../../src/main.zig) selects the mode. `anggota` takes
   `Resource`; `media` takes `StreamingAssets` so it can reach the InBuild
   directories too. Each mode calls `Pair.read` for its own catalog.
2. [src/catalog.zig](../../../src/catalog.zig) supplies `Tables.next` and
   `Members.next` for ZIP paths, or `MediaEntries.next` for media rows.
   These replace `expected_names` and `entries`.
3. [src/members.zig](../../../src/members.zig) uses `inspect`, `basename`,
   `verify`, `checkEnd` and `checkDirectory`. Replace the two flags with a
   map across archives. Read the end record and a bounded directory from
   disk. Check duplicate archives, compression method, flags and space
   for each local record. Our sample skips these extra checks.
4. [src/media.zig](../../../src/media.zig) replaces the repeated search of
   `disk` with `Group.scan` and per-location maps. `measure` calls
   `validate` and `Summary.record`. The scan copies names because the
   directory iterator reuses its buffer. The sample uses constant strings.
5. [tests/regresi_cli.py](../../../tests/regresi_cli.py) builds temporary
   catalogs, ZIPs and directories. `anggota` tests swaps, duplicates and
   damaged headers. `media` tests the five rows above, wrong locations,
   case changes and invalid keys. `check` verifies output and exit status.

To exercise the full tools separately, use Python with `xxhash` and the
project build. The script runs all tools, so build them first:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 build test -j1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 build -Doptimize=ReleaseSafe -j1
python -B .\tests\regresi_cli.py
```

Look for `kei-katalog anggota: lulus` and `kei-katalog media: lulus`.
The five tests above run only the practice program. It reads one ZIP
directory for exactly two names and compares rows with a fixed inventory.
It does not extract members, verify their CRCs or open media packages.

## What comes next

ZIP membership requires one match per expected name in the right archive.
Media counts require a separate record of which files have already been
used. [T09](T09-ccdb.md) takes the next step: following references between
tables in a different binary catalog.
