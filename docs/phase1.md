# Phase 1 · Check the TSM connection

These steps describe the original Phase 1 build. For Phase 2, use `/wowprospect diag` wherever the steps below use the bare command. See the [snapshot test](phase2.md) for the new panel.

The Phase 1 build prints to chat. It never writes to the queue, stores snapshots or opens a profession window.

## Install for testing

With the game closed, extract the local `WoWProspect-0.1.0-alpha.1.zip` into `_forever_/Interface/AddOns/`, or copy the repository's `WoWProspect/` folder there. Check for `AddOns/WoWProspect/WoWProspect.toc`. Enable WoW Prospect, TradeSkillMaster and TradeSkillMaster_AppHelper, then make sure the TSM Desktop App has synced. To remove the probe, remove only the WoWProspect folder with the game closed.

## In-game check

1. Log in without opening a profession. Type **`/wowprospect`**. Confirm the client build, interface and addon versions. The probe also registers `/prospect` when free. If FlenTools has claimed it, the login message directs you to the longer command.
2. Record **Recipes at login** and **Recipes now**. Repeat after opening your own profession, then after closing it. The probe checks up to 100 visible IDs for a learned example. A positive result shows visibility for that source only. No IDs or no learned example is inconclusive. The probe skips linked, guild and NPC sources.
3. If a row is already queued, compare its recipe, output and batch count with TSM. Material quantities are per batch. TSM Gathering can multiply by batches and account for inventory. An empty queue leaves this comparison pending.
4. The price sample uses the first queued output, falling back to Silver Rod (item 6338). Use `/wowprospect 6338` or another numeric item ID to override the price sample. The queue sample always stays independent. Compare `Crafting`, a realm quote and a fractional Region Avg Daily Sold value against the same item's TSM tooltip. Prices are in copper. The regional figure is an estimate per auction house. A missing value does not establish zero sales or a failed sync.
5. Run `/reload`, repeat with the windows closed and check for Lua errors. If available, repeat from a different character with the crafter offline. Confirm that existing queue quantities stay unchanged.

Record versions, item ID, readings and errors in the phase log without account details. AppHelper loading alone cannot confirm the Desktop App's last sync. Never mark the write gate passed based on these checks.

## Local test

From the repository root, run `lua tests/phase1.lua` with Lua 5.1. The test reads the manifest in load order and supplies synthetic WoW and TSM APIs. It checks slash registration, learned-recipe visibility, item selection, daily volume precision, material quantities, dependency errors and zero writes. It requires no WoW installation.
