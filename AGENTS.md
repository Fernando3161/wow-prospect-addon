# Working on WoW Prospect Addon

Read [the plan](docs/project_plan.md), [status](docs/STATUS.md) and [product requirements](docs/product.md) before editing. Check [TSM compatibility](docs/tsm.md) for integration work and [planning rules](docs/optimizer.md) for calculations. Keep project documentation under `docs/` apart from this file and the root README.

## One phase per request

1. Treat “execute phase N” or “ejecutar phase N” as permission for that phase only. Inspect the working tree, branch, previous results and applicable gate. Preserve unrelated work.
2. Record the goal, scope and pass criteria before implementation. Keep changes locally reviewable. Follow the existing phase branch if present. For new implementation work, prefer `phase/NN-short-name` from the last accepted baseline.
3. Implement the requested deliverables only. Run the smallest checks that demonstrate the gate, using synthetic data where possible. Record what still needs the Forever client.
4. Update `docs/STATUS.md` with date, branch, `PHASE-N`, `GATE-N`, `VERIFY-N`, changed paths, commands or manual steps, actual results and blockers. Use PASS, PASS WITH WARNINGS or BLOCKED. A missing required check cannot pass. Track owner review separately.
5. Report the outcome, evidence, remaining risks and a short review checklist. Stop before the next phase. Address feedback in the same phase.

**No automatic push.** Leave changes local unless Fernando requests Git actions. When GitHub work is requested, keep one issue and one linked PR per phase with the acceptance checklist and evidence. Do not automatically publish, merge, deploy or release.

## Implementation boundaries

- Target the Forever client. Keep game and TSM calls behind small adapters so the planner can run on synthetic inputs. Keep long computations bounded and the UI responsive.
- Treat WoW, TSM, AppHelper, their saved data and reference repositories as read-only dependencies. Never patch TSM, inject a bridge, overwrite its database or include it in the ZIP. Queue changes must go through a verified standalone integration on explicit player action.
- If direct queue access is unavailable, record the blocker. Keep independent read-only work separable. A copied list, simulator or manual import cannot satisfy the native queue gate.
- Store Prospect data in its own versioned account-wide SavedVariables. Keep real profiles, character names, balances, market dumps, local paths and generated archives out of source control.
- Model every account character, all their professions and every learned crafting recipe. Keep snapshots independent of planner filters. Never hard-code classes, roster size, profession counts or a required crafting role for the active character.
- Recheck version-sensitive findings against the installed build. Distinguish source inspection, mocked results and observed in-game behavior. Never infer a live pass from a local test.
