# Phase 2 · Verify account snapshots

The test archive is `dist/WoWProspect-0.2.0-alpha.3.zip`. With Forever closed, extract it into `_forever_/Interface/AddOns/`, replacing the previous WoWProspect files. If the addon was updated while playing, exit the client completely and relaunch. Check that `/wowprospect version` reports `0.2.0-alpha.3`. No TSM changes are needed.

The bare command opens the panel even while waiting for character data. The addon retries initialization after login and when the command runs. If a realm name is missing, it checks the normalized realm and Forever ruleset. An unavailable identity delays storage. A character with no recipes can still open the panel.

## Gold check for alpha 3

Log into each character once to refresh balances captured by earlier builds. Open `/wowprospect` and compare **Gold updated** with the money shown in your bags. During **Checking gold**, the panel may show the last saved amount for up to 30 seconds. A genuine zero is accepted after retries. Logout keeps the last confirmed reading. Older snapshots show **Unverified gold** until refreshed.

Switch characters, run `/reload`, leave profession windows closed and select the previous character. Check that **Last known gold** matches what you saw before switching. Report whether the amounts agree without sharing the amounts themselves.

## What to check in game

1. Log in and leave all profession windows closed. Wait a few seconds, then type **`/wowprospect`**. Check gold and the profession names, skill levels and recipe counts. The top arrows change character. The lower arrows change profession.
2. Click **Copy diagnostics**, then **Ctrl+C**. Paste into a text editor. The report separates live checks on the active character from the selected snapshot. It includes the selected profession's saved recipe IDs and omits character names, GUIDs and balances. Click **Back to recipes** to resume browsing.
3. For each crafting profession, open its normal profession window and let it load. Compare saved IDs against the full learned list with any search filters cleared. Check a multi-output recipe if available. Close the profession and check again. Record whether opening it revealed additional recipes.
4. Run `/reload`. Verify that the saved list survives with profession windows closed. Switch to another character in the same market, open the panel and select the previous character. Check that its gold and recipes stay separate. Characters with no professions can still browse all saved crafters in that market.
5. When a skill, recipe or balance changes, check that only its owner's snapshot changes. Report any Lua errors or mismatched IDs. The panel only reads TSM. No send action exists in this build.

The original chat output is available through `/wowprospect diag`. A numeric argument such as `/wowprospect 6338` checks a specific item. The alias `/prospect` works if another addon has not claimed it.

For the offline check, log into another character in the same market, run `/reload` and leave profession windows closed. Use the top arrows to select the previous character. Copy diagnostics and check for **Selected snapshot (offline)**. The active scan describes the logged-in character's current source only. It can show no IDs while the selected character still has a full saved list. Check balances locally without sharing amounts.

## How to interpret a scan

| State | Meaning |
|---|---|
| Unscanned | The profession is known but its recipe list has yet to be read. |
| Incomplete | Some data may be missing. Previously saved recipes are retained. Try opening the profession on its owner. |
| Complete | A ready, open profession returned a readable list with resolved recipe ownership and details. This is the addon's assessment. Compare it to the game before accepting the phase. |
| Empty | A readable profession list contained no learned recipes, or repeated checks found no professions on a new character. A missing recipe source alone cannot establish an empty recipe list. |

The scanner reads all available IDs in batches of 32. The older 100-ID sample in the diagnostic header is only a comparison point. Login can add recipes whose profession is identifiable. A ready scan of the owner's open profession can confirm the list. Missing IDs alone never erase previous recipes. Linked, guild and NPC sources are skipped. A scan in progress is discarded when the source changes.

Prospect stores data locally in its own versioned account-wide `WoWProspectDB`. It discovers characters as they log in and separates them by game, region, realm, faction and character GUID. An offline character's data reflects the last saved session. WoW persists changes on a normal logout or UI reload. The addon never opens a profession or changes a TSM setting.

## Local checks

Run `lua tests/phase1.lua` and `lua tests/phase2.lua` from the repository root with Lua 5.1. The second test uses synthetic characters, a simulated event loop and placeholder UI controls. It checks state transitions and report contents. Visual layout, actual clipboard behavior, the game's disk persistence and recipe coverage require the in-game check above.
