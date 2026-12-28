# WoW Prospect Addon

Plan a profitable crafting session across your WoW Forever characters and send the batches to TradeSkillMaster (TSM). This project brings the planning rules from [WoW Prospect](https://github.com/Fernando3161/wow-prospect) into the game.

**Phase 5 · Queue testing.** Open `/wowprospect`, select saved professions and click **Calculate**. The planner accounts for TSM-tracked personal stock and auctions before reallocating gold and time. Hover over a recipe to see the breakdown. Choose **Check TSM** to [compare the plan with TSM](docs/phase5.md). Stock TSM supports the comparison. The [private experiment](docs/phase5.md#private-queue-test) enables **Send to TSM** only after every row passes and there are batches to add.

Try a longer selling window for equipment, or enable [rounding and speculative stock](docs/phase4.md#slow-selling-items). Hover over planned and skipped recipes to inspect demand. See the [Forever test checklist](docs/phase4.md).

The shorter `/prospect` works when free. FlenTools uses that command for its overlay. Use `/wowprospect snapshots` to browse saved recipes and balances, or `/wowprospect diag` for the original chat diagnostics. See the [calculation engine](docs/phase3.md) and [phase log](docs/STATUS.md).

## Planned workflow

1. Type `/prospect` or `/wowprospect` on any character. Choose characters and professions from the account's saved snapshots, including offline crafters. Check when each character's gold and recipes were last seen.
2. Set market share, gold to spend, minimum ROI, minimum profit per craft, maximum crafts per recipe and total crafting minutes.
3. Review the recommended batches, expected profit, spend and time. See why recipes were skipped.
4. Choose **Send to TSM** once to fill the native Crafting Queue across the selected professions. No character switching, open profession window or per-profession paste should be needed to plan or queue. You still decide when to buy and craft.

Prospect keeps a snapshot for every character on the account, covering every profession and all recipes that character knows how to craft. Any character can open the planner, even one with no professions.

## Requirements and delivery

WoW Forever, TradeSkillMaster, TradeSkillMaster_AppHelper and a synced TSM Desktop App are required. The initial data source is TSM. No separate Prospect website session is planned.

The ZIP extracts into `_forever_/Interface/AddOns/`, with `WoWProspect/WoWProspect.toc` directly underneath. It contains only Prospect. Standalone queue writes remain **blocked** on stock TSM v4.15.15. The owner's separate local TSM change is excluded from distribution.

## Project guide

- [Player workflow and character data](docs/product.md)
- [Planning rules and worked example](docs/optimizer.md)
- [TSM inspection and feasibility test](docs/tsm.md)
- [Phase goals and pass criteria](docs/project_plan.md)
- [Current status and evidence](docs/STATUS.md)
- [Development instructions](AGENTS.md)
