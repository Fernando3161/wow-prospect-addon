# Development phases

Execute one requested phase at a time. Record results in [STATUS.md](STATUS.md) and wait for owner review before moving on. Each phase has a small local check and, where needed, a separate in-game check. A required live check stays pending until observed.

## Phase 0 · Define the project

**Goal** — agree on the player experience, planning rules, integration limits and release format before coding.

**GATE-0** — README and AGENTS exist at the root. Documentation under `docs/` covers all six controls, offline characters, closed profession windows, TSM dependencies, queue behavior, phases and ZIP layout. Inspect reference workflows and installed sources, check relative links, and verify the worked example. No addon implementation, installation or publishing in this phase.

## Phase 1 · Test the standalone TSM connection

**Goal** — settle the highest-risk question before building the full planner. Create a minimal Forever addon with `/prospect` diagnostics, dependency checks and the smallest viable integration test.

**GATE-1**

- Confirm the client build and TSM versions. Load and reload without Lua errors. Missing dependencies produce an actionable diagnostic and no queue changes.
- Compare a TSM cost, realm quote and fractional regional daily volume to the game's displayed values. Read an existing queue row and its materials. Record whether learned recipe data can be discovered on login with professions closed.
- Run the [standalone queue test](tsm.md) for one offline crafter. Prove an explicit send inserts a previously absent row, survives reload and leaves unrelated work intact. Repeat without duplication.

Record read and write results separately. If a standalone writer cannot be verified, mark the write gate and Phase 1 **BLOCKED**. Report the exact missing capability. Phases 2–4 may proceed independently on owner request if their read dependencies work. Phases 5–6 require verified writes.

## Phase 2 · Remember characters and professions

**Goal** — implement [account-wide snapshots](product.md) for every character, profession and learned crafting recipe, plus a read-only selector.

**GATE-2**

- In game, compare each scanned profession's saved recipe IDs with the full learned list. Switch characters and reload. Verify that gold, skills and recipe ownership remain separate and offline snapshots are available with windows closed. Record any initial discovery requirement.
- Use synthetic records to test a growing roster, characters with multiple professions, shared recipes, newly learned recipes and characters with no professions. Distinguish confirmed empty lists from unscanned data. Verify that partial refreshes and planner filters preserve complete lists.

## Phase 3 · Calculate a constrained plan

**Goal** — normalize TSM inputs and implement the [planner](optimizer.md) independently of frames and queue writes.

**GATE-3** — reproduce the worked example. Compare one tiny two-profession case against exhaustive enumeration. Vary all six controls, including exact threshold equality, and verify shared spend and time, multi-output batches and no duplicate demand across alts. Check missing volume, unknown duration under a cap, no profitable result and a bounded search. Show any approximation explicitly.

## Phase 4 · Build the in-game preview

**Goal** — turn `/prospect` into the usable planning panel.

**GATE-4** — open the panel from any character with profession windows closed. Select saved professions from offline crafters, edit all six inputs and calculate. Verify that changing the selection leaves all snapshots intact. Reconcile displayed totals with the Phase 3 fixture. Check invalid money, a fractional share, stale character data, an empty plan and recalculation. Verify that opening, calculating and closing leave the queue unchanged. Disable sending when the integration is unavailable.

## Phase 5 · Fill the native Crafting Queue

**Goal** — connect a reviewed plan to the verified standalone writer.

The owner approved a [private compatibility experiment](phase5.md#private-queue-test) on 2026-12-28 after stock TSM proved unable to accept a plan through its public API. Record its live results separately. The standalone release requirement remains open.

**GATE-5** — complete the [standalone queue test](tsm.md) for the selected professions in one send. Verify native Crafting Queue and Gathering, including multi-output counts. Test a repeat send, a higher existing quantity, unrelated work, an output mismatch and a changed queue. Simulate a partial failure locally and verify accurate reporting. Confirm the result on the intended crafters after switching. A preview-only build cannot pass.

## Phase 6 · Package and verify

**Goal** — deliver `WoWProspect-<version>.zip` with installation, upgrade and removal instructions.

**GATE-6** — inspect the ZIP and extract it to a clean staging folder. Its only top-level directory is `WoWProspect/`, containing `WoWProspect.toc` and every referenced runtime file. Exclude source-control metadata, tests, docs, player data, TSM and AppHelper. Check the manifest's version, Forever interface and load order. Record the ZIP hash.

Test the extracted build in Forever alongside unmodified dependencies. Verify `/prospect`, persistence after reload, the offline-alt preview and one idempotent native send with profession windows closed. Record versions, results and any limitations before owner acceptance. Deliver the ZIP locally. Publishing is a separate action.
