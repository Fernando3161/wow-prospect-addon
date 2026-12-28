# Phase status

## PHASE-6 · Package and verify

2026-12-28 · `phase/06-package-and-verify` from `562ab7a` · [Release issue #11](https://github.com/Fernando3161/wow-prospect-addon/issues/11). Owner authorized the PR, merge and v1.0.0 planner release.

**Goal and scope** — publish the planner and read-only queue comparison with a versioned ZIP, SHA-256, license, author credit, installation and testing guides. Verify the final artifact against the merged source and keep the private TSM integration outside the distribution. Preserve the approved planner, account settings and queue behavior.

**GATE-6** requires a clean extraction containing only Prospect, verified manifest, load order and SHA-256, then Forever checks with stock dependencies for launch, persistence, offline planning and an idempotent native send with profession windows closed. Personal adapter results are separate evidence.

**VERIFY-6 · Release packaging PASS.** Ran `python -B tools/package.py` and `python -B tools/test.py`. The final `WoWProspect-1.0.0.zip` has SHA-256 `c060319f9d6d0f012ff243fb20a16f1c25857d9fbc9ccbb541abb6ba056f22f9`. The public package adds author and MIT license notices to the local candidate (previous SHA-256 `06052eadb57eeead9268578bb8b735d4b704b45c2bea4395a0424c1cc1b4d91a`). Verified interface 16001, author, license, version, SavedVariables, dependencies, exact load order, CRC and clean extraction. Only the manifest and ten Lua files were present under `WoWProspect/`. All eight `tests/*.lua` suites passed with separate Lupa Lua 5.1 runtimes using the extracted folder as working directory.

**VERIFY-6 · Private backup audit PASS (2026-12-28).** A fresh export of the local recovery tag passed the sealed manifest check. All 763 installed TSM v4.15.15 files matched the working backup byte for byte. Only `App/API.lua` differed from the reconstructed original, by exactly one copy of the recorded adapter. The four static AppHelper files and all eleven installed Prospect hotfix files matched. Isolated rebuild, reapplication and rollback passed for both archived Prospect versions. The 1.0.0 candidate is separate from the backup and retains the same queue adapter interface. All eight candidate suites and the synthetic TSM queue test passed, including zero additions after queue reload. No game files or backups were changed.

**GATE-6 BLOCKED for standalone sending.** The owner approved release of the planner and read-only queue checks. The [Forever checklist](phase6.md#in-game-verification) remains unconfirmed on the final ZIP. Stock TSM v4.15.15 lacks a verified standalone writer. The earlier personal integration test does not fulfill this gate. The [field test](field_test.md) measures sales separately.

Changed paths include `WoWProspect/{WoWProspect.toc,Main.lua,Preview.lua}` (metadata, license and headings), `tools/{package,test}.py`, `.github/workflows/test.yml`, `.gitignore`, `README.md`, `LICENSE`, `docs/assets/planner.svg` and the installation, testing, changelog, field test, product and status documents under `docs/`. Generated files stay under ignored `dist/`.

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

## PHASE-4 · In-game planning preview

2026-12-28 · Branch `phase/04-planning-preview` from accepted Phase 3 merge `bc1e3ba` · **GATE-4 BLOCKED pending remaining Forever checks** · Owner approved merging the preview including Phase 4.1.

Open the planning panel from either available slash command. Select saved professions, edit the six controls and review the Phase 3 result and read-only queue comparison. Preserve the snapshot browser and diagnostics. Sending stays disabled.

**GATE-4** requires closed-window planning with offline crafters, unchanged snapshots and queue, matching fixture totals, invalid money and fractional share checks, stale records, an empty plan and recalculation. Verify locally with simulated controls and separately in Forever.

### VERIFY-4

| Check | Result |
|---|---|
| Installed manifest and public API inspection with `rg` | TSM v4.15.15 and AppHelper v4.15.1. The public iterator exposes recipe, item and pending count. No verified setter. |
| Owner-authorized installation on 2026-12-28 | PASS on disk. Verified a backup of Phase 2 alpha 3 under `dist/rollback-20261228-120538/`. Installed only WoWProspect 0.4.0-alpha.1. All ten installed files matched the ZIP by SHA-256. All four Lua suites passed against the installed copy in simulation. TSM, AppHelper and saved data were untouched. |
| `python -` with Lua 5.1 via temporary Lupa, `tests/phase1.lua` through `tests/phase4.lua` | PASS locally. Existing diagnostics, snapshots and 120 optimizer comparisons passed. Simulated slash command, controls and callbacks covered a non-crafter, offline selection, all six fields, stale data, invalid money, fractional share, zero writes, empty plans, shared funds and unchanged saved data. |
| Simulated panel against the Phase 3 example | PASS. Two batches, spend 440c, remainder 9560c, expected profit displayed as 9s 46c and 945.73c in the report, 214.94% ROI, 40 seconds. One pending showed +1. Three pending showed +0. The report omitted names, budget and remainder. |
| Simulated recalculation and pagination | PASS. Edits, a changed queue, changed quotes and a character refresh invalidated results. Checked cancel, close, reopen, multiple pages, returning from snapshots and an unknown queue match. The send control was disabled. |
| Read-only saved roster replay with synthetic prices, money, bindings and queue | PASS in simulation. Six complete profession lists, 222 records over 23 simulated pricing frames. The plan contained 83 recipes with 139 exclusions. Paged through both lists and exercised periodic checks with zero writes. These counts describe the fixture only. |
| Python `zipfile` and temporary extraction | PASS. `dist/WoWProspect-0.4.0-alpha.1.zip` contains the Forever manifest and nine Lua files under one addon folder. All bytes matched. All four Lua suites passed again using the extracted folder. SHA-256 `99b7e17aaa8f8bd06a368d4de9be49a189062816abe24409c19f7f60e0684be7`. |

Changed paths include `WoWProspect/{Main,Market,Panel,Preview,Viewer}.lua`, `WoWProspect/WoWProspect.toc`, `tests/{phase2,phase4}.lua`, `README.md`, `docs/phase3.md`, [phase4.md](phase4.md) and this log.

Follow the [Forever review](phase4.md#forever-review) to confirm real layout, responsiveness, offline planning, item binding and price coverage, tooltip comparisons and unchanged queue counts. The 24-hour age warning is advisory. Standalone queue writes remain blocked.

### PHASE-4.1 · Demand and speculative stock

2026-12-28 · Branch `phase/04-planning-preview` · **GATE-4.1 BLOCKED pending detailed live validation** · Owner accepted the calculation preview for merge and plans to evaluate it against market volume.

Keep the strict 48-hour default. Offer a configurable selling window, optional upward rounding of positive personal demand and optional speculative crafts with a separate share of the total budget. Identify these choices and distinguish forecast profit from profit if all units sell.

Verify the low-volume example, unchanged strict results, caps, threshold equality, missing and zero demand, duplicate outputs, shared resources and the panel controls. Build and verify a standalone ZIP before installing it with a rollback copy. Verify the installed files and keep TSM read-only.

#### VERIFY-4.1

- PASS locally. Ran `tests/phase*.lua` with `python -` and temporary Lua 5.1 Lupa runtimes. Five suites passed including the previous 120 comparisons, rounding, 7-day selection, speculative limits, pricing, negative forecasts, duplicate ownership, invalid inputs and the preview controls.
- The synthetic mace at 0.8 daily sales, 10% share and two days yielded 0.16 personal demand. The strict plan excluded it. Speculative stocking selected one with a 1g allowance. Forecast profit was −5786.10c against 18500c if sold. One copper below the required total budget excluded it.
- PASS for 500 additional seeded synthetic cases checking time, materials, budget, stock share and one assignment per output. A read-only saved roster replay exposed a sort comparison with missing batch counts. Fixed it and added a 100-way tie test. The final replay with synthetic prices and mixed demand accounted for 222 recipes over 23 simulated frames with no queue writes.
- PASS for packaging and installation. Python `zipfile` verified `dist/WoWProspect-0.4.1-alpha.1.zip` and the clean extraction. SHA-256 `7c604ce212a581df9d7dd3d49bc5ab86b0f4ce00ad44b633fd165b01d7781af6`. Backed up the prior addon under `dist/rollback-20261228-123550/`, then installed only WoWProspect as requested. All ten installed files matched the archive. All five suites passed against the extraction and the installed copy. The running game, TSM, AppHelper and saved data were left alone.

Changed paths for this refinement are `WoWProspect/{Planner,Preview,Panel,Main}.lua`, `WoWProspect/WoWProspect.toc`, `tests/phase4.lua`, `tests/phase4_demand.lua`, `README.md`, `docs/{phase3,phase4,product,optimizer}.md` and this log. Existing bags and auctions are not deducted. The stock cap applies only to speculative rows. Sending remains disabled.

#### Merge review · 2026-12-28

The owner reported that the panel operates in Forever and requested the merge. See [issue #5](https://github.com/Fernando3161/wow-prospect-addon/issues/5). All five Lua suites passed again. Python verified the ZIP hash and identical contents for all ten runtime files in the workspace, archive and installation. The detailed [Forever review](phase4.md#forever-review), including live volume and queue comparisons, remains unconfirmed.

Rechecked the Phase 5 prerequisite with `rg` in the installed TSM v4.15.15 public API. The queue functions remain `CraftingQueueIterator` and `GetCraftingQueueItemMaterials`. Both read data. The [standalone queue test](tsm.md#standalone-queue-test) still requires a verified way to add a previously absent recipe with its crafter offline. Phase 5 has not started.

## PHASE-5 · Native queue feasibility

2026-12-28 · Branch `phase/05-native-queue` from `729a6ba` · [Issue #7](https://github.com/Fernando3161/wow-prospect-addon/issues/7) · **GATE-5 BLOCKED on standalone writes** · Owner approved the private integration.

Investigate the standalone integration on stock TSM. Limit the addon change to the read-only identification check in [step 1](tsm.md#standalone-queue-test). Compare the selected recipes, per-batch materials and any visible output IDs, including absent rows for offline crafters. Reject changed queues, ambiguous variants and unsupported counts. No TSM changes, no automatic send and no game installation writes outside WoWProspect.

Passing the native gate still requires a verified writer, explicit one-action submission and readback, repeat safety, correct Gathering counts, preservation of existing work, error handling and offline persistence. Stop the write test if no writer can be verified.

### VERIFY-5

- **BLOCKED** for native submission. Read-only `rg` and `Get-Content` checks of TSM v4.15.15 found no public writer. Traced the Reports click, queue quantity editor, restock calculation, UI callback and internal setter. The [investigation and Forever test](phase5.md) describe the missing recipe identity and write guarantees. No write test was attempted.
- **PASS** for local checks. Ran all six `tests/phase*.lua` suites with Lua 5.1 through temporary Lupa. Simulated the new panel button, queued and absent crafts, mismatched items and materials, unsupported targets, duplicate or variant IDs, version rejection, missing API data and queue changes during a multi-frame check. Zero simulated writes. A successful lookup on a real unqueued recipe remains unconfirmed.
- **PASS** for installation. Python `zipfile` verified the 11 files in `dist/WoWProspect-0.5.0-alpha.1.zip` (SHA-256 `4a307ac5ee4f2124e3c69f9415805482fb4a7f39ed6c9ea179a55b4861802acc`). Backed up the previous addon under `dist/rollback-20261228-134416/`. Copied only the five new or changed files into WoWProspect. All eleven hashes matched the extraction. All six suites passed against the extracted and installed copies. No other WoW folder was changed.

Changed paths include `WoWProspect/{Main,Panel,Preview,QueueCheck}.lua`, `WoWProspect/WoWProspect.toc`, `tests/{phase4,phase5}.lua`, `README.md`, `docs/{phase5,tsm}.md` and this log.

### Phase 5 refinement · Finished inventory

2026-12-28 · Same local Phase 5 branch · Owner's live check on v4.15.15 confirmed 20 offline recipes. Thirteen queued outputs and their materials matched. All seven absent recipes returned matching materials. Their outputs remain unverified. Queue counts were identical before and after the check.

Account for TSM personal and alt inventory including auctions, then reallocate freed money and time. A three-axe target with one in a bag and one at auction should leave one craft. Verify full coverage, missing data, multi-output batches, shared output demand, speculative and rounded plans, changed inventory, and pending counts without queue writes.

#### VERIFY-5 · Inventory refinement

- **PASS** for local calculations. Checked installed TSM v4.15.15 `App/API.lua` with `Get-Content`. Used `GetPlayerTotals` for personal storage, mail, bank and player auctions, including alts under TSM's configured scope. Guild and warbank holdings are excluded.
- **PASS** for all seven Lua 5.1 suites using temporary Lupa and `python -B` on the installed copy. The three-axe test left one craft and reassigned capacity to two crafts of another output. One pending axe reduced the proposed addition to zero. Verified covered and unknown inventory, alt and recipe deduplication, partial batches, invalidation and negative speculative forecasts. An independent seeded simulation checked 500 cases against Poisson enumeration and aggregate constraints.
- **PASS** for packaging and installation. All seven suites passed on a clean extraction of `dist/WoWProspect-0.5.0-alpha.2.zip` (SHA-256 `4c1ad7f906ee8833df96adf8609e652a20e9e77fbd17f5e895611e0a6416839d`). Verified the previous build and backup under `dist/rollback-20261228-142738/`. Updated five files only in the WoWProspect addon folder. All eleven installed file hashes matched the archive.
- **PASS** for inventory in Forever, confirmed by the owner on 2026-12-28. The live report counted 56 owned units across four target items and skipped three fully covered targets. The 17-recipe plan reached the search limit. Its 426 batches describe the total recommendation, including matching pending work. The separate 61 excess batches are existing work.

Changed paths include `WoWProspect/{Market,Planner,Panel,Preview}.lua`, the manifest, `tests/{phase3,phase4,phase5_inventory}.lua`, `docs/{optimizer,phase4,phase5,product,tsm}.md` and this log. **GATE-5 remains BLOCKED** on native writes.

#### VERIFY-5 · Earlier export comparison

2026-12-28 · Inspected the original importer in wow-prospect PR #22 and used `rg` and `Get-Content` on stock TSM v4.15.15. Recorded the [import and profession checks](phase5.md#why-the-earlier-importer-worked). No runtime changes, installation or queue writes.

### PHASE-5 · Private queue experiment

2026-12-28 · `phase/05-native-queue` · The owner chose option B after the stock API review and authorized a tested, reversible local change to installed TSM `App/API.lua` only. Keep the personal patcher and backups outside Git and the addon ZIP. Stock installations must retain the read-only path.

**GATE-5** · Verify version and file checks, reapplication and exact rollback on a copy before installation. Require an explicit send after a successful check of every cached crafter, plain recipe, output, yield and material list. Recheck prices, inventory and queue before applying. Test missing rows, multiple professions, higher counts, repeat sends, stale plans, mismatches and partial failure. Confirm native queue, Gathering and persistence in Forever separately. This route cannot establish standalone support.

#### VERIFY-5 · Personal adapter

- **PASS** for local compatibility tests. Source review with `rg` and `Get-Content` reconfirmed that stock Reports can choose another variant and Restock derives its own target. Used `python -B` with Lua 5.1 via temporary Lupa. The private harness ran staged v4.15.15 API, crafting and queue functions with a synthetic database. Reapplication made no further change. Restoration reproduced the original bytes. Unknown API contents, a different version and a changed crafting service were rejected.
- **PASS** for all eight Lua suites in the working tree, on a fresh extraction and against the installed addon. Covered read-only stock behavior, explicit UI submission, multiple offline owners, batch yields, stale inventory and price data, a changed queue, mismatches, higher counts, repeat checks, partial failure, retry and failed readback.
- **PASS** for local installation. Verified the previous Prospect files against alpha.2, saved a rollback copy, updated five files in WoWProspect and verified all eleven files against `dist/WoWProspect-0.5.0-alpha.3.zip` (SHA-256 `384bd0b0c30dc018a707a795ef29feeb67fc30a1b29dd77927734b9c65472344`). The only other installed change was the approved TSM `App/API.lua`. Its backup and the version-specific tool remain in ignored local storage. No live queue actions were taken.
- **PASS** for live adapter detection on 2026-12-28. The owner's `/wowprospect diag` screenshot shows Prospect 0.5.0-alpha.3, Forever 16001, TSM v4.15.15 and AppHelper v4.15.1. The private adapter loaded and the public queue and materials reads returned data.
- **PASS** for live offline validation on 2026-12-28. The owner's read-only **Check TSM** report matched the crafter, recipe, output, yield and materials for all 10 offline recipes, including three absent from the queue. The 247-batch plan would add 69 batches and preserve 38 excess batches if unchanged. The owner closed WoW after the check without sending. Recalculate and review fresh quantities on next login.
- **PASS** for a simulated queue reload on 2026-12-28. Extended the private Lua harness and ran `python -B dist/private/verify.py` on a staged copy. Synthetic rows across two offline owners and multiple professions reproduced the reported totals. Prospect verified all ten rows after adding 69 batches. TSM's queue loader restored 285 batches across those rows, including 38 above target, and preserved an unrelated row. A repeat check proposed zero additions. This exercised synthetic settings in memory. It does not establish client persistence.
- **PASS** for the first live private send and immediate queue readback on 2026-12-28. The owner's **Send to TSM** receipt verified 16 distinct recipes. All started at zero and reached their targets. Summing the changes independently confirmed 147 batches added. The unrelated-row comparison detected no changes. This run covered inserting new rows. Higher existing counts and partial top-ups remain tested only locally.
- **PASS** for all four live follow-up checks on 2026-12-28. The owner confirmed no duplicates on a repeat check, the required Auction House purchases in Gathering, queue persistence after reload and the same queue on the intended crafter after switching characters.

**VERIFY-5 · Private integration — PASS WITH WARNINGS.** The owner confirmed the live results above. The receipt does not record whether all profession windows were closed during the send. The 147 batches began at zero, so higher existing counts and partial top-ups have only local coverage.

**Owner review** · Approved Phase 5 on 2026-12-28 with the private adapter dependency. Before merging, reran all eight Lua 5.1 suites using `python -B` with Lupa and verified that all eleven addon files matched the tested alpha.3 archive byte for byte.

**GATE-5 · Standalone — BLOCKED.** The [working private integration](phase5.md#private-queue-test) depends on the separately installed TSM v4.15.15 adapter. The Prospect ZIP alone cannot submit to stock TSM.

Changed paths include `WoWProspect/{Main,Panel,Preview,QueueCheck}.lua`, the manifest, `tests/{phase4,phase5_send}.lua`, README and `docs/{phase5,project_plan,tsm,STATUS}.md`.

## PHASE-5 hotfix · Window order and account settings

2026-12-28 · `hotfix/phase-5-window-and-settings` from `24a8052`. Let the planner and snapshot viewer stack like ordinary windows. Remember valid planner fields and switches across account characters. Preserve automatic budgeting until a budget is entered manually. Keep selections, previews and queue checks session-only.

**GATE-5 hotfix** · Verify settings across simulated logins, invalid edits, automatic and manual budgets, and unchanged snapshots. Check both panels use the normal top-level window behavior. In Forever, overlap Prospect and TSM, alternate clicks, then verify the saved controls after reload and character switching.

**VERIFY-5 hotfix · Local PASS.** Inspected TSM's application frame with `rg`. Both Prospect windows now use normal medium strata, top-level click behavior and raise on open. Account settings live at `WoWProspectDB.plannerSettings`. All eight Lua 5.1 suites passed via `python -B` with Lupa in the workspace, a clean ZIP extraction and the installed copy. Synthetic tests checked both window configurations, all nine fields and three switches across characters in different markets, invalid settings, automatic budgets and unchanged market snapshots.

Verified the previous files against alpha.3 and saved them under `dist/rollback-before-0.5.1-alpha.1/`. Updated only the four changed files in WoWProspect. All eleven installed files matched `dist/WoWProspect-0.5.1-alpha.1.zip` (SHA-256 `cf134c0280bf79112fcd31caabc4e63a1480b05987296fcf33dd7fce3e45d104`). No changes to TSM or saved data files.

**GATE-5 hotfix · Owner review approved** on 2026-12-28 for window stacking and account-wide planner settings ([issue #9](https://github.com/Fernando3161/wow-prospect-addon/issues/9)). Individual live test steps were not reported separately. Before merging, all eight Lua 5.1 suites passed again and all eleven installed Prospect files matched the 0.5.1-alpha.1 ZIP byte for byte.

Changed paths include `WoWProspect/{Panel,Preview,Viewer}.lua`, the manifest, `tests/{phase2,phase4}.lua` and `docs/{product,phase5,STATUS}.md`.

### VERIFY-5 · Installation documentation

2026-12-28 · **PASS** for local documentation checks. Updated README and [TSM installation and queue support](tsm.md#installation-and-queue-support) to distinguish the ZIP from the private installation. Reviewed the installed v4.15.15 license and kept the personal maintenance guide in an ignored directory. Verified exclusions with `git check-ignore` and confirmed the ZIP contains only the manifest and ten Prospect Lua files. The read-only compatibility check detected the existing private adapter. Staged tests passed for application, reapplication, rollback and rejection of changed files and versions. No installed files changed during this review.

### VERIFY-5 · Private reproducibility

2026-12-28 · `hotfix/phase-5-window-and-settings`. Preserve the owner's original and working versions privately, identify exact changes, distinguish the live-tested build from the current hotfix and validate a cold rebuild and rollback using isolated copies. Require byte-for-byte matches and reject unknown inputs. Keep all private artifacts and instructions out of Git and the addon ZIP.

**PASS for private code recovery.** The original changed file came from the pre-change backup. The other files in the baseline were reconstructed from the installed build. An isolated copy reproduced all 763 working files via two independent methods and restored the baseline byte for byte. All eight Lua suites and the synthetic adapter tests passed with each of the two preserved Prospect builds. Changed dependencies and damaged recovery inputs were rejected. A separate read-only audit matched the installed tree. The private maintenance guide records the recovery manifest fingerprint. This check involved no live edits, real character data, queue changes or distribution.
