# WAYFARER. — Security

## Authority model — IMPLEMENTED

The server owns inventory, crafting, building, progression, discoveries, missions, cosmetics, entitlements and saved state. Clients send requests only.

## Remote validation — IMPLEMENTED, unit TESTED for pure rules

Every RemoteFunction handler validates: session exists, payload types, identifier allowlists (recipes, structures, missions, cosmetics), numeric finiteness (NaN and infinity rejected), rotation values, island-local placement bounds, overlap, reserved areas, placement limit, distance to the action, ownership (placements and islands), visit and guest-help permissions, material costs, and per-action rate limits. Placement coordinates are island-local and the server re-derives world positions from the player's own island.

## Persistence — IMPLEMENTED, Studio verification PENDING

Versioned profile (v2) with sanitising of untrusted stored data, migration from v1, session locking via DataStore UpdateAsync, bounded retries with backoff, autosave, save on leave and BindToClose. A failed or locked load plays with a temporary profile and never overwrites stored data.

## Commerce — PARTIALLY IMPLEMENTED, activation BLOCKED

Developer Product receipts go through MarketplaceService.ProcessReceipt on the server. Receipt decisions are pure and unit tested: unknown products never grant, wrong-player and malformed receipts never grant, replayed PurchaseIds are idempotent, grants persist before PurchaseGranted is returned, otherwise NotProcessedYet so Roblox retries. The product allowlist is empty and no product IDs exist, so nothing can be bought or granted today. Game Pass ownership must be checked server-side at runtime when passes exist, and trial ownership must not be saved as a permanent grant.

## Threats considered

Forged remotes, resource duplication via replayed spends, invalid crafting, fake purchase claims, repeated reward claims (discoveries and missions grant once, stored server-side), unauthorised construction on other islands, visit permission bypass, concurrent sessions, DataStore failure, receipt replay. Trading is not implemented, removing a whole fraud surface.

## Not yet verified

Exploit testing inside Roblox Studio with forged remote calls, two-client permission tests, DataStore failure injection, and low-end device performance. See TESTING.md checklist.
