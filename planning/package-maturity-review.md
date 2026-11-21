# Package maturity review

Review date: 2026-11-21. Inventory and update levels are taken from
`planning/update-manifest.json` and `planning/update-exemptions.json` (31
manifest entries plus 5 explicit L0 exceptions). This is a scope and evidence
review, not a fresh rebuild of all 36 packages. “Maintained” means the item is
within the current maintained set and has the declared update/verification
path; it does not claim broad runtime validation. “Constrained” records a
known proprietary, prebuilt, hardware, or native-payload boundary. “Trial” is
kept for an item whose maintenance is real but whose ongoing user value should
be rechecked before investing in more automation.

The review covers only the current manifest and exemption entries. Revisit
package support when actual use, upstream health, or maintenance cost changes.

## Decisions

- Keep the current 31/5 manifest and exemption classification.
- Keep Agent Cat at L2. Its current updater can refresh the source commit and
  source hash and then run the package gate. Raising it to L3 would require a
  deterministic updater for a manually curated Hackage dependency family,
  compatibility handling for the related crypton/TLS/WAI/Warp packages, and a
  reliable offline regression gate. The package is a small, specialized
  framework and no recurring update demand has justified that adapter cost.
  Reconsider after a second real update or clear use demand, rather than
  automating a one-off family now.

## Onboarding check

The README shows the consumer sequence: add the authenticated channel, run
`guix pull`, install a concrete package by expression, and invoke its CLI.
On 2026-11-01 this path was exercised against the working tree in a disposable
`/tmp` Guix profile: `guix package -L "$PWD/modules" -e '(@ (under-sea
packages codex-session-patcher) codex-session-patcher)'` installed version
1.5.1, and the installed `codex-patcher --help` exited successfully. This
validates package resolution, build/install, and the entry point without
touching the user's normal profile. A sandboxed attempt could not access the
Guix daemon; rerunning locally resolved that environment boundary. A clean
`guix pull` against the remote authenticated channel was not part of this
check.
