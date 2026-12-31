# WAYFARER. — Testing

## Automated (runs anywhere)

```bash
lune run tests/run_tests.lua
rojo build default.project.json -o wayfarer.rbxlx
```

The Lune suite covers the pure modules in `src/shared/`: inventory add/spend/clamp, crafting cost consistency, placement validation (unknown structure, forged types, NaN, bad rotation, bounds, reserved areas, overlap, placement limit), profile sanitising and migration, and duplicate-spend rejection. A GitHub Actions workflow running the same suite, compile check and Rojo build is prepared, but adding it needs workflows permission on the GitHub App installation, so it is not in the repository yet.

## Manual checklist (Roblox Studio)

These cannot be verified outside Studio and must be checked before any release claim:

### First session
- [ ] Spawn on the island facing the lighthouse, objective bar readable.
- [ ] Gather driftwood, stone and fiber with the prompt; counts rise; nodes hide and respawn after about 40 seconds.
- [ ] Craft plank, rope, brick and lantern; costs deduct once; crafting without materials fails with a clear message.
- [ ] Restore the lighthouse through all three stages; the lamp lights at stage 3 and the prompt disables.
- [ ] Build each structure with the ghost preview; rotate with R / Rotate; invalid spots show red and are rejected by the server.
- [ ] Remove a structure; half the materials return.

### Persistence
- [ ] With API access enabled on a private test place: progress, placements and permissions survive leave and rejoin.
- [ ] With API access disabled: the game still plays, warns that saving is unavailable, and does not error.
- [ ] Two servers with the same account: the second session cannot overwrite the first session's data.

### Multiplayer and permissions
- [ ] Two players get separate islands; neither can build or remove on the other's island.
- [ ] Sailing to a player who closed visits is rejected; opening visits allows it.
- [ ] With guest help off, a visitor cannot gather or restore; with it on, they can, using their own materials.
- [ ] Home button returns to your own dock; falling in the water returns you to a dock.

### Devices and performance
- [ ] Touch: joystick movement, prompt buttons, panels and placement confirm are reachable with thumbs.
- [ ] Gamepad: prompts and panels are usable without a mouse.
- [ ] Small window / phone aspect: objective and resource bars do not cover the centre of the screen.
- [ ] Low-end device: frame rate stays playable with several islands in one server.

### Exploit attempts
- [ ] Firing Craft/PlaceStructure with forged ids, negative or NaN coordinates, or from far away changes nothing.
- [ ] Spamming remotes is rate-limited and never duplicates items.
