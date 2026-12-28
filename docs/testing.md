# Build, test and contribute

The addon runs in WoW Forever. The local test suite uses Lua 5.1 with synthetic game and TSM data. No game installation, account, live queue or private adapter is needed for these tests.

## Quick start

From the repository root, use Python 3.12. The packager needs only the standard library. The test runner uses the Lua 5.1 runtime bundled with Lupa 2.9.

### Windows PowerShell

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install --only-binary=:all: lupa==2.9
.\.venv\Scripts\python.exe -B tools/test.py
```

### macOS or Linux

```sh
python3 -m venv .venv
.venv/bin/python -m pip install --only-binary=:all: lupa==2.9
.venv/bin/python -B tools/test.py
```

A successful run reports **Passed 8 suites**. Each file runs in a separate Lua runtime with the extracted package as its working directory. To isolate one source test with a standalone Lua 5.1 interpreter, run `lua5.1 tests/phase5_inventory.lua` from the root. GitHub Actions runs the packaged tests on PRs into `main` and pushes to `main`.

## What the tests cover

| Suite | Scenarios |
| --- | --- |
| [phase1](../tests/phase1.lua) | Login, slash command conflicts, read-only diagnostics and missing APIs |
| [phase2](../tests/phase2.lua) | Gold timing, account isolation, incomplete scans and reload persistence |
| [phase3](../tests/phase3.lua) | Optimizer, worked example and exhaustive comparisons on small inputs |
| [phase4](../tests/phase4.lua) | Offline selection, validation, account preferences, cancellation and invalidation |
| [phase4_demand](../tests/phase4_demand.lua) | Rounding, speculative allocation, budgets and timing |
| [phase5](../tests/phase5.lua) | Material comparison, unavailable data, ambiguous queues and zero writes |
| [phase5_inventory](../tests/phase5_inventory.lua) | Alt inventory, stock offsets, whole batches, pending work and resource reuse |
| [phase5_send](../tests/phase5_send.lua) | Synthetic adapter only. Top-ups, repeat checks, partial failure and readback |

These tests cannot demonstrate live API compatibility or profitability. The [in-game checklist](phase6.md#in-game-verification) covers the stock client. The [field test](field_test.md) measures sales separately.

## Package an addon

Run `python -B tools/package.py`. The [packager](../tools/package.py) checks author, license, version, interface, dependencies, saved variable and module order. It writes the manifest and ten Lua files under a single `WoWProspect/` directory, normalizes CRLF to LF and checks a clean extraction. It also writes a SHA-256 file next to the ZIP in `dist/`.

A different artifact with the same version stops the build. Preserve earlier releases outside the build path and use a new version for distribution. Compare the downloaded ZIP with its published checksum. Compression-library differences can affect a rebuild, so compare extracted contents when investigating a mismatch.

## Code map

| Area | Modules |
| --- | --- |
| Startup and diagnostics | [Main](../WoWProspect/Main.lua), [Diagnostics](../WoWProspect/Diagnostics.lua) |
| Account records and scans | [Snapshots](../WoWProspect/Snapshots.lua), [Scanner](../WoWProspect/Scanner.lua) |
| Pricing and optimization | [Market](../WoWProspect/Market.lua), [Planner](../WoWProspect/Planner.lua) |
| Input parsing, reports and UI | [Preview](../WoWProspect/Preview.lua), [Panel](../WoWProspect/Panel.lua), [Viewer](../WoWProspect/Viewer.lua) |
| Queue validation | [QueueCheck](../WoWProspect/QueueCheck.lua) |

## Changes and bug reports

1. Read the [project rules](../AGENTS.md), [product requirements](product.md) and [phase plan](project_plan.md). Keep a focused branch, one linked issue and one PR for the change.
2. Keep the planner independent of WoW. Use synthetic fixtures to reproduce failures. Check handling of stale data and verify that preview paths never write to TSM.
3. Run the package tests and `git diff --check`. Describe the observed behavior, expected behavior, test results and outstanding client checks in the PR.
4. Include the client, Prospect, TSM and AppHelper versions when reporting a bug. Redact character names, realm names, balances and player messages. Never attach SavedVariables, licensed dependencies or personal adapter files.

Release assets are built from the approved merge commit. Tag the exact revision, attach the ZIP and checksum, then download and verify both. Publishing is a separate owner-authorized action.
