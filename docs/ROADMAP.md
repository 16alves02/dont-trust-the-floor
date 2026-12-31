# WAYFARER. — Development Roadmap

This roadmap is milestone-based, not a promise of calendar dates. Each phase must meet its exit criteria before the next phase expands scope.

## Phase 0 — Product and project foundation

- [ ] Confirm camera and art direction with a small visual prototype.
- [ ] Establish Rojo project mapping.
- [ ] Establish Luau style, module boundaries and test conventions.
- [ ] Create a greybox Home Island.
- [ ] Define the first player journey and tutorial objective.

**Exit:** a new player can spawn, understand the lighthouse objective and navigate the test island.

## Phase 1 — Core interaction

- [ ] Character movement and camera.
- [ ] Contextual interaction prompts.
- [ ] Resource nodes and gathering.
- [ ] Server-authoritative inventory.
- [ ] Basic crafting.
- [ ] Mobile interaction controls.

**Exit:** a player can gather materials and craft a required repair component without client-side authority.

## Phase 2 — Building and restoration

- [ ] Player plot boundaries.
- [ ] Grid/snap placement.
- [ ] Placement validation on server.
- [ ] Workbench and storage.
- [ ] Lighthouse repair sequence.
- [ ] Visible world-state changes.

**Exit:** a player can build within their island and complete the lighthouse objective.

## Phase 3 — Persistence

- [ ] Versioned save schema.
- [ ] Load validation and migration.
- [ ] Session locking.
- [ ] Bounded retries and failure handling.
- [ ] Duplicate-safe reward flow.
- [ ] Rejoin and concurrency tests.

**Exit:** progression survives rejoin and tested failure scenarios without data loss or duplication.

## Phase 4 — Social alpha

- [ ] Small-server multiplayer tests.
- [ ] Island visit permissions.
- [ ] Guest interaction boundaries.
- [ ] Cooperative restoration task.
- [ ] Reporting and moderation review.

**Exit:** players can visit and cooperate without accessing or changing data they do not own.

## Phase 5 — Content and polish

- [ ] First expedition.
- [ ] Additional discovery points.
- [ ] Journal and collection UI.
- [ ] Audio and visual feedback.
- [ ] Accessibility pass.
- [ ] Performance profiling on mobile.

**Exit:** the first session is understandable, satisfying and stable across target devices.

## Phase 6 — Closed beta

- [ ] Recruit a small test group.
- [ ] Observe onboarding and progression.
- [ ] Measure completion and return intent.
- [ ] Triage bugs and exploits.
- [ ] Rebalance resource costs and pacing.
- [ ] Review moderation and privacy controls.

**Exit:** no known critical exploit, data-loss issue or blocker to the intended player journey.

## Phase 7 — Public release

- [ ] Final Roblox experience configuration.
- [ ] Store page, thumbnails and icon.
- [ ] Privacy and community settings review.
- [ ] Release checklist and rollback plan.
- [ ] Publish only after explicit approval.

**Exit:** public release is approved and monitored.

## Post-release opportunities

Only pursue these after the core experience is validated:
- Additional biomes and islands.
- Cooperative expeditions.
- Friends-first social systems.
- Community restoration goals.
- Curated player-created challenges.
- Cosmetic customisation.
- Seasonal narrative events.

## Product metrics

Track only what is needed to improve the experience:
- Tutorial and lighthouse objective completion.
- Time to first meaningful discovery.
- First-session completion.
- Return rate at day 1, day 7 and day 30.
- Expedition participation.
- Build placement and restoration activity.
- Crash/error and data-save failure rates.

Do not optimise for session length alone. A healthy experience should respect player time.
