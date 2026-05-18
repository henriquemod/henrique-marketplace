---
plan_id: 2026-05-17-act-on-context-engineering-audit-backlog/phase-04
task_slug: 2026-05-17-act-on-context-engineering-audit-backlog
mode: multi-phase
phase: 04-b03-extract-shared
generated: 2026-05-17
iteration: 1
---

# PLAN: Phase 04 — B-03 extract shared/ reference library

## Summary

Centralize the duplicated payloads enumerated in the archived audit (Axis A, F-DUP-01..F-DUP-10) into a new
`plugins/engineering/shared/` directory and replace every duplicated occurrence in consumer skills with a
one-line reference. Per FINDINGS.md §Scope, all references that cite commands point at the SDK surface from
day one (`hspec <ns> <cmd>`, never `plugins/engineering/scripts/<legacy>.sh`). The SDK shipped in phase 03
(with the legacy scripts surviving as deprecation shims through phase 05), so the shared docs MUST cite the
SDK CLI as the canonical invocation while remaining accurate that the shims still work.

D8 calibrates this phase at file + consumer level (~12 tasks). Layout:

- Wave 1 (T-01..T-05): create the five shared files in parallel from the audit's source references.
- Wave 2 (T-06..T-12): migrate consumer skill folders to reference the shared files, grouped by consumer
  folder so each skill's diff is one atomic commit covering every shared doc it consumes.

Findings F-DUP-01 through F-DUP-10 are all covered. F-DUP-07 (stage-enum duplication inside commit-task.sh)
and F-DUP-08 (`find_hspec_root`/`die` duplication inside three outlier scripts) are script-internal
duplications inside scripts that are now deprecation shims after phase 03; the shims simply `exec` the SDK
and no longer carry the duplicated helpers. Phase 04 records this resolution in T-01's notes
(stage-enum canonical location) and otherwise treats F-DUP-08 as already resolved by the SDK cutover — no
new task needed. F-DUP-09 (worktree stage enum drift between `hspec-state.sh` and `hspec-implement-plan`)
is resolved structurally by T-01 (canonical stage list in COMMIT-PROTOCOL.md) plus T-09
(hspec-implement-plan migration consuming it).

## Hard prohibitions honored

- No frontmatter rewrites (those belong to phase 05, B-04). Only body-level text changes here.
- No SKILL.md body splits (those belong to phase 06, B-05). Replacing an inline duplicated block with a
  reference link is body-level compression, not a body split.
- No SDK source changes (phase 03 locked the SDK). Only consume the SDK surface in citations.
- No shim deletions (D7 keeps shims through phases 03..05; deletion happens in phase 06).
- No `<required_reading>` adoption (phase 05).
- No `CONTEXT-BUDGET.md` (phase 05).
- No net-new findings invented beyond F-DUP-01..F-DUP-10.

## Open-for-planner items addressed

This phase has no FINDINGS items dedicated to it. One judgement call is recorded here for the executor:

- **Drift winner choice when extracting verbatim.** Audit explicitly notes drift in F-DUP-02
  ("Spec-…Task" vs "Spec-Task:" vs "Spec-Plan-Task:"), F-DUP-03 (60+ near-copies of the en-US mantra),
  F-DUP-09 (mutually incompatible worktree-stage chains). For each shared file, the EXECUTOR picks the
  winner — the planner does NOT pre-choose, because the executor will be reading the actual file bodies
  side-by-side and the audit references already enumerate the candidates. The task descriptions below
  spell out the inputs to compare and the tie-breaker rule (prefer the most recent unambiguous wording in
  the file with the longest stage chain; cite the audit finding ID in the shared file's "Provenance"
  footer so the choice is auditable).

## Tasks

<task id="T-01">
  <name>Create shared/COMMIT-PROTOCOL.md from the canonical commit recipe</name>
  <description><![CDATA[
Create plugins/engineering/shared/COMMIT-PROTOCOL.md as the single source of truth for the commit
ceremony repeated across six stage skills (F-DUP-01) plus the canonical stage list referenced by
several skills (F-DUP-07) and the worktree stage enum currently drifting between hspec-state.sh and
hspec-implement-plan/SKILL.md (F-DUP-09).

Structure the document with these H2 sections (exact titles, in this order):

  1. "Invocation" — the canonical SDK command: `hspec commit run --stage <stage> [--body-file <path>]`
     followed by `hspec tree assert-clean`. Note that during phases 04 and 05 the legacy
     `plugins/engineering/scripts/commit-task.sh` still works as a deprecation shim per D7 and will be
     deleted in phase 06 (B-05). Skills MUST cite the SDK form; the shim mention is in this file once,
     not repeated in every skill.
  2. "Hard rules" — bullet list including: "Never run git commit directly", "Never bypass --stage
     gating", and any other absolute rules currently restated in the six source skills.
  3. "Stages (canonical enum)" — the canonical ordered stage list. Source the list from the current
     `hspec state stages` output of the SDK (phase 03 exposes this) and cross-check against
     `plugins/engineering/scripts/commit-task.sh` lines 50, 148, 151, 156 (F-DUP-07 refs). Resolve any
     drift by preferring the SDK's `hspec state stages` enumeration as canonical. List the stages with a
     one-line description each.
  4. "Worktree stage transitions (canonical chain)" — resolves F-DUP-09 drift between the script chain
     (`spawned -> committed -> rebased -> merged -> removed`) and the implement-plan chain
     (`dispatched -> executor-finished-verifier-pending -> verifier-passed/flagged-* -> committed ->
     merged`). Pick the implement-plan chain as canonical (it is more granular and matches actual
     subagent flow); record the script chain as legacy and cite F-DUP-09 in the Provenance footer.
  5. "Forbidden patterns" — short pointer to shared/COMMIT-FORBIDDEN.md (created in T-02) so commit
     anti-patterns live in one file.
  6. "Provenance" — footer naming the audit findings resolved (F-DUP-01, F-DUP-07, F-DUP-09) and
     pointing at docs/hspec/audits/2026-05-17-context-engineering.md.

Extraction discipline: pull wording verbatim from the audit's listed line ranges in F-DUP-01 (the six
sources). The executor compares the copies and keeps the variant with the most explicit wording. Tie-
breaker: most recent unambiguous wording in the file with the longest stage chain.

Do NOT mutate any consumer SKILL.md in this task — only create the new shared file. Consumer migrations
are Wave 2.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/shared/COMMIT-PROTOCOL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[`test -s plugins/engineering/shared/COMMIT-PROTOCOL.md` (file exists and is non-empty).]]>
    - <![CDATA[`grep -q '^## Invocation' plugins/engineering/shared/COMMIT-PROTOCOL.md` and the same for each of the other five H2 titles: Hard rules, Stages, Worktree stage transitions, Forbidden patterns, Provenance.]]>
    - <![CDATA[`grep -q 'hspec commit run' plugins/engineering/shared/COMMIT-PROTOCOL.md` (SDK CLI is the canonical citation).]]>
    - <![CDATA[`grep -q 'hspec tree assert-clean' plugins/engineering/shared/COMMIT-PROTOCOL.md`.]]>
    - <![CDATA[`grep -q 'F-DUP-01' plugins/engineering/shared/COMMIT-PROTOCOL.md` and the same for F-DUP-07 and F-DUP-09 (provenance footer).]]>
    - <![CDATA[`grep -q 'shared/COMMIT-FORBIDDEN.md' plugins/engineering/shared/COMMIT-PROTOCOL.md` (forbidden-patterns section points at the companion file).]]>
  </verification_criteria>
  <notes><![CDATA[Stage-list canonical source: prefer `hspec state stages` output (phase 03). If `hspec state stages` is not yet wired as a subcommand by the SDK, fall back to the `STAGES=(...)` array near commit-task.sh line 50 and note the dependency. F-DUP-08 (find_hspec_root/die duplicated in three outlier scripts) is NOT addressed here — those scripts are deprecation shims after phase 03 and no longer carry the duplicated helpers, so the finding is resolved structurally by the SDK cutover.]]></notes>
</task>

<task id="T-02">
  <name>Create shared/COMMIT-FORBIDDEN.md from the forbidden-patterns list</name>
  <description><![CDATA[
Create plugins/engineering/shared/COMMIT-FORBIDDEN.md to hold the forbidden-subject and forbidden-body
list currently duplicated and drifting across four skills (F-DUP-02). Audit cites:

  - plugins/engineering/skills/hspec-audit/SKILL.md:118-124
  - plugins/engineering/skills/hspec-create-plan/SKILL.md:348-358
  - plugins/engineering/skills/hspec-grill/SKILL.md:315-324
  - plugins/engineering/skills/hspec-implement-plan/SKILL.md:565-577

Document structure (H2 sections in order):

  1. "Forbidden in subject" — bullet list (e.g., no H2 sections in subject, no filename bullets, no PASS
     lists, no `Spec-*` trailers, etc.) extracted verbatim and reconciled.
  2. "Forbidden in body" — bullet list of body anti-patterns.
  3. "Canonical trailer format" — one authoritative answer to the audit's flagged drift
     (`Spec-…Task` vs `Spec-Task:` vs `Spec-Plan-Task:`). Executor picks the variant most recently used
     in committed history and records the rationale in the Provenance footer. Tie-breaker: prefer the
     form actually emitted by the SDK's `hspec commit run` template.
  4. "Examples" — short do/don't pairs (extracted from whichever source file has the clearest example).
  5. "Provenance" — footer naming F-DUP-02 and the four source files.

Extraction discipline: same as T-01 — verbatim first, executor reconciles drift with documented choice.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/shared/COMMIT-FORBIDDEN.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[`test -s plugins/engineering/shared/COMMIT-FORBIDDEN.md`.]]>
    - <![CDATA[`grep -q '^## Forbidden in subject' plugins/engineering/shared/COMMIT-FORBIDDEN.md` and the same for each of the four other H2 titles.]]>
    - <![CDATA[`grep -q 'F-DUP-02' plugins/engineering/shared/COMMIT-FORBIDDEN.md`.]]>
    - <![CDATA[`grep -q 'Spec-' plugins/engineering/shared/COMMIT-FORBIDDEN.md` (canonical trailer format section is populated).]]>
  </verification_criteria>
  <notes><![CDATA[T-01 already references this file in its "Forbidden patterns" section, so the two files form a small cluster: COMMIT-PROTOCOL is the operational recipe, COMMIT-FORBIDDEN is the anti-pattern dictionary. Keep them split (not merged) because skills consume them at different read-depths.]]></notes>
</task>

<task id="T-03">
  <name>Create shared/LANGUAGE-POLICY.md from the en-US/translate mantra</name>
  <description><![CDATA[
Create plugins/engineering/shared/LANGUAGE-POLICY.md to consolidate the "scripts emit en-US, translate
when surfacing" boilerplate currently restated 60+ times across the stage skills (F-DUP-03). Audit cites
inline copies in hspec-audit, hspec-create-plan, hspec-grill, hspec-implement-plan, hspec-update-ticket,
hspec-pr-comments-review, hspec-research, web-research.

Per FINDINGS.md §Scope, the policy itself is NOT being rewritten in this task — this is verbatim
extraction. The hspec language policy already exists implicitly in the inlined copies; this task
consolidates the wording into one authoritative paragraph.

Document structure (H2 sections in order):

  1. "Policy" — single short paragraph stating: (a) what is emitted in en-US (scripts, machine outputs,
     JSON keys, decision text); (b) what is translated when surfacing (user-facing messages, summaries
     for pt-BR users); (c) what stays pt-BR (raw intent in TASK.md, user-authored prose).
  2. "When this applies" — bullet list of stages/skills where the policy is enforced.
  3. "How to cite this file" — one-liner template skills must include:
     `Language policy: see plugins/engineering/shared/LANGUAGE-POLICY.md.`
  4. "Provenance" — footer naming F-DUP-03 and the affected files.

Extraction discipline: same as T-01. Executor compares the inline copies and reconciles the wording into
a single authoritative paragraph. Where copies disagree, the executor picks the most recent committed
phrasing and notes the choice in Provenance.

Do NOT mutate any consumer SKILL.md in this task.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/shared/LANGUAGE-POLICY.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[`test -s plugins/engineering/shared/LANGUAGE-POLICY.md`.]]>
    - <![CDATA[`grep -q '^## Policy' plugins/engineering/shared/LANGUAGE-POLICY.md` and the same for the three other H2 titles.]]>
    - <![CDATA[`grep -q 'en-US' plugins/engineering/shared/LANGUAGE-POLICY.md`.]]>
    - <![CDATA[`grep -q 'F-DUP-03' plugins/engineering/shared/LANGUAGE-POLICY.md`.]]>
    - <![CDATA[`grep -q 'shared/LANGUAGE-POLICY.md' plugins/engineering/shared/LANGUAGE-POLICY.md` (the self-referencing citation template appears once inside the file).]]>
  </verification_criteria>
  <notes><![CDATA[Per FINDINGS Scope "Out" item: the policy text itself is not being substantively rewritten — extraction is verbatim. If the executor finds a contradiction across copies (e.g. one source says "translate decision text", another says "decisions stay en-US"), the executor records BOTH variants in the Provenance footer and flags the contradiction in the commit message rather than silently picking — substantive policy reconciliation is out-of-scope per the FINDINGS.]]></notes>
</task>

<task id="T-04">
  <name>Create shared/PRECONDITIONS.md from the pre-conditions + web-research disclaimer + working-tree-clean blocks</name>
  <description><![CDATA[
Create plugins/engineering/shared/PRECONDITIONS.md as the single source for three currently-duplicated
pre-conditions blocks:

  - F-DUP-04 — pre-conditions / state-transition block duplicated WITHIN the same SKILL.md (hspec-audit,
    hspec-create-plan, hspec-new-task). These are within-file duplications that the audit asks to
    collapse to a single top-of-file block. The shared file documents the CANONICAL preconditions block
    structure so each skill's top-of-file block is a reference to shared/PRECONDITIONS.md instead of an
    inline copy.
  - F-DUP-05 — web-research scope/boundary disclaimer restated in five places (web-research/SKILL.md,
    hspec-create-plan, hspec-grill, hspec-audit, hspec-research). The disclaimer is "web-research is
    ad-hoc Q&A, NOT the pre-plan research gate". Per the audit's recommendation the disclaimer lives in
    web-research/SKILL.md canonically; the four consumer skills point at it. This task documents the
    canonical disclaimer text INSIDE shared/PRECONDITIONS.md so the four consumer-side restatements can
    point at the shared file with a single line. (web-research/SKILL.md itself keeps its own copy as the
    operational definition — phase 04 does NOT rewrite web-research/SKILL.md beyond letting it cite the
    shared file as authoritative; the substantive disclaimer copy stays in web-research/SKILL.md.)
  - F-DUP-10 — working-tree-clean precondition repeated across hspec-open-ticket, hspec-nuke,
    hspec-pr-comments-review, hspec-ship. The audit explicitly says "Fold into the shared
    COMMIT-PROTOCOL.md (F-DUP-01) or a PRECONDITIONS.md companion". We pick PRECONDITIONS.md (not
    COMMIT-PROTOCOL.md) because working-tree-clean is a precondition gate, not a commit recipe, and
    grouping it with the within-file precondition blocks (F-DUP-04) is the natural fit.

Document structure (H2 sections):

  1. "Universal preconditions" — bullet list of preconditions every stage skill asserts (working tree
     clean, on correct branch, task directory exists, etc.). Cite the SDK invocation
     `hspec tree assert-clean` as the canonical check, with the legacy `assert-clean-tree.sh` shim
     noted as still-working-but-deprecated.
  2. "Per-stage preconditions" — sub-bullets per stage. For each stage list the additional preconditions
     it asserts on top of universal.
  3. "Web-research scope disclaimer" — the canonical short paragraph: web-research is ad-hoc Q&A; it is
     NOT the pre-plan research gate. Skills that want to mention this disclaimer reference this section.
  4. "Within-file deduplication note" — short paragraph explaining the F-DUP-04 pattern (multiple copies
     of the precondition block within ONE SKILL.md) and instructing executor Wave-2 tasks to collapse
     them to a single top-of-file reference to this shared file.
  5. "Provenance" — footer naming F-DUP-04, F-DUP-05, F-DUP-10.

Extraction discipline: same as T-01.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/shared/PRECONDITIONS.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[`test -s plugins/engineering/shared/PRECONDITIONS.md`.]]>
    - <![CDATA[`grep -q '^## Universal preconditions' plugins/engineering/shared/PRECONDITIONS.md` and the same for each of the four other H2 titles.]]>
    - <![CDATA[`grep -q 'hspec tree assert-clean' plugins/engineering/shared/PRECONDITIONS.md` (SDK invocation is canonical).]]>
    - <![CDATA[`grep -q 'web-research is ad-hoc' plugins/engineering/shared/PRECONDITIONS.md` (web-research disclaimer text appears).]]>
    - <![CDATA[`grep -q 'F-DUP-04' plugins/engineering/shared/PRECONDITIONS.md` and the same for F-DUP-05 and F-DUP-10.]]>
  </verification_criteria>
  <notes><![CDATA[This file bundles three findings (F-DUP-04, F-DUP-05, F-DUP-10) because their consumers overlap heavily and splitting into three tiny shared files would just add link hops. The bundling is recorded in Provenance so a future audit can untangle if needed. Per FINDINGS Scope "Out": this task does NOT rewrite the substantive content of the web-research disclaimer — that text is verbatim from web-research/SKILL.md.]]></notes>
</task>

<task id="T-05">
  <name>Create shared/lib/research-schema.json from the duplicated research-dispatch output schema</name>
  <description><![CDATA[
Create plugins/engineering/shared/lib/research-schema.json as the single source for the research-
dispatch output schema currently asserted in three places (F-DUP-06):

  - plugins/engineering/scripts/research-dispatch.sh:401-427 (jq validators)
  - plugins/engineering/scripts/research-dispatch.sh:365-372 (claude-internal sentinel payload)
  - plugins/engineering/skills/web-research/SKILL.md:75,92 (canonical schema string consumers paste
    into briefing.output_schema)

Note: research-dispatch.sh is a deprecation shim after phase 03 — the live logic moved to
plugins/engineering/lib/cmd-research.sh. The schema may currently be inlined inside cmd-research.sh too;
verify before writing the shared file. The intent of this task is to create the shared JSON file; the
consumer migration (rewiring cmd-research.sh's jq validators to read from this file, and updating
web-research/SKILL.md to reference it instead of inlining the schema) happens in T-11.

JSON schema content (top-level shape, executor confirms exact field names from the three sources):

  {
    "$schema": "http://json-schema.org/draft-07/schema#",
    "title": "hspec research dispatch output",
    "type": "object",
    "required": ["summary", "findings", "confidence", "gaps"],
    "properties": {
      "summary":    {"type": "string"},
      "findings":   {"type": "array"},
      "confidence": {"type": "string", "enum": ["high", "medium", "low"]},
      "gaps":       {"type": "array"}
    }
  }

The executor inspects the three source locations and verifies the field names, types, and enum values
match exactly. If the three sources disagree (drift), the executor picks the variant inside the SDK's
cmd-research.sh as canonical (since that is the live validator after phase 03) and records the choice in
a "x-provenance" property at the JSON root so the choice is auditable.

This task does NOT modify cmd-research.sh or web-research/SKILL.md — only creates the new shared file.
T-11 wires consumers.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/shared/lib/research-schema.json
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[`test -s plugins/engineering/shared/lib/research-schema.json`.]]>
    - <![CDATA[`python3 -c 'import json,sys; json.load(open("plugins/engineering/shared/lib/research-schema.json"))'` exits 0 (valid JSON).]]>
    - <![CDATA[`python3 -c 'import json; d=json.load(open("plugins/engineering/shared/lib/research-schema.json")); assert set(d["required"]) == {"summary","findings","confidence","gaps"}'` exits 0.]]>
    - <![CDATA[`grep -q '"x-provenance"' plugins/engineering/shared/lib/research-schema.json` OR `grep -q 'F-DUP-06' plugins/engineering/shared/lib/research-schema.json` (provenance recorded inside the JSON).]]>
  </verification_criteria>
  <notes><![CDATA[JSON does not support comments, so provenance lives in a custom `x-provenance` property at the root (JSON Schema permits arbitrary extension fields prefixed `x-`). The file lives under shared/lib/ (with the lib/ subdirectory) to leave room for future shared programmatic artifacts (e.g. a future shared/lib/stages.json that would canonicalize F-DUP-09 machine-readably). FINDINGS Scope locks the path as `shared/lib/research-schema.json` — preserve exactly.]]></notes>
</task>

<task id="T-06">
  <name>Migrate hspec-grill skill to reference shared/ files</name>
  <description><![CDATA[
Update plugins/engineering/skills/hspec-grill/SKILL.md to replace inline duplicated blocks with one-line
references to the four shared docs created in Wave 1. Specific replacements (audit line refs in
parentheses are the original duplication locations — the executor reads the current file and replaces
whatever block holds that content today):

  1. Commit-protocol recipe block (audit line range 61-109, F-DUP-01) -> single reference line:
     `Commit protocol: see plugins/engineering/shared/COMMIT-PROTOCOL.md.`
  2. Forbidden-patterns list (audit line range 315-324, F-DUP-02) -> single reference line:
     `Forbidden commit patterns: see plugins/engineering/shared/COMMIT-FORBIDDEN.md.`
  3. Stage list enumeration (audit refs 89, 98 for F-DUP-07) -> remove peer-stage enumeration; the
     COMMIT-PROTOCOL.md reference already covers stage listing.
  4. Language-policy boilerplate (any inline "scripts emit en-US / translate when surfacing" lines,
     F-DUP-03) -> single reference line:
     `Language policy: see plugins/engineering/shared/LANGUAGE-POLICY.md.`
  5. Web-research scope disclaimer (audit line range 336-340, F-DUP-05) -> single reference line:
     `Web-research scope: see plugins/engineering/shared/PRECONDITIONS.md (Web-research scope disclaimer).`

Scope discipline: ONLY replace duplicated blocks with references. Do NOT touch the YAML frontmatter
(B-04 territory). Do NOT split the SKILL.md body into companion files (B-05 territory). Do NOT add or
remove non-duplicated content. Skill-specific operational prose stays untouched.

Citation discipline: every command line that was previously a `plugins/engineering/scripts/*.sh`
reference and that points at a script now shim'd by phase 03 stays at `hspec <ns> <cmd>` — but those
swaps were already done in phase 03 T-13. This task only adjusts duplicated PROSE blocks; it does NOT
touch any remaining invocation lines (they were already migrated).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-grill/SKILL.md
  </files_to_touch>
  <depends_on>T-01, T-02, T-03, T-04</depends_on>
  <verification_criteria>
    - <![CDATA[`grep -c 'shared/COMMIT-PROTOCOL.md' plugins/engineering/skills/hspec-grill/SKILL.md` reports >= 1.]]>
    - <![CDATA[`grep -c 'shared/COMMIT-FORBIDDEN.md' plugins/engineering/skills/hspec-grill/SKILL.md` reports >= 1.]]>
    - <![CDATA[`grep -c 'shared/LANGUAGE-POLICY.md' plugins/engineering/skills/hspec-grill/SKILL.md` reports >= 1.]]>
    - <![CDATA[`grep -c 'shared/PRECONDITIONS.md' plugins/engineering/skills/hspec-grill/SKILL.md` reports >= 1.]]>
    - <![CDATA[Net line-count reduction: the file is at least 20 lines shorter than before the task ran (`git diff --stat HEAD~1 plugins/engineering/skills/hspec-grill/SKILL.md` should show net negative line delta).]]>
    - <![CDATA[Frontmatter unchanged: `awk '/^---$/{n++; if (n==2) exit} {print}' plugins/engineering/skills/hspec-grill/SKILL.md | diff - <(awk '/^---$/{n++; if (n==2) exit} {print}' <(git show HEAD~1:plugins/engineering/skills/hspec-grill/SKILL.md))` is empty.]]>
  </verification_criteria>
  <notes><![CDATA[hspec-grill consumes 4 of the 5 shared docs (everything except research-schema.json — schema lives in web-research-adjacent skills, T-11). One atomic commit covers all four references.]]></notes>
</task>

<task id="T-07">
  <name>Migrate hspec-create-plan skill to reference shared/ files</name>
  <description><![CDATA[
Update plugins/engineering/skills/hspec-create-plan/SKILL.md (and PLAN-FORMAT.md if it carries any of
the duplicated payloads — verify with grep before editing). Replacements:

  1. Commit-protocol recipe block (audit refs 235-313, F-DUP-01) -> reference COMMIT-PROTOCOL.md.
  2. Forbidden-patterns list (audit refs 348-358, F-DUP-02) -> reference COMMIT-FORBIDDEN.md.
  3. Stage list enumeration (audit refs 350-354, F-DUP-07) -> drop peer-stage enumeration; reference
     COMMIT-PROTOCOL.md.
  4. Language-policy boilerplate (audit lists ~10 inline copies at lines 18,26,42,56,64,191,215,271,
     279,312 for F-DUP-03) -> collapse to ONE reference line near the top of the SKILL.md body.
  5. Web-research scope disclaimer (audit refs 407-415, F-DUP-05) -> reference PRECONDITIONS.md
     (Web-research scope disclaimer).
  6. Pre-conditions within-file duplication (audit refs 8-42 vs 54-65, F-DUP-04) -> collapse the two
     near-copies into a single top-of-file block that itself references PRECONDITIONS.md. Per the
     audit's recommendation, "pure within-file dedup, no shared file needed" — but we are still routing
     the canonical preconditions through PRECONDITIONS.md so future audits see one place.

Scope discipline: same as T-06 — no frontmatter changes, no body splits, no invocation-line changes.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-create-plan/SKILL.md
    - plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md
  </files_to_touch>
  <depends_on>T-01, T-02, T-03, T-04</depends_on>
  <verification_criteria>
    - <![CDATA[`grep -c 'shared/COMMIT-PROTOCOL.md' plugins/engineering/skills/hspec-create-plan/SKILL.md` reports >= 1.]]>
    - <![CDATA[`grep -c 'shared/COMMIT-FORBIDDEN.md' plugins/engineering/skills/hspec-create-plan/SKILL.md` reports >= 1.]]>
    - <![CDATA[`grep -c 'shared/LANGUAGE-POLICY.md' plugins/engineering/skills/hspec-create-plan/SKILL.md` reports >= 1.]]>
    - <![CDATA[`grep -c 'shared/PRECONDITIONS.md' plugins/engineering/skills/hspec-create-plan/SKILL.md` reports >= 1.]]>
    - <![CDATA[Within-file precondition dedup: the SKILL.md contains AT MOST ONE H2/H3 block whose title contains the word "Pre-condition" or "Precondition" (case-insensitive). Asserted via `grep -ciE '^(#+)\s*pre[- ]?condition' plugins/engineering/skills/hspec-create-plan/SKILL.md` which should report 0 or 1, NOT 2 or more.]]>
    - <![CDATA[Frontmatter unchanged: same `awk`/`diff` check as T-06 against this file.]]>
  </verification_criteria>
  <notes><![CDATA[This is the highest-leverage migration in Wave 2 because hspec-create-plan has the most inline language-policy duplication (~10 copies) and a within-file precondition duplication. Expect this task's diff to dominate the line-count reduction for phase 04. PLAN-FORMAT.md is included in files_to_touch defensively — if it has zero duplicated payloads on inspection, leave it untouched but record the verification in the commit message.]]></notes>
</task>

<task id="T-08">
  <name>Migrate hspec-audit skill to reference shared/ files</name>
  <description><![CDATA[
Update plugins/engineering/skills/hspec-audit/SKILL.md. Replacements:

  1. Commit-protocol recipe block (audit refs 172-223, F-DUP-01) -> reference COMMIT-PROTOCOL.md.
  2. Forbidden-patterns list (audit refs 118-124, F-DUP-02) -> reference COMMIT-FORBIDDEN.md.
  3. Stage list enumeration (audit refs 139,148,216, F-DUP-07) -> drop peer-stage enumeration;
     reference COMMIT-PROTOCOL.md.
  4. Language-policy boilerplate (audit lists ~7 inline copies at 12,14,42,103-105,157,191 for
     F-DUP-03) -> collapse to ONE reference line.
  5. Web-research scope disclaimer (audit refs 275-279, F-DUP-05) -> reference PRECONDITIONS.md.
  6. Pre-conditions within-file duplication (audit refs 8-23 vs 36-43, F-DUP-04) -> collapse to a
     single top-of-file block that references PRECONDITIONS.md.

Scope discipline: same as T-06.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-audit/SKILL.md
  </files_to_touch>
  <depends_on>T-01, T-02, T-03, T-04</depends_on>
  <verification_criteria>
    - <![CDATA[`grep -c 'shared/COMMIT-PROTOCOL.md' plugins/engineering/skills/hspec-audit/SKILL.md` reports >= 1.]]>
    - <![CDATA[`grep -c 'shared/COMMIT-FORBIDDEN.md' plugins/engineering/skills/hspec-audit/SKILL.md` reports >= 1.]]>
    - <![CDATA[`grep -c 'shared/LANGUAGE-POLICY.md' plugins/engineering/skills/hspec-audit/SKILL.md` reports >= 1.]]>
    - <![CDATA[`grep -c 'shared/PRECONDITIONS.md' plugins/engineering/skills/hspec-audit/SKILL.md` reports >= 1.]]>
    - <![CDATA[`grep -ciE '^(#+)\s*pre[- ]?condition' plugins/engineering/skills/hspec-audit/SKILL.md` reports 0 or 1.]]>
    - <![CDATA[Frontmatter unchanged: same `awk`/`diff` check.]]>
  </verification_criteria>
  <notes><![CDATA[Symmetric to T-07 in scope; smaller diff expected since hspec-audit has ~7 language-policy copies vs hspec-create-plan's ~10.]]></notes>
</task>

<task id="T-09">
  <name>Migrate hspec-implement-plan skill to reference shared/ files (incl. F-DUP-09 worktree stage chain)</name>
  <description><![CDATA[
Update plugins/engineering/skills/hspec-implement-plan/SKILL.md. Replacements:

  1. Commit-protocol recipe blocks (audit refs 321-368 AND 480-516 for F-DUP-01 — note this skill has
     TWO copies of the commit recipe inside one file) -> collapse to ONE reference to
     COMMIT-PROTOCOL.md, removing both inline copies.
  2. Forbidden-patterns list (audit refs 565-577, F-DUP-02) -> reference COMMIT-FORBIDDEN.md.
  3. Language-policy boilerplate (F-DUP-03 inline copies, count via grep before editing) -> collapse
     to ONE reference line.
  4. Worktree stage chain (audit refs 232-245 AND 301-311 for F-DUP-09) -> remove the inline stage
     chain (the one that documents `dispatched -> executor-finished-verifier-pending ->
     verifier-passed/flagged-* -> committed -> merged`) and replace with a single reference line:
     `Worktree stage transitions: see plugins/engineering/shared/COMMIT-PROTOCOL.md (Worktree stage
     transitions).` Per T-01, COMMIT-PROTOCOL.md picked THIS chain as canonical, so the content is
     preserved authoritatively in the shared file.

Scope discipline: same as T-06.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-implement-plan/SKILL.md
  </files_to_touch>
  <depends_on>T-01, T-02, T-03</depends_on>
  <verification_criteria>
    - <![CDATA[`grep -c 'shared/COMMIT-PROTOCOL.md' plugins/engineering/skills/hspec-implement-plan/SKILL.md` reports >= 1.]]>
    - <![CDATA[`grep -c 'shared/COMMIT-FORBIDDEN.md' plugins/engineering/skills/hspec-implement-plan/SKILL.md` reports >= 1.]]>
    - <![CDATA[`grep -c 'shared/LANGUAGE-POLICY.md' plugins/engineering/skills/hspec-implement-plan/SKILL.md` reports >= 1.]]>
    - <![CDATA[Worktree stage chain inlined verbiage removed: `grep -c 'dispatched -> executor-finished-verifier-pending' plugins/engineering/skills/hspec-implement-plan/SKILL.md` reports 0 (the literal chain is no longer inlined — only referenced via the shared file).]]>
    - <![CDATA[Commit recipe is no longer duplicated within the file: `grep -ciE '^(#+).*commit[- ]protocol' plugins/engineering/skills/hspec-implement-plan/SKILL.md` reports 0 or 1.]]>
    - <![CDATA[Frontmatter unchanged: same `awk`/`diff` check.]]>
  </verification_criteria>
  <notes><![CDATA[Note: F-DUP-09 has two halves — script side (hspec-state.sh) and skill side (this file). The script side is structurally resolved by the SDK phase: the legacy hspec-state.sh is now a deprecation shim, and the SDK's `hspec state stages` is the runtime source. T-01 made COMMIT-PROTOCOL.md the documentation source. This task removes the inline drift from the skill side. F-DUP-09 is fully addressed after this task lands.]]></notes>
</task>

<task id="T-10">
  <name>Migrate hspec-update-ticket and hspec-new-task skills to reference shared/ files</name>
  <description><![CDATA[
Update two skill folders in one atomic task because both are small consumers of the same subset of
shared docs (no overlap with the larger T-07/T-08/T-09 footprints):

  A. plugins/engineering/skills/hspec-update-ticket/SKILL.md:
     1. Commit-protocol recipe block (audit refs 200-252, F-DUP-01) -> reference COMMIT-PROTOCOL.md.
     2. Language-policy boilerplate (F-DUP-03, count via grep) -> reference LANGUAGE-POLICY.md.

  B. plugins/engineering/skills/hspec-new-task/SKILL.md:
     1. Commit-protocol terminal step (audit refs "terminal commit step", F-DUP-01) -> reference
        COMMIT-PROTOCOL.md.
     2. Language-policy boilerplate (F-DUP-03) -> reference LANGUAGE-POLICY.md.
     3. Pre-conditions within-file duplication (audit refs 18-32 vs 96-101, F-DUP-04) -> collapse to a
        single top-of-file block referencing PRECONDITIONS.md.

Scope discipline: same as T-06. Two separate logical groups but ONE task because the grouping decision
locked in this plan (file + consumer level, ~12 tasks total per D8) requires consolidating small
consumers into shared tasks to hit the ~12-task target without padding.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-update-ticket/SKILL.md
    - plugins/engineering/skills/hspec-new-task/SKILL.md
  </files_to_touch>
  <depends_on>T-01, T-03, T-04</depends_on>
  <verification_criteria>
    - <![CDATA[`grep -c 'shared/COMMIT-PROTOCOL.md' plugins/engineering/skills/hspec-update-ticket/SKILL.md` reports >= 1.]]>
    - <![CDATA[`grep -c 'shared/LANGUAGE-POLICY.md' plugins/engineering/skills/hspec-update-ticket/SKILL.md` reports >= 1.]]>
    - <![CDATA[`grep -c 'shared/COMMIT-PROTOCOL.md' plugins/engineering/skills/hspec-new-task/SKILL.md` reports >= 1.]]>
    - <![CDATA[`grep -c 'shared/LANGUAGE-POLICY.md' plugins/engineering/skills/hspec-new-task/SKILL.md` reports >= 1.]]>
    - <![CDATA[`grep -c 'shared/PRECONDITIONS.md' plugins/engineering/skills/hspec-new-task/SKILL.md` reports >= 1.]]>
    - <![CDATA[`grep -ciE '^(#+)\s*pre[- ]?condition' plugins/engineering/skills/hspec-new-task/SKILL.md` reports 0 or 1.]]>
    - <![CDATA[Frontmatter unchanged in both files: same `awk`/`diff` check.]]>
  </verification_criteria>
  <notes><![CDATA[Grouping rationale: each individual skill here has 2-3 shared references and no within-file conflicts that the other doesn't share. Two-file atomic commit fits "one consumer skill = one task" intent while respecting the ~12-task target.]]></notes>
</task>

<task id="T-11">
  <name>Wire research-schema.json consumers (cmd-research.sh + web-research/SKILL.md) and migrate hspec-research, web-research, hspec-pr-comments-review language-policy references</name>
  <description><![CDATA[
This task does double-duty because the consumers of shared/lib/research-schema.json overlap with the
language-policy consumers in the same research/web-research skill folders. Two parts:

Part A — research-schema.json wiring (F-DUP-06):
  - Update plugins/engineering/lib/cmd-research.sh (the SDK research namespace, from phase 03) so the
    jq validators read the schema from plugins/engineering/shared/lib/research-schema.json instead of
    embedding the schema inline. Equivalent of `jq --slurpfile schema plugins/engineering/shared/lib/
    research-schema.json '...'`. Verify cmd-research.bats still passes — if behavior diverges, fix the
    test to use the shared schema as the source-of-truth (the test was a parity test against the legacy
    script's inline schema in phase 03; with the schema now in a file, the test asserts the file is the
    source).
  - Update plugins/engineering/skills/web-research/SKILL.md to replace the inline schema string at
    audit-refs 75 and 92 with a reference: "Output schema: see plugins/engineering/shared/lib/
    research-schema.json." Skills consuming web-research that need to paste the schema into
    briefing.output_schema can `cat` the file at runtime.
  - The legacy script plugins/engineering/scripts/research-dispatch.sh is a deprecation shim after
    phase 03 (lives until phase 06) — DO NOT touch its body in this task. Its inline schema lines
    (audit-refs 401-427 and 365-372) are no longer executed since the shim execs the SDK. Leave the
    shim alone.

Part B — language-policy and PRECONDITIONS references for the research-flavored consumers:
  - plugins/engineering/skills/web-research/SKILL.md: collapse inline language-policy copies (F-DUP-03)
    to one reference line. PRECONDITIONS web-research disclaimer: per T-04 web-research/SKILL.md is the
    CANONICAL source for the disclaimer, so its own copy stays — but it should add a small "shared
    consumers reference this section via shared/PRECONDITIONS.md" note for discoverability.
  - plugins/engineering/skills/hspec-research/SKILL.md: collapse language-policy copies (F-DUP-03, audit
    line range 15-17) to one reference; replace web-research scope disclaimer (F-DUP-05, audit line
    range 15-17) with a reference to PRECONDITIONS.md.
  - plugins/engineering/skills/hspec-pr-comments-review/SKILL.md: collapse language-policy copies
    (F-DUP-03) to one reference line. The working-tree-clean precondition (F-DUP-10, audit refs 43-44)
    is handled in T-12, NOT here, so this task touches hspec-pr-comments-review ONLY for the language
    policy.

Scope discipline: same as T-06 — body-level edits only, no frontmatter, no splits.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/lib/cmd-research.sh
    - plugins/engineering/tests/cmd-research.bats
    - plugins/engineering/skills/web-research/SKILL.md
    - plugins/engineering/skills/hspec-research/SKILL.md
    - plugins/engineering/skills/hspec-pr-comments-review/SKILL.md
  </files_to_touch>
  <depends_on>T-03, T-04, T-05</depends_on>
  <verification_criteria>
    - <![CDATA[`grep -q 'shared/lib/research-schema.json' plugins/engineering/lib/cmd-research.sh`.]]>
    - <![CDATA[`plugins/engineering/tests/run-bats.sh plugins/engineering/tests/cmd-research.bats` exits 0.]]>
    - <![CDATA[`grep -q 'shared/lib/research-schema.json' plugins/engineering/skills/web-research/SKILL.md`.]]>
    - <![CDATA[`grep -c 'shared/LANGUAGE-POLICY.md' plugins/engineering/skills/web-research/SKILL.md` reports >= 1.]]>
    - <![CDATA[`grep -c 'shared/LANGUAGE-POLICY.md' plugins/engineering/skills/hspec-research/SKILL.md` reports >= 1.]]>
    - <![CDATA[`grep -c 'shared/PRECONDITIONS.md' plugins/engineering/skills/hspec-research/SKILL.md` reports >= 1.]]>
    - <![CDATA[`grep -c 'shared/LANGUAGE-POLICY.md' plugins/engineering/skills/hspec-pr-comments-review/SKILL.md` reports >= 1.]]>
    - <![CDATA[Legacy shim untouched: `git diff HEAD plugins/engineering/scripts/research-dispatch.sh` is empty (the shim is not modified).]]>
    - <![CDATA[Frontmatter unchanged in all three SKILL.md files: same `awk`/`diff` check applied to each.]]>
  </verification_criteria>
  <notes><![CDATA[Grouping rationale: the schema wiring (Part A) requires editing cmd-research.sh + cmd-research.bats + web-research/SKILL.md, and all three are inside the same research-flavored skill cluster as hspec-research and hspec-pr-comments-review for language-policy purposes. One atomic commit covers the schema cutover and the research-cluster language-policy migration. The shim file research-dispatch.sh is explicitly untouched — its delete happens in phase 06 (B-05) per D7.]]></notes>
</task>

<task id="T-12">
  <name>Migrate working-tree-clean precondition across hspec-open-ticket, hspec-nuke, hspec-pr-comments-review, hspec-ship</name>
  <description><![CDATA[
F-DUP-10 finale: replace inline "working-tree-clean" precondition restatements with a single reference
to plugins/engineering/shared/PRECONDITIONS.md (Universal preconditions section), across four small
consumer skill folders the audit lists explicitly:

  - plugins/engineering/skills/hspec-open-ticket/SKILL.md (audit ref line 32)
  - plugins/engineering/skills/hspec-nuke/SKILL.md (audit ref line 19)
  - plugins/engineering/skills/hspec-pr-comments-review/SKILL.md (audit ref lines 43-44)
  - plugins/engineering/skills/hspec-ship/SKILL.md (audit ref "preflight" section)

For each file, find the inline working-tree-clean precondition (typically a sentence like "Pre-condition:
working tree must be clean" or "Run assert-clean-tree.sh before starting") and replace it with:
"Preconditions: see plugins/engineering/shared/PRECONDITIONS.md."

If the skill ALSO has inline language-policy copies (F-DUP-03), collapse them in the same edit. This is
the last cleanup pass — after this task lands, the audit's ten Axis-A findings are fully covered. Note
that hspec-pr-comments-review's language-policy migration was already done in T-11, so this task only
touches its working-tree-clean line.

Scope discipline: same as T-06.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-open-ticket/SKILL.md
    - plugins/engineering/skills/hspec-nuke/SKILL.md
    - plugins/engineering/skills/hspec-pr-comments-review/SKILL.md
    - plugins/engineering/skills/hspec-ship/SKILL.md
  </files_to_touch>
  <depends_on>T-04</depends_on>
  <verification_criteria>
    - <![CDATA[`grep -c 'shared/PRECONDITIONS.md' plugins/engineering/skills/hspec-open-ticket/SKILL.md` reports >= 1.]]>
    - <![CDATA[`grep -c 'shared/PRECONDITIONS.md' plugins/engineering/skills/hspec-nuke/SKILL.md` reports >= 1.]]>
    - <![CDATA[`grep -c 'shared/PRECONDITIONS.md' plugins/engineering/skills/hspec-pr-comments-review/SKILL.md` reports >= 1.]]>
    - <![CDATA[`grep -c 'shared/PRECONDITIONS.md' plugins/engineering/skills/hspec-ship/SKILL.md` reports >= 1.]]>
    - <![CDATA[Phase-04 global completeness: across the entire plugins/engineering/skills/ tree, every skill that the audit cited as containing a duplicated payload now contains at least one shared/ reference: `for f in plugins/engineering/skills/hspec-grill plugins/engineering/skills/hspec-create-plan plugins/engineering/skills/hspec-audit plugins/engineering/skills/hspec-implement-plan plugins/engineering/skills/hspec-update-ticket plugins/engineering/skills/hspec-new-task plugins/engineering/skills/web-research plugins/engineering/skills/hspec-research plugins/engineering/skills/hspec-pr-comments-review plugins/engineering/skills/hspec-open-ticket plugins/engineering/skills/hspec-nuke plugins/engineering/skills/hspec-ship; do grep -rq 'plugins/engineering/shared/' "$f" || { echo "MISSING shared ref under: $f"; exit 1; }; done` exits 0.]]>
    - <![CDATA[Frontmatter unchanged across all four files: same `awk`/`diff` check applied to each.]]>
  </verification_criteria>
  <notes><![CDATA[Final task of phase 04. The global completeness assertion in the last verification is the phase-level "all audit Axis-A consumers wired" gate — if it fails, an earlier Wave-2 task missed a file and needs follow-up. After T-12 lands, ALL ten F-DUP-* findings are addressed: F-DUP-01/02/03/04/05/06/10 by direct migration; F-DUP-07/08/09 by structural resolution via the phase-03 SDK cutover plus T-01 (canonical stage list) plus T-09 (worktree-chain inline removal).]]></notes>
</task>
