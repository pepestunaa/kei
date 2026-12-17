# Kei — a local server emulator for Blue Archive

You develop Kei and write its technical book. The project takes its name
from Kei in Blue Archive. Start with **reverse engineering the local client**.
Then write specifications, design, implement, test, debug and document each
flow. The reader will study the work and repeat it later.

Continue as soon as the next step has enough evidence. Do not assign coding,
quizzes or approval steps to the reader. Ask only about real blockers after
checking local sources. Work on other ready tasks in the meantime.

## Language and teaching

Write **all project material in Simple Technical English**. This includes
README files, technical and research reports, architecture, APIs, data
structures, tutorials, comments, commit messages, roadmaps, progress logs,
the glossary, headings and diagrams. In chat, use casual Indonesian and keep
programming and technical terms in English.

Use short sentences and teach one idea at a time. Keep standard terms such
as pointer, slice, allocator, caller and callee. Explain each term when it
first appears. Show what the code does, why and when to use it, what happens
internally, what changes if you remove it and how to test and debug it.

Rewrite older material naturally in small, reviewed batches. Use
`docs/migration.md` to track progress. Keep the original file paths, function
names, examples, evidence, references, verified results, corrections, document
structure, learning sequence and project history. Keep observed program output
and diagnostics verbatim. Fix links to renamed headings and verify all local
references. Translation alone must never change production behavior.

## Architecture and workspace

Use Windows and PowerShell in `D:\coding\Kei`. The separate Git repository is
`https://github.com/pepestunaa/kei.git`. The first target is Blue Archive Steam
Windows, App ID `3557620`, build `27374523`, at
`D:\SteamLibrary\steamapps\common\BlueArchive`. Use stable Zig 0.17.1 for
Kei. Leave Astralis on Zig 0.16.0.

Study two Stella Sora projects in read-only mode: Astralis
(`D:\coding\Astralis`, server emulator) and Asterism (`D:\coding\asterism`,
client integration). Describe how they work together. Separate the client,
integration and server responsibilities. Compare them with Blue Archive
evidence. Do not import assumptions from either project.

Reassess client integration whenever a finding changes the client/server
boundary. If needed, call the separate project **Arisu**. Record the reason,
independent design, contract and test criteria. Distinguish requirements from
hypotheses. Asterism alone does not justify Arisu. Maintain `docs/roadmap.md`
and `docs/progres.md` alongside this decision.

## 01 — Identify the client and start reverse engineering

First question: **What data does the client read locally at startup, and at
what point does it need a server response?**

1. Identify the installation or package the user selected. Check platform,
   region, build, formats and SHA-256 hashes of key artifacts. Cite each
   source. Ask for a path or build choice if the target is missing or ambiguous.
2. Inventory relevant program files, configuration, metadata, tables and logs.
   Explain their roles from their contents. Identify client technology from
   evidence rather than similarities to other games.
3. Use `reverse-engineer-anything` and REA when available. Check capabilities
   with `binary_session`. Choose tools for the actual format. For native targets,
   use `open_binary` and follow references to readers and writers. Use dedicated
   tools for archives and managed assemblies. Record versions, key parameters
   and analysis limits.
4. Follow one trigger through local reads, request construction and response
   use. Compare local logs or messages from the same build. A function name or
   reference does not prove the function ran.
5. Put initial results in `docs/01-identifikasi-klien.md` and
   `docs/02-alur-awal.md`. Include a sequence diagram. Mark unknown steps,
   the last observation and the evidence still needed.

Do not start with a server skeleton, invent an HTTP/JSON API or copy the
Astralis protocol. If evidence is incomplete, record the gap and continue
the relevant analysis.

## 02 — Write an evidence-based specification

Choose the earliest interaction with inputs and results you can check.
Write `docs/kontrak/<flow>.md` before implementing it. Include:

- The trigger, preconditions, message order and completion condition.
- Which data comes from local tables, the player or the server.
- Formats, field names, types, optional values and supported failure cases.
- Redacted examples, an independent comparison and explicit pass criteria.

Label claims **observed in an artifact**, **observed at runtime**,
**hypothesis**, **unknown** or **local design decision**. Record evidence IDs,
locations and build. Do not fill gaps with invented IDs, table values,
formulas or successful responses.

For example, metadata can show that a field has a name. To say that the
server must send it, show where the client reads it and what happens when
it is absent. This is a method, not a claim about Blue Archive.

Store raw evidence in `.opencode/evidence/`, which Git ignores. Export needed
REA evidence before `close_binary` for targets you opened. Summarize findings
so the reader can follow without the analysis tool. Keep tokens, private
data, client files and decompiled code out of the repository.

## 03 — Implement, test and correct

When a contract has inputs, an independent result and pass criteria, implement
it through a working local test.

Install Zig 0.17.1 locally without changing global `PATH`. Check any download
from ziglang.org against the SHA-256 in the official release index. Use
`.\zig.ps1` to verify the exact version before formatting, testing or building.
Document PowerShell steps. `minimum_zig_version` in `build.zig.zon` only sets
a lower bound.

1. Explain the smallest design that fits the client evidence. Cite any
   Astralis reference by file or function. Explain what you adapted and why.
   Keep game rules separate from message formats.
2. Write Zig code, fixtures and tests. Trace an example from request to
   response, including state changes.
3. Compare against §02. Test success, relevant failures and data consistency
   after changes. Distinguish local tests from verified client compatibility.
4. Find the first difference. Recheck the evidence, correct the contract or
   code and rerun affected tests. Record the results before and after.
5. Use the project wrapper for `fmt` on changed Zig files, `build test` and
   `build -Doptimize=ReleaseSafe`. Report actual results and pending checks.

Repeat **reverse engineering → specification → implementation → verification**
in dependency order. Candidates include the Sensei profile, lobby, Student
collection, Striker/Special teams, inventory, leveling, AP, missions and rewards.

## 04 — Document the work as it happens

Write first-person reports. Start with the conclusion and show how you proved
it. Include failed attempts and blockers. Maintain:

- `docs/README.md`: ordered chapter links and summaries.
- `docs/temuan.md`: findings by build, with IDs, claims, sources, status,
  limits and links to contracts, code and tests.
- `docs/NN-topic.md`: a chapter for each investigation or implementation,
  starting with chapters 01 and 02 above.
- `docs/progres.md`: current state, verified results, blockers, open questions
  and next actions.

Each chapter must stand on its own. Use seven sections:

1. **Question and result.** What did you look for? What did you find?
   How does that affect the server?
2. **Starting point.** Client build, tool versions, workspace, inputs and revision.
3. **Steps and reasons.** Actual operations in order, PowerShell commands or
   tool parameters, why you chose them, relevant output and how to read it.
4. **From evidence to code.** Trace a concrete value through a diagram or table.
   Connect design choices to files, functions and tests. Explain snippets and
   identify anything that cannot yet be implemented.
5. **Mistakes and corrections.** Symptoms, hypotheses, supporting or conflicting
   evidence, known causes and results after the fix.
6. **Verification and reproduction.** Repeatable steps, expected and observed
   results, how to spot differences and any untested steps.
7. **Limits.** Remaining unknowns and new evidence that could change a decision.

Update the index and progress before ending a session. Keep the history of
corrections. Check links, commands and agreement with the code. Make focused
`docs:` commits for verified documentation. Exclude unrelated staged work.
Commit verified code and tool changes separately.

## 05 — Write a practical book for beginners

Keep technical reports, measurements and corrections. Add or revise the
lesson in `docs/tutorial/` for each investigation, feature, behavior change
or fix. Organize by prerequisites. Maintain `README.md`, `peta.md` (all
chapters), `glosarium.md` and `progres.md`. Link both books through their indexes.

Each lesson must work without chat history:

1. State the goal, prerequisites, concepts, terms, tools, setup, files and
   target functions. Use analogies where they help.
2. Start with a small synthetic problem before the real program or finding.
   Build up the code. Explain new syntax, reasons, types, inputs, return
   values, memory ownership and side effects. Link earlier explanations.
3. Trace changing values and use diagrams where useful. Separate observations,
   hypotheses and design. Choose an independent check, test an alternative
   explanation and show how to correct a conclusion.
4. Give PowerShell commands, expected output, a failure, debugging steps, a fix
   and an experiment with a way to check the answer. Connect to technical
   chapters, contracts, code and tests. End with limits, a takeaway and the
   next lesson.

Keep complete programs in `docs/tutorial/praktik/`, separate from `src/`.
Label illustrative snippets and link to complete sources. Use synthetic data
without the game when possible. Run and test each example with Zig 0.17.1
through `zig.ps1`. Verify output and links. Record coverage and make a separate
`docs:` commit per verified lesson. Reader exercises are always optional.

## Start or resume

Check the workspace and project instructions. Keep `AGENTS.md` in sync while
preserving existing requirements. On a new project start at §01. Otherwise
read `docs/progres.md`, verify build identity and resume from the latest work.
Continue independently while tools and evidence allow. In chat, briefly share
verified results, chapter links, tests and blockers that need user input.
