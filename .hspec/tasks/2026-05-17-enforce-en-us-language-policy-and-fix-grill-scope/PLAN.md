---
plan_id: 2026-05-17-enforce-en-us-language-policy-and-fix-grill-scope
task_slug: 2026-05-17-enforce-en-us-language-policy-and-fix-grill-scope
mode: single-phase
generated: 2026-05-17
iteration: 1
---

# PLAN: Enforce en-US language policy and fix grill Scope-population bug

This plan implements the two bundled changes locked by the grill: (1) author a single
canonical `LANGUAGE-POLICY.md` in `plugins/engineering/` plus short pointer references
from every consuming `SKILL.md` and `*-FORMAT.md`, sweep pt-BR-stderr prose in
hspec skills to match decision #3, and (2) teach `hspec-grill` to rewrite the two
placeholder lines in `TASK.md` to a literal pointer line, adding a new
`## Scope (resolved)` section to `FINDINGS-FORMAT.md`.

All decisions in `decisions.json` are LOCKED. No mechanical enforcement is added
(decision #5). No retroactive rewrite of archived artifacts (decision #4).

## Tasks

<task id="T-01">
  <name>Enumerate target SKILL.md and *-FORMAT.md files under plugins/engineering/skills/</name>
  <description><![CDATA[
FINDINGS section 4 (Open for planner) explicitly defers file discovery to the
planner. Produce the canonical, deduplicated list of files that will receive the
`LANGUAGE-POLICY.md` pointer line, by running:

    find plugins/engineering/skills -type f \( -name 'SKILL.md' -o -name '*-FORMAT.md' \) | sort

Write the resulting list to `.hspec/tasks/2026-05-17-enforce-en-us-language-policy-and-fix-grill-scope/.scratch/policy-pointer-targets.txt`
(create the `.scratch/` dir if needed). This file is the load-bearing input for
T-03 and T-04; both later tasks read from it instead of re-running discovery.
The list must include every `SKILL.md` under every `hspec-*` directory plus
`shared/` and `web-research/`, and every `*-FORMAT.md` sibling under those
directories.
  ]]></description>
  <files_to_touch>
    - .hspec/tasks/2026-05-17-enforce-en-us-language-policy-and-fix-grill-scope/.scratch/policy-pointer-targets.txt
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria><![CDATA[
- `test -s .hspec/tasks/2026-05-17-enforce-en-us-language-policy-and-fix-grill-scope/.scratch/policy-pointer-targets.txt` returns 0.
- The file contains at least one entry per skill directory listed by `ls plugins/engineering/skills/`.
- Every line is a path under `plugins/engineering/skills/` ending in either `SKILL.md` or `-FORMAT.md`.
  ]]></verification_criteria>
</task>

<task id="T-02">
  <name>Author plugins/engineering/LANGUAGE-POLICY.md (canonical doc)</name>
  <description><![CDATA[
Create `plugins/engineering/LANGUAGE-POLICY.md` as the single canonical policy
document (decision #1). Authored in en-US, including a short self-referential
note at the top stating that the doc itself is en-US per its own matrix
(resolves the FINDINGS section 4 open item about self-reference).

Required structure (mirrors the established `*-FORMAT.md` shape — see siblings
`DECISIONS-FORMAT.md`, `CONTEXT-FORMAT.md`, `ADR-FORMAT.md` for tone/length):

1. `# Language Policy` heading and a one-paragraph purpose statement.
2. `## Matrix` — a markdown table with two columns (Artifact / Language) that
   transcribes decision #8 verbatim into rows. en-US rows: SKILL.md files,
   *-FORMAT.md docs, all scripts (code AND stderr), commit subjects,
   .commit-bodies/*.md, TASK.md, FINDINGS.md, PLAN.md, RESEARCH.md,
   UI-RESEARCH.md, AUDIT.md, decisions.json, CONTEXT.md, ADRs, judge verdict
   JSON prose fields (notes/reason), state.json structural keys and enums.
   pt-BR rows: DEBRIEFING.md, PR title and body, Jira ticket interactions,
   agent-user chat turns, AskUserQuestion prompt text, state.json free-text
   fields whose canonical source is pt-BR (e.g. `jira.summary`).
3. `## Exceptions` — restate the pt-BR exception list with one-sentence
   rationale per row (cites decision #2 for AskUserQuestion, decision #3
   noting stderr is en-US with agent-side translation).
4. `## Enforcement` — prose-only, no mechanical validators (decision #5);
   future mechanical enforcement is explicitly out-of-scope for this task.
5. `## Retroactivity` — policy applies from this task forward only (decision #4).

Style reference: keep terse, declarative, no examples longer than one line.
The "Forbidden in the commit subject and body" block in `hspec-grill/SKILL.md`
is the style precedent (FINDINGS section 5).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/LANGUAGE-POLICY.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria><![CDATA[
- `test -f plugins/engineering/LANGUAGE-POLICY.md` returns 0.
- `grep -q '^## Matrix' plugins/engineering/LANGUAGE-POLICY.md`.
- `grep -q '^## Exceptions' plugins/engineering/LANGUAGE-POLICY.md`.
- `grep -q '^## Enforcement' plugins/engineering/LANGUAGE-POLICY.md`.
- `grep -q '^## Retroactivity' plugins/engineering/LANGUAGE-POLICY.md`.
- `grep -qi 'AskUserQuestion' plugins/engineering/LANGUAGE-POLICY.md` (pt-BR exception present).
- `grep -qi 'DEBRIEFING' plugins/engineering/LANGUAGE-POLICY.md` (pt-BR exception present).
- Manual inspection: every artifact named in decision #8 appears in the Matrix table.
- Manual inspection: doc is authored in en-US (no pt-BR prose).
  ]]></verification_criteria>
</task>

<task id="T-03">
  <name>Decide pointer-line phrasing and placement, document choice</name>
  <description><![CDATA[
FINDINGS section 4 explicitly defers two choices to the planner: (a) the
literal phrasing of the pointer line, and (b) where in each `SKILL.md` /
`*-FORMAT.md` it lands. Lock both choices uniformly:

Canonical phrasing (single line, blockquote, near top of file, immediately
after the H1 heading and any one-line subtitle):

    > **Language:** Durable artifacts in this skill are authored in en-US per [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md). pt-BR exceptions are listed there.

Path-depth note: the relative path is `../../LANGUAGE-POLICY.md` for files at
`plugins/engineering/skills/<skill-dir>/<file>.md`. T-04 must adjust the link
if any target file lives at a different depth (the enumeration in T-01
confirms all targets are at this two-level depth).

Placement rule: insert as the first non-empty line after the H1 (and after a
one-line subtitle if present), separated by a blank line above and below.
No other section header is added; no `## Language` section.

Record both the phrasing and placement rule in a short note inside
`.hspec/tasks/2026-05-17-enforce-en-us-language-policy-and-fix-grill-scope/.scratch/pointer-spec.md`
so T-04 has a single source for the literal text to insert.
  ]]></description>
  <files_to_touch>
    - .hspec/tasks/2026-05-17-enforce-en-us-language-policy-and-fix-grill-scope/.scratch/pointer-spec.md
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria><![CDATA[
- `test -f .hspec/tasks/2026-05-17-enforce-en-us-language-policy-and-fix-grill-scope/.scratch/pointer-spec.md` returns 0.
- File contains the exact pointer-line string starting with `> **Language:**`.
- File contains the placement rule (after H1, before first section).
  ]]></verification_criteria>
</task>

<task id="T-04">
  <name>Insert pointer line into every enumerated SKILL.md and *-FORMAT.md</name>
  <description><![CDATA[
For each path listed in `.scratch/policy-pointer-targets.txt` (T-01), insert
the canonical pointer line from `.scratch/pointer-spec.md` (T-03) using the
Edit tool.

Insertion contract for each file:
- Find the first H1 line (begins with `# `).
- Insert exactly one blank line + the pointer line + one blank line
  immediately after the H1 (or after a one-line italicized subtitle if
  present, e.g. `*Loaded by: ...*`).
- Do not edit any other content. Do not duplicate the matrix.
- If a pointer line already exists in the file (idempotency check via
  `grep -q 'LANGUAGE-POLICY.md'` on the file), skip that file.

Note: `LANGUAGE-POLICY.md` itself does NOT need the pointer line — it carries
its own self-reference per T-02. Skip it if it appears in the enumeration
(it should not, since it lives at `plugins/engineering/` not under `skills/`).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-grill/SKILL.md
    - plugins/engineering/skills/hspec-grill/FINDINGS-FORMAT.md
    - plugins/engineering/skills/hspec-grill/DECISIONS-FORMAT.md
    - plugins/engineering/skills/hspec-grill/CONTEXT-FORMAT.md
    - plugins/engineering/skills/hspec-grill/ADR-FORMAT.md
    - plugins/engineering/skills/hspec-new-task/SKILL.md
    - plugins/engineering/skills/hspec-audit/SKILL.md
    - plugins/engineering/skills/hspec-create-plan/SKILL.md
    - plugins/engineering/skills/hspec-implement-plan/SKILL.md
    - plugins/engineering/skills/hspec-nuke/SKILL.md
    - plugins/engineering/skills/hspec-open-ticket/SKILL.md
    - plugins/engineering/skills/hspec-pr-comments-review/SKILL.md
    - plugins/engineering/skills/hspec-research/SKILL.md
    - plugins/engineering/skills/hspec-ship/SKILL.md
    - plugins/engineering/skills/hspec-ui-research/SKILL.md
    - plugins/engineering/skills/hspec-update-ticket/SKILL.md
    - plugins/engineering/skills/shared/SKILL.md
    - plugins/engineering/skills/web-research/SKILL.md
  </files_to_touch>
  <depends_on>T-01,T-02,T-03</depends_on>
  <verification_criteria><![CDATA[
- For every path in `.scratch/policy-pointer-targets.txt`: `grep -q 'LANGUAGE-POLICY.md' <path>` returns 0.
- For every such path: `grep -c 'Language:' <path>` returns exactly 1 (no duplicates).
- Running the discovery command from T-01 again and piping through `xargs grep -L 'LANGUAGE-POLICY.md'` returns empty (no file missing the pointer).
- `git diff --stat plugins/engineering/skills/` shows only additions (no deletions of existing content) except for the prose sweep handled in T-05.
  ]]></verification_criteria>
  <notes><![CDATA[
The `<files_to_touch>` list above is the grill-time best estimate; the
authoritative source is the T-01 output. If T-01 reveals additional files
(e.g. nested SKILL.md under `shared/`), add them. If a directory has no
SKILL.md, drop it from the list — do not create placeholders.
  ]]></notes>
</task>

<task id="T-05">
  <name>Sweep hspec-* SKILL.md prose contradicting decision #3 (en-US stderr)</name>
  <description><![CDATA[
Decision #3 makes script stderr en-US and reframes the agent's job as
"translate/relay stderr to the user in pt-BR via chat". Existing skill prose
contradicts this. FINDINGS sections 2 and 5 cite three concrete sites in
`plugins/engineering/skills/hspec-grill/SKILL.md` (originally at lines 20,
101, 307 at grill time — line numbers may have shifted after T-04 insertion;
locate by content, not by line number).

Required sweep:
1. In `hspec-grill/SKILL.md`, locate every passage that asserts or implies
   "stderr is pt-BR" or "propagate the script's stderr to the user as-is"
   (use `grep -n -i stderr` and inspect every hit). Rewrite each to: stderr
   is authored in en-US; the agent translates/relays to the user in pt-BR
   via chat when surfacing. Cite `LANGUAGE-POLICY.md` once per rewritten
   passage where it reads naturally.
2. Apply the same sweep to sibling `hspec-*/SKILL.md` files. Use
   `grep -rn -i stderr plugins/engineering/skills/` and inspect each hit;
   rewrite any that assert pt-BR stderr or "propagate as-is" semantics.
3. Also grep for "canonical pt-BR error messages" and similar phrasings
   (`grep -rn -i pt-BR plugins/engineering/skills/`) and update any that
   contradict decision #8's matrix.

Do NOT modify scripts themselves in this task (decision #5: prose-only
enforcement). Script stderr translation is out-of-scope here — only the
skill prose that DESCRIBES stderr is rewritten.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-grill/SKILL.md
    - plugins/engineering/skills/hspec-new-task/SKILL.md
    - plugins/engineering/skills/hspec-create-plan/SKILL.md
    - plugins/engineering/skills/hspec-implement-plan/SKILL.md
    - plugins/engineering/skills/hspec-audit/SKILL.md
    - plugins/engineering/skills/hspec-ship/SKILL.md
    - plugins/engineering/skills/hspec-open-ticket/SKILL.md
    - plugins/engineering/skills/hspec-update-ticket/SKILL.md
  </files_to_touch>
  <depends_on>T-02,T-04</depends_on>
  <verification_criteria><![CDATA[
- `grep -rn -i 'propagate.*stderr.*as-is' plugins/engineering/skills/` returns no matches.
- `grep -rn -i 'stderr.*pt-BR' plugins/engineering/skills/` returns no matches.
- `grep -rn -i 'pt-BR.*stderr' plugins/engineering/skills/` returns no matches.
- `grep -rn -i 'canonical pt-BR error' plugins/engineering/skills/` returns no matches.
- For each rewritten passage in `hspec-grill/SKILL.md`: manual inspection confirms the new prose says stderr is en-US and the agent translates when relaying.
- `git diff plugins/engineering/skills/hspec-grill/SKILL.md` shows the three originally-flagged sites (around former lines 20, 101, 307) are updated.
  ]]></verification_criteria>
</task>

<task id="T-06">
  <name>Add Scope (resolved) section to hspec-grill/FINDINGS-FORMAT.md</name>
  <description><![CDATA[
Decision #6: FINDINGS-FORMAT.md gains a mandatory `## Scope (resolved)`
section with In / Out sub-headings, placed immediately after the narrative
thread section and before the next existing section.

Edit `plugins/engineering/skills/hspec-grill/FINDINGS-FORMAT.md` to:
1. Add the new section header `## 2. Scope (resolved)` (renumber subsequent
   sections if FINDINGS-FORMAT.md uses numeric prefixes; otherwise use
   `## Scope (resolved)` without numbering — match the existing convention
   in the file).
2. Under it, document two required sub-headings: `**In:**` (bulleted list of
   what the planner will deliver) and `**Out:**` (bulleted list of what is
   explicitly deferred).
3. State that this section is the canonical post-grill scope and that
   `TASK.md` Scope In/Out point here via the literal pointer line
   `_Resolved in FINDINGS.md §Scope._` (decision #7).
4. Make the section mandatory: list it among the required sections at the
   top of the format doc if the format doc enumerates required sections.

The current `FINDINGS.md` for this task already exhibits the target shape
(see its `## 2. Scope (resolved)` section) and is the dogfood reference.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-grill/FINDINGS-FORMAT.md
  </files_to_touch>
  <depends_on>T-04</depends_on>
  <verification_criteria><![CDATA[
- `grep -q 'Scope (resolved)' plugins/engineering/skills/hspec-grill/FINDINGS-FORMAT.md`.
- `grep -q 'In:' plugins/engineering/skills/hspec-grill/FINDINGS-FORMAT.md`.
- `grep -q 'Out:' plugins/engineering/skills/hspec-grill/FINDINGS-FORMAT.md`.
- `grep -q 'Resolved in FINDINGS.md' plugins/engineering/skills/hspec-grill/FINDINGS-FORMAT.md` (cross-reference to TASK.md pointer).
- Manual inspection: the new section sits between narrative-thread and the next existing section.
  ]]></verification_criteria>
</task>

<task id="T-07">
  <name>Update hspec-grill/SKILL.md closing checklist with two TASK.md Edits</name>
  <description><![CDATA[
Decision #7: the grill performs two literal Edits on the task's `TASK.md`
file immediately after `FINDINGS.md` is written and before the
`transition --to grilled` call.

Edit `plugins/engineering/skills/hspec-grill/SKILL.md`:

1. Locate the "When to conclude" subsection and the Step 4 enumeration
   (FINDINGS section 5 entry points). Add a new explicit step between
   "write FINDINGS.md" and "transition to grilled" that instructs the agent
   to perform two literal Edit-tool invocations:

   - Replace the line `- *A definir durante o grill.*` under `**In:**`
     with `- _Resolved in FINDINGS.md §Scope._`.
   - Replace the line `- *A definir durante o grill.*` under `**Out:**`
     with `- _Resolved in FINDINGS.md §Scope._`.

2. State explicitly: this is two literal Edits, no new script, no
   `grill_vault.py` subcommand. Cite decisions #6 and #7 by number.

3. State that the rewritten pointer line is en-US (per the policy, and
   matches the locked literal in decision #6).

Constraint: no new script, no `grill_vault.py` subcommand. The change is
prose-only in SKILL.md.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-grill/SKILL.md
  </files_to_touch>
  <depends_on>T-04,T-05</depends_on>
  <verification_criteria><![CDATA[
- `grep -q 'Resolved in FINDINGS.md' plugins/engineering/skills/hspec-grill/SKILL.md`.
- `grep -q 'A definir durante o grill' plugins/engineering/skills/hspec-grill/SKILL.md` (the literal source string the grill is told to replace must appear in the instruction).
- `grep -q 'decision #6' plugins/engineering/skills/hspec-grill/SKILL.md` (citation present).
- `grep -q 'decision #7' plugins/engineering/skills/hspec-grill/SKILL.md` (citation present).
- Manual inspection: the new step sits between FINDINGS.md authoring and `transition --to grilled`.
- `grep -q 'two literal Edits' plugins/engineering/skills/hspec-grill/SKILL.md` (the "no new script" constraint is explicit).
  ]]></verification_criteria>
</task>

<task id="T-08">
  <name>Align hspec-new-task TASK.md template with new pointer rewrite</name>
  <description><![CDATA[
FINDINGS section 2 in-scope item: ensure `hspec-new-task/SKILL.md`'s
`TASK.md` template (entry point `hspec-new-task/SKILL.md:236` per FINDINGS
section 5) emits a `*A definir durante o grill.*` placeholder that is
byte-identical to the string the grill (T-07) will be looking for. If the
template's current placeholder differs in any way (trailing punctuation,
wording, italics markers), align it now so the grill's two literal Edits
succeed without guesswork.

Do NOT change the placeholder semantics — it still says
`*A definir durante o grill.*`. This task only confirms the literal byte
match between template and grill-rewrite instruction.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-new-task/SKILL.md
  </files_to_touch>
  <depends_on>T-07</depends_on>
  <verification_criteria><![CDATA[
- `grep -c 'A definir durante o grill' plugins/engineering/skills/hspec-new-task/SKILL.md` returns at least 2 (one under In:, one under Out: inside the template).
- The literal placeholder string in the template is byte-identical to the source string in T-07's grill instructions (both files contain `- *A definir durante o grill.*`).
- `diff` of the extracted placeholder lines from both files returns empty.
  ]]></verification_criteria>
</task>

<task id="T-09">
  <name>Final consistency sweep and end-to-end verification</name>
  <description><![CDATA[
Run a final read-only sweep to confirm the plan's invariants hold across the
whole `plugins/engineering/` tree before declaring done:

1. Every enumerated SKILL.md / *-FORMAT.md has exactly one pointer line.
2. No skill prose contradicts decision #3 (en-US stderr).
3. `LANGUAGE-POLICY.md` exists at `plugins/engineering/LANGUAGE-POLICY.md`
   and its Matrix transcribes decision #8 faithfully (spot-check 4 rows).
4. `hspec-grill/FINDINGS-FORMAT.md` has the Scope (resolved) section.
5. `hspec-grill/SKILL.md` instructs the two TASK.md Edits and cites
   decisions #6 and #7.
6. `hspec-new-task/SKILL.md`'s template placeholder matches the grill's
   source string byte-for-byte.
7. No new script was added, no validator was inserted into
   `commit-task.sh` / `assert-clean-tree.sh` (decision #5).

This task does NOT modify files; it is a verification gate. Record findings
in `.hspec/tasks/2026-05-17-enforce-en-us-language-policy-and-fix-grill-scope/.scratch/final-sweep.md`.
  ]]></description>
  <files_to_touch>
    - .hspec/tasks/2026-05-17-enforce-en-us-language-policy-and-fix-grill-scope/.scratch/final-sweep.md
  </files_to_touch>
  <depends_on>T-02,T-04,T-05,T-06,T-07,T-08</depends_on>
  <verification_criteria><![CDATA[
- `test -f .hspec/tasks/2026-05-17-enforce-en-us-language-policy-and-fix-grill-scope/.scratch/final-sweep.md` returns 0.
- File contains a checked list confirming each of the 7 invariants listed in the description.
- `git diff plugins/engineering/scripts/` is empty (no script was modified — decision #5).
- `grep -rn 'propagate.*stderr.*as-is' plugins/engineering/skills/` returns no matches.
- `grep -rn 'stderr.*pt-BR' plugins/engineering/skills/` returns no matches.
- Count of files containing `LANGUAGE-POLICY.md` under `plugins/engineering/skills/` is greater than or equal to the line count of `.scratch/policy-pointer-targets.txt`.
  ]]></verification_criteria>
</task>
