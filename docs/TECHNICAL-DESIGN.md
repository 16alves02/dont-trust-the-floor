# WAYFARER. — Technical Design

**Status:** Proposed architecture; not yet implemented or validated.

## 1. Technology baseline

- Roblox Studio as the runtime and authoring environment.
- Luau for all game logic.
- Rojo for filesystem-to-DataModel synchronisation.
- Git for version control.
- Roblox DataStoreService for persistent player data.
- RemoteEvents/RemoteFunctions only where client-server communication is required.

Do not introduce external frameworks or packages until a concrete need is established and the dependency is reviewed.

## 2. Proposed project layout

```text
src/
├── client/
│   ├── Controllers/
│   └── UI/
├── server/
│   ├── Services/
│   └── Main.server.lua
└── shared/
    ├── Config/
    ├── Types/
    └── Remotes/
```

The exact Rojo mapping and module boundaries should be created with the first implementation. Keep client presentation separate from server-authoritative game state.

## 3. Authority boundary

The server is authoritative for:
- Inventory and resource balances.
- Resource-node availability and respawn.
- Crafting recipes and deductions.
- Build placement and plot ownership.
- Restoration progress and rewards.
- Player progression and persistence.
- Permission checks for island visits.

The client may:
- Render UI and effects.
- Handle local camera and input.
- Predict harmless presentation where appropriate.
- Request actions through remotes.

Never accept a client-supplied price, reward, inventory total, ownership claim or progression result.

## 4. Remote validation

Every remote request must validate:
1. Payload type and shape.
2. Value bounds and allowed identifiers.
3. Player state and action eligibility.
4. Distance to the relevant object.
5. Ownership and permissions.
6. Rate limits and duplicate requests.
7. Server-side resource and progression requirements.

Reject invalid requests without exposing internal implementation details. Log suspicious patterns with bounded, privacy-conscious telemetry.

## 5. Persistence

Use a versioned player profile schema. Validate and migrate data on load.

Requirements before public release:
- Session locking or an equivalent concurrency strategy.
- Safe handling of failed loads.
- Bounded retries with backoff.
- Idempotent or duplicate-safe reward operations.
- Save-on-leave plus periodic saves.
- Data versioning and migration tests.
- No overwriting a valid profile after a failed or partial load.
- Test recovery from server shutdown and simultaneous sessions.

DataStoreService is not a substitute for session locking. Do not claim persistence is safe until concurrency and failure cases are tested.

## 6. Multiplayer topology

Start with bounded Roblox servers and a small number of players. Keep home-island data logically separated by user ID and validate access on the server.

Do not build an MMO architecture for the MVP. Evaluate reserved servers and TeleportService only when private visits or expeditions require separate instances.

## 7. Performance

- Prefer modular, reusable environment assets.
- Avoid excessive per-frame loops and unbounded connections.
- Disconnect events and cancel tasks when players or sessions leave.
- Use streaming and bounded map sizes where appropriate.
- Profile on low-end mobile devices.
- Avoid excessive physics assemblies and network ownership ambiguity.
- Keep replicated state minimal.

## 8. Security and privacy

- Never commit secrets or API keys.
- Use Roblox platform identity; do not build a parallel login system.
- Collect only data required for gameplay.
- Avoid storing sensitive personal information.
- Apply explicit permissions to visits and social interactions.
- Use Roblox moderation and reporting capabilities.
- Do not expose private player data through remotes or replicated folders.

## 9. Testing strategy

### Unit-level logic
Test pure modules such as recipes, inventory validation, placement bounds and progression rules where practical.

### Studio integration
Test:
- New player and returning player.
- Failed DataStore load and save.
- Duplicate remote calls.
- Forged resource and recipe IDs.
- Out-of-range interactions.
- Two players accessing separate islands.
- Player leaving during an operation.
- Server shutdown during save.
- Touch, keyboard/mouse and gamepad.
- Low-end device performance.

### Release gates
No public release until critical data-loss, duplication, permission and remote-validation issues are resolved.


## 12. Monetisation architecture

**Status: proposed only.** No purchase flow, product IDs, passes, subscriptions or paid private servers are implemented or configured.

### 12.1 Platform-native commerce

Use Roblox's supported commerce APIs and Creator Dashboard configuration:
- Game passes for permanent one-time entitlements.
- Developer products for repeatable purchases where repeatability is genuinely useful.
- Experience subscriptions only when recurring benefits can be delivered consistently.
- Private-server pricing only after private play has a clear player benefit.
- Creator Rewards as a separate platform earnings programme, never as guaranteed revenue.

Do not build an external payment flow or ask players to pay outside Roblox for in-experience benefits.

### 12.2 Server-side fulfilment

- Treat purchase prompts as a request to Roblox, not proof of payment.
- Fulfil developer products through the server-side receipt processing flow, MarketplaceService.ProcessReceipt.
- Make receipt handling idempotent using the Roblox purchase identifier; a retried receipt must not grant the same item twice.
- Return the correct receipt decision only after durable fulfilment or safe retry handling.
- For passes, verify ownership through Roblox's server-side ownership APIs and handle API failures without granting access by assumption.
- For subscriptions, verify current entitlement/status through supported Roblox APIs and handle renewals, cancellations and expiry.
- Never trust client RemoteEvents, local flags or client-supplied product IDs as proof of purchase.

### 12.3 Entitlements and data model

Keep purchase entitlements separate from gameplay resources. The profile model should be able to represent:
- Stable entitlement identifiers.
- Cosmetic ownership and equipped cosmetic identifiers.
- Consumable cosmetic quantities, if any are introduced.
- Receipt fulfilment identifiers or a durable receipt ledger.
- Schema version and migration state.

Prefer Roblox platform ownership as the source of truth for passes and subscriptions. Persist only the minimum additional state needed for game-specific fulfilment and inventory. Define recovery behaviour for profile load failures before enabling sales.

### 12.4 Abuse, reliability and privacy

- Validate all purchase-related remote requests on the server.
- Apply rate limits to shop interactions and equip actions.
- Prevent duplicate grants, negative quantities and cross-player entitlement access.
- Do not let a failed DataStore load cause a purchase to be silently discarded or a clean profile to overwrite existing data.
- Log transaction outcomes and errors without storing payment credentials or unnecessary personal data.
- Test receipt retries, server shutdown, concurrent sessions, API throttling and failed saves in a test experience.
- Do not ship monetisation until purchase recovery and support procedures are documented.

### 12.5 Configuration and rollout

Keep product IDs, prices and enabled/disabled status in a single server-controlled configuration layer. Separate test experience configuration from production configuration. Do not enable production products or paid features during the MVP.

## 13. Economy separation

Model three distinct domains:
1. Gameplay resources earned through exploration and used for crafting/restoration.
2. Cosmetic inventory and appearance selections.
3. Platform purchase entitlements and receipt fulfilment.

Do not allow Robux purchases to directly bypass essential exploration or restoration progression. Do not sell gameplay power, energy or paid randomised rewards.

## 14. Monetisation testing

Test:
- Repeated developer-product receipt delivery.
- Purchase API failure and retry.
- Pass ownership lookup failure.
- Subscription expiry and renewal state changes.
- Purchase fulfilment concurrent with profile loading or shutdown.
- Failed DataStore load and save during a pending receipt.
- Entitlement access from another player's session.

No public release until critical data-loss, duplication, permission and remote-validation issues are resolved. No monetisation release until purchase fulfilment is idempotent, recoverable and tested in a separate test experience.

## 15. Official platform references

Review current Roblox documentation before implementing or enabling any commerce feature:
- https://create.roblox.com/docs/monetize-experiences
- https://create.roblox.com/docs/production/monetization/passes
- https://create.roblox.com/docs/production/monetization/developer-products
- https://create.roblox.com/docs/production/monetization/subscriptions
- https://create.roblox.com/docs/production/monetization/private-servers
- https://create.roblox.com/docs/production/monetization/developer-exchange
