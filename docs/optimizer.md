# Planning rules

The reference is [WoW Prospect's planner](https://github.com/Fernando3161/wow-prospect/blob/5bdc724a16b2529eb6fd8fcd8adcfb8854ecdf9f/src/planner.mjs) and [optimizer](https://github.com/Fernando3161/wow-prospect/blob/5bdc724a16b2529eb6fd8fcd8adcfb8854ecdf9f/src/optimizer.mjs). Preserve its expected-sales model, shared budget, marginal profit test and time constraint. Add the player's per-recipe cap and cross-character selection. Use in-game TSM inputs. Identical results to the web app require identical inputs.

## From recipes to candidates

1. Read the selected characters' profession snapshots. For each learned recipe, identify every selected character who knows it and resolve the output, yield and reagents. Exclude unsellable items, unresolved restrictions and ambiguous yields from the current plan. Require a known cast duration when a time cap applies. Keep the complete saved recipe lists intact.
2. Price one batch from verified TSM reagent costs times quantities. Check the result against TSM's item-level `Crafting` value where comparable. Different recipes can produce the same item. Never assign the cheapest recipe's cost to every variant.
3. Use a labeled TSM sale estimate and apply the applicable auction cut once. Keep quoted money and costs in integer copper, time in milliseconds and percentages in basis points. Retain fractional expected sales and returns until display. See [source checks](tsm.md).
4. Require valid costs, prices and volume. Exclude missing or unusable inputs with a reason. Verified zero sales imply no demand. Where reliable reagent stock is available, constrain aggregate use across recipes. Otherwise flag availability as unknown. Do not equate auction counts with available reagent units.

## Expected returns

For one output let `v` be estimated units sold per auction house per day, `s` the player's share as a fraction and `h` the selling window in hours. Model personal demand `D` as Poisson with mean `v × s × h / 24`. Market share changes expected sales. It is neither a guaranteed sale count nor a fraction of current listings.

For `n` whole batches with yield `q`, batch cost `c`, finished inventory `I` and net receipt `r` per sold unit, use

~~~text
expected new sales  = E[min(n × q, max(0, D − I))]
profit(n)           = r × expected new sales − n × c
ROI(n)              = profit(n) / (n × c)       for n > 0 and c > 0
profit of batch n   = profit(n) − profit(n − 1)
~~~

Unsold units contribute no receipts within the window. Exclude deposits and relisting costs in the initial estimate. Require positive expected recipe profit, ROI at or above the floor, and each included batch's marginal profit at or above the per-craft floor. Compare unrounded values.

Choose the combination with the highest total expected profit under **one** budget and **one** time cap. Sum batch costs and cast times across all professions. Limit each recipe across all alts. As in the web solver, select at most one recipe option per output to avoid counting the same demand twice. Prefer more distinct recipes on equal profit, then use stable IDs for repeatability. Bound the work and label any approximate result. An interrupted search cannot prove that a plan is impossible.

## Existing finished goods

First solve with zero finished stock to establish the original recommendations under the shared constraints. When any eligible output is owned, run a second bounded search with the same prices. For a stocked output whose original target was T units, allow at most `max(0, floor((T − I) / q))` batches. Apply the same stock deduction to per-recipe and speculative targets. Outputs that could not fit the first plan can compete for the freed resources. Do not count the same item again for each crafter.

Existing units consume the first I sale opportunities. Only the next units contribute to incremental profit and ROI. This can reduce the recommendation further. On either pass a search limit makes the final result approximate. Finished stock never consumes the new plan's crafting time or material budget. Compare the resulting targets against the pending queue only after optimization.

## Optional demand settings

The [preview](phase4.md#slow-selling-items) defaults to two selling days and strict selection. With rounding enabled, use the ceiling of the positive demand mean for regular selection. Always calculate displayed expected sales, profit and ROI from the original mean. Full-sale profit assumes every produced unit sells after the same auction cut.

Speculative stocking considers only outputs with no qualifying regular option. Require positive demand and positive full-sale profit per batch meeting both floors. Rank by full-sale ROI times the probability of at least one sale. Allocate one craft per distinct output before a second pass for larger targets. Limit each output to a single recipe and owner. Reserve actual material cost, time and known stock before the regular search. The speculative ceiling is the requested percentage of the total budget rounded down to whole copper. Unused funds remain available to regular crafts. Time and materials have no separate speculative allocation.

Mark plans with speculative crafts approximate. This allocation favors coverage of slow sellers and can lower expected returns. Owned units reduce speculative targets too. The queue comparison still reports only the positive difference above matching pending counts.

## Small acceptance example

Suppose 100 units sell daily, share is 1% and the window is 48 hours. Mean personal demand is two units. Each batch produces one item, costs 220c, takes 20 seconds and earns 950c after fees if sold. Use 1g budget, 15% ROI, 1s minimum profit, 100 crafts per recipe and 60 minutes total.

| Batch | Chance this unit sells | Additional expected profit | Decision |
|---|---:|---:|---|
| 1 | 86.47% | 601.43c | Include |
| 2 | 59.40% | 344.29c | Include |
| 3 | 32.33% | 87.16c | Exclude, below 100c |

Expected result is **two batches**, 440c spend, 40 seconds and about 945.73c expected profit. The third batch would pass an average-profit test. It fails the marginal test. Reducing the budget to 439c or the recipe cap to one must give one batch. A one-minute limit alone permits three 20-second batches, so the profit floor still decides this example.
