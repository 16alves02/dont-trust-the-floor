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
