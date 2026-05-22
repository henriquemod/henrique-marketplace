# GATES — shared gate taxonomy and reusable prompt patterns

## Purpose

Every hspec skill exposes user-facing gates: moments where the agent stops, declares state, and asks the user (or itself) whether to proceed. Until now each skill invented its own gate UX — different option counts, different default-safe behavior, different terminology for "we tried, please intervene". The GSD plugin codifies the same idea in `references/gates.md` and treats it as load-bearing prose every skill links to.

This document is the hspec equivalent. It exists so that:

- Gate vocabulary is shared. When a skill says "pre-flight gate" or "escalation gate", every other skill means the same thing.
- The prompt patterns are reusable. Skills no longer hand-author multi-option menus per stage; they pick a named pattern from this file.
- Forbidden anti-patterns are written down once. Future skill authors do not re-derive (and re-violate) the same constraints.

Replace per-skill ad-hoc gate UX with the named patterns below. If a skill needs a gate not listed here, extend this file first, then point at it — do not inline a one-off variation.

## Gate taxonomy

Four gate types cover every blocking moment a hspec skill currently produces.

### Pre-flight

**Trigger condition.** The skill is invoked but the active task is not in the required state. Example: `hspec-grill` is invoked while `state.json.active_task.status` is anything other than `initialized`; `hspec-create-plan` is invoked while status is not `grilled`.

**Allowed actions.** Refuse to start. Print the actual current state, the required state, and the canonical next command that would get the task there.

**Exit transitions.** None. A pre-flight gate never advances state — it either passes silently (work continues) or aborts the invocation with a non-zero exit. Re-invocation after the user fixes state is the only recovery path.

### Revision

**Trigger condition.** The skill produced a draft artifact, ran one or more judges over it, and at least one judge raised actionable issues.

**Allowed actions.** Re-run the producer with the judge feedback folded back in, up to a hard iteration cap. Today the cap is three iterations in `hspec-create-plan`'s plan-revision loop and three rounds of debriefing judges in `hspec-audit`.

**Exit transitions.** On clean judge pass before the cap → advance state (e.g. `grilled → planned`, `implemented → audited`). On cap reached with issues still open → transition to an Escalation gate; do not silently accept the draft.

### Escalation

**Trigger condition.** An automated loop has exhausted its budget (revision cap hit, stall-detection rule fired, or external dependency unavailable) and the skill cannot resolve the situation on its own.

**Allowed actions.** Stop automated work. Surface a user-controlled prompt using one of the patterns in the next section (typically `approve-revise-abort`). Persist the partial artifacts so the user can inspect them before answering.

**Exit transitions.** Three terminal branches: user approves → advance state with the imperfect artifact; user requests revise → run exactly one more producer pass with explicit user-supplied guidance (not judge feedback); user aborts → leave state untouched, exit non-zero. The user gate is itself bounded — it does not loop back into the revision cap.

### Abort

**Trigger condition.** The user explicitly asks to destroy in-flight task state. `hspec-nuke` is the canonical instance: wipe `.hspec/tasks/<slug>/`, clear `active_task`, commit the deletion.

**Allowed actions.** Confirm with a `yes-no` gate whose default option is `No`. On confirmation, perform the destructive action atomically (single commit, no partial state) and report what was destroyed.

**Exit transitions.** On confirmation → state cleared, single dedicated commit recorded. On cancel (the default) → no filesystem or state changes at all.

## Gate Matrix

Which gates each hspec skill implements today.

| Skill | Pre-flight | Revision | Escalation | Abort |
| --- | --- | --- | --- | --- |
| `hspec-new-task` | yes (refuses if active_task already set) | no | no | no |
| `hspec-grill` | yes (requires `initialized`) | no | no | no |
| `hspec-research` | yes (requires grill complete) | no | yes (backend unavailable) | no |
| `hspec-ui-research` | yes (requires `ui.required=true`) | no | yes (visual companion stall) | no |
| `hspec-create-plan` | yes (requires `grilled`) | yes (3-iteration cap with feasibility + alignment judges) | yes (cap hit → user gate) | no |
| `hspec-implement-plan` | yes (requires `planned`) | yes (per-task verifier deviations) | yes (severity-driven) | no |
| `hspec-audit` | yes (requires `implemented`) | yes (debriefing judges) | yes (terminal user verdict) | no |
| `hspec-ship` | yes (requires `audited`) | no | yes (pre-flight check failure) | no |
| `hspec-pr-comments-review` | yes (requires `shipped`) | no | yes (per-thread user confirm) | no |
| `hspec-update-ticket` | yes (requires `shipped`) | no | no | no |
| `hspec-archive` | yes (requires audited or shipped) | no | no | yes (when user opts to abort instead) |
| `hspec-nuke` | yes (refuses past `implementing`) | no | no | yes (canonical) |
| `hspec-open-ticket` | yes (requires active task without ticket) | no | no | no |

## Reusable gate-prompt patterns

Hard constraints for every pattern below: at most four options, every option header at most twelve characters, the default-safe option explicitly marked. Skills must pick a pattern by name and present it verbatim — no per-skill rewording of option headers.

### approve-revise-abort

Three-option terminal gate. Used by Escalation gates when an automated loop has produced a best-effort artifact and the user must decide its fate.

```
Resultado da iteração N (cap atingido). Próxima ação?
  [A] Aprovar      — aceitar artefato como está
  [R] Revisar      — uma rodada adicional com guidance do usuário
  [X] Cancelar     — abortar (default-safe)
Escolha [A/R/X] (default X):
```

Default option is `Cancelar`. The pattern never offers a fourth option; if a skill thinks it needs one, it is the wrong pattern.

### yes-no

Binary gate. Used by every Abort gate (destructive paths) and by simple confirmation steps with no third reasonable answer.

```
<ação destrutiva descrita em uma frase>. Confirmar?
  [S] Sim          — executar
  [N] Não          — cancelar (default-safe)
Escolha [S/N] (default N):
```

For destructive paths the default is always `Não`. For non-destructive confirmations the default may be `Sim` only when the skill author can name the reason in one sentence.

### stale-continue

Resume-vs-restart gate. Used when a skill detects that an in-flight artifact exists but the surrounding state is stale (e.g. `RESEARCH.md` older than the current TASK.md, or a half-written PLAN.md with no judge log).

```
Encontrei artefato parcial de uma execução anterior. Como proceder?
  [C] Continuar    — reaproveitar parcial
  [R] Reiniciar    — descartar e refazer (default-safe)
  [X] Cancelar     — sair sem mudanças
Escolha [C/R/X] (default R):
```

Default-safe is `Reiniciar` because resuming stale state is the failure mode that produces silent drift.

## Stall-detection rule

If the issue count does not decrease between consecutive iterations of a revision loop, escalate early. Do not run another iteration in the hope that the same producer with the same feedback will somehow improve.

The artifacts that observe this rule today:

- `hspec-create-plan` revision loop — feasibility judge issue count plus alignment judge issue count, summed per iteration. Three iterations is the absolute cap, but the rule may escalate at iteration 2 if iteration 2's total ≥ iteration 1's total.
- `hspec-audit` debriefing judges — judge verdict count per round. Same comparison rule applies.

Escalation action: switch immediately to the `approve-revise-abort` user gate with the most recent draft attached. The skill must not consume the remaining iteration budget under stall conditions.

## Forbidden gate patterns

The following are explicitly prohibited. Any skill found doing one of these must be refactored, not justified.

- Free-form text input as the default option of a destructive gate. Default-safe means a named cancel option, not an open prompt that an accidental Enter might submit.
- More than four options in any gate. If a decision seems to need five, the gate is doing two jobs and must be split.
- Silent retry without iteration count. Every revision loop must surface its iteration index and its cap; a loop that "just keeps trying" violates the stall-detection rule by definition.

Provenance: derived from F-EXT-05 of audit at docs/hspec/audits/2026-05-17-context-engineering.md.
