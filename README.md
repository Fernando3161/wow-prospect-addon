# WoW Prospect Addon

Plan a profitable crafting session across your WoW Forever characters and send the batches to TradeSkillMaster (TSM). This project brings the planning rules from [WoW Prospect](https://github.com/Fernando3161/wow-prospect) into the game.

**Phase 0 · Documentation only.** There is no installable addon yet. The [phase log](docs/STATUS.md) records what has been checked. Direct queue writing is unproven on the installed TSM version.

## Planned workflow

1. Type `/prospect` on any character. Choose characters and professions from the account's saved snapshots, including offline crafters. Check when each character's gold and recipes were last seen.
2. Set market share, gold to spend, minimum ROI, minimum profit per craft, maximum crafts per recipe and total crafting minutes.
3. Review the recommended batches, expected profit, spend and time. See why recipes were skipped.
4. Choose **Send to TSM** once to fill the native Crafting Queue across the selected professions. No character switching, open profession window or per-profession paste should be needed to plan or queue. You still decide when to buy and craft.

Prospect keeps a snapshot for every character on the account, covering every profession and all recipes that character knows how to craft. Any character can open the planner, even one with no professions.

## Requirements and delivery

WoW Forever, TradeSkillMaster, TradeSkillMaster_AppHelper and a synced TSM Desktop App are required. The initial data source is TSM. No separate Prospect website session is planned.

The release target is a standalone ZIP extracted into `_forever_/Interface/AddOns/`, with `WoWProspect/WoWProspect.toc` directly underneath. TSM stays unmodified. Its installed public API can read the queue, but no public writer was found. If standalone writes cannot be verified, queue delivery remains **blocked**.

## Project guide

- [Player workflow and character data](docs/product.md)
- [Planning rules and worked example](docs/optimizer.md)
- [TSM inspection and feasibility test](docs/tsm.md)
- [Phase goals and pass criteria](docs/project_plan.md)
- [Current status and evidence](docs/STATUS.md)
- [Development instructions](AGENTS.md)
