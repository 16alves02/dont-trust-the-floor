# WAYFARER. — Operations

## Environments

- Development: Rojo serve into a Studio Baseplate place. No DataStore writes unless API access is enabled on a private test place.
- Test: private published experience, separate DataStore name if schema changes incompatibly.
- Production: does not exist yet. Creating it needs owner approval.

## Data safety

Profile schema is versioned; incompatible changes need a new DataStore name and a migration plan, never an in-place wipe. Session locking prevents concurrent overwrites. Failed loads never overwrite stored data.

## Incidents

- Data loss report: stop writes first (disable the place or revert version), identify affected profiles, restore from DataStore version history where available, communicate honestly.
- Exploit duplication: patch server validation, add a regression test, consider balance remediation only with owner approval.
- Commerce failure: receipts return NotProcessedYet and Roblox retries; never grant manually without verifying the receipt in Creator Dashboard.

## Analytics — PLANNED

Aggregate, privacy-conscious only: onboarding completion, lighthouse stage completion, expedition participation, building activity, return visits. No unnecessary personal data. Use Roblox-provided analytics where available.

## Content cadence — PROPOSED

Small, sustainable updates: one region or system at a time (Shattershoal, Emberfall, The Deep are planned, not built), seasonal cosmetics earnable in game, premium bundles fixed-content only.
