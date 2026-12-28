# Install WoW Prospect v1.0.0

[Download WoWProspect-1.0.0.zip](https://github.com/Fernando3161/wow-prospect-addon/releases/download/v1.0.0/WoWProspect-1.0.0.zip) · [SHA-256 file](https://github.com/Fernando3161/wow-prospect-addon/releases/download/v1.0.0/WoWProspect-1.0.0.zip.sha256) · [Release history](changelog.md)

## Compatibility

| Component | Reference version | Role |
| --- | --- | --- |
| World of Warcraft Forever | 1.60.1 (71619), interface 16001 | Target game client |
| TradeSkillMaster | v4.15.15 | Market data, inventory and read-only queue checks |
| TradeSkillMaster_AppHelper | v4.15.1 | Market data from the synced TSM Desktop App |
| WoW Prospect | 1.0.0 | Account snapshots and planning |

> [!WARNING]
> **Send to TSM** requires a private modification to TSM v4.15.15. Stock TSM does not expose a verified standalone queue writer. **Calculate** and **Check TSM** work without that modification. This release contains no TSM code, patch, installer or modification instructions. TSM updates may disable a personal integration. Check compatibility after every update.

## Install or upgrade

1. Install TSM and AppHelper separately and sync the TSM Desktop App. Exit Forever.
2. Download the named ZIP from the release assets. If upgrading, save the old `WoWProspect` folder outside AddOns and replace only that folder. Keep your account SavedVariables, TSM and AppHelper in place.
3. Extract the ZIP into `_forever_/Interface/AddOns/`. Check the following layout.

```text
_forever_/Interface/AddOns/
├── TradeSkillMaster/
├── TradeSkillMaster_AppHelper/
└── WoWProspect/
    ├── WoWProspect.toc
    ├── Main.lua
    └── … nine other Lua files
```

4. Start Forever and enable the addons on the character screen. Type `/wowprospect version` to confirm **1.0.0**. Run `/wowprospect diag` to check the client and dependency versions.
5. Log into each crafter. Open each relevant profession and wait for a complete scan. Review the saved records with `/wowprospect snapshots`. Scans can be refreshed when you learn new recipes.

### Check the download

From the download directory in PowerShell, run `Get-FileHash .\WoWProspect-1.0.0.zip -Algorithm SHA256`. Compare it with the [checksum](https://github.com/Fernando3161/wow-prospect-addon/releases/download/v1.0.0/WoWProspect-1.0.0.zip.sha256). On Linux with both files present, run `sha256sum -c WoWProspect-1.0.0.zip.sha256`.

The public archive has SHA-256 `c060319f9d6d0f012ff243fb20a16f1c25857d9fbc9ccbb541abb6ba056f22f9`. The earlier local candidate used the same version string. The public build adds the author and license notices.

## In-game verification

- [ ] Run `/wowprospect diag` and record the versions. **Queue writes BLOCKED** is expected on stock TSM.
- [ ] Open `/prospect` or `/wowprospect`. Click between the planner and another window. Confirm the selected window comes forward.
- [ ] Change a setting, run `/reload` and confirm that the setting and complete scans persist. Switch characters and check the same setting.
- [ ] Keep profession windows closed. Select a saved offline profession and click **Calculate**. Compare one row with TSM stock, expected output units and pending batches.
- [ ] Note the queue, click **Check TSM** and confirm the queue is unchanged. Check that **Send to TSM** stays disabled on stock TSM.

Only the separately configured personal setup can exercise the [private queue test](phase5.md#private-queue-test). Its results cannot establish standalone write support.

## Troubleshooting

| Symptom | Action |
| --- | --- |
| Addon missing at login | Check the Forever folder, the character's addon list and the manifest path. Remove any extra enclosing folder from extraction. |
| Another panel opens with `/prospect` | Use `/wowprospect`. The shortcut is registered only when free. |
| No recipe IDs at login | Open the profession on its owner. A blank login scan alone does not mean the character knows no recipes. |
| Missing prices or low volume | Check Desktop App sync and **Skipped**. A missing quote cannot support a reliable recommendation. |
| Unexpectedly low quantities | Review finished stock, pending crafts, the selling window, ROI and profit thresholds. Check TSM's last known records for alts. |
| Plan invalidated | Refresh snapshots and recalculate after changing inventory, quotes, settings or the queue. |
| Queue writes blocked | Use **Check TSM** for comparison and manage the actual queue in TSM. Reinstalling Prospect alone cannot enable direct submission. |

## Roll back or remove

Close Forever. Remove only `AddOns/WoWProspect`. To roll back, restore the previous folder and verify its version on next login. Removing the addon leaves snapshots, settings and the TSM queue intact. Review existing queue entries before planning again.

See [testing and packaging](testing.md) and [Phase 6 evidence](STATUS.md#phase-6--package-and-verify).
