# Test Plan — MVP 0.3

## Studio setup
- [ ] Keep the Rojo server running from the project root.
- [ ] Connect the Rojo Studio plugin to localhost.
- [ ] Open View → Output.
- [ ] Use Test → Clients and Servers with 2 players.

## Round flow
- [ ] With 1 player, state remains Waiting.
- [ ] With 2 players, intermission counts down and the course is built.
- [ ] Both players spawn on the start platform.
- [ ] Players who join after the countdown remain spectators until the next round.
- [ ] After the round, all players return to the lobby and the course is removed.

## Obby
- [ ] The twelve platforms form a reachable route from start to finish.
- [ ] Both green checkpoints trigger once per progression threshold.
- [ ] Touching the finish gate registers a finish only once.
- [ ] Touching the lava eliminates a live participant.
- [ ] Falling and resetting do not rejoin the current race.

## Sabotage
- [ ] Each participant has two charges.
- [ ] ProximityPrompt is usable on keyboard, gamepad and touch.
- [ ] Activation is rejected when player is not alive, not participating, too far away, out of charges or on cooldown.
- [ ] Nearby opponents receive a warning before the pulse.
- [ ] The pulse pushes opponents but does not directly eliminate them.
- [ ] The activator is not affected by their own pulse.
- [ ] A delayed pulse does nothing after the round ends.

## Economy and UI
- [ ] HUD displays phase and timer on desktop and mobile.
- [ ] Cosmetic shop loads after profile initialization.
- [ ] Invalid and repeated purchase requests are rejected by the server.
- [ ] Studio profile is temporary and no DataStore error occurs.

## Required before release
- [ ] Test 2, 4 and 8 players.
- [ ] Test mobile touch controls and gamepad.
- [ ] Test high latency / network ownership effects on knockback.
- [ ] Run Luau Analyzer and fix all warnings/errors.
- [ ] Add session locking before persistent live economy.
- [ ] Do not enable paid products until gameplay balance and retention are measured.
