# AGENTS.md — DON'T TRUST THE FLOOR

## Project
Roblox multiplayer survival arena with short, randomized minigame rounds.

## Product direction
- Move away from a conventional obby.
- Focus on unpredictable multiplayer survival challenges.
- Target 4–8 players.
- Minigames should last approximately 30–60 seconds.
- Prioritize replayability, social interaction and memorable moments.
- Keep cosmetics and monetization fair (no pay-to-win advantages).

## Technical constraints
- Use Luau and Roblox-native services.
- No external AI APIs or runtime AI dependencies.
- Server-authoritative round state, scoring, eliminations and rewards.
- Validate all client-to-server requests.
- Use DataStoreService with error handling and safe persistence.
- Avoid unnecessary dependencies and paid services.

## Existing architecture
- Preserve the current Rojo project structure (`src/shared`, `src/server`, `src/client`).
- Inspect `default.project.json` before changing file locations.
- Reuse existing modules where appropriate.
- Do not create duplicate systems for functionality that already exists.
- Keep shared configuration in the existing shared directory.
- Keep server gameplay logic separate from client presentation.

## Development rules
- Inspect before modifying.
- Do not delete existing assets or scripts without justification.
- Do not overwrite unrelated Workspace objects.
- Make incremental, testable changes.
- Document assumptions and known limitations.
- Never claim Studio testing unless it actually happened.

## Permissions
- Development on the active feature branch is authorized.
- No merging, publishing or production deployment without explicit approval.
- Do not change external services or monetization settings without approval.
