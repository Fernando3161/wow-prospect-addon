# WoW Prospect

**Crafting plans for World of Warcraft Forever.** Choose professions across your characters, set a budget and a time limit, and see which recipes are expected to earn the most gold. Prospect uses TradeSkillMaster (TSM) prices, sales volume and inventory to build a single plan, even when your crafters are offline.

[**Download WoW Prospect v1.0.0**](https://github.com/Fernando3161/wow-prospect-addon/releases/download/v1.0.0/WoWProspect-1.0.0.zip) · [Release notes](https://github.com/Fernando3161/wow-prospect-addon/releases/tag/v1.0.0) · [Installation](docs/phase6.md) · [Testing](docs/testing.md) · [MIT license](LICENSE)

[![Test addon](https://github.com/Fernando3161/wow-prospect-addon/actions/workflows/test.yml/badge.svg?branch=main)](https://github.com/Fernando3161/wow-prospect-addon/actions/workflows/test.yml)

> [!IMPORTANT]
> **Stock TSM supports planning and read-only queue comparison.** Direct **Send to TSM** requires a separate private modification to TSM v4.15.15. The ZIP contains only WoW Prospect. It neither installs nor distributes that modification. [See the compatibility notes](docs/tsm.md#installation-and-queue-support).

![Example crafting plan with two offline professions, shared limits, expected profit and a read-only TSM queue comparison](docs/assets/planner.svg)

*Illustration of the planner using sample values. The in-game appearance may vary.*

## Install

1. Install **TradeSkillMaster** and **TradeSkillMaster_AppHelper** for Forever. Sync your realm with the [TSM Desktop App](https://www.tradeskillmaster.com/).
2. Close WoW. Download [`WoWProspect-1.0.0.zip`](https://github.com/Fernando3161/wow-prospect-addon/releases/download/v1.0.0/WoWProspect-1.0.0.zip) from Releases. GitHub's automatic source archives contain the whole development repository.
3. Extract the ZIP into `_forever_/Interface/AddOns/`. The manifest should be at `AddOns/WoWProspect/WoWProspect.toc`.
4. Enable WoW Prospect on the character screen. In game, run `/wowprospect version` and confirm **1.0.0**. Run `/wowprospect diag` to check dependencies.

The reference setup is Forever **1.60.1** (interface **16001**), TSM **v4.15.15** and AppHelper **v4.15.1**. Other client or TSM versions have not been verified. See [upgrades, rollback and troubleshooting](docs/phase6.md).

## Make your first plan

1. Log into each crafter once. Open each relevant profession and wait for its scan to finish. Check **Snapshots & reports** for complete scans. Repeat after learning recipes.
2. On any character, type `/prospect` or `/wowprospect`. Select the saved professions you want to include. Their owners can remain offline with profession windows closed.
3. Enter your market share, selling days, gold budget, minimum ROI, minimum profit per craft, recipe cap and total crafting minutes. Leave rounding and speculative stock off for a first run.
4. Click **Calculate**. Hover over recipes to inspect demand, prices, stock and expected sales. **Skipped** explains exclusions. **Approximate** means the bounded search stopped before proving the best combination.
5. Click **Check TSM** to compare pending batches and materials. With stock TSM, use the results to review and update your queue manually in TSM. Prospect never buys, crafts, posts or mails goods automatically.

### Read the quantities

If the target is three axes and TSM sees one in your bags and one at auction, only one remains to craft. If one is already queued, **Pending / Add** shows `1 / +0`. Inventory uses TSM-tracked bags, personal banks, mail and player auctions across tracked characters. Stale alt data can change the recommendation.

A craft is one batch. Five crafts that yield two items each produce ten units. Profit estimates assume a 5% auction cut and exclude lost deposits. Regional sales volume is an estimate of demand. Actual sales can differ.

### Slow-selling equipment

- **Selling days** changes how long you expect to wait for sales.
- **Round up demand** lets a fractional estimate such as 0.8 compete as one unit during selection. The displayed forecast still uses 0.8.
- **Speculative stock** reserves a limited share of your budget for items that meet your profit and ROI thresholds if all units sell. Expected profit within the selling window can be negative.

[Planning model and example](docs/optimizer.md) · [Controls and snapshots](docs/product.md) · [Inventory and queue behavior](docs/phase5.md#finished-inventory)

## Commands

| Command | Purpose |
| --- | --- |
| `/wowprospect` | Toggle the planner. The shorter `/prospect` works when another addon has not claimed it. |
| `/wowprospect snapshots` | Inspect saved professions, recipes, scan dates and balances. |
| `/wowprospect version` | Show the installed version and snapshot startup status. |
| `/wowprospect diag` | Check the client, TSM, AppHelper and queue support. |
| `/wowprospect 6338` | Run diagnostics for a numeric item ID. |

## Development and support

- [Build, test and contribute](docs/testing.md) · [Release history](docs/changelog.md) · [Verification record](docs/STATUS.md)
- [Project plan](docs/project_plan.md) · [TSM compatibility](docs/tsm.md) · [Measure a batch against its forecast](docs/field_test.md)
- [Report an issue](https://github.com/Fernando3161/wow-prospect-addon/issues/new) with versions, reproduction steps and redacted diagnostics. Keep character names, balances, SavedVariables and TSM files private.

## Author and license

**Fernando Penaherrera** · [GitHub](https://github.com/Fernando3161) · [Instagram @Fernando.3161](https://www.instagram.com/Fernando.3161/)

WoW Prospect brings the [WoW Prospect web planner](https://github.com/Fernando3161/wow-prospect) into the game. The original addon code and documentation are available under the [MIT License](LICENSE).

This independent project is unaffiliated with Blizzard Entertainment and TradeSkillMaster. Their products, names and assets remain subject to their own terms. Market forecasts do not guarantee a profit.
