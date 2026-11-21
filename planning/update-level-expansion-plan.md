# Update level expansion goal

Historical execution record for update-level expansion. Current project scope
and support policy live in [`repository-charter.md`](repository-charter.md);
current counts come from `make update-report` (or the report command below).
The workstreams and dated snapshots in this file explain completed and
deferred work; do not treat stale counts or ordered lists as a live queue.

## Baseline

```text
inventory: 45
L0: 6
L1: 0
L2: 1
L3: 38
independent L2+: 24
dependent L2+: 15
L4: disabled
```

Always rerun `guile --no-auto-compile -L scripts/update -s
scripts/update/report.scm` for current counts.

The two hard blocks are the proprietary, user-supplied archives:
`adsk-licensing` and `moldflow-insight-thinclient`.  Other L0 entries are
explicit exemptions for precompiled or manually managed artifacts. The report
is the source of truth for current levels; the sections below record policy
decisions and historical promotion work.

## Definitions

- **L1**: detect upstream and report; never edits pins.
- **L2**: update source pin/hash and run the declared build gate.
- **L3**: update pin and dependency lock, diff native payloads, build offline,
  and run host/integration/VM smoke.
- **L4**: automatic merge.  Permanently disabled.

A package may only move up when its next level has a deterministic exit test.
"Do not promote because the build is large" is recorded as a build-gate
blocker, not hidden in a higher level.

## Workstream A: L0 to L1

### A1. agent-cat (L0 -> L1 -> L2, complete)

- [x] Add a detect-only git-commit entry for `jwiegley/agent-cat`.
- L1 is independent of the broken Haskell build: detection must not build.
- L2 was gated on dependency review, Guix build and package smoke. On
  2026-10-31, fetched and reviewed upstream main
  `e6d0cad4b9ff27d0e46aeaef522adafb7a7ee1a8`. Experimental Guix build passed
  the `ram`/`memory` compatibility point after substituting `ghc-memory`, but
  failed because Guix `ghc-crypton-x509` 1.7.7 lacks
  `ExtNameConstraints` and `GeneralSubtree`, required by the manager client.
  The Hackage manifest for `crypton-x509` 1.9.1 confirms this is a dependency
  family port, not a safe single-package replacement: it requires crypton
  >=1.1,<1.2; crypton-asn1-encoding and crypton-asn1-parse >=0.10,<0.11;
  crypton-asn1-types >=0.4.1,<0.5; and crypton-pem >=0.2.4. Guix currently
  provides crypton 1.0.4, ASN.1 encoding 0.9.6, parse 0.9.5, types 0.3.4,
  plus the old X.509 consumers. Upstream Nix carries a newer crypton/TLS/X.509
  family: crypton 1.1.2, crypton-x509 1.9.1, crypton-x509-store 1.9.0,
  crypton-x509-system 1.9.0, crypton-x509-validation 1.9.1,
  crypton-connection 0.4.6 and tls 2.3.0. Port and source-hash that compatible
  family and its ASN.1 dependencies, then rebuild reverse dependencies. The
  exact 24 Hackage archives in that compatibility slice are recorded in
  `planning/agent-cat-tls-sources.json`; each SHA-256 was checked against the
  Guix base32 source hash. Guix builds now pass for crypton 1.1.2, ASN.1
  encoding/parse 0.10.0 and types 0.4.1, crypton-pem 0.3.0, X.509 1.9.1,
  X.509 store 1.9.0 and X.509 validation 1.9.1. The validation recipe carries
  upstream's SAN-presence fix. The TLS/connection/HTTP TLS and WAI/Warp reverse
  dependencies were wired to the matching network ABI and built. The complete
  candidate package build, its build-time installed smoke, and isolated
  installed `agentic-run run hello --scripted` passed. Production is now pinned
  to `e6d0cad`; the checked-in Guix source checkout reproduces its NAR hash and
  the new git-commit prepare renderer reproduces the production pin byte for
  byte. The updater helper is covered by unit tests; the declared production
  build and installed smoke passed on 2026-10-31, producing
  `/gnu/store/w7dc5cmly9mamih1420nndwgf1m56nyl-agent-cat-0.0.0-0.e6d0cad`.

### A2. precompiled packages (L0 -> L1 detection only, policy gate)

- L1 may report upstream versions/releases without changing pins.
- L2 remains forbidden for precompiled/native-payload packages unless a
  source-build path exists and is explicitly approved.
- Do not promote these by silently treating a precompiled artifact as source.
- Exit: detection report names the upstream artifact; package remains L0 for
  update automation and manual for installation.

## Workstream B: helium L1 to L2 (complete)

Current: detector at `scripts/update/helium.py` reports helium commit,
helium-linux commit, Chromium version, Debian branch, assets and release tags.

Completed requirements for L2:

- [x] Add a component inventory with one symbol/value and one hash per origin:
  - `helium` commit;
  - `helium-linux` commit;
  - Chromium base tarball;
  - Chromium linux-x64 tarball;
  - search-engines asset;
  - onboarding asset;
  - uBlock asset;
  - esbuild asset;
  - Debian patch commit.
- [x] Add an atomic adapter that either updates every component or refuses.
- [x] Compare the old and new component matrix in the update report.
- Keep Chromium/Clang/prepared-tarball changes human-merged even after L2.
- [x] Exit: `make update-detect-helium` plus a dry-run component transaction;
  no partial pin edits. The no-network current-candidate dry-run covers all
  nine origins; tests prove incomplete transactions and Chromium prepared
  tarball changes fail without modifying `helium.scm`. Upstream tag lookup
  was intentionally disabled in this sandbox, so the report marks those
  remote versions unavailable; the transaction consumes a complete candidate
  supplied by the caller.

### Helium L2→L3 (complete)

- [x] `scripts/verify-helium.sh` completed its pinned no-substitutes build,
  including the GCC 15.2 dependency closure. The installed CLI smoke reported
  `Helium 0.19.4.1 (Chromium 155.0.8059.84)`. Manifest and `STATUS.md` record
  L3; the human-review boundary for prepared Chromium/Clang tarball changes
  remains in force.

## Workstream C: L2 to L3

L3 candidates are ordered by expected payoff and verification cost.  Each one
needs a lock adapter, an offline build, a smoke test, and a documented native
payload diff where applicable.

### C1. codex-session-patcher (done)

- [x] Pure Python source; smallest L3 candidate.
- [x] Add an explicit "no runtime dependencies" lock policy, a host smoke,
  and a test command.
- Exit: `make codex-session-patcher` plus `codex-patcher --help` smoke, no
  network at build time.  The CLI entry point is created before the smoke
  phase and the package is now L3.

### C2. qwenimage-ncnn-vulkan (done)

- [x] Keep the ncnn submodule pin explicit in `qwenimage-ncnn-pin.scm`.
- [x] Add `scripts/update/qwenimage.py`; a changed `src/ncnn` revision blocks
  `tag.scm` and `prepare.py` before any pin is applied.
- [x] Add a host smoke that runs `qwenimage-ncnn-vulkan -h` after wrapping.
- Exit: `make qwenimage` builds, smoke passes, and `run.py prepare` reproduces
  the checked-in main pin.  The package is now L3.

### C4. marimo

- Status: L3; complete. Its Python runtime/build inputs resolve through the
  pinned Guix channel; the two compatibility overrides are source-hash pinned
  in `marimo-deps.scm`. This explicit Guix-input policy is recorded in the
  manifest and tested.
- `make marimo` with `--no-substitutes --check` passed, including CLI smokes.
  Both Marimo service VM derivations passed: the main test checks
  HTTP/notebook output and state ownership; the auth test checks redirects,
  rejection and bearer-token access. `make verify-standalone` passed all 13
  checks after fixing the minimal-Bash module-presence helper.

### C5. seafile and seafile-server (complete)

- [x] Both are L3 with channel-pinned Guix native/Python inputs and a shared
  source lock that keeps client `libsearpc` 3.2.0 separate from server 3.3.0.
- [x] Client no-substitutes build/check, CLI smokes and service VM test pass.
- [x] Server no-substitutes build/check and `seaf-fsck --help` package smoke
  pass. The package is server core; Seahub/seafdav remain separate deferred
  work (see `standalone-packages-plan.md`).

### C5a. python-ms-ivy (complete)

- [x] L3 covers the shipped Z3-backed `ivy` and `ivy_check` workflows, with
  Python/Z3 dependencies resolved by the pinned Guix channel.
- [x] A no-substitutes `--check` build and the repository's IVy array fixture
  pass.
- The C++ `ivyc` backend is explicitly outside package scope because its
  upstream submodules and system toolchain are not pinned or shipped.

### C5b. Overleaf toolkit and wrapper (complete)

- [x] The toolkit's locked source tree is a copy-only package with no build or
  runtime dependency closure; `lock.strategy: none` records that boundary.
- [x] `overleaf-ctl` pins its Guix runtime inputs through the channel and
  depends on the toolkit source pin.
- [x] Both packages build without substitutes. `make verify-overleaf` checks
  help and initializes config in a temporary root without touching container
  data or invoking external images.
- Container image versions and deployment are external runtime policy and
  remain outside automatic package updates.

### C6. pi (done)

- [x] Add `scripts/lock-pi.py` and `scripts/update/pi.py`; the adapter renders
  both release assets (source and install lock) and regenerates the Node lock.
- [x] Add `pi --version` as the package smoke.
- [x] Lock regeneration reproduces the checked-in `pi-node-lock.scm` exactly.
- [x] Full package build and `pi --version` smoke pass.
- Exit: release pin + payload diff + host CLI smoke pass.  The package is L3.

### C7. strata

- Strata HIP is promoted to L3. `strata-lock.scm` pins the bundled llama.cpp
  commit/hash and both GPU architecture targets; ROCm/toolchain inputs resolve
  through the pinned channel. The no-substitutes `--check` rebuilt the complete
  HIP package, and package install runs CLI help, device help and enumeration
  smokes. This host has no AMD GPU, so enumeration correctly reports `(no GPU
  device)`; hardware inference remains an environment-level check.
- `strata-cuda` is promoted to L3-dependent. It inherits `strata-lock.scm` and
  declares CUDA 13.0.2 and GCC 14 as channel-pinned additional inputs. A full
  no-substitutes `--check` build and package CLI smokes pass. The temporary
  driver stub exists only during build-time smoke; output and runtime wrapper
  continue to require the host's `libcuda.so.1`. The repository records prior
  RTX 5060 inference validation; this machine currently has no active driver.

### C9. vimium-c (L3, completed)

- The package build does not invoke npm or consume `npm-shrinkwrap.json`; it
  runs `tsc` from channel-pinned Guix `node-typescript` and `node`. The prior
  160-archive candidate lock was unused and has been removed.
- Manifest lock policy is `guix-inputs`, names `channels.scm` and both direct
  Guix build inputs. The package's build phase compiles TypeScript and verifies
  every concrete path referenced by `manifest.json`.
- Source remains the pinned `git-fetch` checkout. A Guix `--check` build
  verifies deterministic output; the installed extension manifest reports
  version 2.12.3. This is an explicit no-npm-dependency policy, not an unlocked
  dependency set.

### C10. scoped L3 policies (complete)

- `overleaf-toolkit` and `overleaf-ctl` are L3 within their package boundary;
  container images remain external runtime policy. The wrapper smoke exposed
  and fixed the duplicated config-seed path.
- `python-ms-ivy` is L3 for its shipped Z3-backed workflow; the unshipped C++
  `ivyc` backend remains an explicit package limitation.

### C11. dependent packages whose parent is already L3

## Workstream D: dependent level accounting (per-package promotion)

All Codex components whose parent is L3 have now reached L3.

`codex-base` passed its offline locked build and package smoke. `codex-sdk` is
now L3-dependent: its npm/MCP sources have a dedicated lock, and the package
check imports the compiled `Codex` and `Thread` ESM exports. `codex-zsh` is
also L3-dependent: the source commit and patch digest are fixed, and its
no-substitutes `--check`, version smoke and external-command `EXEC_WRAPPER`
smoke pass. `codex-voice-host` now has its own no-substitutes `--check` and
framed control lifecycle smoke, without requiring audio devices.
`codex-with-audio-and-zsh` is also L3-dependent after a no-substitutes
`--check`, CLI checks, and a package-level check of both component resource
links and entrypoints. `codex-code-mode-host` is L3-dependent with the exact
Codex/V8 source locks and channel-pinned native toolchain; its installed
`--help` smoke runs as part of the full Codex integration check.
`pi-standalone` and `strata-cuda` are promoted; see their individual audit
records above.

## Level expansion status (live report, 2026-10-31)

This table lists the non-exempt entries still below their current
ceiling and the latest completed promotions. Level changes require
passing the gate below; rows marked “policy review” are not silently counted
as promotable.

### Execution checkpoints

## Workstream E: verification and commit protocol

Every slice follows the same loop:

1. Update the plan checkbox and the manifest/report if levels change.
2. Run `make update-test`, `make update-audit`, and `make verify-packaging`.
3. Build the package with `--no-substitutes` where the build budget allows.
4. Run the declared host/integration/VM smoke, or record a concrete skip.
5. Commit one package family at a time with a signed, title-only message.
6. Leave the worktree clean; never commit `/var/tmp` update workdirs.
7. If a build gate fails, stop at the lower level and record the blocker.

Commit examples:

## Ordered remediation waves

The live inventory has no non-exempt entry currently eligible to move higher.
Agent Cat is at L2 pending an L3 family-lock adapter; prior L2 candidates were
promoted to L3. L4 remains disabled by policy. Work in dependency order and
refresh the live report and `STATUS.md` with every promotion.

Already-complete policies remain in force: Vimium C uses channel-pinned Guix
inputs rather than an unused npm lock; Marimo, Strata, Seafile, Overleaf and
IVy have package-scoped L3 gates; precompiled L0 exemptions and proprietary
archives stay outside the promotion queue without a source-build path and
policy change. Their detail remains in the sections above and historical
coverage notes.

## Success metrics

```text
Hard-blocked L0:            2  (adsk-licensing, moldflow)
L1 -> L2 candidates:       none remaining (agent-cat promoted)
L2 -> L3 candidates:       none currently eligible; Agent Cat needs a family-lock adapter
Independent L3:            23 promoted; Agent Cat remains L2 pending a future family-lock adapter
Dependent L3:              15 promoted; no eligible dependent remains at L2
Dependent accounting:       explicit policy, no accidental inflation
L4:                        disabled
```

The goal is not to maximize a single number.  A level is complete only when
the next update can be prepared, verified offline, and reviewed without
hand-editing generated pins or locks.
