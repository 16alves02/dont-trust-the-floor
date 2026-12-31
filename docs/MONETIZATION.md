# WAYFARER. — Monetization

Verified against official Roblox Creator documentation on 31 Dec 2026. Platform policy changes: re-verify in Creator Dashboard before any commercial commitment. Nothing here is activated, and no revenue is promised.

## Model — PROPOSED, owner direction fixed

Free-to-play with optional premium cosmetics. The full loop, lighthouse, crafting, building, exploration and social play stay free. No pay-to-win, no paid energy, no paid randomised rewards, no purchasable resources, no misleading scarcity.

## Catalogue — PROPOSED (src/shared/Catalog.lua)

Earnable cosmetics ship first: Driftwood Sail (lighthouse mission), Verdant Cloak (explorer mission), Keeper's Lantern Skin (all discoveries).

Premium proposals, prices are proposals only, product IDs do not exist:

| Product | Kind | Price proposal |
|---|---|---|
| Harbour House Style | Game Pass | 199 Robux |
| Star Chart Sail | Game Pass | 149 Robux |
| Ember Garden Bundle | Developer Product | 249 Robux |
| Wayfarer Outfit Bundle | Developer Product | 299 Robux |

Private servers: PROPOSED high priority once public, priced in Creator Dashboard. Subscriptions: FUTURE, cosmetic membership only. Paid access: not recommended initially.

## Platform facts verified 31 Dec 2026

- Creators generally earn 70% of Robux sales inside their game. Regional pricing, discounts and optimisation tests mean actual earnings can differ from list price. Do not hard-code shares into gameplay or projections.
- Passes and Developer Products require a published game and are created in Creator Dashboard. Developer Products must use MarketplaceService.ProcessReceipt; PromptProductPurchaseFinished does not prove purchase. Roblox does not store per-user product purchase history, idempotency is ours (implemented, unit tested).
- Pass free trials exist: ownership checks must distinguish trial from permanent ownership and trial benefits must never be saved.
- Subscriptions: Robux minimum 49, creator earns 70% monthly, regional pricing mandatory, price changes limited. Local-currency tiers and eligibility are account-dependent.
- Private servers need a public game and cannot combine with paid access. Changing price cancels active subscriptions.
- Creator Rewards: Daily Engagement pays 5 Robux per qualifying Active Spender per day under conditions; Audience Expansion pays 35% of the first $100 under DAU and attribution conditions. Earned Robux has a 60-day hold. Eligibility is account-dependent.
- DevEx: minimum 30,000 Earned Robux, 13+, verified email, tax forms, rates vary by source and date and are subject to change. Never promise cash-out.
- Publishing: first publish is private, releasing is a separate flow with age/content requirements, identity and 2FA requirements for all-ages release, and fees that must be checked in the dashboard at release time.

Sources: Roblox Creator Hub monetization, passes, developer products, subscriptions, private servers, creator rewards, developer exchange and publishing documentation (official creator-docs).

## Activation gate — BLOCKED until owner approval

1. Publish a private test experience and validate gameplay.
2. Owner approves catalogue and prices.
3. Create products in Creator Dashboard, record real IDs in Catalog allowlists.
4. Test purchases in Studio with test accounts, including receipt replay and failure.
5. Only then consider public release. Spending Robux, activating products and publishing all need explicit owner approval.
