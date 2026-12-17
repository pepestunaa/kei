# Build Kei from scratch

How do you know a program is right? Start with an input small enough to
check by hand. Change one value that could expose a mistake. Then apply
the same method to a real program.

This book teaches you to rebuild five offline tools and find the first
step where a result goes wrong. The [technical book](../README.md) records
the original research. Use the [chapter map](peta.md) to switch between
the books. The [checklist](progres.md) tracks what the author has tested.

## Start here

Use Windows x64, PowerShell and a text editor. Run commands from the folder
that contains `zig.ps1`. Adjust the first line if you keep Kei elsewhere.
The first download needs internet access. The exercises use synthetic data:
small inputs we make ourselves. You do not need the game or a player profile.

```powershell
Set-Location 'D:\coding\Kei'
.\zig.ps1 setup
.\zig.ps1 version
```

Look for **0.17.1**. If PowerShell blocks local scripts, start a practice
session with `powershell.exe -NoProfile -ExecutionPolicy Bypass` and repeat
the steps there. You can keep your global Zig installation and `PATH`.

## Learning order

| Lesson | Question | What you will build or check |
|---|---|---|
| T01 · First program | How do I turn an empty file into a tested function? | A counter with an error path |
| T02 · Evidence | Can two paths produce the same result? | File identity, relative addresses and decisions |
| T03 · Logs | Which lines belong to one session? | `kei-jejak` · K-02 |
| T04 · Maps | Why does a new key survive `continue`? | `fetchPut`, optionals and memory lifetime |
| T05 · Configuration | Does empty text remove a key? | `kei-konfig` · K-03 |
| T06 · Presets | How do missing keys, `null` and empty arrays differ? | `kei-preset` · K-08 |
| T07 · Catalogs | How do I read numbers without crossing a buffer boundary? | `kei-katalog` · K-01 |
| T08 · Members and media | Can equal counts hide a mismatch? | `anggota` and `media` · K-05 and K-06 |
| T09 · CCDB | How do I follow a reference between tables? | `kei-ccdb` · K-04 |
| T10 · Bundles | How do I match a catalog to files? | `bundle` · K-07 |
| T11 · Accounts and missions | How do balances, costs and responses differ? | Branches and state changes |
| T12 · Students | Why can a Student or team have several numbers? | Identity, position and display order |
| T13 · Debugging | How do I assemble and test the full programs? | Five executables and independent checks |

Start at T01 if you are new to Zig. T numbers follow learning prerequisites.
K numbers follow the order in which we wrote the contracts. A contract says
what input a tool accepts and what result or error it must produce.

```text
T01 → T02 → T03                    text, sessions and evidence
        └─→ T04 → T05 → T06        memory, JSON and priority
              └─→ T07 → T08        catalogs and files
                    └─→ T09 → T10  binary indexes and file sizes
T02 + T04 + T06 → T11 → T12        reading client research
T03 + T05 + T06 + T08 + T10 → T13  full build
```

## How to work through a lesson

1. Predict one value. Write down an input that could prove you wrong.
2. Open the linked file in `praktik/` next to the lesson. Type the part
   you are studying in your own copy under `.opencode/tmp/`. Snippets
   illustrate one step. The linked `.zig` file is the complete program.
3. Compare values at each step. Run the tests. If one fails, keep the
   smallest input that still fails before you change the code.
4. Open the production function and its technical chapter. Find one extra
   check and explain the problem it prevents.

A passing exercise proves something about that example. Client compatibility
needs separate evidence. See the [findings](../temuan.md) and [roadmap](../roadmap.md).
U01, the point at which startup needs a server response, remains open.
