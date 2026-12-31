# Improvement round — 28 countable improvements (31 Dec 2026)

Branch `feat/wayfarer-25-melhorias`, based on `main` after PR #8.
No publishing, no monetisation, no pay-to-win. Existing features are not
counted. Pure logic lives in `src/shared/Systems.lua` and is unit tested;
Roblox-only wiring is compile-checked and Rojo-built, but **not**
Studio-verified yet (see `docs/TESTING.md` manual checklist).

## Onboarding and guidance
1. **Step-by-step tutorial hint** derived from real progress (gather →
   craft → restore → build → sail), one line at a time, dismissible with
   "Got it", dismissal persisted. `Systems.tutorialHint`, HUD objective bar.
2. **Compass bar** showing facing cardinal (N/NE/…) from the camera.
   `Systems.bearingDeg/cardinal`, client compass loop.
3. **Objective marker** with arrow + words ("Lighthouse ↗ to your right")
   and distance in metres; follows the island you are on and points to the
   return dock in Verdant Reach. `Systems.relativeDirection/distanceText`.
4. **Help & Controls panel** (menu + `H`): gathering, crafting, sailing,
   fishing pity, keys, touch/gamepad, accessibility, saving.
5. **Welcome-back message** after a day or more away, from persisted
   `lastSeen`. `Systems.welcomeBack`.

## Accessibility
6. **Persisted settings** (profile v3): text size, high contrast, reduce
   motion, captions, visual cues; server-validated and sanitised on load.
   `Systems.sanitizeSettings`, `SetSettings` remote, Settings panel.
7. **Text size 90–130%** in four steps, applied to every panel and label.
8. **High-contrast theme** (black/white/yellow) swapped live across static
   UI; dynamic rows rebuild from the palette.
9. **Reduce motion**: stops the placement-ghost pulse.
10. **Captions** for splashes, discovery chimes, lighthouse, waves and
    arrivals (`Notify` now carries an optional caption).
11. **Visual cue bar** flash when something happens, for players who miss
    toasts; toggleable separately from captions.
12. **Placement ghost speaks**: "OK to build" or the exact reason in words
    (overlap, reserved area, missing materials), never colour alone; the
    preview now runs the full server placement rules locally, including
    overlap against your existing structures.

## Gameplay quality of life
13. **Batch crafting** (x1 and up to x5 in UI, server cap 10) with
    quantity validation. `Craft` remote, `Systems.maxCraftable`.
14. **Missing-materials breakdown** ("Still need Driftwood 1/2, Fiber 0/2")
    in crafting rows and server replies. `Systems.missingMaterials`.
15. **Lighthouse tracker** with have/need counts for the next stage.
16. **Undo last build** within 30 s for a full refund (button + `Z`);
    refuses instead of clamping if the bag cannot hold the refund.
17. **Rotate placed structures** in place (tap mode), revalidated against
    overlap/bounds/reserved areas server-side. `RotateStructure` remote.
18. **Favourite structures** (star toggle, persisted, favourites listed
    first). `ToggleFavorite` remote.
19. **Fishing pity**: three misses in a row guarantee the next catch.
    `Systems.fishOutcome`.
20. **Shell catch chance** while fishing, plus fish/shell in the HUD
    resource bar.

## Ethical retention and social
21. **Today's gentle goals**: 3 deterministic daily goals from an 8-goal
    pool, small earnable rewards, baseline-tracked progress, claim once.
    No streaks, no countdown, no penalty for skipping a day.
    `Systems.dailyGoals`, `ClaimDaily` remote, Journal section.
22. **Voyage statistics** in the Journal: playtime, gathered, crafted,
    built, fish, sails, waves, journal completion %. Playtime accumulates
    across sessions. `Systems.formatPlaytime/completionPercent`.
23. **Island sign**: short owner-written welcome shown in the Sail
    directory, length/whitespace cleaned and run through Roblox
    `TextService` filtering before anyone else sees it. `SetSign` remote.
24. **Block list** (persisted, max 50): blocked players cannot visit or
    help, and a blocked visitor is sent home immediately.
    `ToggleBlock` remote.
25. **Wave** to nearby wayfarers (button + `V`), with caption; only counts
    when someone actually hears it.
26. **Directory bearings**: each island in Sail shows cardinal direction
    and distance from you.

## Security, performance, persistence
27. **Token-bucket rate limiting** per remote action (burst 6, refill
    2.5/s) replacing the flat cooldown, plus shared argument validators
    (`validId/validInt`) on every new remote.
28. **Movement sanity check**: impossible position jumps (teleport
    exploits) are returned to the last plausible spot, with grace windows
    for every server teleport/respawn and generous lag slack.
29. **Save backup + recovery**: every save keeps the previous profile as an
    in-record backup; a corrupt primary recovers from it under a fresh
    lock (never while another session holds the lock).
30. **Dirty-only autosave** with a lock heartbeat every 4th cycle, and
    **state-push diffing** (unchanged state is not re-sent).
    `Systems.stateFingerprint`.
31. **Friendly error text**: every server error code maps to plain
    language in the client. `Systems.friendlyError`.
32. **Extra keyboard shortcuts**: `J` journal, `M` sail, `H` help,
    `Z` undo, `V` wave (touch/gamepad paths unchanged).

## Evidence
- `scripts/check.sh`: **215 Lune tests passed, 0 failed** (115 before this
  round, +100 new), every Luau file compiles, Rojo builds the place file.
- Profile migration v2 → v3 and hostile-input sanitising are unit tested.
- Rendered HUD previews (normal + high contrast + 130% text) reviewed for
  overlaps: `~/workspace/wayfarer/previews/melhorias25-*.png` (outside repo).
- NOT verified: Roblox Studio playtest, real devices, DataStore behaviour
  in a live place, text filtering in production. Nothing was published
  and no monetisation was touched.
