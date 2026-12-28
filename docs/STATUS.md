# Phase status

## PHASE-0 · Documentation

2026-12-27 · Local branch `phase/00-documentation` · **GATE-0 PASS** · Owner approved the local merge and Phase 1 in the project conversation.

The starting repository had no commits or working files. The requested scope was documentation only. No addon, installer or release archive was created.

### Decisions and evidence

- Follow [wow-prospect](https://github.com/Fernando3161/wow-prospect/blob/main/AGENTS.md) and [Auto-click](https://github.com/Fernando3161/Auto-click/blob/main/AGENTS.md) for short phase reviews. Follow [leonardo_3d](https://github.com/Fernando3161/leonardo_3d/blob/p11_final_quality_sweep/AGENTS.md) for explicit gates and a status log. The local `comfy_d_pr` workflow also keeps external dependencies read-only. GitHub work is opt-in here.
- Reviewed the web planner and optimizer at `5bdc724a`, including time limits, regional demand, marginal profit and the previous TSM importer. See [planning rules](optimizer.md) and [integration evidence](tsm.md).
- Fernando confirmed in the project conversation that the ZIP must remain standalone. Mark native writes blocked if they cannot be achieved with unmodified TSM.
- Phase 0 review clarified that every account character needs a snapshot covering all professions and learned crafting recipes. Class and roster size impose no restrictions. Test growing rosters independently of the characters available for live checks.
- Proposed defaults for review are a 48-hour selling window, active-character funds initially, explicit inclusion of alt funds, and a top-up to target counts. See [player workflow](product.md).

### VERIFY-0

| Check | Result |
|---|---|
| `git status --short --branch`, repository inventory and reference review | Empty local baseline on main. Reviewed phase workflow and prior queue tests. |
| `Get-Content`, `Select-String` and `rg` on installed manifests, API, Restock, queue, pricing and scanner sources | TSM v4.15.15 and AppHelper v4.15.1. Queue reads found. No public setter identified. No external files changed. |
| Inline `python -` checks over the Markdown files | 7 files, 30 local links resolved, clean whitespace, 7 ordered gates and all 6 controls present. |
| `rg` review of all Markdown files after snapshot revisions | Removed class-specific examples and fixed roster assumptions. Rechecked links, controls, gates and the numerical example. |
| Independent Poisson calculation with Python's `math` module | Marginal profits of 601.43c, 344.29c and 87.16c confirm two batches at the 1s floor and a total expected profit of 945.73c. |

Changed files are [README](../README.md), [AGENTS](../AGENTS.md), [product](product.md), [optimizer](optimizer.md), [TSM](tsm.md), [project plan](project_plan.md) and this log.

Committed as `dee73cf` on `phase/00-documentation` and merged locally into `main` as `e1996e2`. The two trees matched after merging. Nothing was pushed.

## PHASE-1 · Standalone TSM connection

2026-12-27 · Local branch `phase/01-tsm-connection` · **Partially verified · GATE-1 BLOCKED on native queue writes**

Fernando accepted the partial result for local merge and approved independent Phase 2 work. Phases 5 and 6 still require a verified standalone writer.

Fernando requested Phase 1 after the local merge. The [phase goal](project_plan.md) is a standalone diagnostic and proof of native queue access. Fernando authorized installation of the [read-only test build](phase1.md) and supplied an in-game screenshot confirming that it loads and returns data. Native queue insertion remains blocked. No queue changes were attempted.

### VERIFY-1

| Check | Result |
|---|---|
| `Get-Content`, `Select-String` and `rg` on installed manifests, API, core, slash commands, crafting service and Restock | Forever 1.60.1.71619, interface target 16001, TSM v4.15.15, AppHelper v4.15.1. Two public queue readers and no verified writer. See [integration evidence](tsm.md). |
| Inspect installed slash registrations | FlenTools v1.0.25 declares `/prospect`. Register the short alias only when free and provide `/wowprospect` for both cases. |
| `tests/phase1.lua` under Lua 5.1 via temporary Python Lupa 2.9 | PASS with synthetic data. Checked manifest loading, aliases, recipe sampling, queue and material reads, item override, fractional demand, missing dependencies, API failures and zero writes. |
| Load installed `App/API.lua` in an isolated Lua 5.1 environment with synthetic service inputs | PASS for the public wrapper signatures. Read two batches, one material per batch, 222c and 1.234 daily sold. These are fixture values. |
| Python `zipfile` build and clean temporary extraction | PASS. Local `dist/WoWProspect-0.1.0-alpha.1.zip` contains only the manifest and two Lua files. Extracted bytes match the source. |
| Retry with WoW closed | Loaded the installed API with synthetic services and enumerated 31 functions. Only `CraftingQueueIterator` and `GetCraftingQueueItemMaterials` expose the queue. File access succeeded. |
| Owner-approved installation into `Interface/AddOns/WoWProspect/` | PASS. Verified all three installed files against the ZIP, reran the Lua 5.1 tests against the installed copy and verified the TSM API file hash stayed unchanged. |
| In-game diagnostic screenshot, 2026-12-27 | Forever 1.60.1 (71619), interface 16001, TSM v4.15.15, AppHelper v4.15.1. At login and on demand, 508 recipe IDs were visible with 20 learned in the first 100. Full coverage remains unverified. |
| Live TSM reads from the same screenshot | Recipe `r:3753`, output `i:4237`, two batches. Materials per batch were 6 × `i:2318` and 1 × `i:2320`. Crafting 226c, DBMinBuyout 599c, DBMarket 372c, regional daily sold 9.416. MatPrice returned no value for the output. |
| Remaining live checks | Reload, profession-window state, offline crafter behavior and independent comparison with the TSM tooltip and queue remain unverified. The write warning is a fixed diagnostic message, not a rejected write. |
| Standalone insertion, retry, preservation and persistence for an offline crafter | BLOCKED before mutation. No verified setter for arbitrary recipe targets on stock TSM. |

Changed paths include `WoWProspect/`, `tests/phase1.lua`, `.gitignore`, `README.md`, `docs/product.md`, `docs/phase1.md`, `docs/tsm.md` and this log. The diagnostic archive is excluded from Git. Committed as `9f6691b` and merged locally as `96a2a2f`.

## PHASE-2 · Character and profession snapshots

2026-12-27 · Branch `phase/02-character-snapshots` · **GATE-2 BLOCKED only on the independent profession UI comparison** · Owner accepted the snapshot build for merge and requested Phase 3.

The owner confirmed gold and offline selection. All 216 learned IDs matched TSM's saved lists by profession. The separate visual comparison below remains unconfirmed. See [issue #1](https://github.com/Fernando3161/wow-prospect-addon/issues/1).

Fernando requested this phase independently of native queue writes. Capture each character's funds, professions and learned recipes in account-wide storage. Provide a read-only selector and copyable diagnostics. Verify isolation, partial refreshes and growing rosters locally, then compare learned IDs in Forever and check persistence across characters with profession windows closed.

### VERIFY-2

| Check | Result |
|---|---|
| Lua 5.1 via temporary Lupa, `tests/phase1.lua` | PASS. Existing diagnostic behavior, command aliases, API failures and zero queue writes. |
| Lua 5.1 via temporary Lupa, `tests/phase2.lua` | PASS. Synthetic roster with sparse profession slots, 508 learned recipes, shared recipes, newly learned recipes, cancellation, linked sources, missing details, empty states, dropped professions, money, simulated relog, faction isolation and selector navigation. |
| Copy report with simulated UI controls | PASS for generated text and selected recipe IDs. Names, character GUIDs and funds are omitted. |
| Python `zipfile` and temporary extraction | PASS. `dist/WoWProspect-0.2.0-alpha.2.zip` contains only the manifest and five Lua files under `WoWProspect/`. All extracted bytes match the source. |
| Alpha 1 chat-only report | Phase 2 files were installed after the running client started. The previous command also fell back to chat whenever startup lacked a snapshot session. The screenshot cannot distinguish those causes. |
| Alpha 2 startup correction and authorized update | PASS locally. Backed up the installed folder under `dist/`, updated only WoWProspect, verified all six files against the ZIP and ran both Lua suites against the installed copy. Simulated delayed character data, blank realm, Forever ruleset fallback and no visible recipes. |
| Live alpha 2 report supplied by Fernando | PASS for startup and copied diagnostics. No recipe IDs at login. Later, with the window closed, the active source returned 508 IDs, 99 learned, zero unmapped and zero unreadable. Five profession snapshots were marked complete. |
| Read-only Python comparison of Prospect and TSM saved crafting data | PASS for disk persistence and agreement. All 216 distinct recipe IDs matched by profession, with identical output IDs and required reagent quantities across 527 slots. The 12 selected IDs also matched the copied report. A timestamped balance was present. Only aggregate results are recorded. |
| In-memory Lua 5.1 replay of saved snapshots with the `tests/phase2.lua` harness | PASS in simulation. An alt with no professions could browse all 216 saved recipes with windows closed. Changing the simulated alt's gold left the original balance and timestamp unchanged. No game files were written. |
| Live offline selection on alpha 2 | PASS. The active source had no visible IDs, while the selected offline snapshot retained all five skill levels, scan times and 216 recipes. The selected ID list matched the original report. |
| Read-only comparison of current and previous Prospect saves | PASS for isolation. A separate alt record appeared and the entire previous character record was unchanged. Each record had a timestamped balance. |
| Gold comparison against TSM's saved character records | The active character agreed, but the offline crafter's balance differed. The source of the discrepancy is unconfirmed. Alpha 2 accepted transient login and logout readings without verification. |
| Alpha 3 local regression checks | Both Lua 5.1 suites passed. Confirmed delayed gold, short sessions, stale timers, genuine zero balances and logout behavior. A separate in-memory replay using the saved roster and simulated money events preserved 216 recipes and independent balances. |
| Live alpha 3 gold and offline selection | PASS. Fernando confirmed the displayed gold. Both saved balances were flagged as confirmed and independently matched their corresponding TSM records. The installed files matched the alpha 3 ZIP. |
| Alpha 3 persistence and recipe verification | PASS for saved data. The offline snapshot was unchanged across consecutive saves. All five skills and 216 recipe counts matched the report, all 12 selected IDs matched, and the complete ID sets agreed with TSM for each profession. The active source had no visible IDs. |
| [In-game acceptance](phase2.md) | Remaining check: compare each saved list with the character's unfiltered learned recipes in the profession UI. For initial capture, open each profession once to establish a complete list. The offline test confirms subsequent access with windows closed. |

Changed paths include `WoWProspect/{Main,Scanner,Snapshots,Viewer}.lua`, `WoWProspect/WoWProspect.toc`, `tests/phase1.lua`, `tests/phase2.lua`, `README.md`, `docs/phase1.md`, `docs/phase2.md` and this log.

Published `4af594c` on the Phase 2 branch. [PR #2](https://github.com/Fernando3161/wow-prospect-addon/pull/2) merged it to `main` as `d5ee853`. Verified both remote heads and identical trees locally.

## PHASE-3 · Calculate a constrained plan

2026-12-27 · Branch `phase/03-crafting-optimizer` from `d5ee853` · **GATE-3 PASS** for the local calculation gate

2026-12-28 · Owner accepted Phase 3 and requested publication and merge to `main`. See [issue #3](https://github.com/Fernando3161/wow-prospect-addon/issues/3).

Normalize TSM quotes for selected saved professions and maximize expected profit under the [planning rules](optimizer.md). Keep calculations separate from frames, saved data changes and queue operations.

**GATE-3** requires the worked example, an exhaustive two-profession comparison, all six controls and exact threshold equality, shared spend and time, multi-output and duplicate ownership, missing inputs, unknown duration under a cap, no profitable choices and explicit reporting of a bounded search.

### VERIFY-3

| Check | Result |
|---|---|
| Lua 5.1 through temporary Lupa with `python -`, running `tests/phase1.lua`, `tests/phase2.lua` and `tests/phase3.lua` in separate runtimes | PASS. Existing diagnostics, snapshots and viewer still load from the manifest. The new suite runs independently of frames. |
| Worked example and six controls | PASS. Two batches cost 440c, take 40 seconds and yield 945.725924c expected profit. A 439c budget or one-craft cap gives one batch. Exact thresholds pass. The third marginal batch passes at 87c and fails at 88c. |
| Independent exhaustive enumeration in `tests/phase3.lua` | PASS. All 120 two-profession budget, time and shared stock combinations matched, including a two-unit output. Separate checks cover fractional share, ties, duplicate ownership, alternate recipes, unknown duration, missing quotes, zero demand, no profit and incomplete searches. |
| Additional inline Python enumeration against Lua 5.1 | PASS. Seed 301, 500 generated cases with five recipe variants over three outputs. Full results matched exhaustive profit. One-node runs stayed within spend and time. |
| Installed TSM v4.15.15 source inspection and mock pricing | `App/API.lua` confirms custom price signatures. `LibTSMService/Source/Crafting/Internal/Cost.lua` divides by expected yield. The adapter compares the item reference against the rounded recipe unit cost. Checked the binding field in `LibTSMWoW/Source/API/Item.lua`. |
| Read-only snapshot replay through Lua 5.1 with synthetic quotes, binding and funds | Both runs accounted for all 216 saved recipes plus an unscanned profession marker. Recomputed spend, time, profit and unique outputs agreed. Both hit 30,000 search choices and were marked approximate. The tighter simulation improved from about 99,011c to 103,577c expected profit after adding the initial marginal ranking. These are synthetic values. |

Changed paths are `WoWProspect/{Planner,Market,Main}.lua`, `WoWProspect/WoWProspect.toc`, `tests/phase3.lua`, `README.md`, [phase3.md](phase3.md) and this log.

The [calculation contract](phase3.md) uses a provisional 5% cut and 48-hour horizon. Live quote coverage, tooltip comparisons, binding behavior and client responsiveness still need a Forever check with the Phase 4 preview. No installation or queue changes. The independent Phase 2 profession UI check and the Phase 1 standalone writer limitation remain open.
