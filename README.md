# WAYFARER.

**Explore. Restore. Build your place in the world.**

WAYFARER. is a Roblox exploration, gathering, crafting and building experience set in a quiet archipelago. Each player arrives on their own home island, gathers driftwood, stone and fiber, crafts planks, rope, bricks and lanterns, builds structures, and restores the island lighthouse in three stages. Other players in the same server can sail to visit, and owners decide whether guests may help gather and restore.

No daily grind, no energy timers, no pay-to-win. Progress comes from exploring and finishing projects.

## Status

**Status: IN DEVELOPMENT. MVP plus expansion implemented and unit tested, not yet playtested in Roblox Studio.**

Implemented and covered by automated tests (pure logic): inventory rules, crafting costs, placement validation, profile sanitising and migration.

Implemented but only verifiable inside Roblox Studio: island generation, ProximityPrompt gathering, HUD and placement preview, DataStore persistence with session locking, multiplayer visits and permissions, touch/gamepad behaviour.

Nothing in this repository is published to Roblox, and no monetisation exists.

## What is in the MVP

- Procedural Home Island per player (coast, grass, hill, shelter, dock and boat, vegetation, discovery points), generated from code with no external assets.
- Resource nodes (driftwood, stone, fiber) with server-validated gathering and respawn.
- Server-authoritative inventory with stack limits.
- Crafting: plank, rope, stone brick, lantern.
- Building: workbench, storage chest, lantern post, path stone and fence, with grid snapping, bounds, overlap and reserved-area validation, plus removal with a half refund.
- Lighthouse restoration in three material stages, with a visible light at the end.
- Persistence through DataStoreService: versioned profile, sanitising on load, session locking, bounded retries, autosave, save on leave and on server close. A failed load never overwrites stored data; the session plays with a temporary profile instead.
- Multiplayer in one server: one island per player, sail-to-visit with owner permission, optional guest help, no trading.
- Responsive HUD with objective, resources, inventory, crafting, building and visits panels, designed for mouse, touch and gamepad.
- Verdant Reach expedition island (shared, cooperative gathering of copper and herbs, ruins and discoveries), unlocked after the lighthouse base is restored.
- Journal with six discoveries and six missions, rewarding resources and earnable cosmetics once, server-side.
- Cosmetic catalogue with earnable items and proposed premium items. Nothing is purchasable: no product IDs exist and the server allowlist is empty.
- Commerce receipt logic (idempotent, allowlist-only) implemented and unit tested, activation blocked until Creator Dashboard setup and owner approval.

## Technology

- Roblox Studio and the Roblox platform (PC, mobile, tablet, console where supported)
- Luau
- Rojo for filesystem to DataModel synchronisation
- Git and GitHub
- Lune for running the unit tests outside Studio

No external packages or frameworks are used.

## Repository structure

```text
.
├── default.project.json      Rojo project mapping
├── aftman.toml               Pinned Rojo and Lune versions
├── src/
│   ├── client/               HUD, panels, placement preview (presentation only)
│   ├── server/               Authoritative gameplay, world generation, persistence
│   └── shared/               Config, pure logic, profile schema (unit tested)
├── tests/
│   └── run_tests.lua         Lune unit tests for the pure modules
├── docs/
│   ├── GAME-DESIGN.md
│   ├── TECHNICAL-DESIGN.md
│   ├── ROADMAP.md
│   ├── ECONOMY.md
│   ├── SECURITY.md
│   ├── MONETIZATION.md
│   ├── TESTING.md
│   ├── RELEASE-CHECKLIST.md
│   └── OPERATIONS.md
```

## Run it in Roblox Studio

1. Install [Roblox Studio](https://create.roblox.com/) and sign in.
2. Install the tools. With [Aftman](https://github.com/LPGhatguy/aftman): `aftman install` in the repository root. Or install Rojo 7.4.4 and Lune 0.8.9 manually.
3. Install the Rojo Studio plugin (from the Rojo release or the Creator Marketplace) and enable it.
4. Clone this repository and, from its root, run:

   ```bash
   rojo serve default.project.json
   ```

5. In Roblox Studio, create a new **Baseplate** experience (or open your test place), open the Rojo plugin and click **Connect**.
6. Press **Play**. You spawn on your island facing the lighthouse. Follow the objective bar: gather, craft, restore.
7. To test multiplayer and visits, use **Test > Start** with 2 players in Studio.
8. To test persistence, publish the place to a private test experience, enable **Game Settings > Security > Enable Studio Access to API Services** for that test place, then play, leave and rejoin. Never test against production data.

Alternatively, build a place file without the plugin:

```bash
rojo build default.project.json -o wayfarer.rbxlx
```

and open `wayfarer.rbxlx` in Studio.

## Tests

```bash
lune run tests/run_tests.lua
```

215 checks cover inventory, crafting, placement validation (bounds, overlap, reserved areas, limits, forged values), profile sanitising/migration and duplicate-spend rejection. Every Luau file also passes a compile check and the Rojo project builds a place file. A GitHub Actions workflow running the same checks is prepared but not yet in the repository, because the GitHub App installation used for development does not have workflows permission. Studio-only behaviour has a manual checklist in [docs/TESTING.md, docs/AUDIT.md, docs/PRODUCT.md](docs/TESTING.md, docs/AUDIT.md, docs/PRODUCT.md).

## Security model

The client only sends requests. The server validates payload types, identifiers, distances, ownership, permissions, costs and request rate for every RemoteFunction, and re-derives world positions from the player's own island. Stored profiles are treated as untrusted and sanitised on load. There are no secrets in this repository.

## Historical branches

Earlier prototype branches are preserved untouched for reference. Current development happens on `main` and feature branches created from it.

## Roadmap

See [docs/ROADMAP.md](docs/ROADMAP.md) and [docs/IMPROVEMENTS-25.md](docs/IMPROVEMENTS-25.md) for the 31 Dec 2026 improvement round. Next after Studio playtesting: first expedition island, journal, audio and art pass, then a closed alpha. Publishing, store page and any monetisation require explicit approval and are not part of the MVP.
