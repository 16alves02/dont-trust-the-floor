# Independent audit — 31 Dec 2026

Status vocabulary: IMPLEMENTED, AUTOMATED-TESTED, STUDIO-VERIFIED,
DEVICE-VERIFIED, RELEASE-READY, NOT-VERIFIED. Current status:
**IN DEVELOPMENT. Not release-ready.**

An independent read-only review (separate reviewer, adversarial brief)
plus owner-requested addendum. Findings and disposition:

## Critical — fixed in code, AUTOMATED-TESTED where pure, Studio NOT-VERIFIED

- C1 Receipt acknowledged without persistence (incl. `canSave == false`
  granting). Fix: receipts never grant without a confirmed durable save;
  failed saves roll back grant + receipt so Roblox retry re-decides.
- C2 Leaving during async load created ghost session/lock/island. Fix:
  pending-session guard; lock released, nothing built.
- C3 Stale session could overwrite newer data after lock release. Fix:
  per-player-session lock tokens; saves write only under exact token
  match; lock loss makes the session read-only and warns the player.
- C4 Corrupt/future-version profiles overwritten on load. Fix: load
  aborts the write, plays temporary, original record preserved.

## High — fixed in code, Studio NOT-VERIFIED

- H1 Slot freed before island destroyed (overlap). Fix: visitors sent
  home, island destroyed, then slot freed.
- H2 Concurrent saves raced. Fix: serialized per-session saves, profile
  snapshot before writing.
- H3 Sequential shutdown saves. Fix: concurrent BindToClose with deadline.
- H4 Loaded placements bypassed placement rules. Fix: same
  `Logic.checkPlacement` on load, coordinates snapped, invalid dropped.
- H6 Discovery/dock/return prompts lacked distance/eligibility checks.
  Fix: server distance checks; guests cannot claim home discoveries;
  expedition discoveries require unlock.
- H7 No server capacity. Fix: `Config.MaxPlayers = 8` enforced with a
  kick message; ocean resized for 8 islands + Verdant Reach. Experience
  max-players setting must also be set to 8 in Creator Dashboard.
- H8 `RequestState` unthrottled. Fix: rate-limited. Full-state
  broadcasts remain O(n) at n=8; accepted for now, revisit if capacity
  grows.

## Medium — fixed or accepted with reason

- M1 Per-server lock identity → per-session tokens (C3).
- M2 Invisible save failure → player warned on lock loss; aggregate
  `save_failed` analytics event; structured save reasons.
- M3 One-time rewards clamped when bag full → `Logic.canAddAll` gate
  before claiming (AUTOMATED-TESTED).
- M4 Receipt cap dropped newest → keeps newest 200 (AUTOMATED-TESTED).
  Strict idempotency beyond 200 receipts remains a documented risk;
  acceptable only while products grant permanent cosmetics. A separate
  transaction ledger is required before any consumable product.
- M5 Receipts before session load rely on Roblox retry. Accepted;
  reconciliation pass is future work before monetisation activation.
- M6 Neutral spawns could land on other islands → plain pads + server
  teleport home with retry.
- M7 Visitors stranded when owner leaves → sent home with notice.
- M8 Fly/teleport exploitation: distance checks use server-observed
  position; no movement validation. Accepted for a relaxed sandbox
  (no duplication possible); revisit if competitive systems arrive.
- M9 UI overflow on small phones → responsive UIScale by viewport.
  DEVICE-VERIFIED: no. Gamepad navigation: NOT-VERIFIED, no explicit
  selection setup yet.
- M10 Full panel rebuild per state update: accepted at current scale.
- M11 Loading overlay had no failure state → 20s guidance toast.

## Verified sound by the reviewer

Server authority for inventory/crafting/building/progression; crafting
room checks; placement local-coordinate design; removal refund;
gather/restore/mission race-freedom; visit permissions; expedition
unlock; profile sanitisation basics; commerce decision logic; no
invented product IDs; empty allowlists.

## Evidence

- AUTOMATED-TESTED: Lune suite 115/115 (`scripts/check.sh`), Luau
  compilation of every file, Rojo build. CI workflow still blocked by
  GitHub App workflows permission; `scripts/check.sh` is the
  reproducible alternative.
- NOT-VERIFIED: Studio playtest, DataStore concurrency/shutdown,
  multiplayer isolation, persistence, devices/gamepad, performance at
  capacity, real purchases. See `docs/TESTING.md` manual checklist.
