# Release history

## [1.0.0](https://github.com/Fernando3161/wow-prospect-addon/releases/tag/v1.0.0) · 28 December 2026

First public release of the WoW Forever planner. [Download the addon ZIP](https://github.com/Fernando3161/wow-prospect-addon/releases/download/v1.0.0/WoWProspect-1.0.0.zip) and follow the [installation guide](phase6.md).

### Planning

- Save learned recipes and balances across account characters. Plan with offline crafters after the initial profession scans.
- Use TSM prices, regional volume and tracked finished goods to allocate a shared budget and crafting time.
- Set minimum profit, ROI and per-recipe limits. Control the selling window, rounding and speculative stock independently.
- Inspect expected returns, skipped recipes and pending batches. Planner settings follow the account.

### Queue support and compatibility

**Check TSM** compares the plan against stock TSM v4.15.15 without changing the queue. Direct submission requires an independently installed private modification. No TSM source, modifications, installers or player data are included.

The reference client is Forever 1.60.1 (71619), interface 16001, with AppHelper v4.15.1. All eight Lua suites passed on the extracted release. The final package still needs separate in-game verification. [Test evidence and limitations](STATUS.md#phase-6--package-and-verify).

### Upgrade from the local candidate

The public ZIP adds Fernando Penaherrera's author credit and the MIT notice. Calculations, account data and queue logic are unchanged. Both packages report 1.0.0. Use the [published checksum](https://github.com/Fernando3161/wow-prospect-addon/releases/download/v1.0.0/WoWProspect-1.0.0.zip.sha256) to identify the public build.
