# WAYFARER. — Economy

Status labels: IMPLEMENTED / TESTED / PARTIALLY IMPLEMENTED / PROPOSED / PLANNED / PENDING / BLOCKED / NOT VERIFIED.

## Three separate economies — IMPLEMENTED

1. **Earned resources** (driftwood, stone, fiber, plank, rope, brick, lantern, copper, herb): server-owned balances, gathered and crafted in game, never purchasable.
2. **Robux transactions**: only through Roblox MarketplaceService, only after Creator Dashboard setup and owner approval. Currently BLOCKED by design: no products exist.
3. **Entitlements** (owned cosmetics): stored in the player profile, granted by missions (earnable) or by validated receipts (premium, future).

## Resource flow — IMPLEMENTED, balance NOT VERIFIED in playtest

- Sources: resource nodes on Home Island (driftwood, stone, fiber, yield 2, respawn 40s) and Verdant Reach (copper, herb, plus shared nodes), discovery rewards (once), mission rewards (once).
- Sinks: crafting (2 raw to 1 refined), building (planks, rope, bricks, lanterns, copper, herbs), lighthouse stages, removal refunds only half, which is a deliberate sink against build/remove loops.
- Stack limits: 999 raw/refined, 99 lanterns. Placement limit 60 per island.
- No purchasable resources, no paid energy, no random paid rewards. Ever. See MONETIZATION.md boundaries.

## Balancing assumptions — PROPOSED, to tune in alpha

- First lighthouse stage (6 planks, 4 stone) should take roughly 10 to 15 minutes of relaxed gathering and crafting.
- Full lighthouse should be a multi-session goal, not a single grind.
- Verdant Reach copper/herb unlock garden and fountain building and mission cosmetics, giving the expedition a purpose beyond sightseeing.
- Watch in alpha: time to first craft, time to lighthouse stage 1, gather-to-build conversion, node contention in shared expedition.
