# T07 · Read a binary catalog and check the files it lists

**How can a catalog pass its hash check while a database fails its CRC check?**
The two checks read different bytes. We will build a small version of
`kei-katalog`, then change one byte in each input to see which check fails.
By the end you can also find the first field that a reader misinterprets.

## What you need

Start with [T01](../README.md#urutan-belajar) for integers, slices, `try` and tests,
[T02](../README.md#urutan-belajar) for evidence and [T04](../README.md#urutan-belajar) for borrowed
memory and `orelse`. If you just finished [T06](../README.md#urutan-belajar), keep the
distinction between a missing list and an empty list in mind.

Use Windows x64, PowerShell and a text editor. Start at the repository root.
The [project script](../../../zig.ps1) selects Zig and checks its exact version.
If the compiler is missing, follow [the setup guide](../../04-toolchain.md).

```powershell
Set-Location 'D:\coding\Kei'
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 version
$file = 'docs/tutorial/praktik/catalog.zig'
```

Expected version: `0.17.1`. Keep this PowerShell window open so `$file`
stays defined. Open [the complete program](../praktik/catalog.zig) beside
this lesson. It contains two small catalogs, two decimal hash values and
nine bytes that stand in for a database. It needs no game files or arguments.
The Zig excerpts below illustrate steps in that file.

## Start with three bytes and a pencil

Imagine a strip of paper with three boxes: `02 01 21`. These are hex
numbers: two digits describe one byte. The reader must take a two-byte
unsigned integer (`u16`) and leave the third byte alone.

**Little-endian** means the least significant byte comes first. The first
byte counts units, the next counts groups of 256. We get `2 + 1 × 256 = 258`.
Reading the other way gives `513`. The third byte, hex `21`, is ASCII `!`.
ASCII assigns numbers to letters and other characters.

Illustration from the first test:

```zig
var p = Reader{ .remaining = "\x02\x01!" };
try std.testing.expect(try p.integer(u16) == 258);
try std.testing.expectEqualStrings("!", p.remaining);
```

`\x02` stores one byte, unlike the two printable characters `"02"`.
`Reader` is a `struct`, a type that groups data and functions. Its `remaining`
field holds the unread slice. This moving view is called a **cursor**.
The second assertion catches a reader that returns 258 but forgets to move.

## Step 1 · Read one integer without stepping past the end

In `Reader.integer`, first decide how many bytes to take. Then read and move.

Illustration:

```zig
fn integer(self: *Reader, comptime T: type) !T {
    const n = @sizeOf(T);
    if (self.remaining.len < n) return error.Truncated;
    const value = std.mem.readInt(T, self.remaining[0..n], .little);
    self.remaining = self.remaining[n..];
    return value;
}
```

- `*Reader` points to the caller's reader. `p.integer(u16)` lets the method
  change `p.remaining`. The slice has type `[]const u8`: we can move the view,
  but cannot write through it. The program owns the original byte strings.
- `comptime T: type` takes a type known at compile time. For `u16`,
  `@sizeOf(T)` is 2 and `!T` means a `u16` or an error. For `i32`, the
  same code reads four bytes and can return a negative number.
- `0..n` excludes `n`. The length check makes both slices safe. `.little`
  tells `readInt` which end holds the low byte. On a short read, this
  method returns before moving. A longer operation can fail **after**
  reading several fields, so start with a fresh cursor when retrying.

## Step 2 · Decode a name, then a record

A **catalog** is a list of records, like a packing list. Each **field**
has a position and a type. There are no commas to tell us where a field
ends. The `name` constant encodes `a.db` like this:

```text
fb ff ff ff      04 00 00 00      61 2e 64 62
inverted length  character count  a  .  d  b
```

Illustration from `Reader.text`:

```zig
const n = ~try self.integer(u32);
if (n == 0 or n != try self.integer(u32)) return error.InvalidLength;
if (n > self.remaining.len) return error.Truncated;
const slice = self.remaining[0..n];
```

`~` flips every bit. `0xfffffffb` becomes `0x00000004`. The same stored
bits would mean `-5` as an `i32`. We read them as `u32` so the result can
serve as a length. The second number must also be 4 because this reader
accepts only nonempty ASCII text. The rest of `text` checks the characters,
moves past them and returns the borrowed slice. No allocation is needed.

Now read `prefix`, `name`, `table` and `media` at the top of the file.
`++` joins constant byte strings. `zero` is four zero bytes. An **offset**
is a byte position counted from zero. Use `47 - p.remaining.len` to track the
next offset in `readDatabase` for this input.

| Offset before → after | Operation | Value or decision |
|---|---|---|
| 0 → 5 | `p.count()` | Tag `2`, then signed count `1` |
| 5 → 17 | `key = try p.text()` | Key `a.db` |
| 17 → 18 | `p.integer(u8)` | Tag `4` identifies this table record shape |
| 18 → 30 | `file = try p.text()` | Name `a.db` equals the key |
| 30 → 38 | `expected = try p.integer(u64)` | Stored CRC `3421780262` |
| 38 → 39 | `p.integer(u8)` | Flag `1`: Preload |
| 39 → 43 | `p.integer(i32)` | `-1`: no `Includes` list |
| 43 → 47 | `p.finish()` | Four zero bytes and nothing left |

`eql` is a short name for `std.mem.eql`. `eql(u8, key, file)` compares
the bytes of both strings. We also require `a.db` because we have only
one database input. The CRC field occupies **eight** bytes even though
the permitted value fits in four. Reading four would leave the flag at
offset 34, where the next byte is zero.

## Step 3 · Read the media records and check the end

`countMedia` uses the same `count`, `text` and `finish` methods. Its
record shape differs. Follow the 52 bytes of `media`:

```text
0       5          20     21             40        44       48    52
| start | video/a  | tag 3 | Video/a.mp4  | i32 1   | i32 2  | end |
```

Illustration from `countMedia`:

```zig
while (i < n) : (i += 1) {
    _ = try p.text();
    if (try p.integer(u8) != 3) return error.UnsupportedMedia;
    _ = try p.text();
    _ = try p.integer(i32);
    _ = try p.integer(i32);
}
```

`while` repeats while its condition is true. The expression after `:`
increments `i` after each pass. `_ =` discards a successful value, but
`try` still passes errors to the caller. This lets us count complete
records without storing them. `finish` rejects extra bytes even if the
count was correct. T08 will use the two integers to find media files.

## Step 4 · Add two independent checks and connect `main`

A **checksum** is a number computed from bytes to detect changes. Here,
XXH32 is a fast hash with initial value (seed) `0`. CRC-32/ISO-HDLC is a
different calculation. Neither proves who created the input.

```text
table (47 bytes) ── XXH32 ── compare with "725546267" ──┐
media (52 bytes) ── XXH32 ── compare with "4033022361" ─┤
                                                        ↓
                                  count media, parse the table
                                                        ↓
db_bytes ("123456789") ── CRC-32 ── compare with the stored CRC
                                                        ↓
                                             print both results
```

`verifyHash` takes the catalog and its separate text marker. `cutSuffix`
removes one Windows line ending (`\r\n`) or one `\n` if present.
`orelse` selects the next option when there is no match. Only decimal
digits are allowed. The line ending belongs to the marker, never to the
bytes that go into XXH32.

Illustration from `verifyHash`:

```zig
const expected = std.fmt.parseUnsigned(u32, integer, 10) catch return error.InvalidHash;
const actual = std.hash.XxHash32.hash(0, data);
if (actual != expected) return error.HashMismatch;
```

`catch` maps a conversion error, such as a value too large for `u32`, to
`InvalidHash`. A valid number can still be wrong: that is `HashMismatch`.
Finally `readDatabase` compares `std.hash.Crc32.hash(contents)` with `expected` from
offset 30. I checked the constants independently with Python `struct`,
`xxhash.xxh32` and `zlib.crc32`. Computing the expected values from the
input inside `main` would hide accidental changes to the sample.

## Run the program and test failures

`fmt` formats the source. It prints nothing when the file is already
formatted. `run` compiles and calls `main`. `std.debug.print` writes to
the diagnostic stream; `{d}` prints a decimal integer.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 fmt $file
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 run $file
```

Observed output:

```text
Tabel: XXH32=725546267, a.db CRC-32=3421780262
Media: XXH32=4033022361, entri=1
```

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 test $file
```

Observed output:

```text
1/4 catalog.test.dua byte menjadi satu angka...OK
2/4 catalog.test.dua katalog dan satu basis data cocok...OK
3/4 catalog.test.penanda rusak, katalog berubah, isi berubah...OK
4/4 catalog.test.potongan, panjang palsu dan ekor tambahan...OK
All 4 tests passed.
```

The fourth test feeds `readDatabase` every incomplete prefix, from 0 to 46
bytes. `expectError` passes only for the requested error. Calling the
reader directly lets the test reach the broken field. With the original
marker, `main` would stop at the hash check first.

## Find the first difference

Try one change at a time in a private copy. Point `$file` at that copy,
repeat `run`, then undo the change. The third and fourth tests also
exercise these failures without editing the program.

| Experiment | First result to look for | What to check or restore |
|---|---|---|
| Put a space after the table marker digits, before `\r\n` | `InvalidHash` | Remove the space. Only one line ending is optional. |
| Pass `table ++ "!"` to `verifyHash` with the old marker | `HashMismatch` | Check the input length: 48 instead of 47. Restore `table`. |
| Change only `db_bytes` to `"123456780"` | `CrcMismatch` | Both catalog hashes still match. Restore the last digit of the database. |
| Pass `media ++ "!"` only to `countMedia` | `UnexpectedTail` | The record ends at 48. After four zeros, one byte remains. |

If the flag fails, first check that `p.remaining.len` is **9** just before the
flag. A value of 13 points back to the CRC width. Fix the earlier read
rather than accepting a new flag.

## From the sample to `kei-katalog` and chapter 05

[Chapter 05](../../05-pemeriksa-katalog.md) records the experiment behind
[contract K-01](../../kontrak/katalog-lokal.md). On Steam build `27374523`,
the table marker was `3410201042`. CRC-32 over that catalog gave
`3501112932`, so the CRC hypothesis failed. XXH32 with seed 0 matched
both catalog markers. CRC-32 matched all four database entries instead.
These are observations for two catalogs on one build.

To follow the full implementation, start at [the build file](../../../build.zig)
and trace these connections:

1. [src/main.zig](../../../src/main.zig): `main` sends the `Resource`
   directory to `inspect`. `Pair.read` replaces our literals with bounded
   reads of each `.bytes` and `.hash` pair. `catalog.verifyHash` checks them.
2. [src/catalog.zig](../../../src/catalog.zig): `Cursor` replaces `Reader`.
   `MediaEntries.next` and `Tables.next` return a record, `null` at the
   verified end, or an error. Keep calling `next` until `null` so the end
   gets checked. The reader covers the observed subset of the MemoryPack
   binary format.
3. For `.db`, `checkFile` in `main.zig` updates the CRC in 64 KiB blocks
   and checks the byte count. For `.zip`, the stored zero is no CRC
   reference. `Tables.next` reads a nonnegative `Includes` count and
   its names. K-01 checks that the archive exists as a regular file.
   Count both locations: 6,445 GameData ZIPs + 16 Preload ZIPs + 4 Preload
   databases = 6,465 table entries.
4. [tests/regresi_cli.py](../../../tests/regresi_cli.py): `text` and `pair`
   encode independent samples. `katalog` writes them in a temporary
   directory and `check` runs the executable. It checks status `2` for
   wrong usage, `1` for failure with no success output, and `0` for success.

For the full project, use the commands below after installing Python
with `xxhash`. They build all the tools because the regression script
runs all of them. These are separate from the four practice tests above.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 build test -j1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 build -Doptimize=ReleaseSafe -j1
python -B .\tests\regresi_cli.py
```

Look for `kei-katalog: lulus` among the script's results. The practice
program reads one database record in memory. It does not scan directories,
read ZIP lists or validate media locations. Neither a passing hash nor a
passing CRC shows that a game session used a file or needed a server.

## What comes next

You can now separate a damaged catalog, a malformed record and changed
database bytes. [T08](T08-members-media.md) follows the names inside ZIPs
and tests two possible locations for each media entry.
