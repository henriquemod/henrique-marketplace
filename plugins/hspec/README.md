# Engineering

Engineering-focused workflow tools for code-heavy projects.

- **[grill-with-docs](./skills/grill-with-docs/SKILL.md)** — Grilling session that stress-tests your plan against the existing domain model, sharpens terminology, and updates `CONTEXT.md` / ADRs inline as decisions crystallise.

## Dependencies

Morpheus CLI is a hard requirement of hspec — see [`docs/adr/0001-morpheus-cli-as-hard-requirement-for-hspec.md`](../../docs/adr/0001-morpheus-cli-as-hard-requirement-for-hspec.md). Install with `cargo install --path crates/morpheus`, then run `hspec doctor` to validate the install and diagnose any per-repo readiness issues.
