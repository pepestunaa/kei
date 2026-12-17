# T03 · Rebuild `kei-jejak` from two small logs

One line can contain two names. Two lines can describe one session.
How do we know what to count?

In this lesson I build a **command-line interface** (CLI), a program
that takes its instructions as arguments in a terminal. It reads one
file at a time. In `klien` mode it prints the line numbers of selected
names. In `steam` mode it counts complete sessions and prints the last
pair of times. By the end you can predict both reports by hand, find a
bad line, and check your result against `kei-jejak.exe`.

## Prepare a practice folder in PowerShell

Start with [T01 · Zig basics](../README.md#urutan-belajar) for functions, slices, loops,
`try` and tests. [T02 · Evidence](../README.md#urutan-belajar) explains why a possible
path through code and a recorded event answer different questions.

Use Windows PowerShell, a text editor and the project compiler. Open the
[complete program](../praktik/trace.zig) in the editor. It uses only the
Zig standard library. All inputs below are synthetic. You can work
through this lesson without Steam, a game installation or a player profile.

Run the blocks in order in one PowerShell window. Start at the root of
the repository, the folder that contains [zig.ps1](../../../zig.ps1).
This script checks the compiler version before it passes on the command.

```powershell
Set-Location 'D:\coding\Kei'
$d = '.opencode/tmp/T03'
$p = 'docs/tutorial/praktik/trace.zig'
$stage = "$d/trace.zig"
New-Item -ItemType Directory -Force $d | Out-Null
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 version
```

Expected output:

```text
0.17.1
```

If the compiler is missing, follow the [toolchain setup](../../04-toolchain.md).
`$p` points to the full program. `$stage` is a working copy. I replace
that copy at each step so you can test a small program before you read
the next part. The short Zig fragments below are **illustrations**.
The PowerShell commands copy the complete functions for each step.

## Step 1 · Find a whole name

Imagine a book index. A search for `GameMain` should find
`GameMain.InitGameData`, where the dot separates two names. It should
skip `GameMainConfig`, where the next letter continues the same name.
I call a name that we want to find a **marker**.

Copy the imports, `isIdentifierChar`, `containsName` and their first test.
`-TotalCount 26` reads through the closing brace of `test "nama utuh"`.
The file contains ASCII characters, so these copies use ASCII encoding.
`zig test` supplies a test runner. This stage needs no `main` function.

```powershell
Get-Content $p -TotalCount 26 | Set-Content $stage -Encoding ASCII
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 test $stage
```

```text
1/1 trace.test.nama utuh...OK
All 1 tests passed.
```

`isIdentifierChar(c: u8) bool` checks one byte. It returns `true` for an ASCII
letter, digit or underscore. `containsName` takes two read-only byte slices:
`line` (one line) and `name` (a nonempty marker). It returns a Boolean.
Neither function changes the input or writes output.

**Illustration · the search inside `containsName`:**

```zig
while (std.ascii.findIgnoreCasePos(line, start, name)) |i| {
    const end = i + name.len;
    const left = i == 0 or !isIdentifierChar(line[i - 1]);
    const right = end == line.len or !isIdentifierChar(line[end]);
    if (left and right) return true;
    start = end;
}
```

The search ignores ASCII case. Its result is `?usize`, an **optional**
index. `usize` can hold a slice index. `?` adds one possibility: `null`,
meaning no match. Index `0` is a real match. `while (...) |i|` gives the
index the name `i` for one pass through the loop. The loop ends at `null`.

`end` is the first byte **after** the match. `or` stops when its left
side is true. At index zero we never read `line[i - 1]`. At the end of
the slice we never read past the last byte. `!` here reverses a Boolean.

Trace `InitApp2 <initapp>` with marker `InitApp`. Byte indexes start at zero.

| `start` (search from) | `i` | `end` | Left boundary | Right boundary | Action |
|---:|---:|---:|---|---|---|
| 0 | 0 | 7 | Start of line | `2` continues the name | Search again from 7 |
| 7 | 10 | 17 | `<` separates names | `>` separates names | Return `true` |

If we returned `false` at the first bad boundary, we would miss the
second match. The third assertion in `name utuh` catches that mistake.

## Step 2 · Turn lines into a client report

Add `markers` (the list), `client` and `test "label tetap"`. The new test
feeds four lines to a writer in memory and compares every output byte.

```powershell
Get-Content $p -TotalCount 80 | Set-Content $stage -Encoding ASCII
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 test $stage
```

```text
1/2 trace.test.nama utuh...OK
2/2 trace.test.label tetap...OK
All 2 tests passed.
```

`const mem = std.mem` and `const Io = std.Io` give short names to two
parts of the standard library. `[_][]const u8` declares an array of
read-only slices. Zig counts the entries for `_`. There are 17 names.
Keep the spelling `CoInitalize` exactly as it appears in the list.

**Illustration · the line counter and the name scan in `client`:**

```zig
var line = mem.splitScalar(u8, text, '\n');
var number: usize = 0;
while (line.next()) |content| {
    number += 1;
    if (content.len == 0) continue;
    for (markers) |name| {
        if (containsName(content, name)) {
            try out.print("{d} {s}\n", .{ number, name });
            count += 1;
        }
    }
}
```

`splitScalar` returns an **iterator**, an object that supplies one
piece at a time. Each call to `next()` advances it and returns a slice
of the original text, or `null` at the end. A line feed (LF, `\n`)
starts a new line. A carriage return (CR, `\r`) alone does not.
`continue` skips the rest of this pass. We increment `number` first,
so an empty line still has a number.

`client` returns `!void`: success gives no value, but a write can fail.
`out: *Io.Writer` points to the caller's writer. A writer accepts
bytes and tracks how many it has stored. `{d}` formats a decimal number,
`{s}` writes text, and `.{ number, name }` supplies the values in order.
We print the name from **our list**, never the whole input line.

In the test, `[256]u8` reserves 256 bytes. `undefined` leaves them
uninitialized. `&buffer` passes the address of this space to
`Io.Writer.fixed`. `buffered()` returns only the bytes already written.
The space belongs to the test and stays valid until the test returns.
`expectEqualStrings` would fail if even one extra word leaked out.

Create the same example on disk. PowerShell uses a backtick for escape
sequences. The first string contains a single CR between two names.
`Set-Content` ends each string with CRLF on Windows.

```powershell
$client = @(
    "GameMainConfig`rExecuteGetCountry"
    "loadLocatedCountry result(failed): contoh-privat"
    "<initapp> InitApp"
    "GameMain.InitGameData"
)
$client | Set-Content "$d/klien.txt" -Encoding ASCII
```

| LF line | What the program sees | Labels added | `count` (total) |
|---:|---|---|---:|
| 1 | Both names are parts of longer names | None | 0 |
| 2 | The special failure phrase | `GalatNegara` | 1 |
| 3 | Two forms of the same name | `InitApp` once | 2 |
| 4 | Two distinct names separated by a dot | `GameMain`, `InitGameData` | 4 |

The full function checks the failure phrase before the name loop.
It replaces the phrase and its details with `GalatNegara` (country
error). For each name, `containsName` answers yes or no once per line.
Labels on the same line follow list order. They do not give the order
of calls.

## Step 3 · Decide where a Steam session starts and ends

Think of a sign-in sheet. A person signs in, then signs out. Count the
visit when the second entry arrives. A new sheet starts at the latest
update for this application, even if the build number stayed the same.
A **build** identifies a particular release of the application.

Create eight lines. `${status}` tells PowerShell exactly where the
variable name ends before `App Running,` begins. The commas are part
of the log format.

```powershell
$status = "AppID 3557620 state changed : Fully Installed,"
$steam = @(
    "[2026-12-14 21:00:00] ${status}App Running,"
    "[2026-12-14 21:01:00] $status"
    "[2026-12-14 22:57:02] AppID 3557620 finished update, 1 mounted depots (BuildID 27374523)"
    "[2026-12-14 22:57:03] $status"
    "[2026-12-15 00:00:00] ${status}App Running,"
    "[2026-12-15 00:00:01] $status"
    "[2026-12-15 00:00:02] ${status}App Running,"
    "[2026-12-15 00:00:03] $status"
)
$steam | Set-Content "$d/steam.txt" -Encoding ASCII
```

I read the bytes twice in memory. `lastBoundary` records the line of
each update for `AppID 3557620`. The last one wins. `steam` starts a
fresh iterator and skips earlier lines. It calls `checkBuild` on the
selected line. If that line has the wrong build, looking back for a
matching build would give us a report from the wrong period.

**Illustration · two different uses of `orelse`:**

```zig
return boundary orelse error.MissingUpdate;
```

```zig
const parts = mem.cut(u8, message, "(BuildID ") orelse return error.UnconfirmedBuild;
```

`orelse` takes the value inside an optional or uses the expression on
its right when the optional is `null`. In the first line the function
returns either the line number or an error. In the second, `mem.cut`
splits a message at the first delimiter. On success `parts[1]` is the
part after it. On failure the function returns immediately. Checking
for `27374523)` includes the closing parenthesis, so an extra digit
cannot pass. `++` joins constant strings such as `build ++ ")"`.

### Validate a time before comparing it

`Stamp` is a `struct`, a group of named fields. It holds `number`, the
line number, and `time`, the local time as text. `parseStamp` receives
the line number and a slice such as `[2026-12-15 00:00:02]`. It returns
`!Stamp`. No part of an invalid time reaches the report.

1. Check the length before indexing. `for (text, pattern) |c, p|` reads
   one byte from the input and one from the pattern on each step.
   A `0` in the pattern requires a digit. Other bytes must match exactly.
2. `text[1..20]` drops the brackets. The end index is exclusive.
   `parseUnsigned(u16, t[0..4], 10)` reads the year in base ten.
   Four digits fit in `u16`. The two-digit fields fit in `u8`.
3. Check the month range before conversion. `@intCast` converts the
   integer to the size required by the month type. `@fromBackingInt`
   turns it into a named month value for `getDaysInMonth`. This catches
   dates such as 29 February 2027. Also check hours, minutes and seconds.
4. Compare the accepted times with `mem.order`. Because the fields
   have fixed widths and run from year down to second, byte order
   matches local clock order here. `.lt` means less than. A backward
   step fails with `TimeReversed`. Equal times are allowed.

### Remember one open session

`Session` holds a count and two `Stamp` values. I keep `count` separate
from `last` (the last complete pair). `start: ?Stamp` is the start of
an open session, or `null` while we wait for one.

**Illustration · the state change inside `steam`:**

```zig
if (opening) {
    if (start != null) return error.OverlappingSessions;
    start = stamp;
} else if (start) |a| {
    count += 1;
    last = .{ .count = count, .start = a, .end = stamp };
    start = null;
}
```

`if (start) |a|` enters the block only when a start exists. Inside,
`a` is a `Stamp`. The literal `.{ .count = count, ... }` fills the
fields of a `Session`. The field on the left and the variable on the
right can share a name.

```text
                 open: save the start
    waiting  ---------------------------->  active
       ^                                       |
       |       close: count and save pair      |
       +---------------------------------------+

    waiting + close       -> keep waiting
    active  + open        -> OverlappingSessions
    active  + end of file -> IncompleteSession
```

Trace the eight lines before running the CLI. Numbers in `start` and
`last` refer to input lines, starting at one.

| Line | Decision | `start` after line | `count` | `last` |
|---:|---|---|---:|---|
| 1–2 | Before the latest update | `null` | 0 | `null` |
| 3 | Verify build `27374523` and set the first time | `null` | 0 | `null` |
| 4 | Close without an open session | `null` | 0 | `null` |
| 5 | Open | 5 | 0 | `null` |
| 6 | Close | `null` | 1 | 5–6 |
| 7 | Open | 7 | 1 | 5–6 |
| 8 | Close | `null` | 2 | 7–8 |

The last test in this stage checks missing updates, no complete pair,
a different build, two starts, an unfinished session, reversed time
and an impossible date. `expectError` succeeds only for the expected
error. A successful result would fail that test.

```powershell
Get-Content $p -TotalCount 203 | Set-Content $stage -Encoding ASCII
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 test $stage
```

```text
1/4 trace.test.nama utuh...OK
2/4 trace.test.label tetap...OK
3/4 trace.test.pasangan terakhir...OK
4/4 trace.test.sesi gagal...OK
All 4 tests passed.
```

## Step 4 · Connect the functions to the terminal

Copy the rest of the program. `fmt --check` checks the layout without
rewriting the source. It prints nothing on success.

```powershell
Copy-Item $p $stage
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 fmt --check $p
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 test $stage
```

```text
1/5 trace.test.nama utuh...OK
2/5 trace.test.label tetap...OK
3/5 trace.test.pasangan terakhir...OK
4/5 trace.test.sesi gagal...OK
5/5 trace.test.teks dan biner...OK
All 5 tests passed.
```

Follow the last three functions in [trace.zig](../praktik/trace.zig)
in the order in which they run:

```text
main: mode and path
  -> inspect: check the file, read bytes, prepare the writer
     -> report: reject NUL, remove an optional UTF-8 prefix
        -> client: write labels and a total
        -> steam: return the last pair for report to print
  -> inspect: send the remaining bytes to standard output
```

- `pub fn main(init: std.process.Init) !u8` is the program entry point.
  Zig supplies `init` with arguments, memory and input/output services.
  `args[0]` is the program name. We need exactly two more arguments:
  `args[1]` is the mode and `args[2]` is the path. `enum { steam, client }`
  defines two named choices. `mem.eql` maps `klien` to `.client` and
  `steam` to `.steam`. Any other spelling gives `null`. `switch` selects
  one branch for the chosen mode.
- `inspect` uses the current directory and checks for a regular file.
  The read limit is exclusive, so `16 * 1024 * 1024 + 1` accepts exactly
  16 MiB and rejects one byte more. The **arena** is a pool of memory
  that the program releases together at exit. Its allocator supplies
  storage for the argument list and file bytes. The lines and time
  slices borrow those bytes. They stay valid while we print the report.
- `report` rejects a zero byte (`NUL`) before printing anything. It strips
  `EF BB BF`, the optional UTF-8 byte order mark (BOM), at the start.
  This check does not validate every UTF-8 sequence. The last test
  distinguishes binary input from valid text with zero matches.
- `inspect` provides 4,096 bytes of temporary space to the file writer.
  `flush()` sends any remaining bytes to standard output, the normal
  result stream. `catch |err|` in `main` handles a failed check.
  `{t}` prints the error name on standard error, the diagnostic stream.
  The exit code is `0` for a report, `1` for a failed check or `2` for
  incorrect arguments.

## Run both modes and check the exact output

`run` compiles and starts the program. Everything after `--` goes to
the program. `$LASTEXITCODE` shows the status of the last command.
The reports retain the original CLI wording.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 run $p -- klien "$d/klien.txt"
$LASTEXITCODE
```

```text
2 GalatNegara
3 InitApp
4 GameMain
4 InitGameData
Penanda teks=4 (sesi dan build belum dikaitkan)
0
```

Look for four labels, no `contoh-privat` and two entries on line 4.
The summary says the report has not linked these labels to a session
or build.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 run $p -- steam "$d/steam.txt"
$LASTEXITCODE
```

```text
Steam 3557620: sesi setelah pembaruan 27374523=2
Terakhir (waktu lokal): 2026-12-15 00:00:02 - 2026-12-15 00:00:03, baris 7-8
0
```

The first line gives the number of complete sessions. The second
gives the local times and line numbers of the last pair.

## Debug a report that looks almost right

Remove only the last line. PowerShell arrays start at zero. The range
`0..6` includes both ends, so this copy contains seven lines.

```powershell
$steam[0..6] | Set-Content "$d/putus.txt" -Encoding ASCII
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 run $p -- steam "$d/putus.txt"
$LASTEXITCODE
```

```text
error: Pemeriksaan jejak gagal: IncompleteSession
1
```

If your program prints one session, compare the state table with your
variables at line 7. `last` still contains 5–6. That is correct.
The first wrong decision comes **after** line 7 if the program returns
that pair while `start` still holds 7. Check `start != null` before
returning `last`. Run again on `steam.txt` to confirm that restoring
line 8 brings back two sessions. For a real log, obtain the missing
record before claiming the session ended.

An argument error follows a different path. `main` checks the mode
before opening the file:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 run $p -- lain "$d/klien.txt"
$LASTEXITCODE
```

```text
Penggunaan: jejak <steam|klien> <berkas>
2
```

Replace `lain` with `klien` to get the four labels again. If a text
file gives `NotTextLog`, check the encoding. Windows PowerShell can
write UTF-16 with zero bytes. Recreate the examples with the explicit
`-Encoding ASCII` shown above.

## Try three changes and check your predictions

**Move the line break.** Keep only the first two client strings.
Replace the CR in the first with LF. Does the error move?

```powershell
$client[0].Replace("`r", "`n"), $client[1] | Set-Content "$d/lf.txt" -Encoding ASCII
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 run $p -- klien "$d/lf.txt"
```

```text
3 GalatNegara
Penanda teks=1 (sesi dan build belum dikaitkan)
```

**Keep one pair.** Select the update and lines 5–6. The new file
starts at line 1. Check the new line numbers as well as the count.

```powershell
$steam[2..2] + $steam[4..5] | Set-Content "$d/satu.txt" -Encoding ASCII
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 run $p -- steam "$d/satu.txt"
```

```text
Steam 3557620: sesi setelah pembaruan 27374523=1
Terakhir (waktu lokal): 2026-12-15 00:00:00 - 2026-12-15 00:00:01, baris 2-3
```

**Append an update with an extra digit.** The last update in file
order now has a different build. Both earlier pairs fall outside the
new window.

```powershell
$steam + $steam[2].Replace("27374523", "273745230") | Set-Content "$d/build.txt" -Encoding ASCII
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 run $p -- steam "$d/build.txt"
$LASTEXITCODE
```

```text
error: Pemeriksaan jejak gagal: UnconfirmedBuild
1
```

## Compare with the production tool and its tests

I used revision `b057dcb` as the reference. The practice program
implements the two modes of [K-02 · Startup trace](../../kontrak/jejak-startup.md).
This contract defines which inputs to accept and what the report means.
Open [src/trace.zig](../../../src/trace.zig) beside the practice file.

| Practice function | Production code | What to compare first |
|---|---|---|
| `isIdentifierChar`, `containsName`, `client` | `identifier`, `containsName`, `client` | Word boundaries, LF line numbers and label order |
| `parseStamp` | `Stamp.parse` | Calendar dates and the slice between brackets |
| `lastBoundary`, `checkBuild`, `steam` | The two passes in `steam` | Update line, open start, count and last pair |
| `main`, `inspect`, `report` | `main`, `inspect`, `report` | Arguments, file limit, output and exit code |

Use the project build to create the executable. `build test` runs
the project tests. The separate `test` commands select the lesson and
the production trace file directly. `ReleaseSafe` enables optimization
and keeps runtime safety checks.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 test $p -O ReleaseSafe
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 test src/trace.zig
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 build test --summary all
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 build -Doptimize=ReleaseSafe --summary all
```

I got `All 5 tests passed.` and `All 7 tests passed.`. Both project
commands reported `Build Summary: 11/11 steps succeeded` using cached
steps. Those are build steps, not a count of individual tests.

For a direct comparison, run both programs on each file. `2>&1`
includes diagnostics in the captured lines. Save the exit code before
the next command replaces it. `-cne` compares text with case preserved.
This check compares lines and status. It ignores the choice of line
ending and which stream carried each line.

```powershell
foreach ($name in "steam", "klien", "putus", "build", "lf", "satu") {
    $mode = if ($name -in "klien", "lf") { "klien" } else { "steam" }
    $mini = powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./zig.ps1 run $p -- $mode "$d/$name.txt" 2>&1
    $code = $LASTEXITCODE
    $actual = ./zig-out/bin/kei-jejak.exe $mode "$d/$name.txt" 2>&1
    if ($code -ne $LASTEXITCODE -or ($mini -join "`n") -cne ($actual -join "`n")) { throw "Mismatch: $name" }
    "$name = $code"
}
```

```text
steam = 0
klien = 0
putus = 1
build = 1
lf = 0
satu = 0
```

The six comparisons passed. The usage message differs by program
name: `jejak` in the lesson and `kei-jejak` in production.
For a separate check, see `jejak(root)` and `check` in
[tests/regresi_cli.py](../../../tests/regresi_cli.py). The Python tests
run the executable, inspect both streams separately and check that
`contoh-privat` stays out of both. They also test the file size limit
at 16 MiB and one byte beyond it. I ran `jejak(root)` successfully
on a fresh temporary directory.

## Apply the same method to the research in chapters 07 and 08

Two programs can agree on the same wrong rule. To check the rule,
look for records created for a different purpose. The examples below
come from the published observations for Steam app `3557620`, build
`27374523`. The practice runs above used only the synthetic files.

### Chapter 07 · Check which process ended

In [chapter 07](../../07-jejak-startup.md), evidence **B08** records four
complete sessions after update line 6533 of `content_log.txt`. The
last pair was 6617–6618. A second check used a **process ID** (PID),
the number the operating system gives a running program.

1. Take the time window from the application status lines.
2. Find the `BlueArchive.exe` start in `gameprocess_log.txt`. Match
   the end using the same PID. Lines 9364 and 9376 matched. Line 9377
   removed the application from the running list.
3. Test a competing explanation: could another process have ended in
   the same second? Yes. `console_log.txt` line 11558 belonged to
   `UnityCrashHandler64.exe`. Using that line as the main process exit
   was a mistake. The PID check corrected the attribution.

All three logs came from Steam. They check the pairing rule without
using our parser. None records a successful game login. Chapter 07
also documents a count failure in an optimized build. Keeping the
counter separate from the optional last pair fixed the test. The
underlying cause was still unknown.

### Chapter 08 · Test what a failure actually rules out

[Chapter 08](../../08-sesi-diagnostik.md) records two more sessions
(**B10**). Only the sixth used the requested `-logFile` option. Its
file creation time matched the process window. These details link a
particular log to that run. The CLI cannot make this link on its own.

| Question | Recorded check | What follows |
|---|---|---|
| Why did one reader report line 253? | Three standalone CR bytes before the message counted as breaks in `splitlines()`. Counting LF alone placed the message at 250. | Agree on line boundaries before comparing hits. |
| Did the tool find 19 calls? | **B11** reports 18 `CoInitalize` entries in call stacks and one `250 GalatNegara`. A stack lists the functions active when a message was recorded. | We counted 19 labels. Repeated stack entries need not be new calls. |
| Did the country request have to succeed for this run to reach the lobby? | The client recorded `errorCode=-2`. The user reported reaching the lobby with the cache intact. | That particular request did not have to succeed on this run. A retry or a local value remains possible. |

`ExecuteGetCountry` also explains why a whole-name search can miss
useful context. It contains `GetCountry` inside a longer name.
The researchers checked the surrounding stack separately. A possible
log filter is another reason for missing entries. Silence alone cannot
show that a function never ran.

## What you can conclude and what comes next

Count a Steam session when a valid close follows an open after the
latest verified update. Count a client label once per name per LF line.
Use a separate observation to link the two reports.

These are local reporting rules. [Open question U01](../../temuan.md)
still needs evidence of the initial `Data` value, where the client
obtained server information, how it used the result and what happened
when the result was unavailable. Neither a session count nor a marker
supplies that evidence.

In [T04 · Maps](../README.md#urutan-belajar), follow a value through a map update.
The optional value, `orelse`, `continue` and the lifetime of borrowed
bytes will matter again.
