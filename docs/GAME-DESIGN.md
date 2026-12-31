# WAYFARER. — Game Design Document

**Status:** Concept proposal  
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

### 12.1 Recommended business model

**Recommended proposal: free-to-play with optional premium content.** This is the preferred commercial direction for planning, but remains subject to explicit confirmation before implementation or publication.

The game should be free to enter. Revenue should come from optional cosmetic products and social options that do not compromise the core experience.

### 12.2 Offer catalogue

| Offer | Examples | Model | Priority |
|---|---|---|---|
| Island customisation | Architectural themes, gardens, paths, lighting, decorative sets | Passes or curated products | High |
| Player cosmetics | Outfits, accessories, backpacks, emotes, visual tool skins | Passes or products | High |
| Exploration cosmetics | Boat skins, sails, travel effects and accessories | Passes or products | High |
| Supporter collection | Cosmetic bundle and supporter title | One-time bundle/pass | Medium |
| Seasonal collections | Themed cosmetics and decorative sets | Transparent cosmetic products | Medium |
| Private servers | Optional spaces for friends and groups | Roblox private-server pricing | Medium |
| Membership | Recurring cosmetic drops or sustainable benefits | Roblox subscription | Future |
| Creator Rewards | Eligible engagement and audience-growth earnings | Roblox programme | Opportunistic; not guaranteed |

Do not promise exact prices, revenue or eligibility until the offer, market and current Roblox rules have been reviewed.

### 12.3 Fairness rules

- The full core loop — exploration, lighthouse restoration, crafting progression and access to essential regions — must be achievable without Robux.
- No paid power, combat advantage, resource multiplier or exclusive progression gate.
- No paid energy, forced waiting or paid skip that undermines the intended pace.
- No paid randomised rewards or loot boxes.
- Never make a free player feel that their island is incomplete or inferior for lack of purchases.
- Clearly disclose what each offer contains, whether it is permanent or recurring, and any limitations.
- Seasonal content must not make core gameplay inaccessible to players who miss an event.
- Avoid pressure tactics, misleading scarcity and purchase prompts that interrupt play.

### 12.4 Economy separation

Maintain separate concepts and records for:
- **Gameplay resources:** materials earned through play and used for crafting/restoration.
- **Cosmetic ownership:** entitlements to cosmetic assets, themes and appearance options.
- **Roblox purchases:** platform-managed passes, developer products and subscriptions.

Robux purchases must not be treated as ordinary material grants. A cosmetic purchase should unlock the promised entitlement without changing resource balances or progression power.

### 12.5 Rollout

Do not launch monetisation in the first prototype. First prove that the free experience is fun, understandable and stable. Then test a small, curated cosmetic catalogue with clear value. Add recurring subscriptions only when the team can reliably deliver recurring benefits.

Detailed offer design, technical safeguards and metrics are in [MONETIZATION.md](MONETIZATION.md).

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
- Native app outside Roblox.\n- Real-money purchase implementation before the free gameplay loop is validated.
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
| Roblox discovery is competitive | Distinct visual identity, polished onboarding and repeatable social moments |\n| Monetisation damages trust | Cosmetic-first catalogue, transparent offers and free core progression |

## 17. Open decisions

These require playtesting or explicit product decisions:
- Camera: third-person 3D or elevated/isometric-style 3D.
- Exact server capacity.
- Island instance model: reserved server, plot-based server or teleport-based private instance.
- Final art direction and asset pipeline.
- Save schema and session-locking implementation.
- Whether community goals are global or regional.\n- Final confirmation of the free-to-play plus premium-content business model.\n- Initial cosmetic catalogue and pricing, after audience and value testing.
