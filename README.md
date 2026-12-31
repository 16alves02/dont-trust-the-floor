# WAYFARER.

**Explore. Restore. Build your place in the world.**

WAYFARER. is a Roblox exploration and building experience set in a mysterious archipelago. Players begin on a small personal island, explore nearby locations, gather materials, restore forgotten places, craft useful objects and shape an island they can share with other players.

The project replaces the former DON'T TRUST THE FLOOR concept. The previous development branches are intentionally retained as historical work; the new project starts on `feat/wayfarer-roblox`.

## Product direction

- **Platform:** Roblox (desktop, mobile, tablet and console where supported).
- **Engine:** Roblox Studio.
- **Language:** Luau.
- **Project sync:** Rojo.
- **Genre:** Exploration / social sandbox / building.
- **Core pillars:** discovery, meaningful building, cooperative goals and relaxed progression.
- **Design principle:** no mandatory daily grind, pay-to-win advantages or artificial energy limits.

## Core gameplay loop

1. Explore an island and discover places, resources and fragments of its history.
2. Gather materials through short, readable activities.
3. Craft tools and build functional or decorative structures.
4. Restore landmarks to unlock routes and new areas.
5. Personalise the home island and invite other players to visit.
6. Join cooperative expeditions and community restoration goals.

## Initial scope

The first playable milestone is deliberately small:

- One starting island with a clear visual identity.
- One controllable character and camera.
- A small set of gatherable resources.
- A server-authoritative inventory.
- A limited crafting and placement system.
- One restoration objective (the lighthouse).
- Saving and loading of validated player progress.
- A basic mobile-friendly HUD and interaction prompts.

Persistent visits, trading, player-created challenges, additional biomes and seasonal events are later milestones, not launch requirements.

## Commercial direction

**Recommended proposal: free-to-play with optional premium content**, pending explicit product confirmation. Revenue should focus on optional cosmetics and social options, not gameplay power.

Potential channels include Game Passes, carefully scoped Developer Products, private servers, future subscriptions when recurring content is sustainable, and eligible Creator Rewards. The full core loop — exploration, restoration, crafting and essential progression — must remain achievable without spending Robux. No pay-to-win, paid energy or paid randomised rewards.

See [Monetisation Strategy](docs/MONETIZATION.md) for the offer catalogue, fairness rules, commerce safeguards and rollout gates.

## Repository structure

```text
.
├── default.project.json
├── src/
│   ├── client/
│   ├── server/
│   └── shared/
└── docs/
    ├── GAME-DESIGN.md\n    ├── MONETIZATION.md
    ├── TECHNICAL-DESIGN.md
    └── ROADMAP.md
```

## Development status

**Concept and technical foundation — in preparation.** This repository does not yet contain a validated playable build. All gameplay, persistence, multiplayer, monetisation and device compatibility claims must be tested in Roblox Studio before being described as implemented.

## Local setup

1. Install Roblox Studio.
2. Install the Rojo CLI and the Rojo Studio plugin.
3. Clone the repository.
4. Run `rojo serve default.project.json` from the repository root.
5. Connect the Rojo plugin in Roblox Studio.
6. Test with multiple clients using Studio's local server tools.

Do not enable production DataStore access for development places. Use a separate test experience and test data.

## Quality and security principles

- The server owns inventory, crafting costs, rewards, progression and saved state.
- The client requests actions; it never decides whether an action is valid.
- Validate all RemoteEvent payloads, distance, rate and ownership on the server.
- Treat all persisted data as untrusted and validate it when loading.
- Use bounded retries and a session-locking strategy before public release.
- Test touch controls, different aspect ratios, low-end devices and multiplayer edge cases.
- Never commit secrets, private keys or personal data.

## Documentation

- [Game Design](docs/GAME-DESIGN.md)
- [Monetisation Strategy](docs/MONETIZATION.md)\n- [Technical Design](docs/TECHNICAL-DESIGN.md)
- [Roadmap](docs/ROADMAP.md)

## Naming

WAYFARER. is a working title. Trademark, Roblox experience-name and username availability have not yet been checked.
