# T09 · Follow a key through a CCDB catalog

Two copies of an index have the same number of keys. Their labels also
match. Can one copy still point to the wrong place? **Yes.** We will read
two small binary tables, follow each reference, then change one byte to
see which checks catch it.

## What you will build

The [complete program](../praktik/ccdb.zig) compares two copies of a
52-byte index. It reports three comparisons: the index bytes, the
raw label bytes and the label text. It rejects a broken reference before
printing a result. This is the core of the `kei-ccdb` comparison mode.

Review [T01: Zig basics](../README.md#urutan-belajar) for slices, `try` and tests,
[T07: binary catalogs](T07-catalog.md) for byte order, and
[T08: members and media](T08-members-media.md) for comparing lists.
Use [T02: evidence](../README.md#urutan-belajar) when we move from examples to client
observations.

## Prepare the tools on Windows

Open PowerShell in the repository root. Use a text editor to follow
`Cursor`, `parse`, `marker`, `compare` and `main` in that order.
The [project script](../../../zig.ps1) checks the compiler version before
running Zig. If the compiler is missing, follow the [setup guide](../../04-toolchain.md).

```powershell
Set-Location 'D:\coding\Kei'
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 version
```

Expected output: `0.17.1`. The example contains all its data. It needs
no game, profile or network. Each Zig fragment below is an illustration
from the complete program, not a separate command.

## Start with two index cards

Imagine a library. Card `a` lists shelf 0. Card `b` lists shelf 1.
The shelf also has a label that tells you its main card. This gives
you a second way to check the list.

```text
key number   key text   bucket (list of locations)   primary key on shelf
    0           a       [0] -----------------------> location 0 says 0
    1           b       [1] -----------------------> location 1 says 1
```

A **key** is a lookup value. A **location** is a numbered record.
A **bucket** holds the location numbers for one key. Each number in
the list is one **reference**, also called a link. A location may occur
under several keys. It must occur under its **primary key** at least once.
The example uses `primary = { 0, 1 }` in place of two location records.

Now change the second list to `[0]`. Both numbers still fit the range
from 0 through 1, and we still have two references. But location 1 has vanished
from its own list. This is why the reader checks the reverse direction.

## Step 1 · Write down the bytes before reading them

The sample contains two **blocks**. Each starts with its payload length
in bytes, excluding the four bytes used for that length. Each payload
starts with a count. All numbers below are decimal unless marked as hex.

```text
sample     0..3     4..19          20..23    24..51    (inclusive)
          [ 16 ][ key payload ]   [ 28 ][ bucket payload ]

keys       count=2 | tag=0 length=1 a | tag=0 length=1 b
buckets    count=2 | offset=4 n=1 [0] | offset=10 n=1 [1]
```

Look at `keys_block` and `buckets_block` in the source. `++` joins
compile-time byte strings. `"\x10\x00\x00\x00"` encodes 16 as a
little-endian `i32`. A **tag** is one byte that selects a format.
Tag 0 means a length followed by ASCII text. Each key here needs
`1 + 4 + 1 = 6` bytes. Each bucket needs three four-byte numbers.
So the payloads take `4 + 2 × 6 = 16` and `4 + 2 × 12 = 28` bytes.

An **offset** is a distance in bytes from a specified starting point.
Bucket offsets start at the first byte of the **key payload**, including
its count. The first tag is at offset 4. The next is at `4 + 6 = 10`.
The second tag is at byte `4 + 10 = 14` in `sample`. A key number,
a byte offset and a location number serve different purposes.

## Step 2 · Give each block its own cursor

A cursor stores a read-only slice, `data: []const u8`, and the position
of the next byte, `pos: usize`. A `struct` groups these fields and the
functions that use them. `usize` is Zig's unsigned type for lengths and
indexes. Start `pos` at zero.

**Illustration · `Cursor.take`**

```zig
fn take(c: *Cursor, n: usize) ![]const u8 {
    if (n > c.data.len - c.pos) return error.Truncated;
    const start = c.pos;
    c.pos += n;
    return c.data[start..c.pos];
}
```

`*Cursor` points to the caller's cursor, so a successful call moves
the caller's `pos`. The returned slice borrows the input bytes. The
end position is excluded. `!` allows a slice or an error. The check
uses the remaining length before adding `n`. If it fails, `pos` stays
where it was.

`natural` takes four bytes and calls `std.mem.readInt(i32, bytes[0..4],
.little)`. The fixed range gives Zig the required width. Read a signed
number first so that `-1` fails with `NegativeValue`. Only then does
`@intCast(n)` convert it to the return type, `usize`.

**Illustration · `Cursor.block`**

```zig
const n = try c.natural();
return .{ .data = try c.take(n) };
```

`.{ ... }` builds the return type, `Cursor`, with its default position
of zero. The parent moves past the whole payload. The child can see
only that payload. After `outer.block()` twice, `outer.pos` is 52,
but `keys.pos` and `buckets.pos` are both zero. `finish` takes a
cursor by value and checks that its position equals its length. It
does not advance the cursor. Check all three cursors.

## Step 3 · Walk both tables together

`parse(data)` returns `!Summary`: a key count and a link count, or
the first error. First read both counts. They must match and be positive.
For each key, compare the next bucket offset with the current key
position **before** reading the tag. Then read the ASCII key, the list
length and its location numbers.

**Illustration · inside the inner loop in `parse`**

```zig
const loc = try buckets.natural();
if (loc >= primary.len) return error.InvalidIndex;
if (seen[loc]) return error.DuplicateLocation;
seen[loc] = true;
if (primary[loc] == i) found[loc] = true;
result.links += 1;
```

`[primary.len]bool` is an array with one true/false flag per location.
`@splat(false)` sets every flag to false. Create `seen` again for
each bucket so a second mention in the **same** list fails. Keep
`found` across **all** buckets so we can check every primary key at
the end. The reader needs no heap allocation for these two arrays.

Trace the positions with pencil and paper. Each position is relative
to its own payload. `F` means false and `T` means true.

| Operation | `keys.pos` | `buckets.pos` | `found` | Links |
|---|---:|---:|---|---:|
| Read the two counts | 4 | 4 | F, F | 0 |
| Check offset 4, read `a`, follow `[0]` | 10 | 16 | T, F | 1 |
| Check offset 10, read `b`, follow `[1]` | 16 | 28 | T, T | 2 |

Both end positions equal the declared lengths. If a count is correct
but a block still has unread bytes, `finish` returns `UnexpectedTail`.

## Step 4 · Compare the labels separately

`Pair` holds two borrowed slices: `data` for the index and `raw` for
the marker, a short label stored beside it. `marker` accepts 32 lowercase
hexadecimal digits (`0`–`9`, `a`–`f`) followed by nothing, LF (`0A`)
or CRLF (`0D 0A`). It returns just the digits. It does not compute a hash.

**Illustration · `compare`**

```zig
const first = try parse(a.data);
const same = eql(u8, a.data, b.data);
if (!same) _ = try parse(b.data);
```

`eql` is a short name for `std.mem.eql`. It compares lengths and byte
values. Equal bytes let us reuse the first result. Otherwise `_ = try`
discards the second summary but still propagates an error. In both cases,
compare the raw markers and then the slices returned by `marker`.

`main` gives the second marker a CRLF ending. It prints the first
summary and all three comparisons with `std.debug.print` on standard
error. `{d}` formats a decimal number and `{s}` formats text. Only
`main` prints; the reader leaves its inputs intact.

## Run the complete reader and check its tests

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 fmt docs/tutorial/praktik/ccdb.zig
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 run docs/tutorial/praktik/ccdb.zig
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 test docs/tutorial/praktik/ccdb.zig
```

`fmt` was silent on the formatted file. I got this output from `run`:

```text
Indeks pertama: kunci=2, rujukan=2
Perbandingan: indeks=sama, hash-mentah=berbeda, hash-teks=sama
```

`kunci` means keys and `rujukan` means references. The index is the
same (`sama`), the raw markers differ (`berbeda`), and the text matches.
Here is the `test` output:

```text
1/5 ccdb.test.CRLF changes only the raw marker...OK
2/5 ccdb.test.different bytes can have the same counts and marker...OK
3/5 ccdb.test.reject a bad copy at the first broken reference...OK
4/5 ccdb.test.a location can appear in two lists but not twice in one...OK
5/5 ccdb.test.reject a short block, trailing data and a lone CR...OK
All 5 tests passed.
```

## Find the first wrong byte

The tests use `var copy = sample.*` to copy the byte array into writable
storage. `&copy` passes its address so the reader can borrow the bytes.
`expectError` passes only if the reader returns the named error.

| Change in a fresh copy | First failed check | Repair |
|---|---|---|
| `copy[15] = 2` | The second key asks for two bytes. Only `b` remains. `Truncated` | Restore length 1. Never extend the child slice into the next block. |
| `copy[40] = 9` | The second bucket starts at `24 + 4 + 12`. It says 9 while `keys.pos` is 10. `InvalidKeyOffset` | Restore 10, not the absolute position 14. |
| `copy[48] = 2` | Index 2 is outside the two locations. `InvalidIndex` | Use 1. |
| `copy[48] = 0` | Index 0 fits, but `found[1]` stays false. `MissingPrimary` | Point the second list back to location 1. |

The fourth test adds a reference. The second bucket now lists `[0, 1]`.
Its payload grows by four bytes, so the bucket block declares 32 bytes.
The reader counts three links to two locations. Change byte 52 from
1 to 0 and that list becomes `[0, 0]`. `DuplicateLocation` occurs before
the final primary key check.

**Optional experiment.** Test the claim that equal counts and labels
prove equal content. In a scratch copy, use `copy[13] = 'x'` and give
both pairs the same `digits`. Byte 13 is the `a`, not its length.
Predict the three comparisons before reading the second test. It checks
that only `same_data` is false and that both summaries remain equal.
For a second experiment, append `"\r"` alone to the marker. The last
test checks `InvalidMarker`. A general whitespace trim would hide this
mistake.

## How the Windows catalog led to K-04

The following results come from [chapter 11](../../11-katalog-windows.md)
and [chapter 12](../../12-pemeriksa-ccdb.md) for Steam Windows build
`27374523`. The 52-byte example does not reproduce these measurements.

- **Observed in the artifacts, A20–A22.** A path called `Remote` can
  resolve to `file://`. A reader removes CR and LF. A possible writer
  calls `WriteLine`. The binary reader checks `CCDB` and version 1.
  After the header, it reads four blocks.
- **Observed in the artifacts, B15.** The two catalogs matched across
  72,746,683 bytes. Only the profile marker ended in CRLF. The
  [independent Python check](../../lampiran.md) counted 353,201 keys,
  265,742 locations and 1,639,600 links. These are comparison results,
  not constants for `parse`.
- **Hypothesis.** `WriteLine` could explain the extra CRLF. To identify
  the writer, we would need the path choice and the write in the same
  session. The file name alone cannot show a download.
- **Local design decision.** [K-04](../../kontrak/katalog-windows.md)
  allows line endings only at the end. A direct MD5 check of the
  catalog did not reproduce the marker. Its formula remains unknown.

## Assemble the full comparison mode

Use [src/ccdb.zig](../../../src/ccdb.zig) as the working reference.
Extend the small reader in this order:

1. In `Pair.read` and `readFile`, replace the embedded pairs with
   `Catalog/Windows/catalog_Windows.{bytes,hash}` under the resource
   root and `catalog_Remote.{bytes,hash}` under the profile root.
   Limit each catalog to 96 MiB and each marker to 34 bytes.
2. In `parseCatalog`, read the header, providers and internal IDs before
   the blocks. `Cursor.text` uses seven bits per length byte: hex
   `9b 02` means `27 + 2 × 128 = 283` bytes. Reading a four-byte
   length here would move every later field. Read the types and final
   prefix count after the blocks.
3. Add the location and extra blocks. Check for exactly `28 × count`
   bytes after the location count before allocating rows. Each row
   has seven `i32` fields. Replace `primary` with the real primary key
   field. Add key tags 1 and 4. Track `last_bucket` per location to
   avoid clearing a large flag array for every key.
4. Check dependencies. A provider 1 asset points to a bucket that
   must contain only provider 0 bundles. In B15, location 27567 points
   to bucket 333197, which lists 9, 27327, 27463 and 27324. These
   are location numbers, not byte offsets. T10 follows one of them.
5. Connect `main → inspect → parse → parseCatalog`. The comparison
   mode passes `null` for the optional bundle inventory. Print both
   summaries only after both inputs pass. Exit 0 means a completed
   comparison, 1 means an input or read error, and 2 means wrong usage.

[build.zig](../../../build.zig) already registers `kei-ccdb`. To test it
with synthetic files, use Python 3.12 with `xxhash` installed. The
first two commands ran silently here. The last command runs the full
CLI (command-line interface) suite.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 build test -j1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 build -Doptimize=ReleaseSafe -j1
python -B ./tests/regresi_cli.py
```

Look for this exact line among the results:

```text
kei-ccdb: lulus
```

In [tests/regresi_cli.py](../../../tests/regresi_cli.py), `ccdb_bytes`
and `ccdb` (lines 337–412) build a full catalog independently with
Python's `pack`. The tests change only the second copy, check exit
codes and both output streams, and verify the input bytes. The
standalone `test` command above is still needed: `build test` runs
the production modules, not the tutorial files.

## What you can conclude

The example checks two real block layouts with ASCII keys and two
fixed locations. It cannot open a complete CCDB file. A valid index
can differ from another valid index even when both markers match.
Neither result identifies the source of the bytes. In
[T10: bundle inventory](T10-bundle.md), we will turn a location into
a group, a file name and an expected size.
