# Kei working agreement

Use `PROMPT.md` as the project guide. At the start of each session, read it
in full, then read this file, `.opencode/todos.md`, `docs/progres.md`,
`docs/temuan.md`, `docs/roadmap.md` and `docs/migration.md` when present.
Check Git status. Match the build **and artifact hashes** before reusing
findings. Keep corrections across builds.

## Language

Use **Simple Technical English** for all project writing. This includes
READMEs, research, architecture, APIs, data structures, tutorials, code
comments, commit messages, plans, progress, glossary entries, headings
and diagrams. Use short, natural sentences. Teach from first principles.
Keep standard programming terms and explain each new term on first use.
In chat, use casual Indonesian with English technical terms.

Migrate existing pages in focused `docs:` commits. Track each batch in
`docs/migration.md`. Preserve paths, function names, code examples, evidence,
references, measurements, corrections, structure and learning order. Quote
actual output and diagnostics exactly. Never change production behavior to
translate documentation. Fix incoming links and check heading anchors.

## How to work

- Work independently while the evidence and tools allow it. Start from the
  latest verified revision. Send progress updates as you work. After each
  stage, check `docs/roadmap.md` and `.opencode/todos.md` and start the next
  ready task. Do not wait for routine approval or for the reader to practice.
- If blocked, check other sources and continue independent work. Keep tasks
  open when evidence is missing. Record search limits, failed attempts, test
  results, decisions and the next step in `docs/progres.md` and the chapter.
  Repeat a check only for identity, changes, failures or conflicting evidence.
- Ask for help only when local sources cannot resolve a blocker. In chat and
  the progress log, give steps in order, the reason, the minimum redacted
  information needed, success signs, what to record on failure and what you
  will check next. Give ready-to-run steps. Never ask for raw logs.
- Use Windows and PowerShell in `D:\coding\Kei`. Remote:
  `https://github.com/pepestunaa/kei.git`. First target: Blue Archive Steam
  Windows, App ID `3557620`, build `27374523`, installed at
  `D:\SteamLibrary\steamapps\common\BlueArchive`. Treat the installation,
  logs, cache, `D:\coding\Astralis` (server) and `D:\coding\asterism` (client
  integration) as read-only. Use these Stella Sora projects for architecture
  only. Cite the source file or function, reason for adapting it and independent
  client evidence. Do not copy protocols.
- Separate the client, the Kei server and possible client integration **Arisu**.
  Reassess Arisu for each build. If needed, use a separate project, contract
  and tests. Track the decision and assumptions in the architecture chapter,
  roadmap and progress log.
- Start with local identity, region, format, SHA-256, configuration, metadata,
  tables and logs. For artifact analysis use `reverse-engineer-anything` and
  REA when available: `binary_session`, format-specific tools, `open_binary`
  and function references for native code. Export evidence before calling
  `close_binary` for targets you opened. Keep raw evidence only in the ignored
  `.opencode/evidence/` folder. Never commit client files, assets, decompiled
  code, player identities, private addresses, account data or tokens.
- Trace the trigger, local reads, request and response use. Compare against
  the same build. Use the evidence labels in `PROMPT.md` §02. Record the ID,
  source, scope and last observed step. Static references do not prove execution.
- Write `docs/kontrak/<flow>.md` before implementing a flow. Specify inputs,
  preconditions, order, data sources, field types, optional values, failures,
  redacted examples, independent checks and pass criteria. Keep formats separate
  from game rules. Do not invent a server skeleton, API, value, rule or response.
- Use stable Zig **0.17.1** through `.\zig.ps1`. Check the archive SHA-256
  against the official index. Leave global PATH, ZVM and Astralis Zig 0.16.0
  alone. A minimum in `build.zig.zon` cannot pin the exact version. Run `fmt`
  on changed Zig files, `build test` and `build -Doptimize=ReleaseSafe`. Test
  failures and data consistency. Trace the first difference. Distinguish local
  tests, client compatibility and pending checks.
- Write first-person reports with the seven sections in `PROMPT.md` §04.
  Start with `docs/01-identifikasi-klien.md` and `docs/02-alur-awal.md`.
  Maintain the book index, evidence register, progress log and task list.
- For every feature, investigation or correction, update `docs/tutorial/`
  under §05. Teach with a small synthetic example before the real evidence,
  code and tests. Keep exercises in `docs/tutorial/praktik/`. Mark fragments
  as illustrations. Check `fmt`, `run`, `test`, failures and promised output
  with the project compiler. Maintain the curriculum, chapter map, glossary
  and checklist. Commit each verified lesson separately.
- Check commands, links, source agreement and the diff. Stage only intended
  files. Make small commits for verified work. Report results, chapter links,
  tests, commits and blockers briefly in chat.
