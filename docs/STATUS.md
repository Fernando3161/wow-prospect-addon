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

Changed paths include `WoWProspect/`, `tests/phase1.lua`, `.gitignore`, `README.md`, `docs/product.md`, `docs/phase1.md`, `docs/tsm.md` and this log. The diagnostic archive is excluded from Git. Phase 2 has not started.
