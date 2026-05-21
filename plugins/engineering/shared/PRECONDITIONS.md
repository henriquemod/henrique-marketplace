# PRECONDITIONS — canonical hspec stage preconditions

Single source of truth for the preconditions hspec stage skills assert
before starting orchestration. Skills MUST cite this file with a
one-line pointer rather than restating the preconditions inline. This
file also bundles the web-research scope disclaimer and the
working-tree-clean precondition (F-DUP-04, F-DUP-05, F-DUP-10) because
their consumer sets overlap heavily.

## Universal preconditions

Every hspec stage skill asserts the following gates before doing any
work:

- **Active task.** `.hspec/state.json` → `active_task` MUST be
  non-null. Skills with no active task abort with a pointer at
  `/engineering:hspec-new-task`.
- **Status allowlist.** `.hspec/tasks/<slug>/state.json` → `status`
  MUST be in the skill's `--expect` set. Use
  `hspec state assert --expect <s1,s2,...>` as the canonical check;
  the SDK script handles active-task resolution and emits canonical
  en-US error messages with the actionable next command.
- **Re-entry handling.** Where re-entry on the same status is legal,
  the skill SHOULD AskUserQuestion ("Continuar / Recomeçar do zero /
  Cancelar") before mutating durable artifacts.
- **Working tree clean.** Skills that produce atomic commits MUST
  confirm the working tree is clean before starting via
  `hspec tree assert-clean` (the legacy shim was deleted in phase 06,
  T-17, per decision D7). Refuse to start on dirty state; ask the
  user to stash or commit pre-existing residue first. Mixing dirty
  pre-existing state with an hspec atomic commit pollutes the audit
  trail.

## Dependency preconditions

Morpheus CLI is a hard requirement of hspec — see
`docs/adr/0001-morpheus-cli-as-hard-requirement-for-hspec.md`. Stage
skills depend on Morpheus being installed and the current repository
being initialized before any orchestration work begins.

- **Doctor gate.** Every stage skill's preamble MUST invoke
  `hspec doctor` alongside `hspec state assert` before any
  orchestration work. `hspec doctor` verifies the install (exit 30
  otherwise), runs idempotent `morpheus init` when the repo is
  registered but not bootstrapped (exit 31 on failure), and refuses to
  silently invoke `morpheus bootstrap` (exit 32 — the user runs it
  manually). The gate is standalone; it does not read
  `.hspec/state.json`.
- **Index freshness.** Skills do NOT need a pre-call `morpheus sync`
  step. Freshness is enforced inside `hspec commit run`, which runs a
  best-effort `morpheus sync` after each successful commit. Failures
  emit a single canonical warning and never alter the commit's exit
  code.
- **Scope.** This section describes a contract that Phase 03 of the
  Morpheus rollout wires into individual stage skill files. The
  document edit itself does NOT modify any `SKILL.md` — the contract
  lives here so callers can cite a single shared pointer.

## Per-stage preconditions

Stages stack additional checks on top of the universal set. Skills
list these in their own SKILL.md; this section names them so a
future reader can locate the stage-specific block.

- **`hspec-new-task`.** `active_task` MUST be null (otherwise a task
  is already in flight). Working tree clean.
- **`hspec-grill`.** Status ∈ {`initialized`, `grilling`}. If
  `initialized` with prior `decisions.json` entries, prompt for
  resume / restart / cancel.
- **`hspec-create-plan`.** Status ∈ {`grilled`, `planning`}. UI
  research gate and external research gate enforced when
  `state.json.ui.required` / `.research.required` are true.
- **`hspec-implement-plan`.** Status ∈ {`planned`, `implementing`}.
  Worktree toggle gate (`use_worktrees`) decides lane.
- **`hspec-audit`.** Status ∈ {`implemented`, `auditing`}.
- **`hspec-ship`.** Status == `audited`. PR template + sentinels
  resolved. Working tree clean.
- **`hspec-update-ticket`.** Status == `shipped`. Jira ticket
  resolvable from `state.json.jira.ticket`.
- **`hspec-pr-comments-review`.** Status == `shipped`. Working tree
  clean (atomic resolution commits per thread).
- **`hspec-open-ticket`.** Status ∈ {`grilled`, `planned`,
  `implemented`, `audited`, `shipped`}. `state.json.jira.origin ==
  null`. Working tree clean (rename via `git mv` cannot run on a
  dirty tree).
- **`hspec-nuke`.** Status ∈ early phases (initialized through
  planned). Working tree clean. Default-safe confirmation
  (`Cancelar`).
- **`hspec-archive`.** Status == `audited`.

## Web-research scope disclaimer

The `web-research` skill is the **multi-backend ad-hoc Q&A protocol**
(gemini / codex / claude-internal): web-research is ad-hoc Q&A used
opportunistically during stage orchestration to answer a single open
question with current external facts. Backend choice is user-driven
via AskUserQuestion, and the output is consumed inline by the calling
skill.

It is **NOT** the pre-plan research gate. The pre-plan gate is a
separate, structurally distinct mechanism implemented in
`hspec-create-plan/SKILL.md` (Step 1.5): it is Codex-only, runs
deterministically before planning starts, and emits a fixed schema
artifact that gates plan generation. The substantive operational
definition of web-research scope lives in
`plugins/engineering/skills/web-research/SKILL.md`; this section
exists so consumer skills (`hspec-create-plan`, `hspec-grill`,
`hspec-audit`, `hspec-research`) can cite a single shared pointer
instead of re-stating the disclaimer.

## Within-file deduplication note

The audit (F-DUP-04) flagged three skills whose SKILL.md contains
TWO near-copies of the preconditions block within the same file:
`hspec-audit/SKILL.md:8-23` vs `:36-43`,
`hspec-create-plan/SKILL.md:8-42` vs `:54-65`, and
`hspec-new-task/SKILL.md:18-32` vs `:96-101`. Wave-2 migration tasks
(T-07, T-08, T-10) collapse those near-copies to a single top-of-file
block whose body is a pointer to this shared file. The within-file
duplication is "pure dedup, no shared file needed" per the audit, but
routing through `shared/PRECONDITIONS.md` makes the canonical location
discoverable to future audits.

## Provenance

This document resolves the following findings from the
`2026-05-17-context-engineering` audit
(`docs/hspec/audits/2026-05-17-context-engineering.md`):

- **F-DUP-04** — Pre-conditions / state-transition block duplicated
  within the same SKILL.md across three skills. The shared file is
  the canonical pointer; Wave-2 tasks collapse the within-file
  duplicates.
- **F-DUP-05** — Web-research scope/boundary disclaimer restated in
  five places. Sources reconciled here:
  `web-research/SKILL.md:12-16` (canonical operational definition
  stays in web-research/SKILL.md),
  `hspec-create-plan/SKILL.md:407-415`,
  `hspec-grill/SKILL.md:336-340`,
  `hspec-audit/SKILL.md:275-279`,
  `hspec-research/SKILL.md:15-17`. Wording extracted verbatim from
  the most recent unambiguous variant.
- **F-DUP-10** — Working-tree-clean precondition repeated across four
  skills: `hspec-open-ticket/SKILL.md:32`, `hspec-nuke/SKILL.md:19`,
  `hspec-pr-comments-review/SKILL.md:43-44`,
  `hspec-ship/SKILL.md` (preflight). Bundled here rather than in
  `COMMIT-PROTOCOL.md` because working-tree-clean is a precondition
  gate, not a commit recipe; grouping it with the per-stage block
  is the natural fit. The bundling of F-DUP-04 + F-DUP-05 + F-DUP-10
  in a single shared file is recorded here so a future audit can
  untangle if needed.
