# Phase 4 · Test the planning preview

The local test build is `dist/WoWProspect-0.4.1-alpha.1.zip`. For a manual install, close Forever, back up the current WoWProspect folder outside AddOns and extract the ZIP into `_forever_/Interface/AddOns/`. Check that `WoWProspect/WoWProspect.toc` is directly under AddOns. Leave TSM, AppHelper and saved data in place. Start Forever and run `/wowprospect version` to confirm `0.4.1-alpha.1`.

## Plan with offline crafters

1. Leave profession windows closed. Note the existing TSM queue counts. Open **`/wowprospect`**. The alias `/prospect` also works if free.
2. Select one or more character and profession rows, or click **All** for every complete profession in this market. Scroll over the list to change pages. Hover to check the skill and timestamps. Gold and recipe readings have separate timestamps. A warning appears for selected scans or included offline funds at least 24 hours old. This warning does not exclude old records.
3. If a profession lacks a full list, open it once on its owner and let the scan finish. Use **Snapshots & reports** or `/wowprospect snapshots` to inspect the saved recipes. **Planner** returns to the controls.
4. Review the inputs. The budget starts at confirmed active gold. **Include offline gold** raises the available limit by the confirmed balances of selected offline characters, counted once each. Edit the budget to choose the amount to spend. Prospect never transfers gold.
5. Click **Calculate**. The panel prices up to ten saved recipes per frame. Use **Cancel** to stop. All displayed quantities represent the full plan, including matching pending crafts. No action in this preview changes the queue.

| Field | Example | Interpretation |
|---|---|---|
| Market share | `0.5` or `0,5%` | Half a percent of daily regional sales per auction house over the selected selling window |
| Gold to spend | `2.5` or `2g 50s` | One budget for all selected professions |
| Minimum ROI | `15` | At least 15% expected return per selected recipe |
| Min. profit / craft | `1`, `1s` or `0.01g` | At least one silver of additional expected profit per batch |
| Crafts / recipe | `100` | Maximum whole batches across all owners of each recipe |
| Total minutes | `60` | Combined cast time. Leave blank for no cap |

Percentages and minutes accept two decimal places. Money must resolve to whole copper. Use descending coin units, such as `1g 3s 5c`. The current assumed auction cut is 5%.

## Slow-selling items

Start with both options off. Change **Selling days** from 2 to 7 or 14 while keeping the same market share. This changes the demand forecast for every selected output. Craft time is a separate constraint.

- **Round up demand** rounds positive personal demand up to a whole unit before the Poisson profitability test. A mean of 0.8 becomes 1 for selection, which still only implies about a 63% chance of at least one sale in that model. The displayed forecast uses the original 0.8. Rounded choices use the regular budget.
- **Speculative stock** considers outputs that fail the ordinary profit or ROI test but would clear both thresholds if all units sold. It requires positive volume and share. Set **Stock crafts / recipe** to 1 and **Stock budget (%)** to 20 to try one batch per eligible output within a fifth of the total budget. A 1g recipe needs at least a 5g budget at that limit. The [current preview](phase5.md#finished-inventory) deducts owned units automatically.
- When both are enabled, rounding runs first. The stock cap applies only to **SPECULATIVE** rows. To isolate the effect of capped stocking, leave rounding off.

Speculative rows appear first. Hover to compare the chance of at least one sale, expected profit and profit if all units sell. Expected profits may be negative and appear in red. Hover over priced **Skipped** rows for the demand estimate and full-sale profit per batch.

## Read the result

Rows are grouped by character and profession. Hover for expected profit to two decimal places in copper, sales, unit prices, batch cost and the queue comparison. Money totals round to the nearest copper. Scrolling over results changes pages. **Skipped** lists the reason for each exclusion. For unknown bindings, allow the item cache to load and calculate again. For missing prices or volume, check Desktop App sync and item coverage.

**Pending / Add** compares matching TSM recipe and output IDs. For five recommended batches with two pending, the panel shows `2 / +3`. If seven are pending it shows `7 / +0`, with two extra batches in the tooltip. A question mark means the read failed or the match is ambiguous. Assignments to crafters are recommendations. **Send to TSM** is disabled.

An **Approximate** result includes speculative allocation or reached a [solver limit](phase3.md). An empty interrupted search is inconclusive. **Copy summary** selects aggregate results, demand settings, source counts and reasons for exclusions. Press Ctrl+C to copy. Names, GUIDs, balances, budget and remainder are omitted.

Edits, selection changes, character refreshes and closing the panel clear the preview. While a plan is visible the addon checks the queue and starts rechecking cached quotes approximately every ten seconds. Detected changes clear the result. Recalculate to obtain fresh data. Nothing is saved to a character by the planner.

## Forever review

- [ ] Confirm the panel opens on a different character with profession windows closed. Check that offline selections leave the original skill, recipe and gold records intact.
- [ ] Edit all six fields. Try `0.5%`, invalid money such as `1.5c`, and a zero budget for an empty plan. Restore a valid budget and recalculate. Check the age warning if an old record is available.
- [ ] Compare 2 and 7 selling days at the same share. Test rounding and speculative stock separately. Verify a slow seller's tooltip, the stock spend cap and unchanged queue counts.
- [ ] Compare one row with TSM prices, regional volume and pending crafts. Verify approximate results are labeled when applicable. Check the layout, scrolling, tooltip and summary on the actual client.
- [ ] Close and reopen the planner. Verify the queue stayed unchanged throughout and sending remained disabled.

For the deterministic local comparison, run `lua5.1 tests/phase4.lua` from the repository root. The [worked example](optimizer.md) gives two batches, 4s 40c spend, 95s 60c remaining, 9s 46c expected profit, 214.94% ROI and 40 seconds. Live market values will vary.
