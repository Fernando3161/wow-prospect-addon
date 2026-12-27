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

**Next on request** — [Phase 1](project_plan.md). No live game tests have run. Native writes, recipe discovery with closed windows and live data availability are unverified.
