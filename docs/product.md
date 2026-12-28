# Player workflow and data

> **v1.0.0 scope** — This document describes the intended workflow. The public release supports planning and queue comparison. All references to sending require a separate private TSM integration. See [installation and limitations](phase6.md).

## One session across characters

Open `/prospect` on any character with profession windows closed. Use `/wowprospect` if another addon already owns the shorter command. Choose any combination of characters and professions in the same market, check when their snapshots were updated, and calculate one plan for the selection. The active character can have no professions. All selected crafters can remain offline throughout planning and queueing.

Opening the panel must never change the TSM queue. **Calculate** produces a preview. **Send to TSM** applies the reviewed target counts in one action. A changed selection, quote set, queue or constraint invalidates the preview. Require recalculation before applying a changed plan.

## Controls

The planner and snapshot viewer are ordinary movable windows. Clicking a visible part of another normal window should bring it forward. Click Prospect to bring it back.

Prospect remembers the nine planner fields and all three switches across characters and markets on the same account. **Calculate**, closing the panel and logging out or reloading save valid entries independently. An invalid field leaves its previous saved value intact. Character selections, previews and queue checks do not carry over to another login.

The budget follows available funds until you enter an amount. A manual budget is shared across the account and must still fit the selected funds before calculation. Clear **Gold to spend** and reopen the planner to resume automatic budgeting.

| Input | Example | Meaning |
|---|---|---|
| Market share | 1% | Estimated share of daily units sold for each output, including fractional percentages |
| Gold to spend | 2g | One material budget across selected characters and professions |
| Minimum ROI | 15% | Minimum expected return on the cost of each selected recipe's batches |
| Minimum profit per craft | 1s | Each additional batch must earn at least 100 copper in expectation. Accept gold and silver amounts |
| Maximum crafts per recipe | 100 | Whole batches across all selected crafters of that recipe |
| Maximum total crafting time | 60 min | Sum of all selected batch cast times, excluding travel and shopping |

These are examples. Show units and reject invalid values at the field. A batch is one craft action, so seven batches yielding three items each produce 21 items and queue seven crafts.

Show expected spend, remaining budget, profit, ROI and duration. Group rows by proposed crafter and profession. Include recipe, batches, output units, cost, expected profit, pending count and proposed addition. Label regional demand and price sources. Give reasons for exclusions and empty results. Show any queue limitation before the player attempts to send.

## Account-wide profession snapshots

Maintain a separate snapshot for **every character on the account**, regardless of class, skill level or participation in a plan. Each snapshot covers every profession that character has and every recipe they know how to craft in each profession. The roster grows as characters are discovered. Prospect imposes no fixed character or profession count.

Save recipes even when materials are missing, a cooldown is active, the output cannot be sold, or market data is unavailable. Apply eligibility and profitability filters only when planning. If several characters know the same recipe, preserve each character's ownership independently.

Use Prospect's own account-wide SavedVariables, with a schema version. Scope records by game flavor, region, realm, faction and stable character identity. Use names for display. Keep the following separately timestamped so that a money update cannot make old recipes appear current.

| Record | Capture and use |
|---|---|
| Money | Read the active character on login and money changes. Display offline balances as last known. |
| Profession | Save each profession's ID, skill, scan status and last complete recipe list for that character. |
| Learned recipe | Store stable spell/recipe ID, output ID, yield or range, reagents and quantities, craft duration if known, and any relevant restrictions. Verify identity before queueing. |

Create or refresh the character record on login. Populate it as verified data become available. Distinguish a confirmed empty profession or recipe list from an unscanned or incomplete one. A character without professions keeps a valid snapshot. When a character learns a profession or recipe, update the affected record without changing other characters' data.

Prefer discovery with windows closed. If the client requires an initial scan, show what is missing and how to refresh it. Preserve the last complete list through partial reads. Remove obsolete recipes or dropped professions only after confirmed changes. Never infer learned recipes from class or skill. Planning and sending from saved data must work with profession windows closed.

## First-release conventions

- Start with the active character's current gold as the spendable amount. Display alt gold separately. Allow an explicit shared budget up to the selected characters' recorded funds, with a warning when it depends on offline gold. Prospect never transfers money.
- Use the web planner's 48-hour default selling window. Allow a different number of selling days independently of crafting time. Offer optional [rounding and speculative stock](phase4.md#slow-selling-items), both off by default. Keep the original demand forecast visible for these choices.
- Budget and time describe the full recommended plan, including matching batches already queued. Show existing extra work separately. The addon must never remove work to enforce a limit.
- Count TSM-tracked finished goods in bags, personal banks, mail and player auctions across the active character and alts. Reduce targets before reallocating shared resources. Keep [inventory](phase5.md#finished-inventory), pending crafts and available reagents separate.
- TSM supplies market and cost data. The addon computes expected returns locally. Website synchronization, external price feeds, automatic buying, crafting, posting and mailing are outside this workflow.

See [planning rules](optimizer.md) and [queue safety](tsm.md).
