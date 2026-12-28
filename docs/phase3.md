# Phase 3 · Crafting calculation

The calculation runs on demand. Loading the addon starts no price queries or planning. The [Phase 4 preview](phase4.md) now uses the same calculation in small batches through `Market.Begin` and `job:Step`. No part of this phase changes the queue.

## Calling the planner

From inside the addon, pass the active session, selected professions and six normalized controls to `Prospect.Market.Plan`. The selection uses character GUIDs and profession IDs from the current market. The active character does not need to be selected.

~~~lua
local selected = { [guid] = { [professionID] = true } }
local plan, err = Prospect.Market.Plan(Prospect.session, selected, {
    shareBps = 100, budget = 10000, minRoiBps = 1500,
    minProfit = 100, maxCrafts = 100, maxMs = 3600000,
})
~~~

These settings match the [worked example](optimizer.md). Use integer copper, basis points, whole batches and milliseconds. Omit `maxMs` for unlimited time. Zero is a real limit. The defaults are 48 hours and a 5% auction cut. Override the latter with `feeBps` when the applicable cut is verified. Phase 4.1 adds optional `days` (positive whole days), `roundUp` and `speculative`. When stocking is enabled, supply `stockTarget` in batches and `stockBps` in basis points of the total budget.

Only confirmed active gold is available by default. With `sharedFunds = true`, add each selected offline character's confirmed balance once. The result flags `offlineFunds` if the budget depends on those balances. Invalid controls, pending active gold, excessive budgets and unavailable dependencies return `nil, err`.

## Inputs and exclusions

- Read complete profession lists. Report unscanned, empty, missing and incomplete professions separately. Never edit the snapshot. Reject conflicting outputs for the same eligible recipe ID.
- Require fixed yield, known output binding, no reported cooldown or disabled flag, and one identified item per required reagent slot. Recalculate after item information loads or after refreshing an outdated profession.
- Price each batch from `MatPrice` and quantities. Compare its rounded unit cost to `Crafting` when available. TSM can use another recipe or account for extra yields and refunds. The comparison never replaces the recipe cost.
- Use `DBMinBuyout` then `DBMarket`, apply the cut once and divide the scaled regional volume by 1,000 once. Cache each quote or missing value for one calculation. If data are missing, check AppHelper and Desktop App sync. A numeric zero volume means no demand.
- The default adapter checks the item binding from `C_Item.GetItemInfo` and calls the public TSM price API. Unknown stock and source age stay labeled. An optional fourth argument supplies `api`, `tradable(itemID)` and, when verified, `stock[itemID]` in reagent units. Known quantities constrain the whole plan. Auction counts are never treated as stock.

## Reading the result

`rows` contains one choice per selected output. Each choice includes its `recipe` with crafter, profession, snapshot time, unit price, source, volume and batch cost. It also reports batches, output units, expected units sold, spend, expected profit, last marginal profit, ROI as a fraction and milliseconds. The plan reports total spend, remaining budget, profit, ROI and duration. Unknown duration propagates to the total without a cap. ROI is absent for zero spend.

`skipped` carries a reason for each excluded recipe or unavailable profession. `empty` explains a result with no rows. `approximate` and `limits` must be shown together whenever a limit interrupts the calculation. An empty interrupted search is inconclusive.

## Search and local check

`Prospect.Planner.Solve` takes normalized candidates without WoW or TSM dependencies. It builds admissible whole batch counts from Poisson sale probabilities. For multiple outputs it starts with a feasible plan ranked by incremental profit relative to budget and time consumed. A branch-and-bound search then tries alternatives and skips, with at most one source per output. Equal profits favor more recipes and stable traversal by ID.

After reading the selected snapshots, the solver evaluates at most 25,000 output units and 30,000 search choices. The optional fifth argument to `Market.Plan` can lower these bounds with `units` and `nodes`. A bounded result can be useful without proving optimality.

Run `lua5.1 tests/phase3.lua` from the repository root. The fixture checks the six controls, shared constraints, stock, alternative owners, failure cases and bounded results. It independently enumerates two professions using the probability mass of each demand count. The [phase log](STATUS.md) distinguishes local results from client checks.
