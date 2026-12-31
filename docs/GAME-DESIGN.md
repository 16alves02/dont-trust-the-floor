# WAYFARER. — Game Design Document

**Status:** MVP implemented; Studio playtest pending  
**Target platform:** Roblox  
**Genre:** Exploration / social sandbox / building  
**Audience:** Players who enjoy discovery, creative expression, collection and cooperative play  
**Working tagline:** Explore. Restore. Build your place in the world.

## 1. High concept

WAYFARER. is an exploration and building experience set in a mysterious archipelago. Each player has a home island that evolves as they explore, collect resources, craft tools and restore forgotten landmarks. Other islands and expeditions provide discovery, variety and cooperative objectives.

The world should feel inviting and curious rather than punishing. Progress is based on exploration and meaningful projects, not hunger meters, energy timers or daily attendance.

## 2. Player fantasy

The player is a wayfarer: someone who arrives in an unfamiliar archipelago, uncovers its history and gradually turns a quiet island into a place worth visiting.

The emotional rewards are:
- Finding a location that was not obvious at first.
- Restoring a landmark and seeing the environment change.
- Building a personal place that reflects the player's style.
- Discovering something with friends.
- Seeing community projects progress over time.

## 3. Design pillars

### 3.1 Discovery
Each island contains visible points of interest, hidden routes, environmental clues and a small number of memorable discoveries. Exploration should reward curiosity without requiring external guides.

### 3.2 Building with purpose
Buildings are both expressive and useful. A workshop unlocks crafting; a dock enables expeditions; a restored lighthouse reveals routes. Decorative building remains valuable but does not replace gameplay.

### 3.3 Shared experiences
Players can visit one another, help with selected restoration tasks and take part in cooperative expeditions. Social features must be optional and safe.

### 3.4 Respectful progression
No mandatory daily streaks, energy gates or paid gameplay advantages. Sessions should be satisfying whether they last five minutes or an hour.

## 4. Core gameplay loop

1. Choose a nearby point of interest.
2. Explore and complete a short activity or environmental puzzle.
3. Collect a limited set of materials or a discovery.
4. Return to the home island.
5. Craft, build or contribute to a restoration project.
6. Unlock a new route, tool, building option or story fragment.
7. Repeat with new locations and more complex objectives.

The loop must be enjoyable before social systems are added.

## 5. World structure

The world is an archipelago made of distinct islands. For the first release, avoid a seamless, enormous open world. Use a compact hub and bounded playable spaces that can be streamed or loaded independently.

### Proposed regions

| Region | Identity | Gameplay purpose | Release |
|---|---|---|---|
| Home Island | Green coast, old lighthouse, small cove | Tutorial, building and first restoration | MVP |
| Verdant Reach | Forest, streams and overgrown ruins | Gathering and navigation | Later |
| Shattershoal | Rocky coast and tide pools | Timing and environmental puzzles | Later |
| Emberfall | Volcanic terrain and mineral caves | Advanced materials and hazards | Later |
| The Deep | Underwater ruins and submerged paths | Advanced exploration | Later |

Only Home Island is required for the first playable milestone. The remaining regions are proposals, not committed content.

## 6. Home island

Each player receives a personal island instance or a reserved plot in a controlled server. The first version should use a simple, bounded plot to keep performance and persistence manageable.

The island contains:
- A starting shelter.
- A small resource area.
- A broken lighthouse.
- A build zone.
- A dock or expedition gate (locked until the first restoration).

Players can place approved structures on a grid or snap system. Free-form physics placement is out of scope for the MVP.

## 7. Resources and crafting

### Initial resource set

| Resource | Source | Initial use |
|---|---|---|
| Driftwood | Beach and fallen branches | Basic repairs |
| Stone | Rock deposits | Tools and foundations |
| Fiber | Plants | Rope and simple crafting |
| Copper | A later discovery | Advanced recipes; not MVP |

Resource nodes have clear visual feedback and server-controlled respawn rules. Avoid unlimited rapid collection loops.

### Crafting principles
- Recipes are explicit and discoverable.
- Costs are checked and deducted by the server.
- Crafting never trusts client-supplied prices or rewards.
- The MVP includes only a few useful recipes.
- No random paid loot or paid resource packs.

## 8. Building

The MVP supports a small catalogue of predefined structures:
- Workbench.
- Storage chest.
- Repair station.
- Basic path and lighting pieces.
- Lighthouse restoration components.

Placement uses server validation for plot ownership, distance, allowed bounds, overlap and item cost. Decorative flexibility can expand after the placement system is stable.

## 9. Restoration and narrative

The lighthouse is the first major objective. Players collect repair materials, activate mechanisms and uncover short story fragments. Restoring it visibly changes the island and opens access to the first expedition route.

Narrative is delivered through environmental details, objects and concise discoveries rather than long mandatory dialogue.

## 10. Social and multiplayer design

### MVP
- Players share a server hub.
- A player can invite or allow another player to visit their island only through explicit, understandable permissions.
- Cooperative interaction is limited to defined tasks.
- No player-to-player trading in the first release.

### Later
- Friends and party visits.
- Cooperative expeditions.
- Community restoration goals.
- Player-made challenges using curated building blocks.
- Moderated discovery directory for featured islands.

Do not introduce free-text public guestbooks or unrestricted user-generated content without a moderation and reporting plan. Use Roblox platform safety features and add experience-level controls where necessary.

## 11. Progression

Progression is based on discoveries, tools, restoration milestones and building options.

Proposed tracks:
- **Wayfinding:** unlocks routes and expedition access.
- **Crafting:** unlocks tools and recipes.
- **Restoration:** unlocks functional island improvements.
- **Collection:** records discovered objects, places and story fragments.

Avoid a single endless level number that makes exploration feel like a grind. The collection journal should celebrate completion without making every item mandatory.

## 12. Economy and monetisation

The core experience should be free to play. Monetisation, if introduced, should be cosmetic and transparent.

Potential future offerings:
- Cosmetic building themes.
- Character outfits and accessories.
- Decorative effects.
- Optional supporter bundle.

Explicit exclusions:
- Pay-to-win tools or boosts.
- Paid randomised loot.
- Paid energy or forced waiting.
- Purchasable competitive advantage.
- Monetisation that blocks core restoration or exploration.

No monetisation is part of the MVP.

## 13. Accessibility and device support

Roblox includes desktop, touch and gamepad players. The experience must:
- Use large touch-friendly interaction targets.
- Avoid relying on hover.
- Provide clear interaction prompts and remappable/contextual controls where possible.
- Keep critical information independent of colour alone.
- Offer reduced camera motion where feasible.
- Avoid intense flashing and unnecessary screen shake.
- Test different aspect ratios and performance tiers.

## 14. MVP acceptance criteria

The MVP is ready for external playtesting only when:
- A new player understands the first objective without external instructions.
- Movement and camera are usable on desktop and touch.
- Resource collection is server validated.
- Inventory cannot be duplicated by repeated or forged remote calls.
- Crafting checks materials and ownership on the server.
- Building is constrained to the player's plot.
- Lighthouse restoration persists correctly across rejoin.
- Failed data loads do not overwrite valid saved data.
- Two or more clients can play without state leaking between islands.
- No known critical exploit or data-loss issue remains.

## 15. Explicit non-goals for MVP

- Seamless MMO world.
- Hundreds of concurrent players in one server.
- Player trading or auction house.
- Public user-generated scripts or unrestricted level editor.
- Procedural infinite world.
- Combat, hunger or thirst survival systems.
- Native app outside Roblox.
- Cross-platform account system outside Roblox.

## 16. Product risks

| Risk | Mitigation |
|---|---|
| Scope becomes too large | One island and one restoration arc first |
| Progression feels repetitive | Short, varied discoveries and functional rewards |
| Multiplayer complexity | Private/bounded island instances before shared persistent spaces |
| Data loss or duplication | Server authority, validation, session locking and failure tests |
| Moderation burden | Curated interactions and Roblox safety tools |
| Mobile controls feel secondary | Design and test touch controls from the first prototype |
| Roblox discovery is competitive | Distinct visual identity, polished onboarding and repeatable social moments |

## 17. Open decisions

These require playtesting or explicit product decisions:
- Camera: third-person 3D or elevated/isometric-style 3D.
- Exact server capacity.
- Island instance model: reserved server, plot-based server or teleport-based private instance.
- Final art direction and asset pipeline.
- Save schema and session-locking implementation.
- Whether community goals are global or regional.


## 18. MVP as implemented

The first playable milestone in this repository implements: one procedural Home Island per player in a shared server, driftwood/stone/fiber gathering with respawn, server-authoritative inventory, four crafting recipes (plank, rope, stone brick, lantern), five buildable structures with validated placement and removal, the three-stage lighthouse restoration, DataStore persistence with session locking, sail-to-visit multiplayer with owner-controlled visit and guest-help permissions, and a touch-friendly HUD with objective, inventory, crafting, building and visits panels.

Deliberately not in the MVP: expeditions to other islands, trading, journal/collection, audio, final art, monetisation and publishing. Camera is standard third-person. Island model is plot-based in one server (one island per player, spaced apart), which keeps visits simple and state separated by owner.
