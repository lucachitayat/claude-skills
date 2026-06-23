# Changelog

## 2026-06-05 (c) — verify-kit waiver mechanism + zero-placeholder crash fix

### Added
- `verify-kit.sh` honors a kit-local `.verify-waivers` (ERE per line, `#` comments; or `--waivers <path>`).
  Denylist/inline-secret hits matching a waiver render as `WAIVED` (warning) instead of `FAILED`, so a
  correctly-anonymized kit with a documented KEEP (e.g. a global SDK GUID, or "devops" in "Azure DevOps")
  reaches `0 failed`. A real leak on any non-waived line still FAILs. Each waiver must have a reason in
  AUDIT-MANIFEST.md. Matching is case-insensitive.

### Fixed
- Latent crash: the ship-mode placeholder-count line lacked `|| true`, so a starter with **zero**
  placeholders made `grep` exit 1 under `set -eo pipefail` and killed the harness with no output. Guarded.

## 2026-06-05 (b) — GROUND enforcement + brand/path anonymization

### Changed
- VERIFY (`verify-kit.sh`) now requires a fresh `GROUND-LEDGER.md` in ship mode (FAIL → SHIP-blocked) —
  recon/GROUND is structurally un-skippable; a handoff cannot waive it. Inactive in `--port`.
- SKILL.md: top-of-flow MUST-GROUND directive; FORMULATE mandates anonymizing brand/org/product names
  (purecars/obelisk/kubical/autominer/tam) and instance paths/namespaces → generic paths; VERIFY caveat
  that the denylist covers tokens only (logic/prose caught solely by GROUND).
- GROUND prompt + runbook: persist the envelope to `GROUND-LEDGER.md`; token class must capture brands +
  paths. denylist.txt: added brand + `Company.Product.*` namespace patterns.

## 2026-06-05

### Added
- Initial version: subagent-driven extraction of project-specific Claude Code skills into
  anonymized, portable vault kits (GROUND → FORMULATE → CONVERGE → VERIFY → SHIP).
- Hardened verify: positive denylist scan + GROUND↔starter surface reconciliation + inline-secret
  scan + syntax gate (resolves the precedent's `grep '{{'`-only soundness hole).
- SHIP preconditions: vault-privacy assertion before `verbatim/`, path-scoped commit.
- `references/`: runbook, denylist, porting-template, audit-manifest-template, verify-kit harness,
  subagent-prompts.
