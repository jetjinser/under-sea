# Update coverage expansion plan

Historical coverage-expansion record. Current project scope and support
policy live in [`repository-charter.md`](repository-charter.md); the live
manifest report is authoritative for current counts. The promotion record is
[`update-level-expansion-plan.md`](update-level-expansion-plan.md).

This plan continues `planning/independent-coverage-plan.md` after the
independent/dependent split, git-fetch and git-tag adapters, and qwenimage
submodule gating.  The objective is to move more real upstream sources under
the update facility without inflating coverage with wrappers or derived
packages.

## Current state

Snapshot refreshed 2026-11-01 from the update report. Re-run the report for
current values; this document is a historical execution record, not a second
live inventory.

```text
inventory: 45
L0: 6
L1: 0
L2: 1
L3: 38
independent L2+: 24
dependent L2+: 15
```

## Policy

## Wave 1: git-fetch pin correctness (done)

## Wave 3: Helium atomic source transaction (complete)

Helium is assembled from multiple origins, not one source archive:

- `imputnet/helium` commit;
- `imputnet/helium-linux` commit;
- Chromium base and linux-x64 tarballs;
- nonfree search engines, onboarding, uBlock and esbuild assets;
- Debian patch branch.

Do not pretend this is a single git pin.

1. Add a manifest inventory with a value and base32 hash for all nine origins.
2. The `helium` adapter validates the complete candidate and writes the one
   Scheme source file atomically, or refuses it without partial edits.
3. Compare old/new component values and hashes in the dry-run report.
4. Never auto-merge Chromium prepared-tarball changes; Clang remains pinned to
   the human-reviewed channel.

Exit: `scripts/update/helium.py` reports all nine exact values and hashes. A
full current-candidate dry run lists all nine unchanged origins, and tests
prove a partial candidate or Chromium tarball change is rejected before any
pin is written. `make update-helium CANDIDATE=... APPLY=1` applies one complete
candidate transaction.

## Wave 5: verification and publication

For every promoted package:

- `make update-audit`;
- Python and Scheme update tests;
- package build with `--no-substitutes`;
- host smoke or explicit skip reason;
- `make verify-ci` where the build budget allows;
- signed title-only commit, one package family per commit.

## Historical target

The following target belongs to the original coverage-expansion wave; it is
not the current live baseline. Use the update-level plan for current goals.

```text
L0: 7
L1: 6–8
independent L2+: 22–24
dependent L2+: 10–12
L4: disabled
```

## Historical next steps

This list is retained as history; current work is ordered in
`update-level-expansion-plan.md`.