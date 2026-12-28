# Phase 5 · Native queue investigation

The local build is `dist/WoWProspect-0.5.1-alpha.1.zip`. It includes the [window and account settings hotfix](product.md#controls). The ZIP alone supports the read-only part of the [standalone queue test](tsm.md#standalone-queue-test). The [native send gate](project_plan.md#phase-5--fill-the-native-crafting-queue) remains blocked for stock TSM. The private test below uses a separately approved personal modification.

## Finished inventory

Inventory is included automatically. Prospect reads storage and auctions for the active character and TSM-tracked alts once per output, regardless of which professions are selected. Storage includes bags, personal bank and mail. TSM controls the scope of tracked alts and can include other realms when region-wide tracking is enabled. Guild and warbank quantities are excluded. Check TSM's own records if alt balances or listings are stale.

For a target of three axes, one stored and one at auction leave one to craft. If one is already queued, the proposed addition is zero. If all three are owned, check **Skipped**. Any matching pending batches are flagged for manual review and left untouched. With multi-output recipes the gap must fit a whole batch. A gap of three units with two units per batch allows one craft.

Hover over a row to compare the original target with **TSM owned** and **AH**. The original target appears for items in the initial plan with positive stock. The planner reallocates released time, money and available reagents. Profit includes only expected sales of newly produced units. Unavailable inventory readings skip that item. Changes detected during the periodic recheck clear the preview.

## Test on Forever

1. Start Forever with TSM v4.15.15 and AppHelper enabled. Confirm `/wowprospect version` reports `0.5.1-alpha.1`. Leave profession windows closed.
2. Run `/wowprospect`, select an offline character's complete profession and calculate a nonempty plan. Ideally include a recipe that is absent from the queue. An empty TSM queue is fine. Leave existing work in place.
3. Click **Check TSM**. Wait for the selected report and press Ctrl+C. The summary includes counts by result with an example recipe ID. **Back** returns to the preview. Hover over each planned row for its result. **Copy summary** will include the check until the plan changes.
4. Compare a stocked output against TSM's personal inventory and auction counts. Check the original target, remaining whole batches and any pending quantity. Confirm the TSM queue stayed unchanged. Report the copied summary and any errors.

## Interpret the results

| Result | Meaning |
|---|---|
| Queued output and materials match | The iterator returned a unique plain recipe ID with the expected output item. Each required material and quantity matched one batch. The queue does not identify a crafter. |
| Absent, materials match, output unverified | TSM returned matching per-batch materials for an unqueued recipe. The public iterator cannot confirm its output until the row exists. Never treat this as proof of a safe insertion. |
| No materials, lookup failure or mismatch | Check that TSM has the learned craft and Prospect has a complete snapshot. Missing information is inconclusive. |
| Ambiguous recipe, unsupported count or wrong output | Variant suffixes, duplicate IDs, targets outside 1–9,999 batches and conflicting items prevent a plain-ID match. |

The check reads at most eight planned recipes per frame. A change to the queue between preview, check start and completion discards the comparison. The check is restricted to the inspected TSM version and Forever interface. It does not test Gathering, persistence or sending.

## Private queue test

**Live result, 2026-12-28.** Prospect 0.5.0-alpha.3 verified all 16 recipes after adding 147 batches. The owner confirmed that a repeat check produced no duplicates, Gathering listed the required Auction House purchases and the queue survived both a reload and a switch to the intended crafter. See the [phase log](STATUS.md#verify-5--personal-adapter) for remaining coverage.

The owner approved an exception for a local TSM v4.15.15 adapter on Forever 16001. The addon ZIP never installs it. **Calculate** and **Check TSM** remain read-only. An update that removes the adapter or changes TSM's version disables sending. Recheck compatibility before using a new build.

1. Reload and run `/wowprospect diag`. Confirm **Private adapter detected**. Keep the intended crafter offline and all profession windows closed. Record an unrelated queue row and its quantity.
2. Calculate a small plan, ideally with a missing recipe. Set a low batch cap and check the total before proceeding. **Check TSM** must match the saved crafter, plain recipe ID, output, fixed yield and exact materials for every row. If any row fails, copy the report. An unavailable or incompatible craft blocks the whole submission.
3. Click **Back** and review the batch addition. **Send to TSM** rechecks quotes, inventory, snapshots and queue. It tops up each recipe to its target, preserving higher counts and unrelated rows. Zero additions leave the button disabled. TSM stores a shared queue. Craft eligibility is checked for each proposed owner, but TSM does not reserve a row for a particular character.
4. Copy the receipt. Each line gives the original count, observed final count, expected total and verification result. A failed write stops the remaining requests. Review the native queue before recalculating. Previous successful writes remain in TSM.
5. Inspect Crafting and Gathering. Compare multi-output crafts in batches and check the materials. Recalculate with unchanged inputs and check for zero additions. Reload, confirm persistence and inspect the queue on the intended crafter. Repeat with multiple professions when available. Restore any test counts through TSM.

## What blocks standalone sending

Read-only inspection of installed TSM v4.15.15 on 2026-12-28 found the following paths. Paths are relative to TradeSkillMaster.

| Source | Finding |
|---|---|
| `App/API.lua` and `LibTSMService/Source/Crafting/Internal/CraftInfoDBUtil.lua` | `CraftingQueueIterator` returns the queued recipe string, output and batch count. `GetCraftingQueueItemMaterials` queries crafting materials by recipe string without first checking queue membership. Neither accepts a target. The earlier live check matched materials for all seven recipes absent from the queue. Their outputs remain unverified. |
| `LibTSMService/Source/Crafting/Internal/Queue.lua` | The private setter updates both persistent settings and the live database. It rounds and clamps counts to 0–9,999. A separate addon has no verified public call to it. |
| `App/CraftingUI/Core.lua`, `CraftsScrollTable.lua` and `CraftingReports.lua` | The public callback supplies a display frame. The Reports click handler resolves its private query row to a craft, picks a recipe using the cheapest materials and applies a one-batch change. The callback provides no guaranteed mapping from Prospect IDs to those rows. |
| `App/CraftingUI/CraftingProfession.lua` | The quantity editor acts on existing queue rows. The profession-specific button and internal action manager do not expose a standalone batch submission interface. |
| `LibTSMApp/Source/Crafting/Internal/Restock.lua` | Restocking selects TSM operations and recalculates quantity from inventory and yield. It cannot accept Prospect's per-recipe targets. See TSM's [Crafting Operations documentation](https://support.tradeskillmaster.com/tsm-addon-documentation/1236068-tsm-addon-crafting-operations). |

## Why the earlier importer worked

The [wow-prospect importer in PR #22](https://github.com/Fernando3161/wow-prospect/pull/22/files) had two parts. The web app exported recipe IDs, expected items and batch targets. Its Python installer changed TSM 4.15.12's `App/API.lua` to add the `/prospecttsm` receiver. That receiver ran inside TSM and could call the local crafting service.

The receiver required the player's profession window, enumerated its recipe IDs, checked learned status and verified the expected output. It then subtracted `Crafting.GetNumQueued` from the target and passed only positive differences to `Crafting.AdjustNumQueued`. That validation limited each import to one profession. The adjustment function in 4.15.15 itself takes a recipe string and a change in batches without checking for an open profession.

Stock TSM 4.15.15 has neither that receiver nor an equivalent public setter. Its internal `Crafting.GetItemString` and `Crafting.GetNumResult` read the craft database. A useful TSM API extension would resolve the exact recipe, output and yield from that cache and accept a minimum batch target on user confirmation. It should reject mismatches, preserve higher counts and return the resulting count. Prospect could then verify each row using the existing public iterator and check Gathering in game.

For manual checks, `/tsm crafting` opens TSM. In **Reports → Crafts**, clear **Only show craftable** if necessary. A left-click on a supported craft adds one batch using TSM's choice of materials. In the queue, click the quantity or edit icon to set the desired total. Verify the recipe and materials, and leave existing higher counts alone. This procedure is based on source inspection and does not satisfy the automatic submission gate.

Recheck the public API when TSM changes. A standalone writer remains the preferred route. Never write directly to TSM saved data.
