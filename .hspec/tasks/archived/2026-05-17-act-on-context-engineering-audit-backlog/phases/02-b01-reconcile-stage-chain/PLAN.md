---
plan_id: 2026-05-17-act-on-context-engineering-audit-backlog/phase-02
task_slug: 2026-05-17-act-on-context-engineering-audit-backlog
mode: multi-phase
phase: 02-b01-reconcile-stage-chain
generated: 2026-05-17
iteration: 1
---

# PLAN: Phase 02 — B-01 Reconcile stage chain

This phase resolves the Axis D cross-skill drift items F-XS-01..F-XS-06 from
`docs/hspec/audits/2026-05-17-context-engineering.md` §5. Granularity is
skill-affected per decision D8 (~5 tasks). F-XS-07 and F-XS-08 are handled
elsewhere (Phase 1 already removed their dead-weight intersections; the
additive register/column work lives in B-05). Phase order is locked by D1
(B-02 done; B-01 here; SDK next).

Source-of-truth references the plan-builder relies on:

- Canonical worktree stage chain — `plugins/engineering/scripts/hspec-state.sh:32-39` and `:134-147`.
- Canonical commit entry point — `plugins/engineering/scripts/commit-task.sh` (no `lib/` segment); validator stage list at `:148`, `:151`, `:156`.
- Canonical PLAN.md schema — `plugins/engineering/scripts/extract-plan.sh:71-73`.
- Canonical `find_hspec_root` — `plugins/engineering/scripts/lib/hspec_common.sh::find_hspec_root`.
- Canonical ADR section enum — `plugins/engineering/scripts/grill_vault.py:552`.
- Canonical vault env var — `plugins/engineering/scripts/grill_vault.py:127` (`SPEC_OBSIDIAN_VAULT`).

## Tasks

<task id="T-01">
  <name>Route hspec-nuke through commit-task.sh</name>
  <description><![CDATA[
F-XS-03 (partial). Rewrite the commit step in
`plugins/engineering/skills/hspec-nuke/SKILL.md:35-44` so the skill no longer
runs `git commit -m "$(cat <<'EOF' ... EOF)"` directly with the legacy
`[hspec/<slug>] nuke` subject. Replace the raw `git commit` HEREDOC with an
invocation of `plugins/engineering/scripts/commit-task.sh` using
`--stage=nuke` and a Conventional-Commits subject (e.g. `chore(hspec): nuke
<slug>`), passing the explanatory text via `--body-file=.hspec/tasks/<slug>/.commit-bodies/nuke.md`
or `--body "<inline>"`. The skill must also drop the `[hspec/<slug>]`
literal from any anti-pattern / hard-rule examples that reinforce the
legacy subject.

Because `commit-task.sh` currently rejects unknown stages
(`commit-task.sh:148-156`), this task also extends the stage allowlist in
`commit-task.sh` to include `nuke`, wires a sensible default type for that
stage in `hspec_stage_default_type` (chore), and updates the usage block at
`:46-50` and the error message at `:156` so all three surfaces agree.

Anti-patterns and Recovery sections in the SKILL must keep their semantics
(working-tree-clean precondition, single dedicated commit, no force-push)
but reference the new entry point. Do not introduce shared/ extraction —
that is B-03.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-nuke/SKILL.md
    - plugins/engineering/scripts/commit-task.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[`grep -nE 'git commit -m' plugins/engineering/skills/hspec-nuke/SKILL.md` returns no matches.]]>
    - <![CDATA[`grep -nE '\[hspec/<slug>\] nuke' plugins/engineering/skills/hspec-nuke/SKILL.md` returns no matches.]]>
    - <![CDATA[`grep -nE 'commit-task\.sh' plugins/engineering/skills/hspec-nuke/SKILL.md` shows the skill now calls `plugins/engineering/scripts/commit-task.sh` with `--stage=nuke`.]]>
    - <![CDATA[`grep -nE '\bnuke\b' plugins/engineering/scripts/commit-task.sh` shows `nuke` listed in the stage allowlist branch (around lines 148/156) and in the usage block (around line 50).]]>
    - <![CDATA[`bash plugins/engineering/scripts/commit-task.sh --stage=nuke --subject="chore(hspec): nuke probe" --body "probe" --dry-run 2>&1` (or equivalent `--help` invocation) exits without "stage desconhecido" error. If `--dry-run` is not implemented, instead assert that `bash -n plugins/engineering/scripts/commit-task.sh` parses clean and that the stage validator branch literally contains the token `nuke`.]]>
  </verification_criteria>
  <notes><![CDATA[
The stage allowlist edit in commit-task.sh is shared with T-02 and T-03 —
all three routing tasks need their stage registered. To avoid serial
dependencies on a single line, this PLAN treats each routing task as
independently committing its own stage addition. The wave dispatcher may
serialize them; if a merge conflict arises on `commit-task.sh:148-156`, the
implementer resolves by union (all three stages added). Do not pre-add the
other two stages here.
  ]]></notes>
</task>

<task id="T-02">
  <name>Route hspec-open-ticket through commit-task.sh</name>
  <description><![CDATA[
F-XS-03 (partial). Rewrite the commit step in
`plugins/engineering/skills/hspec-open-ticket/SKILL.md:117-122` so the rename
commit no longer uses a raw `git commit -m "$(cat <<'EOF' ...)"` with the
legacy `[hspec/<NEW>] rename folder to ticket key` subject. Replace with an
invocation of `plugins/engineering/scripts/commit-task.sh` using
`--stage=open-ticket` and a Conventional-Commits subject (e.g. `chore(hspec):
link ticket <TICKET> for <NEW>`); the body that previously sat inside the
HEREDOC moves to `--body "<inline>"` or `--body-file=.hspec/tasks/<NEW>/.commit-bodies/open-ticket.md`.
Remove the "Subject literal: ..." line that documents the legacy prefix.

Extend `commit-task.sh` to accept `open-ticket` in its stage allowlist
(`:148`, `:151`, `:156`), default-type table (chore is fine), and usage
block (`:46-50`). Keep the existing atomic `jq` write to `.hspec/state.json`
and the `git add .hspec/state.json` step ordered exactly as today — only
the final commit invocation changes.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-open-ticket/SKILL.md
    - plugins/engineering/scripts/commit-task.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[`grep -nE 'git commit -m' plugins/engineering/skills/hspec-open-ticket/SKILL.md` returns no matches.]]>
    - <![CDATA[`grep -nE '\[hspec/<NEW>\]' plugins/engineering/skills/hspec-open-ticket/SKILL.md` returns no matches.]]>
    - <![CDATA[`grep -nE 'commit-task\.sh' plugins/engineering/skills/hspec-open-ticket/SKILL.md` shows the skill now calls `plugins/engineering/scripts/commit-task.sh` with `--stage=open-ticket`.]]>
    - <![CDATA[`grep -nE 'open-ticket' plugins/engineering/scripts/commit-task.sh` shows `open-ticket` listed in the stage allowlist branch and in the usage block.]]>
    - <![CDATA[`bash -n plugins/engineering/scripts/commit-task.sh` parses clean.]]>
  </verification_criteria>
  <notes><![CDATA[
Shares the commit-task.sh stage allowlist edit with T-01 and T-03 — see
T-01 notes on conflict resolution.
  ]]></notes>
</task>

<task id="T-03">
  <name>Route hspec-update-ticket through commit-task.sh and fix lib/ path drift</name>
  <description><![CDATA[
F-XS-02 + F-XS-03 (partial). Two coupled fixes in
`plugins/engineering/skills/hspec-update-ticket/SKILL.md`:

(a) F-XS-02 — at `:236` and `:249`, drop the bogus `lib/` segment from the
script paths. Both `plugins/engineering/scripts/lib/commit-task.sh` and
`plugins/engineering/scripts/lib/assert-clean-tree.sh` references must be
rewritten to `plugins/engineering/scripts/commit-task.sh` and
`plugins/engineering/scripts/assert-clean-tree.sh` — the real on-disk
locations confirmed by ls.

(b) F-XS-03 — the skill already references `commit-task.sh` (so it does not
need raw-`git commit` removal), but its stage flag `--stage=update-ticket`
must remain registered in `commit-task.sh` and not regress. Verify the
stage `update-ticket` is present in the validator branch
(`commit-task.sh:148-156`) — it already is — and leave it in place; this
task only fixes the path drift in the skill body.

No other content changes: status gate (`shipped`), Jira append-only rules,
`state.jira.updates[]` idempotency contract, and the truly-final
`assert-clean-tree.sh` step are preserved verbatim.

Also bundles a small F-XS-08 alignment: this skill, like hspec-nuke and
hspec-open-ticket (T-01/T-02), commits AFTER the state mutation rather than
before. After the routing in T-01/T-02 the three ticket-related skills now
all commit through the same entry point with the same temporal order
relative to state mutation. The substantive `post_transition_commit_required`
column work for F-XS-08 stays in B-05 — flagged in notes.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-update-ticket/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[`grep -nE 'scripts/lib/commit-task\.sh' plugins/engineering/skills/hspec-update-ticket/SKILL.md` returns no matches.]]>
    - <![CDATA[`grep -nE 'scripts/lib/assert-clean-tree\.sh' plugins/engineering/skills/hspec-update-ticket/SKILL.md` returns no matches.]]>
    - <![CDATA[`grep -nE 'plugins/engineering/scripts/commit-task\.sh' plugins/engineering/skills/hspec-update-ticket/SKILL.md` returns at least one hit.]]>
    - <![CDATA[`grep -nE 'plugins/engineering/scripts/assert-clean-tree\.sh' plugins/engineering/skills/hspec-update-ticket/SKILL.md` returns at least one hit.]]>
    - <![CDATA[`test -f plugins/engineering/scripts/commit-task.sh && test -f plugins/engineering/scripts/assert-clean-tree.sh && ! test -e plugins/engineering/scripts/lib/commit-task.sh && ! test -e plugins/engineering/scripts/lib/assert-clean-tree.sh` returns 0.]]>
    - <![CDATA[`grep -nE 'update-ticket' plugins/engineering/scripts/commit-task.sh` still shows `update-ticket` listed in the stage allowlist (no regression).]]>
  </verification_criteria>
  <notes><![CDATA[
F-XS-08 substantive work (canonical `post_transition_commit_required`
column for every stage skill) is explicitly deferred to B-05 per the audit
coverage table at audit line 697. The bundle note here only observes that
the three ticket-routing tasks (T-01/T-02/T-03) coincidentally produce a
consistent commit-after-mutation order across the three affected skills.
  ]]></notes>
</task>

<task id="T-04">
  <name>Align worktree stage chain between hspec-state.sh and hspec-implement-plan</name>
  <description><![CDATA[
F-XS-01. Source of truth = `plugins/engineering/scripts/hspec-state.sh:32-39`
(canonical chain `spawned → committed → rebased → merged → removed`) and
`:134-147` (`WORKTREE_STAGES` table, including the legacy permissive
members `dispatched`, `executor-finished-verifier-pending`,
`verifier-passed`, `verifier-flagged-minor`, `verifier-flagged-major`).

Rewrite `plugins/engineering/skills/hspec-implement-plan/SKILL.md:232-245`
and `:301-311` (and any other site inside that SKILL that re-states the
chain) so the active chain documented in the SKILL matches the canonical
one. The legacy chain (`dispatched → executor-finished-verifier-pending →
verifier-passed | verifier-flagged-* → committed → merged`) must either be
removed from the operating instructions or explicitly tagged "legacy /
read-only" with a pointer to `hspec-state.sh:32-39` as the source of truth.
The wave-dispatcher behavior described later in the SKILL
(`blocked_on_rebase_conflict` handling at `:298-315`, etc.) stays unchanged
— this task only reconciles the documented stage chain, not the rebase
flow.

Do NOT delete the legacy permissive entries from `hspec-state.sh:134-170`
in this phase — the audit recommendation marks that deletion as
"optional ... once no in-flight task depends on them", and dead-weight
deletes for stage enums fall under B-02 (already shipped) or a follow-up.
This task is documentation-side only on hspec-state.sh.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-implement-plan/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[`grep -nE 'spawned[[:space:]]*(→|->)[[:space:]]*committed' plugins/engineering/skills/hspec-implement-plan/SKILL.md` returns at least one match (canonical chain documented).]]>
    - <![CDATA[`grep -nE 'dispatched[[:space:]]*(→|->)[[:space:]]*executor-finished-verifier-pending' plugins/engineering/skills/hspec-implement-plan/SKILL.md` either returns no matches OR every match sits within five lines of a comment containing the case-insensitive token `legacy` or `legado`.]]>
    - <![CDATA[`grep -nE 'hspec-state\.sh' plugins/engineering/skills/hspec-implement-plan/SKILL.md` shows at least one citation pointing at `hspec-state.sh` as the source of truth for the stage chain (file:line-style reference acceptable).]]>
    - <![CDATA[The `WORKTREE_STAGES` array in `plugins/engineering/scripts/hspec-state.sh` is unchanged — `git diff plugins/engineering/scripts/hspec-state.sh` shows no modification to lines 134-170.]]>
  </verification_criteria>
  <notes><![CDATA[
The SKILL still uses the legacy stage names inside the rebase-conflict
flow (`upsert-worktree --stage dispatched` at line ~234; `set-worktree-stage
... blocked_on_rebase_conflict` at ~307). Those are valid permissive
stages today; do not touch them in this task — only the chain narrative
(the prose that lists "dispatched → executor-finished-... → ...") needs
to be reconciled or labeled legacy.
  ]]></notes>
</task>

<task id="T-05">
  <name>Resolve remaining Axis D drift items F-XS-04 / F-XS-05 / F-XS-06</name>
  <description><![CDATA[
Three smallish drift fixes that share no overlapping files and naturally
combine into one skill-affected task per D8. If any of the three turns out
to be larger than expected during execution, the implementer is permitted
to commit them as separate atomic commits using the same `--plan-task T-05`
flag; the unit-of-reversibility stays at this task id.

(F-XS-04) `*-research` siblings disagree on gating contract and persistence
schema. Source of truth = `plugins/engineering/scripts/hspec-state.sh:54-69`
(FSM owns state.json schema) and
`plugins/engineering/scripts/check-gates.sh:42-54` (gate read contract).
  - Harmonize the comment block at `hspec-state.sh:54-69` so the `ui` block
    mirrors the `research` block fields (`status`, `ran_at`, `backend`,
    `skipped_reason`, `required`). This is a documentation/schema-comment
    change in the script header — the `check-gates.sh` reader stays as-is.
  - Update `plugins/engineering/skills/hspec-ui-research/SKILL.md` so it
    either (a) asserts the same `grilled` precondition that
    `hspec-research/SKILL.md:24-28` enforces, or (b) explicitly documents
    why it diverges (D11 already documents the divergence — preserve that
    rationale; this task makes it explicit by citing D11 or the relevant
    audit line). Add the parallel 6-field persistence block to the SKILL,
    pointing at `hspec-state.sh:54-69` as the schema oracle rather than
    re-declaring it.

(F-XS-05) PLAN.md producer/consumer schema and id-width drift. Source of
truth = `plugins/engineering/scripts/extract-plan.sh:71-73`.
  - Update `plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md`
    and the relevant section of `plugins/engineering/skills/hspec-create-plan/SKILL.md`
    so they (a) cite the `_REQUIRED_CHILDREN` tuple by name with a
    "must match `extract-plan.sh:73`" pointer, and (b) document the id
    width as `T-\d{2,}` (matching `extract-plan.sh:71`) instead of `T-NN`
    / `T-XX`.
  - Update `plugins/engineering/scripts/commit-task.sh:7` and `:47` so the
    documented `--plan-task` notation matches the regex (use `T-NN+` or
    equivalent, never `T-XX` only).

(F-XS-06) `decisions.json` producer/consumer drift.
  - Replace the inline `find_hspec_root` definition at
    `plugins/engineering/scripts/add-decision.sh:49-57` with a `source` of
    `plugins/engineering/scripts/lib/hspec_common.sh` and a call to the
    shared helper, matching how `hspec-state.sh`, `commit-task.sh`,
    `check-gates.sh`, and `research-dispatch.sh` already wire it.
  - Fix the docstring at `plugins/engineering/scripts/grill_vault.py:10-14`
    so the env var name in the prose matches the code at
    `grill_vault.py:127` (`SPEC_OBSIDIAN_VAULT`). Do NOT rename the
    variable in code — only the docstring lies.
  - Update `plugins/engineering/skills/hspec-grill/SKILL.md:198-222` so the
    ADR section enum is cited by name with a `grill_vault.py:552` pointer
    (`ADR_SECTIONS = ("Status", "Context", "Decision", "Consequences")`)
    instead of being mentioned implicitly.

Out of scope here: collapsing the `auditing|audited` branches at
`add-decision.sh:85-94` (the audit marks that as optional and it is a
dead-weight item, not drift — defer to a future cleanup if not already
absorbed by B-02). No `shared/` extraction (B-03). No `<required_reading>`
adoption (B-04). No skill body splits (B-05).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/hspec-state.sh
    - plugins/engineering/skills/hspec-ui-research/SKILL.md
    - plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md
    - plugins/engineering/skills/hspec-create-plan/SKILL.md
    - plugins/engineering/scripts/commit-task.sh
    - plugins/engineering/scripts/add-decision.sh
    - plugins/engineering/scripts/grill_vault.py
    - plugins/engineering/skills/hspec-grill/SKILL.md
  </files_to_touch>
  <depends_on>T-01,T-02,T-03</depends_on>
  <verification_criteria>
    - <![CDATA[F-XS-04 schema parity: `grep -nE '^#\s+ui\b' plugins/engineering/scripts/hspec-state.sh` followed by `grep -A 12 -nE '^#\s+ui\b' plugins/engineering/scripts/hspec-state.sh` shows the same field labels (`status`, `ran_at`, `backend`, `skipped_reason`, `required`) that appear under the `research` block.]]>
    - <![CDATA[F-XS-04 SKILL update: `grep -nE 'hspec-state\.sh' plugins/engineering/skills/hspec-ui-research/SKILL.md` returns at least one citation pointing at `hspec-state.sh:54-69` as the schema oracle for the `ui` block.]]>
    - <![CDATA[F-XS-05 PLAN-FORMAT: `grep -nE '_REQUIRED_CHILDREN' plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md` returns at least one hit and `grep -nE 'T-\\\\d\{2,\}|T-NN\+' plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md` returns at least one hit.]]>
    - <![CDATA[F-XS-05 commit-task.sh: `grep -nE 'T-XX' plugins/engineering/scripts/commit-task.sh` returns no matches (the documented notation now matches the regex).]]>
    - <![CDATA[F-XS-06 helper: `grep -nE 'source.*lib/hspec_common\.sh' plugins/engineering/scripts/add-decision.sh` returns at least one hit AND the inline `find_hspec_root() {` function definition is gone (`awk '/^find_hspec_root\(\)/,/^}/' plugins/engineering/scripts/add-decision.sh` returns empty).]]>
    - <![CDATA[F-XS-06 docstring: `grep -nE 'SPEC_OBSIDIAN_VAULT' plugins/engineering/scripts/grill_vault.py` matches both the docstring region (lines 10-14) AND the code region (line ~127); `grep -nE 'HSPEC_VAULT_ROOT' plugins/engineering/scripts/grill_vault.py` either returns no matches or only matches comments explicitly marked as historical/aliased.]]>
    - <![CDATA[F-XS-06 ADR enum: `grep -nE 'grill_vault\.py:552|ADR_SECTIONS' plugins/engineering/skills/hspec-grill/SKILL.md` returns at least one hit linking the SKILL to the Python enum.]]>
    - <![CDATA[`bash -n plugins/engineering/scripts/add-decision.sh && bash -n plugins/engineering/scripts/commit-task.sh && bash -n plugins/engineering/scripts/hspec-state.sh && python3 -c "import ast; ast.parse(open('plugins/engineering/scripts/grill_vault.py').read())"` all exit 0.]]>
  </verification_criteria>
  <notes><![CDATA[
This task is intentionally combined rather than split into three: each
sub-fix is small (one-to-three line changes), they touch disjoint files
(no merge-conflict risk), and per D8 the granularity for B-01 is
skill-affected, not finding-level. If during execution any of the three
sub-fixes balloons (e.g. the `find_hspec_root` source pulls in a chain of
helpers that need reconciling), the implementer is authorized to split
into separate atomic commits while keeping the plan-task id `T-05`.

`depends_on` cites T-01..T-03 because F-XS-05's commit-task.sh
`T-XX → T-NN+` edit touches the same usage block (`commit-task.sh:46-50`)
that T-01/T-02 modified to add the new stages. Sequencing T-05 after the
routing tasks avoids a merge conflict on the usage docstring.
  ]]></notes>
</task>
