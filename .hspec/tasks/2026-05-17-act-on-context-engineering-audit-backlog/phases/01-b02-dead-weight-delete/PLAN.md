---
plan_id: 2026-05-17-act-on-context-engineering-audit-backlog/phase-01
task_slug: 2026-05-17-act-on-context-engineering-audit-backlog
mode: multi-phase
phase: 01-b02-dead-weight-delete
generated: 2026-05-17
iteration: 1
---

# PLAN: Phase 01 — B-02 Dead-weight Delete

This phase executes the dead-weight findings F-DW-01..F-DW-18 from
`docs/hspec/audits/2026-05-17-context-engineering.md` §4, plus the dead-flag /
dead-stage callouts named in F-XS-07 and F-XS-08 from §5. Per decision D8 the
granularity is finding-level: one task per finding, each a single atomic
commit. Tasks are independent unless explicitly noted.

## Tasks

<task id="T-01">
  <name>Remove architectural-ambiguity TODO from hspec-audit/SKILL.md (F-DW-01)</name>
  <description><![CDATA[
Delete the `## Notes — known architectural ambiguity` section at
`plugins/engineering/skills/hspec-audit/SKILL.md:269-273` (and any contiguous
prose that belongs to it). It is author-to-author commentary about an
unresolved `--slug` flag question that ships in every audit-skill load. Per
F-DW-01 the section must be removed entirely; if the TODO is still live it
belongs in a backlog file, not in the live skill.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-audit/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -nE "known architectural ambiguity" plugins/engineering/skills/hspec-audit/SKILL.md` exits with status 1 (no match).
    - `grep -nE "Notes — known architectural ambiguity" plugins/engineering/skills/hspec-audit/SKILL.md` exits with status 1.
    - File line count strictly decreases (record before/after; expected delta is the removed section).
  </verification_criteria>
  <notes><![CDATA[
Audit anchor: §4 F-DW-01. Evidence cite: SKILL.md:269-273.
  ]]></notes>
</task>

<task id="T-02">
  <name>Remove Bootstrap caveat from hspec-implement-plan/SKILL.md (F-DW-02)</name>
  <description><![CDATA[
Delete the `## Bootstrap caveat` section at
`plugins/engineering/skills/hspec-implement-plan/SKILL.md:8-15`. The bootstrap
shipped; the caveat narrates archaeology no operator action depends on. Per
F-DW-02 the section must be removed; institutional memory belongs in the
originating task's DEBRIEFING.md, not in the live executor skill.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-implement-plan/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -nE "^## Bootstrap caveat" plugins/engineering/skills/hspec-implement-plan/SKILL.md` exits with status 1.
    - `grep -nE "bootstrapped by the task" plugins/engineering/skills/hspec-implement-plan/SKILL.md` exits with status 1.
    - File line count decreases by approximately 8 lines.
  </verification_criteria>
  <notes><![CDATA[
Audit anchor: §4 F-DW-02. Evidence cite: SKILL.md:8-15.
  ]]></notes>
</task>

<task id="T-03">
  <name>Remove "Reversão da decisão #6" callout from hspec-implement-plan/SKILL.md (F-DW-03)</name>
  <description><![CDATA[
Delete the callout block at
`plugins/engineering/skills/hspec-implement-plan/SKILL.md:133-138` that
narrates a reversal of an earlier decision (#6). Current behavior is documented
elsewhere; this callout only explains "why we are not doing the old thing". Per
F-DW-03 it must be removed; reversal rationale belongs in the originating
task's DEBRIEFING.md or in an ADR.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-implement-plan/SKILL.md
  </files_to_touch>
  <depends_on>T-02</depends_on>
  <verification_criteria>
    - `grep -nE "Revers(ã|a)o da decis(ã|a)o #?6" plugins/engineering/skills/hspec-implement-plan/SKILL.md` exits with status 1.
    - The callout block previously around line 133-138 (relative to the original file) is gone; final file SKILL.md still passes a markdown lint smoke read.
    - File line count strictly decreases versus the post-T-02 state.
  </verification_criteria>
  <notes><![CDATA[
Audit anchor: §4 F-DW-03. depends_on=T-02 because both edits touch the same
file and T-02 removes prose earlier in the file, shifting line numbers.
Sequential edit avoids merge conflict at apply time even though both could be
done with care in either order.
  ]]></notes>
</task>

<task id="T-04">
  <name>Remove "state oracle" defensive section from hspec-new-task/SKILL.md (F-DW-04)</name>
  <description><![CDATA[
Delete the defensive note at
`plugins/engineering/skills/hspec-new-task/SKILL.md:251-253` warning that
TASK.md has no `Status:` field. The surrounding TASK.md schema already
precludes that misconception. Per F-DW-04 remove it entirely.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-new-task/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -nE "state oracle|no Status: field|sem campo Status" plugins/engineering/skills/hspec-new-task/SKILL.md` exits with status 1.
    - File line count strictly decreases.
  </verification_criteria>
  <notes><![CDATA[
Audit anchor: §4 F-DW-04. Evidence cite: SKILL.md:251-253. Executor: confirm
the exact heading/wording before deleting — the audit summarizes ~3 lines.
  ]]></notes>
</task>

<task id="T-05">
  <name>Relocate Recovery section from hspec-nuke/SKILL.md to RECOVERY.md companion (F-DW-05)</name>
  <description><![CDATA[
Move the `Recovery` section at
`plugins/engineering/skills/hspec-nuke/SKILL.md:48-56` out of SKILL.md and into
a new companion file
`plugins/engineering/skills/hspec-nuke/RECOVERY.md`. Replace the in-skill
section with a one-line pointer referencing RECOVERY.md from the post-action
stderr message context (per audit recommendation: surfaced only on
post-destruction). The recovery content is loaded at the wrong time today
(before destruction); it should be lazy-loaded on recovery.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-nuke/SKILL.md
    - plugins/engineering/skills/hspec-nuke/RECOVERY.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `test -f plugins/engineering/skills/hspec-nuke/RECOVERY.md` exits 0 (companion exists).
    - `grep -nE "^## Recovery$" plugins/engineering/skills/hspec-nuke/SKILL.md` exits with status 1 (full section removed).
    - SKILL.md retains a single short pointer line referencing `RECOVERY.md`, verifiable via `grep -n "RECOVERY.md" plugins/engineering/skills/hspec-nuke/SKILL.md` returning exit 0 with exactly one match.
  </verification_criteria>
  <notes><![CDATA[
Audit anchor: §4 F-DW-05. This is a RELOCATE, not a delete-and-forget — net
information is preserved, only the read-time shifts.
  ]]></notes>
</task>

<task id="T-06">
  <name>Relocate Failure-semantics section from hspec-open-ticket/SKILL.md to FAILURE-RECOVERY.md (F-DW-06)</name>
  <description><![CDATA[
Move the `Failure semantics` section at
`plugins/engineering/skills/hspec-open-ticket/SKILL.md:144-147` out of SKILL.md
and into a new companion file
`plugins/engineering/skills/hspec-open-ticket/FAILURE-RECOVERY.md`. Replace the
in-skill text with a short pointer reference. Per F-DW-06 this corner-case
guidance is dead 99% of invocations and should only surface on the
corresponding non-zero exit code.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-open-ticket/SKILL.md
    - plugins/engineering/skills/hspec-open-ticket/FAILURE-RECOVERY.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `test -f plugins/engineering/skills/hspec-open-ticket/FAILURE-RECOVERY.md` exits 0.
    - `grep -nE "^## Failure semantics$|^## Falha de state-write" plugins/engineering/skills/hspec-open-ticket/SKILL.md` exits with status 1.
    - SKILL.md contains a single pointer line to `FAILURE-RECOVERY.md`, verifiable via grep returning exit 0 with one match.
  </verification_criteria>
  <notes><![CDATA[
Audit anchor: §4 F-DW-06. Sibling pattern with F-DW-10 (T-10) on
hspec-update-ticket — same companion-file naming convention.
  ]]></notes>
</task>

<task id="T-07">
  <name>Trim trigger-phrase bloat in hspec-pr-comments-review/SKILL.md frontmatter (F-DW-07)</name>
  <description><![CDATA[
Rewrite the frontmatter `description:` at
`plugins/engineering/skills/hspec-pr-comments-review/SKILL.md:3` to a single
short canonical sentence mirroring peer skills. Today it runs ~600 chars
enumerating trigger phrases (e.g. "corrigir comentários", "endereçar feedback",
"tratar reviews"). Per F-DW-07 remove the trigger-phrase bait — keep one short
canonical sentence and rely on routing logic.

Note: phase B-04 (D9) owns the full trigger-surface rewrite of every skill
frontmatter. This task does NOT pre-empt B-04. It only deletes the SEO-style
keyword stuffing; the new compact description should be a placeholder
one-liner that B-04 will later replace with the WHAT+WHEN+positive+negative
structure.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-pr-comments-review/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - The `description:` field on line 3 is under 240 characters (verify via `awk` or sed extraction).
    - `grep -nE "corrigir coment(á|a)rios|endere(ç|c)ar feedback|tratar reviews|rodar nova rodada" plugins/engineering/skills/hspec-pr-comments-review/SKILL.md` exits with status 1.
    - YAML frontmatter still parses (frontmatter block remains delimited by `---` lines and `description:` is a single string).
  </verification_criteria>
  <notes><![CDATA[
Audit anchor: §4 F-DW-07. Coordination note: B-04 (phase 5 in the multi-phase
plan) will rewrite this description again. Leaving a placeholder one-liner is
the explicit handoff. Executor: avoid investing in the perfect description —
just delete the bloat.
  ]]></notes>
</task>

<task id="T-08">
  <name>Remove restated hard rule 8 in hspec-ship/SKILL.md (F-DW-08)</name>
  <description><![CDATA[
Delete `Hard rule 8` at `plugins/engineering/skills/hspec-ship/SKILL.md:140`
which restates "Jira suggestion is non-blocking" — already encoded in Step 10
sub-step 6 at `:99-103`. Per F-DW-08 keep the step-list location as the
operational source of truth and remove the redundant hard rule. Renumber any
subsequent hard rules if applicable; otherwise just delete the line/block.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-ship/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - The hard-rules list no longer contains an item restating "Jira suggestion is non-blocking" — verifiable by reading the rules section.
    - Step 10 sub-step 6 at the original `:99-103` region is untouched (the operational source of truth is preserved).
    - `grep -c "^- " plugins/engineering/skills/hspec-ship/SKILL.md` decreases by exactly one in the hard-rules block (or block-internal item count drops by one).
  </verification_criteria>
  <notes><![CDATA[
Audit anchor: §4 F-DW-08. Executor: confirm hard-rule numbering convention
before deciding whether to renumber. The audit does not require renumbering.
  ]]></notes>
</task>

<task id="T-09">
  <name>Remove manual-invocation tolerance section from hspec-ui-research/SKILL.md (F-DW-09)</name>
  <description><![CDATA[
Delete the three-line top-level section "Tolerância a invocação manual" at
`plugins/engineering/skills/hspec-ui-research/SKILL.md:101-103`. The underlying
script (`check-gates.sh`) already no-ops gracefully on `required=false`. Per
F-DW-09 the disproportionate section weight should be removed (the audit
allows relocation into a parenthetical, but the script already handles the
case, so straight removal is the recommended path).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-ui-research/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -nE "Toler(â|a)ncia a invoca(ç|c)(ã|a)o manual" plugins/engineering/skills/hspec-ui-research/SKILL.md` exits with status 1.
    - File line count strictly decreases.
  </verification_criteria>
  <notes><![CDATA[
Audit anchor: §4 F-DW-09. Coordinates with T-15 (F-DW-15) on the same skill
file — both can run independently but executor should expect line-number drift
if T-15 lands first.
  ]]></notes>
</task>

<task id="T-10">
  <name>Relocate state-write-failure recovery section from hspec-update-ticket/SKILL.md (F-DW-10)</name>
  <description><![CDATA[
Move the "Falha de state-write após POST bem-sucedido" section at
`plugins/engineering/skills/hspec-update-ticket/SKILL.md:104-110` (Step 3.3)
out of SKILL.md and into a new companion file
`plugins/engineering/skills/hspec-update-ticket/FAILURE-RECOVERY.md`. Replace
the in-skill block with a pointer surfaced only on the corresponding error
exit. Sibling to F-DW-06.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-update-ticket/SKILL.md
    - plugins/engineering/skills/hspec-update-ticket/FAILURE-RECOVERY.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `test -f plugins/engineering/skills/hspec-update-ticket/FAILURE-RECOVERY.md` exits 0.
    - `grep -nE "Falha de state-write ap(ó|o)s POST" plugins/engineering/skills/hspec-update-ticket/SKILL.md` exits with status 1.
    - SKILL.md contains exactly one pointer reference to `FAILURE-RECOVERY.md`.
  </verification_criteria>
  <notes><![CDATA[
Audit anchor: §4 F-DW-10. Pattern mirrors T-06 (F-DW-06).
  ]]></notes>
</task>

<task id="T-11">
  <name>Remove cascade-disclaimer gloss from web-research/SKILL.md (F-DW-11)</name>
  <description><![CDATA[
Delete the "sem cascata automatica entre CLIs externas" gloss at
`plugins/engineering/skills/web-research/SKILL.md:123`. The constraint is
already encoded normatively in the failure-handling pseudocode five lines
above. Per F-DW-11 the gloss is decorative; the pseudocode stays.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/web-research/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -nE "sem cascata autom(á|a)tica entre CLIs externas" plugins/engineering/skills/web-research/SKILL.md` exits with status 1.
    - The failure-handling pseudocode block immediately above (the normative source) remains intact — confirm by reading the surrounding 10 lines after the edit.
    - File line count decreases by 1 (or by the size of the gloss block, if it spans more than one line).
  </verification_criteria>
  <notes><![CDATA[
Audit anchor: §4 F-DW-11. Same gloss pattern reportedly surfaces in
hspec-research, hspec-create-plan, hspec-grill, hspec-audit per
skills-coverage.md — those are out of scope for this task (they will be
addressed when B-03 / B-04 centralize the rule into CONTRACTS.md). Only
web-research is in scope here per the F-DW-11 site list.
  ]]></notes>
</task>

<task id="T-12">
  <name>Remove legacy worktree stages from hspec-state.sh (F-DW-12)</name>
  <description><![CDATA[
At `plugins/engineering/scripts/hspec-state.sh:134-147`, remove the legacy
WORKTREE_STAGES entries
`dispatched | executor-finished-verifier-pending | verifier-passed |
verifier-flagged-minor | verifier-flagged-major`. Also remove the comment at
`:151-153` labeling them as "legados ... permissivos para retrocompatibilidade"
and the permissive transition branches at `:164-167` that route these legacy
stages. Keep the canonical chain
`spawned → committed → rebased → merged → removed` (declared at `:32-39` and
in the residual WORKTREE_STAGES list).

Per F-DW-12 the documentation in `hspec-implement-plan/SKILL.md:232-245` and
`:301-311` that still presents the legacy chain must ALSO be purged. That doc
purge is owned by phase B-01 (it is the F-XS-01 cross-skill reconciliation,
deliberately not duplicated here). This task only deletes from
`hspec-state.sh`.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/hspec-state.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -nE "executor-finished-verifier-pending|verifier-passed|verifier-flagged-minor|verifier-flagged-major" plugins/engineering/scripts/hspec-state.sh` exits with status 1.
    - The WORKTREE_STAGES enum no longer contains `dispatched` (verify with `grep -n "dispatched" plugins/engineering/scripts/hspec-state.sh` returning exit 1).
    - `bash -n plugins/engineering/scripts/hspec-state.sh` exits 0 (syntax still parses).
    - `legal_worktree_stage_transitions spawned` still produces the canonical chain — invoke `bash -c 'source plugins/engineering/scripts/hspec-state.sh; legal_worktree_stage_transitions spawned'` and confirm output contains `committed`.
  </verification_criteria>
  <notes><![CDATA[
Audit anchor: §4 F-DW-12. CROSS-PHASE COORDINATION: F-XS-01 (B-01) finishes
the job by rewriting the hspec-implement-plan SKILL.md docs that still
reference the deleted stages. If B-01 has not landed yet when this task ships,
the canonical chain will be authoritative but the SKILL.md will temporarily
contradict it — that is acceptable for the duration of the phase ordering
B-02 → B-01 (D1).

Executor caveat: re-read the file before editing. The audit cites line ranges
`:134-147`, `:151-153`, `:164-167` but the file may have shifted. Confirm by
grepping for the legacy stage tokens first.
  ]]></notes>
</task>

<task id="T-13">
  <name>Remove pr-review stage from commit-task.sh (F-DW-13)</name>
  <description><![CDATA[
Remove the `pr-review` stage from the validator at
`plugins/engineering/scripts/commit-task.sh:148`, from the usage block at
`:50`, and from any error messages at `:151, :156`. No SKILL.md currently
invokes `commit-task.sh --stage=pr-review`; per F-DW-13 it is dead and must be
removed unless a consumer is wired up in the same PR.

CONFIRM BEFORE DELETING: grep for the literal token `pr-review` across
`plugins/engineering/skills/` and ensure no `--stage[ =]pr-review` invocation
exists. If even one consumer is found, ABORT this task and flag a scope
conflict — F-DW-13 would then be a false positive.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/commit-task.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria><![CDATA[
    - `grep -nE "pr-review" plugins/engineering/scripts/commit-task.sh` exits with status 1.
    - `grep -rnE "stage[= ]pr-review" plugins/engineering/skills/` exits with status 1 (no caller exists — pre-condition for the delete).
    - `bash -n plugins/engineering/scripts/commit-task.sh` exits 0.
    - Invoking `bash plugins/engineering/scripts/commit-task.sh --stage pr-review --subject "x" 2>&1 | head -5` produces the "stage inválido" error path (i.e. the validator now rejects it).
  ]]></verification_criteria>
  <notes><![CDATA[
Audit anchor: §4 F-DW-13. The audit-supplied recommendation requires
confirming no consumer exists; that confirmation is one of the verification
criteria. If a consumer surfaces, this task converts into a flag-and-defer
notes-only task (executor judgement).

Coordination with F-XS-07 (T-19): F-XS-07 plans to ADD a per-stage type
whitelist to commit-task.sh in B-01. That work touches the same surrounding
validator block but is additive; ordering here does not conflict because
B-02 runs first per D1.
  ]]></notes>
</task>

<task id="T-14">
  <name>Delete _emit_stub and vault_adr_path from grill_vault.py (F-DW-14)</name>
  <description><![CDATA[
Delete the `_emit_stub` helper at
`plugins/engineering/scripts/grill_vault.py:137-147` (including its dated
docstring "Real behavior … lands in P2-T-02/03/04" at `:23-25, :141`) and the
`vault_adr_path` helper at `:92-94`. No subparser routes to `_emit_stub`;
`vault_adr_path` is defined but never called — the real ADR path is built
inline at `_vault_adr_dir` + filename concat at `:535`. Per F-DW-14 remove
both; inline construction at `:535` becomes the single source.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/grill_vault.py
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -nE "^def _emit_stub|^def vault_adr_path" plugins/engineering/scripts/grill_vault.py` exits with status 1.
    - `grep -nE "P2-T-02/03/04" plugins/engineering/scripts/grill_vault.py` exits with status 1 (dated docstring gone).
    - `python3 -c "import ast; ast.parse(open('plugins/engineering/scripts/grill_vault.py').read())"` exits 0 (file parses).
    - `grep -nE "vault_adr_path" plugins/engineering/scripts/grill_vault.py` exits with status 1 (no remaining call site — they were already absent, per audit, so this confirms full purge).
    - The inline path construction at the original `:535` region (now possibly shifted) is preserved and still produces the ADR path.
  </verification_criteria>
  <notes><![CDATA[
Audit anchor: §4 F-DW-14. Executor: re-read the file before editing — Python
indentation makes precise line-range edits less forgiving than Markdown. Two
distinct deletions in one file; one commit.
  ]]></notes>
</task>

<task id="T-15">
  <name>Remove --background flag from hspec-ui-research skill call site (F-DW-15)</name>
  <description><![CDATA[
At `plugins/engineering/skills/hspec-ui-research/SKILL.md:36`, remove the
`--background` argument from the documented `research-dispatch.sh` invocation
(and reconcile any surrounding prose that explains a "background lane"). The
script's argparse at `plugins/engineering/scripts/research-dispatch.sh:82-123`
has no `--background` branch — passing it triggers the "argumento
desconhecido" abort path. Per F-DW-15 drop the flag from the skill until the
script supports it.

This is the highest-priority dead-weight finding in the executive summary
table (score 29, "quick-win 29"). It is a broken reference, not merely
unused — fixing it restores correctness, not just hygiene.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-ui-research/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -nE "\\-\\-background" plugins/engineering/skills/hspec-ui-research/SKILL.md` exits with status 1.
    - The invocation example at the original `:36` region still references `research-dispatch.sh` and parses as a runnable command (no dangling flags, no broken backslash continuations).
    - `grep -nE "background lane|lane background|modo background" plugins/engineering/skills/hspec-ui-research/SKILL.md` exits with status 1 (any surrounding prose that promised the lane is removed/reconciled).
  </verification_criteria>
  <notes><![CDATA[
Audit anchor: §4 F-DW-15. Coordinates with T-09 (F-DW-09) on the same file —
execute order-independent but expect line drift.
  ]]></notes>
</task>

<task id="T-16">
  <name>Remove --strict flag from research-dispatch.sh (F-DW-16)</name>
  <description><![CDATA[
Delete the `--strict` flag handling at
`plugins/engineering/scripts/research-dispatch.sh:77` (declaration `STRICT=0`)
and `:478-480` (conditional branch). Per F-DW-16 no surveyed consumer
(`web-research`, `hspec-research`, `hspec-ui-research`) passes `--strict`; the
flag is unreachable. If strict mode is desired in the future, reintroduce
alongside a consumer in the same change.

CONFIRM BEFORE DELETING: grep for `--strict` across `plugins/engineering/`
including skills and other scripts. If a caller exists, ABORT.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/research-dispatch.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -nE "\\-\\-strict|STRICT=" plugins/engineering/scripts/research-dispatch.sh` exits with status 1.
    - `grep -rnE "\\-\\-strict" plugins/engineering/skills/` exits with status 1 (no caller — pre-condition for the delete).
    - `bash -n plugins/engineering/scripts/research-dispatch.sh` exits 0.
  </verification_criteria>
  <notes><![CDATA[
Audit anchor: §4 F-DW-16. Co-located with T-18 (F-DW-18) on the same script
file — execute order-independent but expect line drift.
  ]]></notes>
</task>

<task id="T-17">
  <name>Remove --validate-only flag from extract-plan.sh (F-DW-17)</name>
  <description><![CDATA[
Delete the `--validate-only` flag at
`plugins/engineering/scripts/extract-plan.sh:155-158`. Per F-DW-17 the only
known consumer (`compute-waves.sh:38-50`) invokes the script for stdout JSON,
never for validation-only.

CRITICAL CAVEAT: the hspec-create-plan SKILL prompt (see e.g. the inline
prompt in `plugins/engineering/skills/hspec-create-plan/SKILL.md`) currently
instructs the planner agent to self-validate via
`extract-plan.sh --validate-only <output-path>`. If this flag is removed, the
self-validation step must be replaced with an equivalent invocation that
discards stdout (e.g. `extract-plan.sh <path> >/dev/null`) and relies on the
exit code, OR the skill prompt must be updated in the same commit.

Executor MUST resolve this before deleting: either (a) update the
hspec-create-plan SKILL.md prompt to use a non-flag validation pattern in the
SAME commit, keeping atomicity, or (b) abort and flag F-DW-17 as a false
positive (consumer exists in the planner prompt). The audit treated the
SKILL.md prompt as documentation rather than a runtime consumer — the executor
should re-verify before deciding.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/extract-plan.sh
    - plugins/engineering/skills/hspec-create-plan/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria><![CDATA[
    - `grep -nE "\\-\\-validate-only" plugins/engineering/scripts/extract-plan.sh` exits with status 1.
    - `grep -rnE "extract-plan.sh.*\\-\\-validate-only" plugins/engineering/` exits with status 1 (zero remaining call sites OR the call site has been rewritten to use exit-code-only validation).
    - `bash -n plugins/engineering/scripts/extract-plan.sh` exits 0.
    - `bash plugins/engineering/scripts/extract-plan.sh /nonexistent-plan-path 2>&1 | head -3` produces a sensible error (the non-flag path still works).
  ]]></verification_criteria>
  <notes><![CDATA[
Audit anchor: §4 F-DW-17. JUDGEMENT CALL flagged in <files_to_touch> — this
task may touch two files (script + the create-plan SKILL prompt) to keep the
delete atomic. Executor MUST confirm consumer count before proceeding;
ambiguous evidence per the planner's read of the hspec-create-plan prompt.
  ]]></notes>
</task>

<task id="T-18">
  <name>Relocate T-07 investigation comment from research-dispatch.sh (F-DW-18)</name>
  <description><![CDATA[
Delete the in-code investigation comment block at
`plugins/engineering/scripts/research-dispatch.sh:316-324` titled
`T-07 — validacao empirica de sandbox/workdir (2026-05-17)`. Relocate the
prose into the originating task's notes directory
(`.hspec/tasks/<that-task>/notes/`). Per F-DW-18 investigation prose should
not live in the runtime path of every research dispatch.

The originating task is one of the archived tasks containing T-07 — locate it
via `grep -rln "T-07.*sandbox" .hspec/tasks/`. If the originating task is
already archived, create a notes file under that task's archived path
preserving the comment content verbatim.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/research-dispatch.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -nE "T-07 — valida(ç|c)ao emp(í|i)rica de sandbox" plugins/engineering/scripts/research-dispatch.sh` exits with status 1.
    - `bash -n plugins/engineering/scripts/research-dispatch.sh` exits 0.
    - A notes file exists somewhere under `.hspec/tasks/` capturing the relocated content — verifiable via `grep -rln "T-07.*sandbox/workdir" .hspec/tasks/` returning at least one match (the originating notes file).
  </verification_criteria>
  <notes><![CDATA[
Audit anchor: §4 F-DW-18. JUDGEMENT CALL: the destination file path inside
`.hspec/tasks/<that-task>/notes/` is determined at execution time by grep —
the planner cannot pre-determine it without scanning archived tasks. Executor:
do not pollute the live runtime script; if the originating task cannot be
found, drop the prose into `docs/hspec/audits/notes/research-dispatch-T-07.md`
as a fallback rather than deleting outright.

Files_to_touch lists only the script because the destination notes file is
new and discovered at execution time. The "files touched" set will likely
grow by 1 (the new notes file) at commit time.
  ]]></notes>
</task>

<task id="T-19">
  <name>Acknowledge F-XS-07 scope overlap with F-DW-13 (dead pr-review stage)</name>
  <description><![CDATA[
F-XS-07 (§5 of the audit) recommends adding an explicit per-stage
Conventional-Commits type whitelist to `commit-task.sh`. That recommendation
is ADDITIVE work — it does not belong to phase B-02 (dead-weight delete) and
is deliberately assigned to phase B-01 (reconcile stage chain) per the
FINDINGS narrative.

The dead-weight intersection that B-02 owns inside F-XS-07 is the `pr-review`
entry in the stage list at `commit-task.sh:50, :148, :151, :156` — which is
already deleted by T-13 (F-DW-13). No further code change is required in this
phase.

This task is documentation-only: append a one-line note to the phase
debriefing (or to a `PHASE-NOTES.md` file co-located with this PLAN.md)
recording that F-XS-07's dead-stage aspect was absorbed by T-13 and the
remainder is deferred to B-01.
  ]]></description>
  <files_to_touch>
    - .hspec/tasks/2026-05-17-act-on-context-engineering-audit-backlog/phases/01-b02-dead-weight-delete/PHASE-NOTES.md
  </files_to_touch>
  <depends_on>T-13</depends_on>
  <verification_criteria>
    - `test -f .hspec/tasks/2026-05-17-act-on-context-engineering-audit-backlog/phases/01-b02-dead-weight-delete/PHASE-NOTES.md` exits 0.
    - `grep -n "F-XS-07" .hspec/tasks/2026-05-17-act-on-context-engineering-audit-backlog/phases/01-b02-dead-weight-delete/PHASE-NOTES.md` exits 0 and the note explicitly states that the dead-stage aspect was absorbed by T-13 and the additive whitelist is deferred to B-01.
  </verification_criteria>
  <notes><![CDATA[
JUDGEMENT CALL by the planner: the phase prompt explicitly lists F-XS-07 as
in-scope for B-02, but the audit's F-XS-07 recommendation is ADDITIVE
(register a type whitelist), not deletive. The only intersection with
dead-weight is the `pr-review` stage already covered by F-DW-13 / T-13. To
honor decision D8 (one task per finding) without inventing scope, this task
is a deliberate notes-only acknowledgement. If the project owner disagrees
and wants the type-whitelist work done in B-02, this task must be re-scoped
during the plan-feasibility-judge or plan-alignment-judge pass.
  ]]></notes>
</task>

<task id="T-20">
  <name>Acknowledge F-XS-08 scope overlap with F-DW-12 (legacy worktree stages)</name>
  <description><![CDATA[
F-XS-08 (§5 of the audit) recommends extending `hspec-state.sh:97-112`
(`legal_transitions`) with a parallel `post_transition_commit_required`
boolean column. That recommendation is ADDITIVE schema work — it does not
belong to phase B-02 (dead-weight delete) and is deferred to phase B-01
(reconcile stage chain) per the FINDINGS narrative.

The dead-weight intersection that B-02 owns inside F-XS-08 is the legacy
worktree stage chain in `hspec-state.sh` (already deleted by T-12 /
F-DW-12). No further code change is required in this phase.

This task is documentation-only: append a note to `PHASE-NOTES.md` (same file
authored or appended in T-19) recording that F-XS-08's dead-stage aspect was
absorbed by T-12 and the additive schema column is deferred to B-01.
  ]]></description>
  <files_to_touch>
    - .hspec/tasks/2026-05-17-act-on-context-engineering-audit-backlog/phases/01-b02-dead-weight-delete/PHASE-NOTES.md
  </files_to_touch>
  <depends_on>T-12,T-19</depends_on>
  <verification_criteria>
    - `grep -n "F-XS-08" .hspec/tasks/2026-05-17-act-on-context-engineering-audit-backlog/phases/01-b02-dead-weight-delete/PHASE-NOTES.md` exits 0 and the note explicitly states that the legacy-stage aspect was absorbed by T-12 and the `post_transition_commit_required` column is deferred to B-01.
    - PHASE-NOTES.md now contains exactly two finding-overlap notes (one for F-XS-07, one for F-XS-08), both ending with the explicit defer-to-B-01 line.
  </verification_criteria>
  <notes><![CDATA[
JUDGEMENT CALL by the planner: same rationale as T-19. The phase prompt
listed F-XS-07/08 as in-scope dead-weight callouts, but the audit's
recommendations are additive. The only dead-stage aspect is already
covered by T-12 (F-DW-12). depends_on=T-12,T-19 because T-19 creates
PHASE-NOTES.md and T-20 appends to it — sequential file mutation.
  ]]></notes>
</task>
