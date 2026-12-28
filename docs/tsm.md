# TradeSkillMaster integration

## Installation and queue support

**No TSM patch is needed to plan crafts.** On Forever interface 16001 with unmodified TSM v4.15.15, the Prospect ZIP supports account snapshots, market pricing, inventory-aware plans and read-only queue checks. **Send to TSM** requires a separate private integration. It is unavailable from the ZIP alone.

1. Install TradeSkillMaster and TradeSkillMaster_AppHelper separately and sync the TSM Desktop App.
2. With the game closed, extract the Prospect ZIP into `_forever_/Interface/AddOns/`. Check that the manifest is at `WoWProspect/WoWProspect.toc`. When upgrading Prospect, replace only the WoWProspect addon folder. Leave saved data intact.
3. Launch Forever and run `/wowprospect diag`. Check the client, TSM and AppHelper versions. On stock TSM v4.15.15, **Queue writes BLOCKED** is expected. It does not indicate a failed planner installation.
4. Open each relevant profession once on its owner to collect recipes. On any character, open `/wowprospect`, choose complete snapshots and click **Calculate**. Use **Check TSM** to compare batches and materials without changing the queue.

After a TSM update, run diagnostics again. The checked build is v4.15.15. Other builds require a compatibility review before queue checks or sending can be enabled. A disabled **Send to TSM** button can also mean the current plan failed validation or already has enough batches queued.

### Distribution decision

The installed `TradeSkillMaster/LICENSE.md`, exception 2, permits personal modifications and requires express consent for distributing modification instructions. Keep the private tool, its instructions, backups and TSM files out of the repository and release artifacts. Package only `WoWProspect/`. Describe the ZIP as a planner with queue comparison.

For a release with automatic submission, first ask TradeSkillMaster for a supported public API to verify an offline crafter's recipe, output and yield and raise a queue count to a target. If a separate patch is still needed, request express written permission covering both the installer and the instructions before distribution. The installed license lists [admin@tradeskillmaster.com](mailto:admin@tradeskillmaster.com) for licensing questions. See also [TSM support](https://support.tradeskillmaster.com/contact-us).

## What Phase 0 established

Read-only inspection on 2026-12-27 found Forever `Wow.exe` version `1.60.1.71619`, TradeSkillMaster **v4.15.15** and TradeSkillMaster_AppHelper **v4.15.1**. Both manifests include interface `16001`. Verify the live interface number and versions in the client before relying on them. Paths below are relative to the installed TradeSkillMaster folder unless specified.

| Evidence | Implication |
|---|---|
| `App/API.lua` lists `TSM_API.GetPriceSourceKeys`, `IsCustomPriceValid`, `GetCustomPriceValue` and `ToItemString` | Discover and test sources at runtime. Guard failures and missing item data. |
| The same file exposes `CraftingQueueIterator()` and `GetCraftingQueueItemMaterials(recipeString, result)` | Read queue rows and check materials. Rows expose index, recipe string, output item string and count. No public queue setter or full alt recipe enumerator was found here. |
| `LibTSMApp/Source/Crafting/Crafting.lua` loads crafts and the queue under `factionrealm`. `LibTSMService/Source/Crafting/Internal/Queue.lua` keys rows by recipe string | Treat the native queue as shared within that scope. Keep recommended crafter assignments in Prospect. Verify which characters see and can use each row. |
| `LibTSMApp/Source/Crafting/Internal/Restock.lua` computes batch counts and calls `Crafting.SetNumQueued` | This is an internal service call. Its presence does not establish access from another addon. The setter takes an absolute count and updates both settings and live queue state. |
| `LibTSMService/Source/Crafting/Internal/ProfessionScanner.lua` records character, yield and reagent data on scan | Verify what a standalone addon can observe on login, after a scan and after switching characters. TSM's private cache is not a public recipe API. |

The original [Silver Rod probe](https://github.com/Fernando3161/wow-prospect/pull/20) and [plan importer](https://github.com/Fernando3161/wow-prospect/pull/22) give useful regression cases. They relied on modifying TSM 4.15.12 and opening one profession at a time. The reported live paste test covered Silver Rod. It does not establish standalone, closed-window or multi-character support on this installation.

**Owner decision** — keep the ZIP standalone. Stock queueing remains **BLOCKED**. On 2026-12-28 the owner explicitly allowed a tested and reversible local change to TSM v4.15.15 `App/API.lua` for the [private queue test](phase5.md#private-queue-test). Keep the patcher and backups private. Do not redistribute TSM, edit its SavedVariables or count the private route as a standalone pass.

## Phase 1 result on v4.15.15

**Native queue writes are blocked.** Of 31 functions defined on `TSM_API` in `App/API.lua`, only `CraftingQueueIterator` and `GetCraftingQueueItemMaterials` concern the queue. Both read data. The internal setters in `LibTSMService/Source/Crafting/Crafting.lua` are reached through TSM's private addon table. The `crafting` slash command toggles the UI and `restock_help` explains operation decisions. Neither accepts arbitrary recipe targets. No public import path was found for an absent recipe with its crafter offline.

The [diagnostic addon](phase1.md) reports additional public queue methods by name if present at runtime. It never invokes an unverified method. Reopen the write test when a standalone path is identified and its recipe identity, units and persistence can be verified.

The [Phase 5 investigation](phase5.md) covers the Reports tab, quantity editor and group restocking. **Check TSM** compares per-batch materials with the plan, including a guarded lookup for recipes absent from the queue. A material match does not establish an absent recipe's output ID.

## Market and cost checks

For finished goods, v4.15.15 `App/API.lua` exposes `TSM_API.GetPlayerTotals("i:<id>")`. Sum its four nonnegative integer returns once per output. The first pair covers the player and alts in bags, personal banks and mail. The second pair covers their own listed units. TSM applies its accessible alt and realm settings. Never add individual character calls or the market's `DBNumAuctions` on top. The separate `NumInventory` source can include guild holdings. Prospect excludes collective stock and skips unavailable player totals.

The local AppHelper data headers include Forever-EU regional sales and Normal-Horde realm quotes. This is evidence of data on disk only. Confirm the active market, successful load and usable values in game. Require TSM, AppHelper and a synced Desktop App. If data are unavailable, explain what to check and preserve character snapshots.

| Purpose | Proposed input and verification |
|---|---|
| Material cost | Use `MatPrice` for each reagent. Compare with `Crafting` for a known single-output and a multi-output recipe. The latter source returns the lowest item crafting cost. Check per-unit versus per-batch normalization. |
| Sale estimate | Start with `DBMinBuyout`, then `DBMarket` if needed. Show which was used. The inspected default craft value uses a 0.95 multiplier. Verify the fee and avoid applying it twice. Custom TSM operations may differ from this estimate. |
| Daily volume | Check `DBRegionSoldPerDay` against TSM's Region Avg Daily Sold tooltip. Test a fractional value using the tooltip's scaled expression `DBRegionSoldPerDay * 1000` and divide that result by 1000 once. Confirm units on Forever. Do not divide per-house demand by realm count again. |
| Other indicators | `DBRegionSaleRate` estimates sale frequency per posting. `DBNumAuctions` measures listings. Neither substitutes for daily units sold. |
| Freshness | Separate the time Prospect checked from source update time. Show unknown age when no reliable timestamp is exposed. Flag stale or unverified inputs. Never invent a timestamp or silently substitute another provider. |

Source locations include `LibTSMApp/Source/Config/AuctionDBConfig.lua`, `LibTSMApp/Source/Tooltip/Internal/AuctionDB.lua`, `LibTSMSystem/Source/AddonSettings/Schema.lua` and `LibTSMService/Source/Crafting/Internal/Cost.lua`. See TSM's [price source definitions](https://support.tradeskillmaster.com/which-price-sources-can-i-use-and-what-do-they-mean) and [value source definitions](https://support.tradeskillmaster.com/custom-strings/which-value-sources-can-i-use-and-what-do-they-mean). A valid expression can still return no usable value for a particular item.

## Standalone queue test

1. Record versions and check for a callable integration from a separately loaded addon on stock TSM. Establish that it can resolve a learned recipe to the correct TSM recipe string and output, even when the queue starts empty. Prefer a documented public API. If there is no usable writer, stop the write test and record the evidence.
2. With a known crafter offline and profession windows closed, read the current queue. Use a controlled test recipe such as Silver Rod and preserve an unrelated row. Capture the starting counts. Never run a write test on login or during calculation.
3. On explicit player confirmation, request a target of two batches. Read back the queue, verify the expected output and check Gathering materials. Repeat to prove no duplication. Inspect the result after reload and on the intended crafter. Restore the test counts through TSM after verification.
4. Send a plan covering the selected professions in one action. Verify each row against its intended crafter's snapshot and check it in game on that character. Use synthetic records to exercise additional crafters, multiple professions per character and shared recipes without duplicating queue targets. Record live coverage separately.

### Merge and failure rules

For a target of five batches, two pending means add three, five means add zero, and seven means keep seven. Preserve every unrelated row. Re-read the queue immediately before writing. Reject stale previews, ambiguous IDs, incompatible versions and unsupported counts before changing anything.

After applying, read back each count and show actual changes. If a partial write occurs, stop, identify successful and unresolved rows, and refresh before retrying. Never clear the queue or report unverified success. A changed TSM build requires a new compatibility check.
