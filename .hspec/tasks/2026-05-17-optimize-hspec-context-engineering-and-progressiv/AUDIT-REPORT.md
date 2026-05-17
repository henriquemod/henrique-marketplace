# AUDIT-REPORT — Context engineering & progressive disclosure (2026-05-17)

## Finding schema

Every finding across axes A–E MUST follow this schema.

ID prefix conventions per axis:
- Axis A (Duplication): `F-DUP-NN`
- Axis B (Progressive disclosure): `F-PD-NN`
- Axis C (Dead weight): `F-DW-NN`
- Axis D (Cross-skill inconsistency): `F-XS-NN`
- Axis E (External reference): `F-EXT-NN`

Required fields per finding:
- **severity**: `high` | `med` | `low`
- **effort**: `S` | `M` | `L`
- **ref**: `file:line` (multiple allowed; one per line)
- **recommendation**: 1–3 sentences describing the concrete change
- **quick-win**: numeric or qualitative score derived from severity descending + effort ascending (higher severity and lower effort → higher quick-win)

Each finding is rendered as a level-3 subsection: `### <ID> — <short title>`.

## 1. Executive summary

<!-- EXEC-SUMMARY: filled by T-12 -->

## 2. Axis A — Duplication

<!-- AXIS-A-FINDINGS: merged from findings/axis-A-duplication.md by T-11 -->

## 3. Axis B — Progressive disclosure

<!-- AXIS-B-FINDINGS: merged from findings/axis-B-progressive-disclosure.md by T-11 -->

## 4. Axis C — Dead weight

<!-- AXIS-C-FINDINGS: merged from findings/axis-C-dead-weight.md by T-11 -->

## 5. Axis D — Cross-skill inconsistency

<!-- AXIS-D-FINDINGS: merged from findings/axis-D-cross-skill.md by T-11 -->

## 6. Axis E — External reference

<!-- AXIS-E-FINDINGS: merged from findings/axis-E-external.md by T-11 -->

## 7. Coverage checklist

### Skills (14)

- [ ] hspec-audit
- [ ] hspec-create-plan
- [ ] hspec-grill
- [ ] hspec-implement-plan
- [ ] hspec-new-task
- [ ] hspec-nuke
- [ ] hspec-open-ticket
- [ ] hspec-pr-comments-review
- [ ] hspec-research
- [ ] hspec-ship
- [ ] hspec-ui-research
- [ ] hspec-update-ticket
- [ ] shared
- [ ] web-research

### Critical scripts (8)

- [ ] hspec-state.sh
- [ ] commit-task.sh
- [ ] check-gates.sh
- [ ] grill_vault.py
- [ ] research-dispatch.sh
- [ ] add-decision.sh
- [ ] compute-waves.sh
- [ ] extract-plan.sh

## 8. Backlog

<!-- BACKLOG: filled by T-13 -->
