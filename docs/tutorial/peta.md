# From technical chapters to practice

I reviewed the 28 chapters at `b057dcb` for two skills: gathering evidence
and testing code. The last column gives you a question to answer after
each exercise. Follow the [curriculum](README.md) for the learning order.
T13 brings the five programs together.

| Technical chapter | Lesson | Check your understanding |
|---|---|---|
| [01 · Identity](../01-identifikasi-klien.md) | T02 | Why do 19 matching hashes tell us nothing about the other files? |
| [02 · Startup](../02-alur-awal.md) | T02 | When can the client skip the wait? |
| [03 · Architecture](../03-arsitektur.md) | T02, T13 | Which checks work without a service or Arisu? |
| [04 · Toolchain](../04-toolchain.md) | T01, T13 | How does a minimum version differ from an exact check? |
| [05 · Catalogs](../05-pemeriksa-katalog.md) | T07 | What do the catalog hash and file CRC each cover? |
| [06 · Trigger and region](../06-pemicu-dan-region.md) | T02 | What separates registering a callback, calling it and finding the source of a country value? |
| [07 · Four sessions](../07-jejak-startup.md) | T03 | Why is a start marker alone insufficient? |
| [08 · Diagnostics](../08-sesi-diagnostik.md) | T02, T03 | Which claim fails when a session reaches the lobby despite an error? |
| [09 · Configuration](../09-konfigurasi-startup.md) | T04, T05 | Can the final file show the initial memory state? |
| [10 · Priority](../10-prioritas-dan-regresi.md) | T04, T05, T13 | Which input distinguishes replacement from a merge? |
| [11 · Windows catalogs](../11-katalog-windows.md) | T09 | Does `Remote` identify the source of the bytes? |
| [12 · CCDB](../12-pemeriksa-ccdb.md) | T09 | Can matching markers hide different contents? |
| [13 · Character definitions](../13-definisi-karakter.md) | T08, T12 | What does a ZIP member name leave unknown? |
| [14 · Table members](../14-anggota-tabel.md) | T08 | How can you detect swapped archives? |
| [15 · Media paths](../15-jalur-media.md) | T08 | How do we derive a candidate `.molru` name? |
| [16 · Media inventory](../16-inventaris-media.md) | T08 | Why can several references point to one file? |
| [17 · Bundle IDs](../17-bundle-windows.md) | T09, T10 | How do you recover a name, group and size from one reference? |
| [18 · Bundle inventory](../18-inventaris-bundle.md) | T10, T13 | Can files of equal size contain different bytes? |
| [19 · Account sync](../19-sinkronisasi-akun.md) | T11 | How can two writers reach the same cache? |
| [20 · AP balance](../20-saldo-ap.md) | T11 | Which value depends on the time of the read? |
| [21 · Costs](../21-biaya-masuk.md) | T11 | Do both local checks use the same cost? |
| [22 · Responses](../22-balasan-weekdungeon.md) | T11 | Why can a handler finish without proving transaction success? |
| [23 · Inventory](../23-inventaris-student.md) | T12 | Which ID does each lookup use? |
| [24 · Teams](../24-formasi.md) | T12 | How does team count differ from team capacity? |
| [25 · Team numbers and presets](../25-nomor-dan-preset.md) | T12 | When does the ID change? What two things can zero mean? |
| [26 · History](../26-riwayat-preset.md) | T06, T12 | Can equivalent styles have different stored lengths? |
| [27 · Preset checker](../27-pemeriksa-preset.md) | T06, T13 | What happens when the second group fails? |
| [28 · Team focus](../28-fokus-tim.md) | T12 | When do we add one, subtract one or keep an index? |

## Follow the original build order

Start with identity and startup (01–04). Then compare each contract to
the first implementation you can test. `git show --stat 84a753f` lists
changed files without switching branches. Substitute another revision below.
If your clone has only recent commits, use the [evidence register](../temuan.md).

| Order | Contract → implementation | What changed |
|---|---|---|
| K-01 | `de488af` → `84a753f` | First local reader |
| K-02 | `79cbe2a` → `d455bcc` → `d524524` | Session reader and correction |
| K-03 | `eeabe8b` → `a27e34f` | Merge by key |
| K-04 | `8c358fa` → `4047e41` | Compare two catalogs |
| K-05 | `3c29d4b` → `4b46cf1` | Member mode for K-01 |
| K-06 | `f5e146a` → `c07f545` | Media mode for K-01 |
| K-07 | `ef71fd8` → `1f19794` | Bundle mode for K-04 |
| K-08 | `b604943` → `fa95a9f` | History checker after account and team research |
