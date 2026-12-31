# WAYFARER. — Release Checklist

Current status: IN DEVELOPMENT. Not alpha until Studio playtest passes.

## Before alpha

- [ ] Merge MVP and expansion pull requests after owner review.
- [ ] Rename repository to wayfarer (manual, GitHub Settings).
- [ ] Add CI workflow (needs workflows permission on the GitHub App).
- [ ] Studio playtest: first session, gathering, crafting, building, lighthouse, expedition, journal, missions.
- [ ] Two-client test: visits, permissions, guest help, expedition sharing.
- [ ] Persistence test on private place with API access: rejoin, concurrent session, failed load.
- [ ] Touch and gamepad pass on real devices.
- [ ] Performance pass with several islands plus expedition in one server.

## Before public release (all need owner approval)

- [ ] Experience name, description, icon, thumbnails that accurately represent gameplay.
- [ ] Content rating questionnaire and age release path chosen in Creator Dashboard.
- [ ] Identity verification, 2FA and any publishing fee confirmed at release time.
- [ ] Private servers configured and priced, if approved.
- [ ] Premium catalogue approved, products created, receipt flow purchase-tested.
- [ ] Moderation and reporting review, privacy settings.
- [ ] Support and incident procedure (OPERATIONS.md) rehearsed.
- [ ] Rollback plan: previous place version identified.

## Never without explicit approval

Publishing publicly, activating monetisation, spending Robux or money, paid campaigns, deleting historical branches or player data.


## Audit evidence (31 Dec 2026)

- Independent audit: docs/AUDIT.md. Critical/high code findings fixed;
  Studio, device, multiplayer and persistence evidence still FAIL
  (not yet performed), so release-candidate status is FAIL.
- Automated checks: scripts/check.sh, 115/115 Lune tests, Luau compile,
  Rojo build. CI in GitHub: BLOCKED (workflows permission).
