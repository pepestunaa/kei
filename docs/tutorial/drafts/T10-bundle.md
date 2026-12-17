# T10 · Match a bundle to a file

A catalog asks for `a.bundle` in **Preload**, size 3 bytes. Preload
has a 2-byte file with that name. **GameData** has a 3-byte file with
the same name. Did we find a match? **No.** We found one file of the
wrong size and one extra file. The group is part of the lookup key.

## What you will build

A **bundle** is a file that can hold several assets. An **inventory**
lists the files we expect or the files we found. We will build the
expected inventory from catalog rows, then check it against a second
list of file names and lengths. We will count matches, size differences,
missing files and extra files without reading file contents.

Start with [T09: CCDB references](T09-ccdb.md). Review
[T04: maps and memory](../README.md#urutan-belajar) for allocators and optional values,
[T06: JSON values](../README.md#urutan-belajar) for types, and
[T08: members and media](T08-members-media.md) for matching two lists.

## Prepare the Windows workspace

Open PowerShell at the repository root. The [project script](../../../zig.ps1)
selects Zig and checks its version. See the [setup guide](../../04-toolchain.md)
if the compiler is missing.

```powershell
Set-Location 'D:\coding\Kei'
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 version
```

Expected output: `0.17.1`. Open [praktik/bundle.zig](../praktik/bundle.zig)
in a text editor. Start with `ids_demo`, `rows_demo` and `files_demo`.
Then follow `splitId → size → List.add → List.scan` inside `compare`.
`main` prints the results. All data lives in memory. The example needs
no installation, profile or game files.

## Start with two packing lists

Think of Preload and GameData as separate boxes. Put a packing list
on each box. When you find an item, cross its name off **that box's**
list. Check the size after crossing off the name. Otherwise a short
file might count as both missing and extra.

For the opening example, the lists and the files look like this:

```text
           Expected          Found              Result
Preload    a.bundle, 3       a.bundle, 2        different size
GameData   (empty)           a.bundle, 3        extra
```

The second test uses this exact example. For `main`, add two expected
GameData files: `a.bundle` at 4 bytes and `b.bundle` at 5 bytes.
Give GameData a 4-byte `a.bundle` and a 1-byte `extra.txt` instead.
This gives us all four outcomes in one run.

## Step 1 · Read the ID from the row

An **internal ID** is text that tells us how to locate an item. A row
stores an index into a separate list of IDs. For this exercise, every
row describes a bundle. We start after the binary reader has decoded
the row and converted its options to UTF-8 text.

**Illustration · the input types in `bundle.zig`**

```zig
const Group = enum { preload, game_data };
const Key = struct { group: Group, name: []const u8 };
const Row = struct { id: usize, json: []const u8 };
const File = struct { group: Group, name: []const u8, bytes: u64 };
```

An `enum` limits a value to named choices. `.preload` is short for
`Group.preload` where Zig already knows the type. A `Key` groups
the two values needed for a lookup. `Row.id` is an index, while
`File.bytes` is a length. `u64` can hold lengths above 4 GiB.

`compare` receives `ids: []const []const u8`. Read that from the
outside in: a read-only slice of read-only byte slices, one per ID.
The other inputs are `[]const Row` and `[]const File`. The example
deliberately stores the IDs in reverse order:

```text
row 0 -> id 2 -> Preload  / a.bundle     options say 3
row 1 -> id 1 -> GameData / a.bundle     options say 4
row 2 -> id 0 -> GameData / b.bundle     options say 5
```

Check `row.id < ids.len` before reading `ids[row.id]`. If you used
the row number for the lookup, row 0 would assign 3 bytes to
GameData's `b.bundle`. The total would still be 12. The separate
group totals would expose the mistake.

## Step 2 · Turn the ID into a group and a name

`splitId` takes one byte slice and returns `!Key`. It recognizes two
literal prefixes. The backslash at the end is part of each prefix.

| Example ID in the actual text | Group |
|---|---|
| `{PlatformUtils.AddressablePreLoadPath}\a.bundle` | Preload |
| `{PlatformUtils.AddressableLoadPath}\a.bundle` | GameData |

In a Zig string, write `\\` to represent one backslash. `++` joins
a prefix and a file name at compile time. `std.mem.cutPrefix` returns
an optional slice: the text after the prefix if it matches, or `null`.
`if (...) |rest|` gives the matching slice a name. An unknown prefix
causes `InvalidBundlePath`.

**Illustration · checking the name in `splitId`**

```zig
const stem = std.mem.cutSuffix(u8, key.name, ".bundle") orelse return error.InvalidBundleName;
if (stem.len == 0 or !std.ascii.isAlphanumeric(stem[0])) return error.InvalidBundleName;
```

The **stem** is the part before `.bundle`. The first check requires
that exact suffix. The second rejects an empty stem before reading
its first byte. The loop that follows allows ASCII letters, digits,
periods, underscores, hyphens and apostrophes. The first character
must be a letter or digit. Keep the complete name, including the
suffix, for the lookup. The returned slice borrows the original ID.

## Step 3 · Read the size without changing its type

For row 0, the JSON text is `{"m_BundleSize":3}`. We need an integer,
not the string `"3"` or the decimal `3.0`. First read a general JSON
value. Only convert it after checking the type.

**Illustration · `size`**

```zig
const Fields = struct { m_BundleSize: std.json.Value };
const parsed = try std.json.parseFromSlice(Fields, alloc, json, .{ .ignore_unknown_fields = true });
defer parsed.deinit();
const value = parsed.value.m_BundleSize;
if (value != .integer or value.integer <= 0) return error.InvalidBundleSize;
return @intCast(value.integer);
```

`Fields` requires the named field and lets the parser skip unrelated
ones. `std.json.Value` stores a **tag** that identifies the kind of
value. `or` stops as soon as the first condition is true. That keeps
us from reading `.integer` on a string. A positive `i64` fits the
return type `u64`, so `@intCast` can convert it safely.

`alloc` supplies temporary storage. `defer parsed.deinit()` releases
it when `size` returns, even on a later error. The returned number
is a copy. It needs no memory from the JSON parser.

## Step 4 · Build one map per group

`compare` creates two `List` values. Each holds a byte total and a
`std.StringHashMapUnmanaged(u64)`. The map associates each name with
its expected size. `Unmanaged` means we pass an allocator to operations
that allocate or free storage. The map borrows the name bytes, so the
IDs must outlive the map.

**Illustration · `List.add`**

```zig
const total = try std.math.add(u64, list.bytes, n);
const slot = try list.expected.getOrPut(alloc, name);
if (slot.found_existing) return error.DuplicateBundle;
slot.value_ptr.* = n;
list.bytes = total;
```

`list: *List` lets this function change the caller's list. Checked
addition returns `Overflow` if the total cannot fit. `getOrPut`
returns a slot for the key. Unlike an unconditional replacement, it
lets us reject a duplicate **before** overwriting the old size.
`value_ptr.*` writes through a pointer into the new slot. Commit the
total only after insertion succeeds.

Two names can be equal across groups. A repeated name in one group
is an input error even if no files exist. `compare` sets up `defer`
for each map so both are released on success or failure. `main` uses
`std.heap.page_allocator`. Tests use `std.testing.allocator` so the
test runner can report leaked allocations.

## Step 5 · Remove each name once and trace the counts

Save the catalog counts and byte totals in `Summary` **before** calling
`List.scan`. A scan consumes its map. It receives the group, the file
list and a pointer to shared counters, `counts: *Counts`. It returns
`void`: its result is the change to the map and counters.

**Illustration · one iteration of `List.scan`**

```zig
if (file.group != group) continue;
const pair = list.expected.fetchRemove(file.name) orelse {
    counts.unused += 1;
    continue;
};
if (file.bytes == pair.value) counts.same += 1 else counts.different += 1;
```

`fetchRemove` returns the removed name and size, or `null`. The
`orelse` block handles a file that was never requested in that group.
At the end of each scan, add the number of remaining names to `missing`.
The two scans share counters but never share maps.

| Event | Preload still expects | GameData still expects | Counter change |
|---|---|---|---|
| After all three `add` calls | `a:3` | `a:4`, `b:5` | None |
| Preload `a.bundle`, 2 bytes | Empty | `a:4`, `b:5` | `different` → 1 |
| GameData `a.bundle`, 4 bytes | Empty | `b:5` | `same` → 1 |
| GameData `extra.txt`, 1 byte | Empty | `b:5` | `unused` → 1 |
| End of GameData scan | Empty | `b:5` | `missing` → 1 |

Check both sides independently. `same + different + missing = 3`
catalog rows. `same + different + unused = 3` files. The expected
byte totals come from the catalog: 3 and `4 + 5 = 9`. The 2-byte
file cannot change either total.

## Run the inventory and its tests

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 fmt docs/tutorial/praktik/bundle.zig
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 run docs/tutorial/praktik/bundle.zig
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 test docs/tutorial/praktik/bundle.zig
```

`fmt` was silent on the formatted file. `main` printed these two lines
to standard error with `std.debug.print`:

```text
Bundle: Preload=1, GameData=2, byte-Preload=3, byte-GameData=9
Berkas: cocok=1, berbeda=1, hilang=1, sisa=1
```

The labels follow the CLI: `cocok` means a match, `berbeda` a size
difference, `hilang` a missing file and `sisa` an extra file. Here
is the test output:

```text
1/4 bundle.test.reversed IDs and all four outcomes...OK
2/4 bundle.test.a match in the wrong group is still an extra file...OK
3/4 bundle.test.the size must be a positive integer...OK
4/4 bundle.test.reject bad names, invalid indexes and duplicate pairs before scanning...OK
All 4 tests passed.
```

## Debug the first difference and try a change

| Symptom | Check first | Correction |
|---|---|---|
| Preload has 5 bytes instead of 3 | Row 0 uses ID 2 | Look up `ids[row.id]`, not `ids[0]`. |
| `InvalidBundlePath` | The separator in the ID | Use one backslash in the text, written `\\` in Zig. |
| `InvalidBundleName` | The stem and exact suffix | Use a single name such as `a.bundle`, not `../a.bundle`. |
| `InvalidBundleSize` | The JSON type before conversion | Use a positive integer, not a quoted number. |
| A short file also appears missing | The point where you remove the name | Remove it on a name match, before comparing lengths. |

**Optional experiment.** In a scratch copy, change only the first
`files_demo` length from 2 to 3. Run the copy. Expect the first line
to stay the same and the second line to read:

```text
Berkas: cocok=2, berbeda=0, hilang=1, sisa=1
```

The first test checks this change on a copy of the file list. Restore
the length before running the original tests. For a failure
case, look at `twice` in the last test. It repeats row 0 with an empty
file list. The test expects `DuplicateBundle`. If it reports two
missing files instead, the duplicate check happened too late.

## What the Windows research established

These are recorded findings for Steam Windows build `27374523`, from
[chapter 17](../../17-bundle-windows.md) and [chapter 18](../../18-inventaris-bundle.md).
They explain why the example checks groups and lengths separately.

- **Observed in the artifacts, A29.** Two `PlatformUtils` properties
  point to `Preload/Windows` and `GameData/Windows`. Splitting an ID
  on `/` failed. The separator inside the ID was `\`. An early naming
  rule also rejected 141 names: 134 had another period and seven had
  an apostrophe.
- **Observed in the artifacts, A30.** The options store `m_BundleSize`
  as `Int64`. A separate calculation can return zero for a local path.
  The stored length is not a prediction of network traffic.
- **Independent check, B18.** The [Python inventory](../../lampiran.md)
  matched 243 Preload and 27,324 GameData files, totaling
  17,824,373,034 bytes. Location 9 used ID 9 and offset 7,057 in
  the extra block. The expected and observed lengths were both
  45,274 bytes. ID 9 matching location 9 could hide a wrong lookup.
  That is why the synthetic test reverses the IDs.

## Assemble the full K-07 mode

Follow [K-07](../../kontrak/bundle-windows.md) and the shared
[K-04 reader](../../kontrak/katalog-windows.md). The full command is
`kei-ccdb.exe bundle <resource-directory>`. The regression suite below
supplies a temporary resource directory. No profile is needed.

1. In [src/ccdb.zig](../../../src/ccdb.zig), `main` selects
   `inspectBundles`. It reads the Windows catalog and marker and
   passes `&inv` to `parseCatalog`. Store each ID's byte position.
   Follow the index in each provider 0 row. Do this for **all** bundle
   locations, including those outside the dependency lists.
2. `Cursor.extra` reads tag 7, two type names and a byte slice.
   In [src/bundles.zig](../../../src/bundles.zig), `Options.size`
   checks the full assembly and class names. It copies the bytes to
   storage aligned for `u16` and converts UTF-16LE to UTF-8 before
   parsing JSON. Our example starts with that UTF-8 text. Production
   reuses temporary memory after each record.
3. `Inventory.add` and `Group.add` build the maps. `Inventory.compare`
   saves their counts and calls `Group.scan` for both required folders.
   Replace `files_demo` with direct directory entries. Windows returns
   names and logical lengths (`EndOfFile`) in 64 KiB pages. Skip
   directories, devices and entries that redirect to another path.
   Count every remaining regular file, even `extra.txt`.
4. The production CLI prints to standard output after both scans
   finish. Exit 0 means a completed measurement, even with differences.
   Bad inputs give 1 without a summary. A wrong argument count gives 2.

The first implementation opened each file to ask for its size and
ran past 120 seconds. Reading directory pages avoided those opens.
To check the page boundary, the CLI test adds 300 long names and
checks that only the extra count rises, from 1 to 301.

## Check the executable with synthetic directories

[build.zig](../../../build.zig) builds both modes into one executable.
Use Python 3.12 with `xxhash` installed for the full regression suite.
If you just ran these commands in T09 on the same sources, its results
already cover both modes.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 build test -j1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 build -Doptimize=ReleaseSafe -j1
python -B ./tests/regresi_cli.py
```

Both build commands ran silently. These are the two relevant lines
from the Python output:

```text
kei-ccdb: lulus
kei-ccdb bundle: lulus
```

Open `bundle` in [tests/regresi_cli.py](../../../tests/regresi_cli.py)
(lines 415–501). It writes a full synthetic catalog, marker and files.
It checks the opening example, reversed IDs, missing folders, invalid
UTF-16, bad sizes, duplicate names and broken K-04 references. Its
`check` helper verifies the exit code and both output streams. This
tests the real executable as a separate process.

## What the counts can tell you

The miniature reads IDs and JSON and compares in-memory file metadata.
It does not decode the CCDB container or call Windows directory APIs.
Even the full inventory cannot distinguish two different files of
equal length with the same group and name. The client's actual file
choice and any download remain unknown. In
[T11: accounts and missions](../T11-accounts-missions.md), we will apply the
same distinction to a stored balance, a cost and a transaction result.
