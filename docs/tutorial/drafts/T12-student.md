# T12 · Students: separate identity, position, and display order

A library owns two copies of the same book. The stickers say 41 and 82.
The catalog lists both under title 7. If a shelf card says “7”, can you
tell which copy is on the shelf? You need the sticker as well.

## What you will learn

We will trace an ID through a lookup, count shelves and spaces separately,
convert a shelf number to an array index, and check how much information
a shorter record loses. Then we will apply these tools to the Student
inventory, team formation, presets, focus, and sorting.

Start with [T01 · Zig basics](../README.md#urutan-belajar), [T02 · Reading evidence](../README.md#urutan-belajar),
[T04 · Optional values and maps](../README.md#urutan-belajar), [T06 · Preset files](../README.md#urutan-belajar),
and [T11 · Account and mission data](../T11-accounts-missions.md). T11 ends with
two ways to update a collection. Here we ask which key each update uses.

## Set up the files and tools

Open [student.zig](../praktik/student.zig) beside the [appendix](../../lampiran.md).
Use Windows PowerShell at the repository root. The [wrapper](../../../zig.ps1)
selects the project compiler. See [book setup](../README.md) for installation.

```powershell
Set-Location 'D:\coding\Kei'
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 version
$l = Get-Content -Encoding UTF8 docs/lampiran.md
```

Expect `0.17.1`. `$l` holds the appendix as text. Keep the window open.
Zig runs the library example with built-in data. PowerShell will locate
checks in the text. You do not need a game installation or a profile.

## Step 1 · Look up a title from a copy number

**Synthetic example.** Put two rows on paper: `41 → 7` and `82 → 7`.
Look up 82 by scanning the first column. Stop at the second row and
read its **other** column. Try 99 next. No row matches.

Illustrative excerpt from `lookup` (find):

```zig
const Book = struct { copy: u16, title: u16 };
fn lookup(books: []const Book, copy: u16) ?u16 {
    for (books) |book| {
        if (book.copy == copy) return book.title;
    }
    return null;
}
```

`Book` groups a copy number (`copy`) and a title ID (`title`). Both
fit in an unsigned 16-bit integer, `u16`. Their type alone cannot tell
you which one to compare. `books` is a read-only slice of records.
The caller owns the array. `lookup` borrows it during the call and returns
a number or `null`, never a pointer to the record.

In `main`, `[_]Book` asks Zig to count the entries in the literal.
`&books` takes the array's address. Zig can use it as a slice because
the parameter supplies the element type and the array has a known length.

## Step 2 · Count shelves before counting spaces

Draw two shelves with three spaces each. Number the signs 1 and 2.
Number the array positions 0 and 1. Shelf 2 exists. Shelf 3 does not,
even though each shelf has a third space.

Illustrative excerpt from `index` (index):

```zig
const Shelf = [3]u16;
fn index(number: usize, count: usize) !usize {
    if (number == 0 or number > count) return error.InvalidShelfNumber;
    return number - 1;
}
```

`Shelf` is one shelf. The outer array `shelves` in `main` contains two of
them. `shelves.len` is 2. `shelves[i].len` is 3. `usize` is the unsigned type
used for lengths and indices. `!usize` allows an index or an error.
`or` rejects either invalid case **before** subtraction. Subtracting
one from unsigned zero would go below the type's range.

```text
sign 1 → index 0 → [41,82, 0]
sign 2 → index 1 → [82, 0,99]
                    0  1  2   space indices
```

## Step 3 · Convert each space without moving it

The shelf card lists title IDs. For this exercise I reserved zero for
an empty space and also used zero on the card when lookup fails. This
choice lets us see exactly where we lose information.

Illustrative excerpt from `makeCard` (card):

```zig
var result: Shelf = .{ 0, 0, 0 };
for (shelves, 0..) |copy, i| {
    if (copy == 0) continue;
    result[i] = lookup(books, copy) orelse 0;
}
```

`result` is a new fixed-size array. `0..` gives each copy its original
index. `continue` skips the lookup for an empty space. `orelse 0`
converts a failed lookup to zero. `makeCard` returns the resulting array by
value. It leaves the shelf and catalog unchanged.

| `i` | Copy | Lookup | `result` after this step |
|---:|---:|---|---|
| 0 | 82 | Title 7 | `[7,0,0]` |
| 1 | 0 | Skipped | `[7,0,0]` |
| 2 | 99 | `null` | `[7,0,0]` |

The last two steps look alike on the card. Check the input **before**
the lookup to distinguish them. To detect a program that closes gaps,
use `[41,0,82]`. The right output for our card is `[7,0,7]`.

## Step 4 · Compare marks without changing the stored lists

Suppose two librarians use small marks for shelf dividers. One records
`[2]`. The other writes `[2,0]`. For this comparison only, read a
missing mark as zero. What happens if the second list is `[2,3]`?

Illustrative excerpt from `sameMarks` (same marks):

```zig
for (0..@max(a.len, b.len)) |i| {
    const left = if (i < a.len) a[i] else 0;
    const right = if (i < b.len) b[i] else 0;
    if (left != right) return false;
}
return true;
```

Both inputs are `[]const u8`. `@max` picks the larger length. The loop
excludes its upper bound. Each `if` expression reads an element only
when the index exists. At index 1, `left` (left) becomes 0. `right`
(right) is 0 in the first comparison and 3 in the second. The function
returns a `bool`. It never appends a zero to either list.

With `@min` instead, the loop would stop before the only difference.
The last test checks for this mistake in both directions.

## Step 5 · Keep focus separate from the sort setting

**Focus** means the selected position. A sort setting tells the display
how to order entries. In the library example, a reader can select the
second shelf and ask to see titles by year. The shelf sign still says 2.

Illustrative excerpt from `main`:

```zig
const view: View = .{ .focus = 1, .order = .year };
const number = view.focus + 1;
const i = try index(number, shelves.len);
const result = makeCard(shelves[i], &books);
```

`View` groups `focus: usize` and `order: Order`. The `enum`
named `Order` has two choices: `.title` (title) or `.year` (year).
`switch` maps the selected choice to the original display label for `{s}`.
The example reports the choice. It does not reorder the shelf.

```text
view.focus = 1 → +1 → number = 2 → index(2,2) → i = 1 → shelves[1] → makeCard
view.order = .year → switch → "tahun"
```

`try` passes `error.InvalidShelfNumber` back from `main` before any invalid read.
The helpers need no heap allocation. Only `main` prints, using
`std.debug.print` on standard error. `{d}` prints numbers, `{}` prints
a Boolean, and `\n` starts a new line.

## Run the example and test both boundaries

Run the complete file without arguments. `fmt` prints nothing on the
formatted file.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 fmt docs/tutorial/praktik/student.zig
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 run docs/tutorial/praktik/student.zig
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 test docs/tutorial/praktik/student.zig
```

Exact `run` output (`shelves` counts shelves, `tempat` counts spaces):

```text
rak=2 tempat=3 urutan=tahun
fokus=1 nomor=2 indeks=1
judul=[7,0,0]
tanda sama=true
```

Exact `test` output:

```text
1/4 student.test.dua salinan menunjuk satu judul tanpa memadatkan posisi...OK
2/4 student.test.nomor pertama dan terakhir kembali ke indeks awal...OK
3/4 student.test.tolak nomor di kedua sisi dan rak yang belum ada...OK
4/4 student.test.ekor nol setara tetapi tanda lain berbeda di kedua arah...OK
All 4 tests passed.
```

Test 2 checks the round trip `i → i + 1 → i`. Test 3 expects
`error.InvalidShelfNumber` for 0 and 3 with two shelves, and for 1 with no
shelves. `expectError` makes a wrong error or unexpected success fail
the test. No catalog lookup can fix a wrong shelf index.

## Navigate from an assertion to its evidence

The [appendix](../../lampiran.md) checks the Steam Windows artifacts for
build `27374523`. We will read checks A43–A56. B19 and B20 describe
separate local files whose original build is unknown. The [evidence
list](../../temuan.md) records the scope of each observation.

In PowerShell, `$l -match` selects source lines. `^` means the start of
a line and `\(` matches a literal parenthesis. Each output below is a
line to find in the editor. It is not a new run of the artifact checker.

Find `def slot(i,j)` first. A **slot** is a position in a method table:
`i` identifies a type, `j` selects the method for that type. Next find
`def backing(`. It checks the field name and offset for a particular
owner. Keep the owner, key, and value in separate columns as you read.

In the studies, `Echelon` means a team. A team slot is a space for a
member, different from a method slot. `Main`, `Support`, and `APC`
name three groups of member IDs. `Base` and `Extension` select separate
team lists. We will count the lists before counting their members.

## Study 23 · Which ID does each reader need?

**Try a smaller case.** Remove copy 41 from the library. Copy 82 still
points to title 7. A lookup for sticker 41 fails, but a search for any
copy of title 7 succeeds. A separate catalog of possible titles would
not tell us whether the library has a copy.

```powershell
$l -match '^assert slot\(920,7\)'
```

```text
assert slot(920,7) == 6033 and name(method(6033)[0]) == 'HasObjectWithSameUniqueId'
```

1. **A43.** Find `arguments(6020)` and check `bClear`. Compare
   `r8b, 1` at the account list call with `xor` on `r8d` at the
   mission result call. The first can clear the dictionary before
   checking the inner list. The second can update an existing entry.
   A missing outer account section skips the block entirely. Follow
   `ContainsKey` back to the read at `+0x10`.
2. **A44.** Match `ServerId` and `UniqueId` in the `backing` loop to
   offsets 16 and 24 (`+0x10` and `+0x18`). The dictionary uses
   `ServerId`. Look for `AssistCharacterServerId` below the loop:
   a later branch can rewrite the object's ID after the key was saved.
   Keep the original key in your trace.
3. **A45.** Follow slot 7 above. Outside the default display branch,
   a successful definition lookup can replace the search ID with a
   positive `MainCombatStyleId`. Find `cmovg` (copy if greater) and
   the read at `0x4c1c991`. The ownership check compares the object's
   `UniqueId` at `+0x18`. It does not use the dictionary key directly.

**Correction.** Method 6033 and field 6033 belong to different tables.
The latter records `Level`. Verify the name and owner before using a
number. [Chapter 13](../../13-definisi-karakter.md) describes definitions;
[Chapter 23](../../23-inventaris-student.md) follows inventory objects.
Finding a definition or a file name cannot establish ownership.

## Study 24 · Count teams, then count slots in one team

**Try a smaller case.** Add a third shelf to the drawing. Each shelf
still has three spaces. Now shorten the card for one shelf to two
spaces. A sticker in the third space remains on the shelf even though
the card omits it. When testing membership, check which list is read.

```powershell
$l -match '^direct\(entry\(12374\)'
```

```text
direct(entry(12374),ba,12339,'jmp')
```

1. **A46.** Start at `requested[4] == 5000`. `ForEach` receives a
   callback, a function to apply to each entry. Follow reference
   `12374` to the jump above. A direct call search from `12338` alone
   misses `12339`. The pair `EchelonType` and `ExtensionType` selects
   a list. In the loop starting `for pair,lookup`, check `dec` at
   the writer and both readers: team number minus one is the index.
2. **A47.** Find `baseCount`, then compare constructor `12445` with
   `12446`. The first creates initial team objects. The second takes
   one `EchelonDB` and allocates member arrays. For type 28, subtract
   3 to select bit 25 in mask `0x3e000000`. That branch requests five
   Base objects and zero Extension objects. Count a single Base
   object's spaces separately: 4 Main + 2 Support + 2 APC = 8.
3. **A48.** Find `branches((b1,'jge',stop),(b2,'jge',stop))`.
   Two bounds stop each copy loop: the destination limit and the
   source count. Then find `86951` and the three `test`, `setne`,
   `ret` checks. The membership path filters out zero IDs from the
   **source DB lists** before combining them.

**Correction.** Stopping after the first 20 bytes of `86935` misses
the final `and`. Both the type range 28–32 and Base matter for the two
APC spaces. Other Base objects have 4 + 2 + 0 spaces; Extension objects
have 6 + 4 + 0. [Chapter 24](../../24-formasi.md) measures capacity.
It cannot tell us how many spaces must be filled or which teams a
server accepts.

## Study 25 · Separate a number limit from a preset conversion

**Try a smaller case.** One table maps reading rooms to shelf types.
Another points to the instructions for each type. Two rooms may share
instructions without having the same number of shelves. Now convert
`[82,0,99]` to a card. The position stays fixed, yet both the kind of
ID and the information available to the reader change.

```powershell
$l -match '^assert week =='
```

```text
assert week == (5,8,9,10,7,33,34)
```

**A49 · Read both tables.** Find `week = read('<7I'` and
`targets = [tab+delta`. Uppercase `I` reads unsigned numbers. Lowercase
`i` reads signed offsets. `<` puts the least significant byte first.
Add each signed offset to the table base to get an address. Do not treat
the offset as a limit.

```text
Blood: stage type 5 → week[4] = team type 7
Separate number check: team type 7 → targets[6] → 0x115be34 → getter 64838
```

All seven types lead to `DefaultEchelonCount` in the separate check.
`cmp` followed by `setle` tests number ≤ limit. The value of that limit
is unknown. Type 18 reaches the same reader but has a different initial
count selection in A47. This rules out using the initial allocation as
a substitute for the limit. No direct call from the entry window to the
number check was established.

**A50 · Trace one conversion.** A preset records a formation for later
use. Find `arguments(8346)` and then `for off,src,load,find`. The source
is a server ID. Lookup can try the inventory, clan assistance, and system
assistance. On success, `+0x18` supplies the `UniqueId`. Compare the
index register `r12` at the load and store.

| Source on the team object | Destination on the preset | What stays fixed |
|---|---|---|
| `MainServerId` | `StrikerUniqueIds` | Main index |
| `SupportServerId` | `SpecialUniqueIds` | Support index |

**A51 · Check a different index.** Imagine placing two strips of marks
end to end. The second strip's first mark follows the entire first strip.
Find `87025` and `add` at `0x21ba1ce`. When this style write runs,
Support index 0 on Base maps to style index `4 + 0 = 4`. The APC path
reads a separate DB list. Do not extend the two loops to APC by analogy.

**Correction.** A zero input and a failed lookup can both produce zero
in a Main or Support position. Matching offsets on two objects do not
prove that IDs were copied unchanged. [Chapter 25](../../25-nomor-dan-preset.md)
supports this conversion, not a general rule for placing Students.

## Study 26 · Compare styles without changing the file

**Try a smaller case.** Two drawers each contain card number 0. You
need both the drawer and the number to find a card. One card has marks
`[2]`, another `[2,0]`. `sameMarks` says they match. Counting the marks
still gives 1 and 2. Keep both measurements.

```powershell
$l -match '^assert name\(method\(171770\)'
```

```text
assert name(method(171770)[0]) == 'Max'
```

1. **A52.** Look up `RecentPresets` and `EchelonPresetDBs`.
   The outer key selects Base or Extension. The inner integer selects
   a history position. Find `63677` in initialization and validation.
   The five positions observed per group in B19 are a measurement,
   not a constant read from the underlying table.
2. **A53.** Find `Max` above and `r11d, 0` below it. The style
   comparison runs to the longer length. A null array has length
   zero; a missing element compares as zero. A null array can thus
   match `[0,0]` for this check. Find `0x1fdd040`: another condition
   also contributes to the full preset decision.
3. **B19.** In the appendix find `def measure(data)` and
   `if 'ApcUniqueIds' not in r`. The first check tests key presence.
   The next checks for a JSON null. Read the table in
   [Chapter 26](../../26-riwayat-preset.md): 30 positions minus 19 empty
   leaves 11 objects. One lacks the APC key, ten have a null value,
   and none contain an APC array.

**Correction.** Reading the key directly raised `KeyError` on the
428-byte sample. Using only Python `get` would hide the distinction.
The three files are separate observations, not a sequence of saves.

### Check the original Zig code and its regression test

Follow [K-08](../../kontrak/riwayat-preset.md) into
[src/preset.zig](../../../src/preset.zig). In `inspect`, `parse` must
succeed before either `report` call. In `Counts.measure`, a missing
position is `error.InvalidPosition`; a present null position increments
`empty`. In `Counts.add`, trace `row.get("ApcUniqueIds")` to `missing`,
`nulls`, or `arrays`. A style length mismatch increments `different`.
It does not change the input or automatically reject the document.

Now find `def preset(root)` in [tests/regresi_cli.py](../../../tests/regresi_cli.py).
Read `data = document(` before looking at `assert verify(padded)`.
Base position `"1"` is empty. `"0"` lacks the key, `"2"` has a null
APC value and the wrong group shape, and `"3"` has an array. Predict
one count in each APC category and one mismatch. The expected line is:

```text
Base: posisi=4, kosong=1, terisi=3, apc-absen=1, apc-null=1, apc-larik=1, berbeda=1
```

Check the failure case `{"ApcUniqueIds": [None]}`: the array exists,
but an element is not an integer, so the expected error is `ExpectedInteger`.
The array examples are synthetic. [Chapter 27](../../27-pemeriksa-preset.md)
and [T06](../README.md#urutan-belajar) cover the complete local checker.

## Study 28 · Follow focus through a change of screen

**Try a smaller case.** A reader remembers shelf index 1. One room
opens with only a single shelf. The display could select index 0 even
if the saved preference still says 1. Check the display after opening,
not only the saved value. Then change the sort setting without touching
the selected shelf.

```powershell
$l -match '^assert slot\(6748,13\)'
$l -match '^enum_value\(3124,10958'
```

```text
assert slot(6748,13) == 41637 and arguments(41637) == [('echelonEntityId',53511)]
enum_value(3124,10958,'WeekDungeonSchoolBuff',56)
```

1. **A54.** Find `arguments(41956)[5]`. `startIndex = -1` selects
   stored focus through `144810`; another value supplies the index
   directly. The stored lookup starts with zero and returns the output
   without testing the success flag. Zero alone cannot distinguish a
   missing key from a saved zero. Find `0x28f861e` and `0x28f8683`:
   `OnOpened` can write zero when only one team is available.
2. **A55.** Follow `41935` only if the toggle is on and the selected
   number differs from `CurrentEchelonId`. For a synthetic `current = 0`,
   trace `inc` at `0x28f9d48` through slot 13 above. The deferred work
   stores the number until `MoveNext` reads it. Compare the separate
   read before `144805` with the value passed to `12350`.
3. **A56.** Compare `params(2458)` with `params(2459)`. Both use a
   team type as key. Focus holds an integer; the sort dictionary holds
   a `SortingRuleWrapper`. At `144437`, rule 56 selects the dictionary
   path. Other rules copy the rule number. A stored sort entry alone
   does not show that this branch ran.

```text
UI index 0 ── +1 → 41637 → 41761 → GetEchelon 12350 → −1 → list index 0
           └─ read index again → 144805 → save 0 if the value is still 0
Sort rule → 144437 → separate setting
```

**Correction.** Stopping at `Init` misses the later `OnOpened` write.
Following the fixed-team path instead leads to `12352`. In B20, the
saved sort key differed from the active type and the rule was not 56.
[Chapter 28](../../28-fokus-tim.md) has no before-and-after pair tied to
one selection. A saved index cannot establish which team was played.

## Debug one change at a time

Use the trace on paper or edit a personal copy and run it again. Restore
the original values before each experiment.

| Change | First result to check |
|---|---|
| Set `.focus = 0` in `main` | Expect `fokus=0 nomor=1 indeks=0`, then `judul=[7,7,0]`. If the shelf is wrong, check the two conversions before changing `lookup`. |
| Set `.focus = 2` | `number` becomes 3. With two shelves, `index` returns `error.InvalidShelfNumber` before the first print. Check `shelves.len`, not `shelves[i].len`. |
| Change only `.year` to `.title` in `main` | Only `urutan=tahun` changes to `urutan=judul`. An ID change would mean the sort setting affected shelf selection. |
| Replace `&.{ 2, 0 }` in `main` with `&.{ 2, 3 }` | Expect `tanda sama=false`. If still true, check the loop bound and inspect `left` and `right` at index 1. |

## Conclusion and next lesson

Write the owner and purpose beside every number. A copy ID can become
a title ID without changing position. A focus index can become a team
number without changing the selected team. Two styles can compare equal
while the files still have different lengths.

The four local tests verify these distinctions on synthetic inputs.
K-08 checks local file structure. Neither establishes ownership, placement
rules, or a successful save on a server. Use the [chapter map](../peta.md)
to revisit the evidence. In [T13 · Debugging](../README.md#urutan-belajar), we will
locate the first difference between a complete tool and its expected output.
