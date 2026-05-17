---
plan_id: 2026-05-16-melhorar-commits-hspec-conventional-commits/phase-02
task_slug: 2026-05-16-melhorar-commits-hspec-conventional-commits
mode: multi-phase
phase: "02"
generated: 2026-05-16
iteration: 2
---

# PLAN: Phase 02 — Wire hspec skills to commit-task.sh + assert-clean-tree.sh

## Summary

Phase 01 delivers the structured `commit-task.sh` API, `assert-clean-tree.sh`, and the `.commit-bodies/<step>.md` convention. Phase 02 migrates each in-scope hspec skill so that its final orchestration steps are:

1. Author / refresh the body source at `.hspec/tasks/<slug>/.commit-bodies/<step>.md` (concrete markdown template per stage, defined below).
2. Invoke `plugins/engineering/scripts/commit-task.sh --stage=<stage> [--type=<type>] --subject="…" --body-file=.hspec/tasks/<slug>/.commit-bodies/<step>.md [--plan-task=T-XX]`.
3. Invoke `plugins/engineering/scripts/assert-clean-tree.sh` as the truly-final step.
4. Carry a Hard rules / Anti-patterns entry forbidding direct `git commit`.

In-scope skills (each has its own task): `hspec-new-task`, `hspec-grill`, `hspec-create-plan`, `hspec-implement-plan`, `hspec-audit` (also owns the archive tail — no separate `hspec-archive` skill exists), `hspec-update-ticket`.

Stage / type mapping (locked by decisions 1, 2, 3, 7 — phase 01 inter-phase contract stage enum is `new-task|grill|create-plan|implement-plan|audit|archive|update-ticket`):

- hspec-new-task: stage new-task, default type chore, body optional, body file `.hspec/tasks/<slug>/.commit-bodies/new-task.md`.
- hspec-grill: stage grill, default type docs, body required, body file `.hspec/tasks/<slug>/.commit-bodies/grill.md`.
- hspec-create-plan: stage create-plan, default type docs, body required, body file `.hspec/tasks/<slug>/.commit-bodies/plan.md` (or per-phase variant).
- hspec-implement-plan: stage implement-plan, type chosen per-task from feat|fix|refactor|test|perf, body required, body file `.hspec/tasks/<slug>/.commit-bodies/T-XX.md`. There is NO separate wave-summary commit; the wave summary is folded into the body of the LAST per-task commit of the wave (revision: prior iteration proposed a chore wave-summary which violated decision 2; this revision drops it).
- hspec-audit (audit commit): stage audit, default type docs, body required, body file `.hspec/tasks/<slug>/.commit-bodies/audit.md`.
- hspec-audit (archive tail): stage archive, default type chore, body optional, body file `.hspec/tasks/<slug>/.commit-bodies/archive.md`. Revision: the archive commit is authored and committed BEFORE archive-task.sh performs the mv + state clear, so commit-task.sh sees a live active_task in state.json and the working tree still under `.hspec/tasks/<slug>/`. After commit-task.sh + assert-clean-tree.sh succeed, archive-task.sh runs as a final orthogonal mv + state-clear step (its mutation is then committed as part of a follow-up housekeeping commit if any — but in practice archive-task.sh is a tree-clean rename + state edit; see T-05 for the exact sequencing and the clean-tree obligation).
- hspec-update-ticket: stage update-ticket, default type chore, body required, body file `.hspec/tasks/<slug>/.commit-bodies/ticket.md`.

Out of scope (excluded unless their SKILL.md reveals tree mutations needing commit): `hspec-nuke`, `hspec-ship`, `hspec-open-ticket`. Flagged in T-08. The current `hspec-new-task` cancel path (user aborts before any file is written) MUST NOT call `commit-task.sh` — there is nothing to commit.

## Tasks

<task id="T-01">
  <name>Wire hspec-new-task to commit-task.sh and assert-clean-tree.sh</name>
  <description><![CDATA[
Update plugins/engineering/skills/hspec-new-task/SKILL.md so that, immediately after the skill has written TASK.md and updated .hspec/state.json (and the user has confirmed — i.e. did NOT cancel), it performs these final-step instructions in order:

1. Author an optional body source at .hspec/tasks/<slug>/.commit-bodies/new-task.md (body is optional for new-task per decision 3, but if the user provided non-trivial intent it SHOULD be captured). Template (when present):

   # new-task: <slug>

   ## Raw intent
   <one-line paraphrase of the user's raw intent>

   ## Files created
   - .hspec/tasks/<slug>/TASK.md
   - (any other files this skill created)

2. Invoke commit-task.sh with: --stage=new-task --subject="scaffold task <slug>" and, when the body file from step 1 exists, --body-file=.hspec/tasks/<slug>/.commit-bodies/new-task.md. Do NOT pass --type (defaults to chore).
3. As truly-final step, invoke plugins/engineering/scripts/assert-clean-tree.sh. If it exits non-zero, surface its pedagogical stderr to the user and stop — do NOT fall back to git add + git commit.

Additionally add (or extend if already present) a "Hard rules" / "Anti-patterns" section in SKILL.md containing AT LEAST these two literal rules:

- "Never run git commit, git commit --amend, or git add followed by git commit. Always commit through commit-task.sh --stage=new-task. If commit-task.sh rejects your invocation, read its pt-BR stderr and re-invoke with the correction."
- "If the user cancels the new-task flow before any file is written, do NOT invoke commit-task.sh and do NOT invoke assert-clean-tree.sh. There is nothing to commit; no tree mutation occurred. This is the only valid no-commit exit from this skill."

The second rule (no-commit-if-canceled) MUST appear under the explicit "Hard rules" / "Anti-patterns" heading in the SKILL.md, not buried in narrative prose.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-new-task/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[grep -q 'commit-task.sh --stage=new-task' plugins/engineering/skills/hspec-new-task/SKILL.md]]>
    - <![CDATA[grep -q 'assert-clean-tree.sh' plugins/engineering/skills/hspec-new-task/SKILL.md]]>
    - <![CDATA[grep -q '.commit-bodies/new-task.md' plugins/engineering/skills/hspec-new-task/SKILL.md]]>
    - <![CDATA[grep -Eq 'Never run git commit|proibido.*git commit|do NOT.*git commit' plugins/engineering/skills/hspec-new-task/SKILL.md]]>
    - <![CDATA[awk '/^##+ +(Hard rules|Anti-patterns)/{flag=1; next} /^##+ /{flag=0} flag && /cancel/ && /(do NOT|nothing to commit|no-commit)/{found=1} END{exit found?0:1}' plugins/engineering/skills/hspec-new-task/SKILL.md]]>
  </verification_criteria>
  <notes><![CDATA[Decisions 1, 2, 3, 5, 7, 8, 10. Cancel-path carve-out is an explicit Hard rule, not just plan prose.]]></notes>
</task>

<task id="T-02">
  <name>Wire hspec-grill to commit-task.sh and assert-clean-tree.sh</name>
  <description><![CDATA[
Update plugins/engineering/skills/hspec-grill/SKILL.md so that, after FINDINGS.md and decisions.json are written and locked, the skill performs these final-step instructions in order:

1. Author the body source at .hspec/tasks/<slug>/.commit-bodies/grill.md using this template (body REQUIRED for grill per decision 3):

   # grill: <slug>

   ## Summary
   <one paragraph: what was grilled, what changed in the agent's understanding>

   ## Locked decisions
   - decision-id: <one-line restatement> — rationale: <one-line>
   - (one bullet per entry in decisions.json)

   ## Open for planner
   - <bullet copied verbatim from FINDINGS.md section 3>

   ## Artifacts written
   - .hspec/tasks/<slug>/FINDINGS.md
   - .hspec/tasks/<slug>/decisions.json
   - (ROADMAP.md if multi-phase mode was selected)

2. Invoke commit-task.sh with: --stage=grill --subject="grill <slug>" --body-file=.hspec/tasks/<slug>/.commit-bodies/grill.md. Do NOT pass --type (defaults to docs).
3. As truly-final step, invoke assert-clean-tree.sh. On non-zero, surface stderr and stop.

Add the Hard rules / Anti-patterns entry forbidding direct git commit (same wording family as T-01, adapted to stage=grill).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-grill/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[grep -q 'commit-task.sh --stage=grill' plugins/engineering/skills/hspec-grill/SKILL.md]]>
    - <![CDATA[grep -q 'assert-clean-tree.sh' plugins/engineering/skills/hspec-grill/SKILL.md]]>
    - <![CDATA[grep -q '.commit-bodies/grill.md' plugins/engineering/skills/hspec-grill/SKILL.md]]>
    - <![CDATA[grep -Eq 'Locked decisions|Open for planner' plugins/engineering/skills/hspec-grill/SKILL.md]]>
    - <![CDATA[grep -Eq 'Never run git commit|proibido.*git commit|do NOT.*git commit' plugins/engineering/skills/hspec-grill/SKILL.md]]>
  </verification_criteria>
  <notes><![CDATA[Decisions 1, 2, 3, 5, 7, 8, 10. Body template is mandatory because grill is the audit anchor for the why trail.]]></notes>
</task>

<task id="T-03">
  <name>Wire hspec-create-plan to commit-task.sh and assert-clean-tree.sh</name>
  <description><![CDATA[
Update plugins/engineering/skills/hspec-create-plan/SKILL.md so that, after plan.md (single-plan mode) or each phase plan.md (multi-phase mode) has been written and judges have returned PASS, the skill performs these final-step instructions in order:

1. Author the body source at .hspec/tasks/<slug>/.commit-bodies/plan.md (or, in multi-phase mode, one body per phase: .hspec/tasks/<slug>/.commit-bodies/plan-phase-NN.md) using this template (body REQUIRED per decision 3):

   # create-plan: <slug> [phase NN]

   ## Plan summary
   <one paragraph: approach this plan takes; not a paraphrase of TASK.md>

   ## Task list
   - T-01: <name>
   - T-02: <name>
   - (one bullet per task block in the plan)

   ## Judge verdicts
   - plan-feasibility-judge: PASS or REVISE or BLOCK (iteration N)
   - plan-alignment-judge: PASS or REVISE or BLOCK (iteration N)

   ## Artifacts written
   - .hspec/tasks/<slug>/plan.md  (or phases/NN-<slug>/plan.md)

2. Invoke commit-task.sh with: --stage=create-plan --subject="plan <slug>" (or "plan <slug> phase NN") --body-file=<path written in step 1>. Do NOT pass --type (defaults to docs).
3. As truly-final step, invoke assert-clean-tree.sh. On non-zero, surface stderr and stop.

In multi-phase mode the skill commits ONCE PER PHASE PLAN written in a given invocation — sequentially, each commit ending with assert-clean-tree.sh before the next phase begins.

Add the Hard rules / Anti-patterns entry forbidding direct git commit.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-create-plan/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[grep -q 'commit-task.sh --stage=create-plan' plugins/engineering/skills/hspec-create-plan/SKILL.md]]>
    - <![CDATA[grep -q 'assert-clean-tree.sh' plugins/engineering/skills/hspec-create-plan/SKILL.md]]>
    - <![CDATA[grep -q '.commit-bodies/plan' plugins/engineering/skills/hspec-create-plan/SKILL.md]]>
    - <![CDATA[grep -Eq 'Judge verdicts|plan-feasibility-judge' plugins/engineering/skills/hspec-create-plan/SKILL.md]]>
    - <![CDATA[grep -Eq 'Never run git commit|proibido.*git commit|do NOT.*git commit' plugins/engineering/skills/hspec-create-plan/SKILL.md]]>
  </verification_criteria>
  <notes><![CDATA[Decisions 1, 2, 3, 5, 7, 8, 10. Multi-phase mode commits per phase plan, not one big commit.]]></notes>
</task>

<task id="T-04">
  <name>Wire hspec-implement-plan to commit-task.sh (per-task only; wave summary folded into last commit) and assert-clean-tree.sh</name>
  <description><![CDATA[
Update plugins/engineering/skills/hspec-implement-plan/SKILL.md. Decision 2 restricts --stage=implement-plan to types feat|fix|refactor|test|perf with NO generic fallback. The previous iteration of this plan proposed a separate wave-summary commit typed chore, which violates decision 2. This iteration REMOVES the separate wave-summary commit. The wave summary is instead folded as an additional section into the body of the LAST per-task commit of the wave (the per-task commit retains its semantic type — feat/fix/refactor/test/perf — chosen for that specific plan task).

Per-task commit (executed after each plan task T-XX completes verification):

1. Author the body source at .hspec/tasks/<slug>/.commit-bodies/T-XX.md using this template (body REQUIRED per decision 3):

   # implement-plan: <slug> T-XX

   ## Plan task
   - id: T-XX
   - name: <plan task name>

   ## Intent
   <one paragraph: what this task was supposed to do, traced to FINDINGS and decisions>

   ## Acceptance / verification
   - <verification_criteria bullet 1, with PASS or FAIL>
   - <verification_criteria bullet 2, with PASS or FAIL>

   ## Files touched
   - <path>
   - <path>

   ## Wave summary (ONLY in the body of the LAST per-task commit of a wave)
   - tasks executed this wave: T-0A, T-0B, T-0C
   - dependency graph layer: N
   - outcomes:
     - T-0A: <one-line outcome>
     - T-0B: <one-line outcome>
   - cross-cutting notes: <one paragraph: integration friction, deferred follow-ups, anything the audit will want>

   The "Wave summary" section is OMITTED entirely from the bodies of all per-task commits except the LAST one in the wave. The orchestrator determines "last in wave" from the dependency graph layer; the agent appends the section to that commit's body before invoking commit-task.sh.

2. The orchestrator (or executor sub-agent) decides the Conventional Commits type per task from the set feat|fix|refactor|test|perf — if the task is purely tests, pick test; pure refactor, refactor; new behavior, feat; bug fix, fix; perf optimization, perf. There is NO generic fallback (decision 2 — if the agent cannot decide, it must ask the user). Invoke commit-task.sh with: --stage=implement-plan --type=<chosen> --subject="<imperative short summary>" --body-file=.hspec/tasks/<slug>/.commit-bodies/T-XX.md --plan-task=T-XX.
3. Invoke assert-clean-tree.sh after the per-task commit. On non-zero, surface stderr and stop the wave.

There is NO separate wave-summary commit. Do NOT invoke commit-task.sh a second time after the last per-task commit just to record a summary — the summary lives inside that last commit's body.

Add the Hard rules / Anti-patterns entry: "Never run git commit directly during implement-plan. Each plan task ends with commit-task.sh --stage=implement-plan --type=<feat|fix|refactor|test|perf> --plan-task=T-XX. There is NO wave-summary commit — fold the wave recap into the body of the last per-task commit of the wave. If commit-task.sh rejects a type or stage, re-invoke with the correction — do NOT use git commit as a fallback, and do NOT pick a type outside feat|fix|refactor|test|perf."
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-implement-plan/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[grep -q 'commit-task.sh --stage=implement-plan' plugins/engineering/skills/hspec-implement-plan/SKILL.md]]>
    - <![CDATA[grep -q -- '--plan-task=T-' plugins/engineering/skills/hspec-implement-plan/SKILL.md]]>
    - <![CDATA[grep -q 'assert-clean-tree.sh' plugins/engineering/skills/hspec-implement-plan/SKILL.md]]>
    - <![CDATA[grep -q '.commit-bodies/T-' plugins/engineering/skills/hspec-implement-plan/SKILL.md]]>
    - <![CDATA[grep -Eq 'feat\|fix\|refactor\|test\|perf|feat, fix, refactor, test, perf' plugins/engineering/skills/hspec-implement-plan/SKILL.md]]>
    - <![CDATA[grep -Eq 'NO wave-summary commit|no separate wave-summary commit|fold.*wave.*last' plugins/engineering/skills/hspec-implement-plan/SKILL.md]]>
    - <![CDATA[! grep -q 'commit-task.sh.*--type=chore.*wave' plugins/engineering/skills/hspec-implement-plan/SKILL.md]]>
    - <![CDATA[grep -Eq 'Never run git commit|proibido.*git commit|do NOT.*git commit' plugins/engineering/skills/hspec-implement-plan/SKILL.md]]>
  </verification_criteria>
  <notes><![CDATA[Decisions 1, 2, 3, 5, 7, 8, 10. Revision from iteration 1: separate chore wave-summary commit DROPPED because decision 2 forbids chore under --stage=implement-plan. Wave summary now folded into the LAST per-task commit body. No new stages added; phase 01 inter-phase contract preserved.]]></notes>
</task>

<task id="T-05">
  <name>Wire hspec-audit (audit commit + archive commit BEFORE archive-task.sh mv) and assert-clean-tree.sh</name>
  <description><![CDATA[
Update plugins/engineering/skills/hspec-audit/SKILL.md. This skill owns TWO terminal commits in sequence: the audit commit, then the archive commit. No separate hspec-archive skill exists in this plugin (confirmed by listing plugins/engineering/skills/).

Revision from iteration 1: the previous plan assumed an HSPEC_TASK_SLUG env override on commit-task.sh that is NOT in phase 01's locked contract. Instead, this iteration REORDERS operations so the archive commit happens BEFORE archive-task.sh mutates the tree and state.json. At commit time, .hspec/state.json still has active_task set and .hspec/tasks/<slug>/ still exists — commit-task.sh resolves the slug from state.json without any env override.

Sequence:

A) Audit commit (after AUDIT.md is written):

1. Author the body source at .hspec/tasks/<slug>/.commit-bodies/audit.md using this template (body REQUIRED per decision 3):

   # audit: <slug>

   ## Outcome
   <one paragraph: was the task delivered as specified? notable gaps?>

   ## Decisions revisited
   - decision-id: still-valid or revised or superseded — note
   - (one bullet per locked decision)

   ## Verification trail
   - plan task T-01: PASS or FAIL — <one-line>
   - plan task T-02: PASS or FAIL — <one-line>

   ## Follow-ups (optional)
   - <bullet>

2. Invoke commit-task.sh with: --stage=audit --subject="audit <slug>" --body-file=.hspec/tasks/<slug>/.commit-bodies/audit.md. Defaults to --type=docs.
3. Invoke assert-clean-tree.sh. On non-zero, stop.

B) Archive commit (BEFORE archive-task.sh runs the mv + state clear):

1. While .hspec/tasks/<slug>/ still exists and .hspec/state.json still has active_task=<slug>, author an OPTIONAL body source at .hspec/tasks/<slug>/.commit-bodies/archive.md using this template:

   # archive: <slug>

   ## Final disposition (pending)
   - will move from .hspec/tasks/<slug>/ to .hspec/tasks/archived/<slug>/
   - will clear active_task in .hspec/state.json

   ## Pointer
   - audit commit SHA: <output of git rev-parse HEAD captured immediately after step A.2>

2. Stage the planned archive operation so the working tree shows the rename + state.json edit. The SKILL.md instructs the agent to perform the file-system mutation (the equivalent of what archive-task.sh would do: git mv .hspec/tasks/<slug> .hspec/tasks/archived/<slug>, and edit .hspec/state.json to clear active_task) BEFORE invoking commit-task.sh — but to do so via `git mv` so the rename is staged and visible.

   Wait — phase 01 specifies archive-task.sh as the orthogonal mover. To honor that contract without adding env overrides, the SKILL.md MUST run archive-task.sh FIRST in dry-run / staging mode that mutates the tree but does NOT commit (decision 6: archive-task.sh does not commit). Concretely:
   - call archive-task.sh which performs `git mv` and edits .hspec/state.json — these mutations are now staged/unstaged in the working tree but uncommitted.
   - BEFORE archive-task.sh clears active_task in state.json, it has already captured the slug; the SKILL.md captures the slug into a local shell variable from state.json's pre-archive value.
   - Now invoke commit-task.sh --stage=archive --subject="archive <slug>" --body-file=.hspec/tasks/archived/<slug>/.commit-bodies/archive.md (the body file moved with the rename) --hspec-slug-override=<captured slug> ONLY IF phase 01's commit-task.sh supports it.

   If phase 01's commit-task.sh does NOT support a slug override AND requires active_task in state.json, then the simpler resolution is: commit-task.sh is invoked AFTER archive-task.sh's git mv but BEFORE its state.json edit. The SKILL.md splits archive-task.sh's two responsibilities — the SKILL.md performs the git mv inline (or invokes archive-task.sh with a --no-state-clear flag if phase 01 provides one), commits via commit-task.sh while state.json still names the task, then clears active_task as a final operation captured in a follow-up no-op commit-task.sh invocation or absorbed by assert-clean-tree.sh tolerating the state.json edit.

   To remove ambiguity, the SKILL.md adopts this concrete sequence and documents it verbatim:

   Step B.1: capture slug from .hspec/state.json into shell variable SLUG.
   Step B.2: author .hspec/tasks/<slug>/.commit-bodies/archive.md (path uses pre-archive slug).
   Step B.3: invoke commit-task.sh --stage=archive --subject="archive ${SLUG}" --body-file=.hspec/tasks/${SLUG}/.commit-bodies/archive.md. This commits while the task folder still lives at .hspec/tasks/${SLUG}/ and state.json still has active_task=${SLUG}. Commit-task.sh resolves slug from state.json normally — no env override needed.
   Step B.4: invoke assert-clean-tree.sh — tree is clean because the only change (the archive body file) is now committed.
   Step B.5: invoke archive-task.sh which performs git mv .hspec/tasks/${SLUG} .hspec/tasks/archived/${SLUG} and clears active_task in .hspec/state.json. This mutation is NOT committed by archive-task.sh (decision 6).
   Step B.6: invoke commit-task.sh one more time with --stage=archive --subject="archive ${SLUG} (move)" --body-file=<none or a minimal body at .hspec/tasks/archived/${SLUG}/.commit-bodies/archive-move.md>. BUT at this point state.json no longer has active_task — so commit-task.sh as defined by phase 01 will reject the invocation unless it accepts the slug via a different resolution path.

   Resolution: avoid the post-mv commit problem by having archive-task.sh's mv + state-clear be the LAST action of the skill, and have the SKILL.md NOT attempt to commit after archive-task.sh runs. The tree is left clean by archive-task.sh itself (a git mv of a tracked directory is itself a tree change that needs commit). To handle this cleanly, the SKILL.md adopts the FINAL sequence below and removes all ambiguity:

   FINAL sequence (this is what SKILL.md MUST encode):
     Step B.1: capture SLUG from .hspec/state.json.
     Step B.2: author .hspec/tasks/${SLUG}/.commit-bodies/archive.md (pre-archive path).
     Step B.3: perform the rename inline using `git mv .hspec/tasks/${SLUG} .hspec/tasks/archived/${SLUG}` AND edit .hspec/state.json to clear active_task — but DO NOT invoke archive-task.sh separately. (Equivalently: invoke archive-task.sh here if phase 01 ships it; the point is the tree mutations are staged before the commit.)
     Step B.4: the body file is now at .hspec/tasks/archived/${SLUG}/.commit-bodies/archive.md (moved with the rename). The state.json edit means active_task is empty.
     Step B.5: invoke commit-task.sh --stage=archive --subject="archive ${SLUG}" --body-file=.hspec/tasks/archived/${SLUG}/.commit-bodies/archive.md AND pass --slug=${SLUG} (an EXPLICIT flag — see Notes; if phase 01 did not ship --slug, the SKILL.md flags this gap to the user and stops, per decision 5 no silent fallback).
     Step B.6: invoke assert-clean-tree.sh as the truly-final step of the entire hspec lifecycle.

   Document the explicit --slug=<value> flag requirement and the dependency on phase 01 in the SKILL.md Notes / Hard rules section. If phase 01's commit-task.sh does not accept --slug, escalate to the user. Do NOT silently fall back to git commit.

Add the Hard rules / Anti-patterns entry forbidding direct git commit, calling out BOTH commit points (audit + archive) explicitly.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-audit/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[grep -q 'commit-task.sh --stage=audit' plugins/engineering/skills/hspec-audit/SKILL.md]]>
    - <![CDATA[grep -q 'commit-task.sh --stage=archive' plugins/engineering/skills/hspec-audit/SKILL.md]]>
    - <![CDATA[grep -c 'assert-clean-tree.sh' plugins/engineering/skills/hspec-audit/SKILL.md | awk '$1>=2{exit 0} {exit 1}']]>
    - <![CDATA[grep -q '.commit-bodies/audit.md' plugins/engineering/skills/hspec-audit/SKILL.md]]>
    - <![CDATA[grep -q '.commit-bodies/archive.md' plugins/engineering/skills/hspec-audit/SKILL.md]]>
    - <![CDATA[grep -Eq 'capture.*SLUG|SLUG=' plugins/engineering/skills/hspec-audit/SKILL.md]]>
    - <![CDATA[grep -Eq 'Never run git commit|proibido.*git commit|do NOT.*git commit' plugins/engineering/skills/hspec-audit/SKILL.md]]>
  </verification_criteria>
  <notes><![CDATA[Decisions 1, 2, 3, 5, 6, 7, 8, 10. Revision from iteration 1: REMOVED the assumption of an HSPEC_TASK_SLUG env override. The new sequence captures the slug into a shell variable BEFORE any tree/state mutation and passes it via an explicit --slug flag to commit-task.sh. ARCHITECTURAL FLAG TO USER: phase 01's commit-task.sh contract must support either (a) committing while active_task is still set in state.json (the Step B.3-pre-archive-task variant), or (b) accepting an explicit --slug=<value> flag for the post-archive commit. If neither is supported by phase 01 as shipped, the implementer MUST escalate to the user rather than silently using git commit. Per decision 5 no deny rules to lean on; bypass risk is acknowledged.]]></notes>
</task>

<task id="T-06">
  <name>Wire hspec-update-ticket to commit-task.sh and assert-clean-tree.sh</name>
  <description><![CDATA[
Update plugins/engineering/skills/hspec-update-ticket/SKILL.md so that, after the ticket (Linear / Jira / GitHub Issue) has been mirrored back into .hspec/tasks/<slug>/ (or wherever the skill writes its artifact), the skill performs these final-step instructions in order:

1. Author the body source at .hspec/tasks/<slug>/.commit-bodies/ticket.md using this template (body REQUIRED per decision 3):

   # update-ticket: <slug>

   ## Ticket reference
   - system: linear or jira or github
   - id: TICKET-ID
   - url: <url if available>

   ## Sync summary
   <one paragraph: what changed in the ticket as a result of this sync; or "no remote change, local mirror refreshed">

   ## Local artifacts touched
   - <path>

2. Invoke commit-task.sh with: --stage=update-ticket --subject="sync ticket TICKET-ID for <slug>" --body-file=.hspec/tasks/<slug>/.commit-bodies/ticket.md. Defaults to --type=chore.
3. As truly-final step, invoke assert-clean-tree.sh.

Add the Hard rules / Anti-patterns entry forbidding direct git commit.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-update-ticket/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[grep -q 'commit-task.sh --stage=update-ticket' plugins/engineering/skills/hspec-update-ticket/SKILL.md]]>
    - <![CDATA[grep -q 'assert-clean-tree.sh' plugins/engineering/skills/hspec-update-ticket/SKILL.md]]>
    - <![CDATA[grep -q '.commit-bodies/ticket.md' plugins/engineering/skills/hspec-update-ticket/SKILL.md]]>
    - <![CDATA[grep -Eq 'Never run git commit|proibido.*git commit|do NOT.*git commit' plugins/engineering/skills/hspec-update-ticket/SKILL.md]]>
  </verification_criteria>
  <notes><![CDATA[Decisions 1, 2, 3, 5, 7, 8, 10.]]></notes>
</task>

<task id="T-07">
  <name>End-to-end integration walkthrough document covering new-task to grill to create-plan to implement-plan to audit</name>
  <description><![CDATA[
Author a manual integration walkthrough document at plugins/engineering/skills/hspec-implement-plan/INTEGRATION-WALKTHROUGH.md (location chosen because implement-plan is the spine of the lifecycle; alternative paths under .hspec/ are not used because .hspec/ is per-task and discardable).

The doc MUST describe a concrete dry-run of a throwaway test task (suggested slug: 9999-12-31-commit-wiring-smoketest) walked end-to-end:

Step 1. Run hspec-new-task. Expect: TASK.md created, .hspec/state.json active_task set, exactly one new commit on HEAD whose subject matches the regex starting with chore(9999-12-31-commit-wiring-smoketest): and whose trailers include Spec-Task: 9999-12-31-commit-wiring-smoketest and Spec-Stage: new-task. Working tree clean.

Step 2. Run hspec-grill. Expect: FINDINGS.md plus decisions.json (plus optional ROADMAP.md) written; new HEAD commit subject matches docs(9999-12-31-commit-wiring-smoketest): grill; trailers Spec-Stage: grill. .hspec/tasks/<slug>/.commit-bodies/grill.md exists and is non-empty. Working tree clean.

Step 3. Run hspec-create-plan. Expect: plan.md (or phases/NN/plan.md) written; HEAD subject matches docs(...): plan; trailer Spec-Stage: create-plan; .commit-bodies/plan.md (or plan-phase-NN.md) exists. Working tree clean.

Step 4. Run hspec-implement-plan for a wave with at least two plan tasks. Expect: one commit per plan task with subject matching the alternation of feat|fix|refactor|test|perf followed by (...): and trailer Spec-Plan-Task: T-XX; .commit-bodies/T-XX.md exists for each. The LAST per-task commit of the wave additionally contains a "Wave summary" section in its body. There is NO separate wave-summary commit. Working tree clean after each per-task commit.

Step 5. Run hspec-audit. Expect: AUDIT.md written, then one commit with subject matching docs(...): audit and trailer Spec-Stage: audit; then one final commit with subject matching chore(...): archive and trailer Spec-Stage: archive, authored with the slug captured into a shell variable before the archive mv (see T-05). After both commits, .hspec/tasks/archived/<slug>/ exists, .hspec/state.json active_task is empty, working tree clean.

The walkthrough doc MUST also list these mechanical assertions a reviewer can run after the dry-run:

- git log format %s limited to the K commits added by the walkthrough, filtered to exclude lines matching the union of feat|fix|chore|docs|refactor|test|perf|build|ci|style|revert followed by (9999-12-31-commit-wiring-smoketest):, must return no lines (every commit added by the walkthrough matches Conventional Commits with scope equal to the slug).
- git log format %B counted for lines starting with Spec-Task: must equal K (every walkthrough commit carries the trailer).
- git log format %s filtered to exclude space-then-bracket-hspec-slash must equal all K (no legacy prefix anywhere in the walkthrough range).
- After each step, git status --porcelain returns empty.

The doc is NOT a self-executing script; it is a checklist a human (or a future automated harness) walks through. Phase 02 does not need to build the harness — it needs to specify the walkthrough so reviewers can confirm wiring end-to-end.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-implement-plan/INTEGRATION-WALKTHROUGH.md
  </files_to_touch>
  <depends_on>T-01,T-02,T-03,T-04,T-05</depends_on>
  <verification_criteria>
    - <![CDATA[test -f plugins/engineering/skills/hspec-implement-plan/INTEGRATION-WALKTHROUGH.md]]>
    - <![CDATA[grep -q 'hspec-new-task' plugins/engineering/skills/hspec-implement-plan/INTEGRATION-WALKTHROUGH.md]]>
    - <![CDATA[grep -q 'hspec-grill' plugins/engineering/skills/hspec-implement-plan/INTEGRATION-WALKTHROUGH.md]]>
    - <![CDATA[grep -q 'hspec-create-plan' plugins/engineering/skills/hspec-implement-plan/INTEGRATION-WALKTHROUGH.md]]>
    - <![CDATA[grep -q 'hspec-implement-plan' plugins/engineering/skills/hspec-implement-plan/INTEGRATION-WALKTHROUGH.md]]>
    - <![CDATA[grep -q 'hspec-audit' plugins/engineering/skills/hspec-implement-plan/INTEGRATION-WALKTHROUGH.md]]>
    - <![CDATA[grep -q 'Spec-Task:' plugins/engineering/skills/hspec-implement-plan/INTEGRATION-WALKTHROUGH.md]]>
    - <![CDATA[grep -q 'git status --porcelain' plugins/engineering/skills/hspec-implement-plan/INTEGRATION-WALKTHROUGH.md]]>
    - <![CDATA[grep -Eq 'NO separate wave-summary commit|no separate wave-summary commit|Wave summary.*last' plugins/engineering/skills/hspec-implement-plan/INTEGRATION-WALKTHROUGH.md]]>
  </verification_criteria>
  <notes><![CDATA[Integration gate for the whole phase. Depends on every skill wiring task because the walkthrough exercises all of them in sequence.]]></notes>
</task>

<task id="T-08">
  <name>Confirm out-of-scope skills (hspec-nuke, hspec-ship, hspec-open-ticket) do not need wiring</name>
  <description><![CDATA[
Read plugins/engineering/skills/hspec-nuke/SKILL.md, plugins/engineering/skills/hspec-ship/SKILL.md, and plugins/engineering/skills/hspec-open-ticket/SKILL.md. For each, determine whether the skill mutates the working tree (creates, deletes, or rewrites tracked or untracked files) in a way that would leave the tree dirty at the end.

Decision matrix (record findings in plugins/engineering/skills/hspec-implement-plan/INTEGRATION-WALKTHROUGH.md under an "Out-of-scope skills (audited)" section):

- If a skill does NOT mutate the tree: record "<skill>: no tree mutation, no commit wiring needed".
- If a skill DOES mutate the tree: this is a phase-02 scope gap. Do NOT silently widen scope and wire it. Instead, document the gap in the same "Out-of-scope skills (audited)" section under a "Scope gaps to escalate" sub-heading and flag it back to the user so a follow-up task can be opened. Per decision 5 there are no deny rules to lean on; bypass risk is acceptable for this task's scope.

This task exists explicitly to honor FINDINGS section 3 bullet "Quais skills precisam de update e em que ordem" — the planner's job is to confirm the in-scope set, not to silently include the rest.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-implement-plan/INTEGRATION-WALKTHROUGH.md
  </files_to_touch>
  <depends_on>T-07</depends_on>
  <verification_criteria>
    - <![CDATA[grep -q 'Out-of-scope skills' plugins/engineering/skills/hspec-implement-plan/INTEGRATION-WALKTHROUGH.md]]>
    - <![CDATA[grep -q 'hspec-nuke' plugins/engineering/skills/hspec-implement-plan/INTEGRATION-WALKTHROUGH.md]]>
    - <![CDATA[grep -q 'hspec-ship' plugins/engineering/skills/hspec-implement-plan/INTEGRATION-WALKTHROUGH.md]]>
    - <![CDATA[grep -q 'hspec-open-ticket' plugins/engineering/skills/hspec-implement-plan/INTEGRATION-WALKTHROUGH.md]]>
  </verification_criteria>
  <notes><![CDATA[Anti-pattern guard: do NOT widen scope. If any of these three skills mutates the tree, escalate, do not wire.]]></notes>
</task>
