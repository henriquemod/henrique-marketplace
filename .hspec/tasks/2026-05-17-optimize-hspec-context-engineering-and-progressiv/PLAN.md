---
plan_id: 2026-05-17-optimize-hspec-context-engineering-and-progressiv
task_slug: 2026-05-17-optimize-hspec-context-engineering-and-progressiv
mode: single-phase
generated: 2026-05-17
iteration: 2
---

# PLAN: hspec context-engineering audit (audit-only)

This plan organizes the audit-only delivery locked by decisions.json. The single deliverable is `AUDIT-REPORT.md` (source of truth in the task folder + published copy at `docs/hspec/audits/2026-05-17-context-engineering.md`). No code/skill refactors, no durable tooling. Each finding carries severity, effort, file:line, recommendation; quick-win score orders the exec summary. Five axes (4 internal + 1 external). Done = coverage checklist + per-axis fill-or-justify + >=1 prioritized backlog TASK.

Iteration 2 change: per-axis synthesis tasks (T-06..T-10) now write to per-axis intermediate files under `findings/axis-<N>-<name>.md` so they can run concurrently in the same wave (single-writer-per-file invariant). A new merge task (T-11) consolidates the axis files into the AUDIT-REPORT.md skeleton produced by T-05. Downstream exec-summary, coverage/backlog, publish, and done-gate tasks chain after the merge.

## Tasks

<task id="T-01">
  <name>Coverage pass over 14 hspec skills</name>
  <description><![CDATA[
Read every SKILL.md (and any *-FORMAT.md / companion files) under plugins/engineering/skills/ for all 14 skills: hspec-audit, hspec-create-plan, hspec-grill, hspec-implement-plan, hspec-new-task, hspec-nuke, hspec-open-ticket, hspec-pr-comments-review, hspec-research, hspec-ship, hspec-ui-research, hspec-update-ticket, shared, web-research.

For each skill record in a working notes file (notes/skills-coverage.md inside the task folder): file paths read, approximate line count, one-line purpose summary, and provisional flags pointing toward the four internal axes (duplication candidates, progressive-disclosure gaps, dead-weight smell, cross-skill inconsistency). Use grep/wc/diff inline as evidence — no durable tooling. Cite file:line where flags are raised. These notes feed T-06..T-09 synthesis; they are not the final report.
  ]]></description>
  <files_to_touch>
    - .hspec/tasks/2026-05-17-optimize-hspec-context-engineering-and-progressiv/notes/skills-coverage.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - notes/skills-coverage.md exists and contains a section for each of the 14 skills enumerated above.
    - Each section names at least one file path read (SKILL.md at minimum) with a file:line citation for any provisional flag raised.
    - At least one provisional flag in the notes maps to each of the four internal axes (duplication, progressive-disclosure, dead-weight, cross-skill inconsistency), or an explicit note explains why a given axis surfaced nothing during the skim.
  </verification_criteria>
</task>

<task id="T-02">
  <name>Coverage pass over 8 critical scripts</name>
  <description><![CDATA[
Read the eight critical scripts locked by decision #2: hspec-state.sh, commit-task.sh, check-gates.sh, grill_vault.py, research-dispatch.sh, add-decision.sh, compute-waves.sh, extract-plan.sh — all under plugins/engineering/scripts/.

For each script record in notes/scripts-coverage.md: path, line count, role in the framework, instruction-payload-to-LLM ratio (does it embed prompt/SKILL text? echo guidance? print contracts skills depend on?), and flags toward the same four internal axes (especially: duplicated instruction text that also lives in a SKILL.md; embedded constants/contracts that skills restate; dead code paths). Inline grep/wc/diff as evidence. These notes feed synthesis tasks T-06..T-09.
  ]]></description>
  <files_to_touch>
    - .hspec/tasks/2026-05-17-optimize-hspec-context-engineering-and-progressiv/notes/scripts-coverage.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - notes/scripts-coverage.md has one section per listed script (8 total).
    - Each section cites at least one file:line and states whether the script carries LLM-facing instruction payload.
    - Minor utilities (jira-*.py, test_*.sh, build-*.sh) are NOT given full sections; if mentioned at all it is opportunistically per decision #2.
  </verification_criteria>
</task>

<task id="T-03">
  <name>GSD comparative read under ~/.claude/</name>
  <description><![CDATA[
Per decision #10, perform the GSD side-by-side inline. Read the GSD installation under ~/.claude/ — at minimum the equivalents of skills, commands/agents, scripts, and any top-level CLAUDE.md / GSD docs that describe its spec-driven flow.

Record in notes/gsd-comparison.md: (a) a structural map of GSD relevant to hspec, (b) patterns GSD uses that hspec does NOT (progressive disclosure techniques, shared-instruction reuse, gate enforcement, decision ledger, etc.), (c) patterns hspec uses that GSD does NOT (justified divergences), (d) file:line citations into ~/.claude/ for each claim. This file is the raw material for the external axis section.
  ]]></description>
  <files_to_touch>
    - .hspec/tasks/2026-05-17-optimize-hspec-context-engineering-and-progressiv/notes/gsd-comparison.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - notes/gsd-comparison.md exists with the four labeled subsections (structural map, GSD-only patterns, hspec-only patterns, citations).
    - At least three file:line citations into ~/.claude/ appear in the notes.
    - If a GSD area cannot be located, an explicit note records the absence rather than silently omitting it.
  </verification_criteria>
</task>

<task id="T-04">
  <name>Fold RESEARCH.md into external axis raw material</name>
  <description><![CDATA[
RESEARCH.md already contains substantial web-research findings on context engineering and progressive disclosure for spec-driven LLM frameworks. Read it end-to-end and produce notes/web-research-fold.md that extracts: (a) named patterns / best practices ready to cite in the external axis, (b) explicit gaps where the existing RESEARCH.md does NOT cover one of the four open questions listed in FINDINGS.md section "Needs external research".

For each identified gap, decide whether the gap is material enough to warrant an incremental delegation through plugins/engineering/scripts/research-dispatch.sh (per shared web-research/SKILL.md protocol). Default is NO incremental research; only invoke research-dispatch.sh if a gap directly blocks a finding's recommendation. If invoked, the dispatched brief and its returned artifact path are recorded in this same notes file.
  ]]></description>
  <files_to_touch>
    - .hspec/tasks/2026-05-17-optimize-hspec-context-engineering-and-progressiv/notes/web-research-fold.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - notes/web-research-fold.md lists each of the four "Needs external research" questions from FINDINGS.md section 4 with a verdict: covered-by-RESEARCH.md (with citation), partially covered, or gap.
    - For any gap declared material, the file records either the research-dispatch.sh invocation + returned artifact path, or an explicit rationale for not dispatching.
    - At least three named patterns/practices are extracted from RESEARCH.md verbatim-or-paraphrased with citations, ready to drop into the external axis.
  </verification_criteria>
</task>

<task id="T-05">
  <name>Lock finding schema and write AUDIT-REPORT.md skeleton with section anchors</name>
  <description><![CDATA[
Before synthesizing findings, lock the finding entry schema and write the AUDIT-REPORT.md skeleton (source-of-truth path per decision #9). This task is the SOLE writer of AUDIT-REPORT.md in its wave; per-axis tasks (T-06..T-10) write to separate intermediate files and a later merge task (T-11) consumes them back into this skeleton.

Finding schema (per decision #7): each finding is a Markdown subsection with a deterministic ID (e.g. F-DUP-01, F-PD-01, F-DW-01, F-XS-01, F-EXT-01) carrying fields severity (high/med/low), effort (S/M/L), ref (file:line), recommendation (1-3 sentences), and quick-win score.

Report skeleton sections in order with explicit anchor markers the merge step will splice into:
  (1) Executive summary — placeholder text "<!-- EXEC-SUMMARY: filled by T-12 -->".
  (2) Axis A Duplication — placeholder "<!-- AXIS-A-FINDINGS: merged from findings/axis-A-duplication.md by T-11 -->".
  (3) Axis B Progressive disclosure — placeholder "<!-- AXIS-B-FINDINGS: merged from findings/axis-B-progressive-disclosure.md by T-11 -->".
  (4) Axis C Dead weight — placeholder "<!-- AXIS-C-FINDINGS: merged from findings/axis-C-dead-weight.md by T-11 -->".
  (5) Axis D Cross-skill inconsistency — placeholder "<!-- AXIS-D-FINDINGS: merged from findings/axis-D-cross-skill.md by T-11 -->".
  (6) Axis E External reference — placeholder "<!-- AXIS-E-FINDINGS: merged from findings/axis-E-external.md by T-11 -->".
  (7) Coverage checklist (14 skill checkboxes + 8 script checkboxes, all unchecked).
  (8) Backlog — placeholder "<!-- BACKLOG: filled by T-13 -->".

Also create the findings/ subdirectory under the task folder so per-axis writers in the next wave have a destination.
  ]]></description>
  <files_to_touch>
    - .hspec/tasks/2026-05-17-optimize-hspec-context-engineering-and-progressiv/AUDIT-REPORT.md
    - .hspec/tasks/2026-05-17-optimize-hspec-context-engineering-and-progressiv/findings/.gitkeep
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - AUDIT-REPORT.md exists with all 8 numbered sections present as headings and each axis section carries its anchor comment exactly as specified.
    - A "Finding schema" preamble enumerates the required fields (severity, effort, ref, recommendation, quick-win) and the ID prefix convention per axis.
    - Coverage checklist section enumerates 14 skill checkboxes and 8 script checkboxes, all initially unchecked.
    - The findings/ subdirectory exists under the task folder.
  </verification_criteria>
</task>

<task id="T-06">
  <name>Synthesize Axis A Duplication findings into axis-A file</name>
  <description><![CDATA[
From notes/skills-coverage.md and notes/scripts-coverage.md, synthesize findings for Axis A (duplication of instructions across skills and between scripts+skills). Write the synthesis to findings/axis-A-duplication.md — NOT to AUDIT-REPORT.md. T-11 will splice this file into the Axis A anchor.

For each finding produced: assign ID F-DUP-NN, severity, effort, file:line refs (multiple allowed — duplication is by definition multi-site), and a concrete recommendation (e.g. "extract to plugins/engineering/skills/shared/<name>.md and reference from siblings X, Y, Z").

If no duplication finding survives synthesis, write the explicit "no findings: [reason]" justification required by decision #11 into the same axis file — but the qualitative skim must genuinely have surfaced nothing first.

The output file format: a Markdown fragment beginning with one or more level-3 (`###`) finding subsections (or the explicit "no findings" line), with no document-level title — the merge step provides the surrounding axis heading.
  ]]></description>
  <files_to_touch>
    - .hspec/tasks/2026-05-17-optimize-hspec-context-engineering-and-progressiv/findings/axis-A-duplication.md
  </files_to_touch>
  <depends_on>T-01,T-02,T-05</depends_on>
  <verification_criteria>
    - findings/axis-A-duplication.md exists and contains at least one F-DUP-NN finding OR an explicit "no findings: [reason]" line.
    - Each finding present carries all five fields (severity, effort, ref with file:line, recommendation, quick-win).
    - At least one finding references two or more sites (duplication is intrinsically multi-site), unless the axis is justified empty.
    - The file does NOT contain a document-level (`#`) heading — only `###` subsections, so the merge can splice cleanly under the axis heading.
  </verification_criteria>
</task>

<task id="T-07">
  <name>Synthesize Axis B Progressive disclosure findings into axis-B file</name>
  <description><![CDATA[
From the coverage notes, synthesize findings for Axis B: places where a SKILL.md is large enough that splitting into referenced sub-files (lazy-load on demand) would cut context, places where companion *-FORMAT.md is already used as a positive example, and places where inline anti-pattern catalogs should move to referenced appendices.

Write to findings/axis-B-progressive-disclosure.md (NOT to AUDIT-REPORT.md). ID prefix F-PD-NN. Recommendation must name a concrete file split (e.g. "move section X of plugins/engineering/skills/Y/SKILL.md to plugins/engineering/skills/Y/X.md and link from SKILL.md"). Same fill-or-justify rule as Axis A. Same fragment-only format (no document-level heading).
  ]]></description>
  <files_to_touch>
    - .hspec/tasks/2026-05-17-optimize-hspec-context-engineering-and-progressiv/findings/axis-B-progressive-disclosure.md
  </files_to_touch>
  <depends_on>T-01,T-02,T-05</depends_on>
  <verification_criteria>
    - findings/axis-B-progressive-disclosure.md exists with at least one F-PD-NN finding OR explicit "no findings: [reason]".
    - Each finding's recommendation names a concrete file path proposal for the split/extraction.
    - All five required fields are present per finding.
    - No document-level (`#`) heading appears in the file.
  </verification_criteria>
</task>

<task id="T-08">
  <name>Synthesize Axis C Dead-weight findings into axis-C file</name>
  <description><![CDATA[
From the coverage notes, synthesize findings for Axis C: instructions, anti-pattern lists, or examples that show no evidence of firing or being followed; warnings about conditions that cannot occur given the surrounding contract; outdated references; commented-out blocks.

Write to findings/axis-C-dead-weight.md (NOT to AUDIT-REPORT.md). ID prefix F-DW-NN. Same schema and same fill-or-justify rule. Recommendation must be removal or relocation, not rewording — dead weight is about removal of unused payload. Fragment-only format (no document-level heading).
  ]]></description>
  <files_to_touch>
    - .hspec/tasks/2026-05-17-optimize-hspec-context-engineering-and-progressiv/findings/axis-C-dead-weight.md
  </files_to_touch>
  <depends_on>T-01,T-02,T-05</depends_on>
  <verification_criteria>
    - findings/axis-C-dead-weight.md exists with at least one F-DW-NN finding OR explicit "no findings: [reason]".
    - Each finding recommends removal or relocation (not rewording).
    - All five required fields are present per finding.
    - No document-level (`#`) heading appears in the file.
  </verification_criteria>
</task>

<task id="T-09">
  <name>Synthesize Axis D Cross-skill inconsistency findings into axis-D file</name>
  <description><![CDATA[
From the coverage notes, synthesize findings for Axis D: divergent vocabulary across skills for the same operation, gate ordering contradictions between skills and the scripts that enforce them (check-gates.sh, hspec-state.sh), broken cross-references between SKILL.md files, schema drift between skills that produce artifacts and skills that consume them (e.g. PLAN.md producers vs extract-plan.sh consumer; decisions.json producers vs add-decision.sh / grill_vault.py).

Write to findings/axis-D-cross-skill.md (NOT to AUDIT-REPORT.md). ID prefix F-XS-NN. Recommendation must name both sites that disagree and which one should be the source of truth. Fragment-only format.
  ]]></description>
  <files_to_touch>
    - .hspec/tasks/2026-05-17-optimize-hspec-context-engineering-and-progressiv/findings/axis-D-cross-skill.md
  </files_to_touch>
  <depends_on>T-01,T-02,T-05</depends_on>
  <verification_criteria>
    - findings/axis-D-cross-skill.md exists with at least one F-XS-NN finding OR explicit "no findings: [reason]".
    - Each finding cites at least two disagreeing sites with file:line.
    - All five required fields are present per finding.
    - No document-level (`#`) heading appears in the file.
  </verification_criteria>
</task>

<task id="T-10">
  <name>Synthesize Axis E External reference into axis-E file</name>
  <description><![CDATA[
Compose Axis E content from notes/gsd-comparison.md (T-03) and notes/web-research-fold.md (T-04). Write the synthesis to findings/axis-E-external.md (NOT to AUDIT-REPORT.md).

Two subsections inside the fragment:
  (E.1) GSD side-by-side — table or bulleted comparison of patterns adopted in GSD that are absent in hspec, and vice versa, with file:line citations into ~/.claude/ for each GSD claim.
  (E.2) Web research appendix — named best practices for context engineering and progressive disclosure in spec-driven LLM frameworks, drawn from RESEARCH.md (and any incremental dispatch from T-04). Each pattern cites its source.

Findings here use ID prefix F-EXT-NN and follow the same five-field schema. Internal findings (Axes A-D) may later back-reference F-EXT-NN as justification — the merge in T-11 ensures all axis files coexist in the final report.

Use level-4 (`####`) headings for E.1/E.2 subsections inside the fragment so the merge can place them under the axis-level (`##`/`###`) heading without clash.
  ]]></description>
  <files_to_touch>
    - .hspec/tasks/2026-05-17-optimize-hspec-context-engineering-and-progressiv/findings/axis-E-external.md
  </files_to_touch>
  <depends_on>T-03,T-04,T-05</depends_on>
  <verification_criteria>
    - findings/axis-E-external.md exists and contains both E.1 (GSD side-by-side) and E.2 (web research appendix) subsections.
    - At least one F-EXT-NN finding OR explicit "no findings: [reason]" appears in the file.
    - E.1 has >=3 file:line citations into ~/.claude/ and E.2 has >=3 citations into RESEARCH.md or dispatched research artifact.
    - No document-level (`#`) heading appears in the file.
  </verification_criteria>
</task>

<task id="T-11">
  <name>Merge per-axis findings files into AUDIT-REPORT.md</name>
  <description><![CDATA[
Consolidate the five per-axis intermediate files into AUDIT-REPORT.md by replacing each axis anchor comment with the contents of the matching findings/axis-*.md file. This task is the SOLE writer of AUDIT-REPORT.md in its wave.

Anchor-to-file mapping:
  - "<!-- AXIS-A-FINDINGS: ... -->" replaced by contents of findings/axis-A-duplication.md
  - "<!-- AXIS-B-FINDINGS: ... -->" replaced by contents of findings/axis-B-progressive-disclosure.md
  - "<!-- AXIS-C-FINDINGS: ... -->" replaced by contents of findings/axis-C-dead-weight.md
  - "<!-- AXIS-D-FINDINGS: ... -->" replaced by contents of findings/axis-D-cross-skill.md
  - "<!-- AXIS-E-FINDINGS: ... -->" replaced by contents of findings/axis-E-external.md

The exec-summary anchor and backlog anchor are LEFT IN PLACE — they are filled by T-12 and T-13 respectively.

After splicing, verify by grepping that no `AXIS-[A-E]-FINDINGS` anchor remains in AUDIT-REPORT.md and that each axis section now contains at least one `### F-` finding ID or the explicit "no findings" line.
  ]]></description>
  <files_to_touch>
    - .hspec/tasks/2026-05-17-optimize-hspec-context-engineering-and-progressiv/AUDIT-REPORT.md
  </files_to_touch>
  <depends_on>T-06,T-07,T-08,T-09,T-10</depends_on>
  <verification_criteria>
    - `grep -c 'AXIS-[A-E]-FINDINGS' AUDIT-REPORT.md` returns 0.
    - Each of Axis A/B/C/D contains at least one `F-DUP-`, `F-PD-`, `F-DW-`, `F-XS-` token respectively, OR the literal "no findings:" phrase within that axis section.
    - Axis E contains at least one `F-EXT-` token OR the literal "no findings:" phrase.
    - The EXEC-SUMMARY and BACKLOG anchor comments are still present and untouched.
  </verification_criteria>
</task>

<task id="T-12">
  <name>Fill executive summary ranked by quick-win score</name>
  <description><![CDATA[
With all axis findings merged into AUDIT-REPORT.md by T-11, compute the quick-win score for each finding and replace the EXEC-SUMMARY anchor with a ranked table (columns: ID, axis, severity, effort, quick-win, one-line recommendation).

Quick-win formula (per decision #7): high-severity + S-effort sit at top; low-severity + L-effort at bottom. Exact numeric weighting is at the synthesizer's discretion as long as the ordering is monotonic in (severity desc, effort asc).

Also write a 3-5 sentence narrative preamble above the table summarizing the audit's headline conclusions.
  ]]></description>
  <files_to_touch>
    - .hspec/tasks/2026-05-17-optimize-hspec-context-engineering-and-progressiv/AUDIT-REPORT.md
  </files_to_touch>
  <depends_on>T-11</depends_on>
  <verification_criteria>
    - `grep -c 'EXEC-SUMMARY' AUDIT-REPORT.md` returns 0 (anchor consumed).
    - Executive summary contains a ranked table listing every finding ID present elsewhere in the report.
    - The table's ordering is consistent with quick-win priority (high+S first, low+L last); spot-check at least the top three rows.
    - A narrative preamble of 3-5 sentences precedes the table.
  </verification_criteria>
</task>

<task id="T-13">
  <name>Tick coverage checklist and populate backlog</name>
  <description><![CDATA[
Check off all 14 skills and 8 scripts in the Coverage checklist section once T-01/T-02 are confirmed to have covered each. Then replace the BACKLOG anchor with prioritized follow-up TASK suggestions.

Each backlog entry per decision #8 carries: (a) short imperative title, (b) raw intent of 2-4 lines ready to paste into hspec-new-task, (c) list of finding IDs covered, (d) priority derived from the highest quick-win score among covered findings. NO TASK.md stubs are created anywhere — this section is text-only.

Ordering of backlog entries follows the same quick-win priority as the executive summary. At least one backlog entry must exist (decision #11).
  ]]></description>
  <files_to_touch>
    - .hspec/tasks/2026-05-17-optimize-hspec-context-engineering-and-progressiv/AUDIT-REPORT.md
  </files_to_touch>
  <depends_on>T-12</depends_on>
  <verification_criteria>
    - `grep -c 'BACKLOG' AUDIT-REPORT.md` returns 0 (anchor consumed) — or returns only matches inside prose, not the placeholder comment.
    - Coverage checklist has all 14 skill boxes and all 8 script boxes checked.
    - Backlog section contains >=1 entry; each entry has the four required fields (title, raw intent 2-4 lines, covered finding IDs, priority).
    - No new TASK.md file has been created anywhere under .hspec/tasks/ as a result of this task (verifiable by listing .hspec/tasks/ before and after).
  </verification_criteria>
</task>

<task id="T-14">
  <name>Publish copy to docs/hspec/audits/</name>
  <description><![CDATA[
Per decision #9, publish a copy of the finalized AUDIT-REPORT.md to docs/hspec/audits/2026-05-17-context-engineering.md so the audit survives task archival.

Steps: mkdir -p docs/hspec/audits/ (create parents if absent); copy the task-folder AUDIT-REPORT.md verbatim to the published path. The two files MUST be byte-identical at the end of this step — no per-location edits.
  ]]></description>
  <files_to_touch>
    - docs/hspec/audits/2026-05-17-context-engineering.md
  </files_to_touch>
  <depends_on>T-13</depends_on>
  <verification_criteria>
    - docs/hspec/audits/ directory exists.
    - docs/hspec/audits/2026-05-17-context-engineering.md exists.
    - `diff` between .hspec/tasks/2026-05-17-optimize-hspec-context-engineering-and-progressiv/AUDIT-REPORT.md and docs/hspec/audits/2026-05-17-context-engineering.md produces no output (files are byte-identical).
  </verification_criteria>
</task>

<task id="T-15">
  <name>Verify three-prong done criterion</name>
  <description><![CDATA[
Final gate per decision #11. Verify the three done conditions hold against the finalized AUDIT-REPORT.md (both copies):

(a) Coverage checklist shows every one of the 14 skills and 8 critical scripts checked off.
(b) Each of the 5 axes (A duplication, B progressive disclosure, C dead weight, D cross-skill inconsistency, E external reference) has >=1 finding OR an explicit "no findings: [reason]" line.
(c) Backlog has >=1 prioritized TASK suggestion.

If any of the three fails, the corresponding upstream task (T-06..T-10 for axis fill, T-13 for backlog/coverage) must be reopened and re-run; this task is the terminal sentinel and does not paper over gaps.

Record verification outcome in notes/done-criterion-check.md with explicit pass/fail per prong and a grep/section-count evidence line for each.
  ]]></description>
  <files_to_touch>
    - .hspec/tasks/2026-05-17-optimize-hspec-context-engineering-and-progressiv/notes/done-criterion-check.md
  </files_to_touch>
  <depends_on>T-14</depends_on>
  <verification_criteria>
    - notes/done-criterion-check.md exists with three labeled prong sections (a), (b), (c) each marked PASS.
    - Each prong's section contains an evidence line (e.g. grep / wc output) demonstrating the condition.
    - If any prong is FAIL, the file names the upstream task to reopen and this task is considered incomplete.
  </verification_criteria>
</task>
