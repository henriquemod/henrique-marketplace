---
plan_id: 2026-05-17-ui-research-gate-apos-grill-com-codex-e-visual-co/phase-03-wire-gatekeeper-and-grill-heuristics
task_slug: 2026-05-17-ui-research-gate-apos-grill-com-codex-e-visual-co
mode: multi-phase
phase: 03-wire-gatekeeper-and-grill-heuristics
generated: 2026-05-17
iteration: 1
---

# PLAN — Phase 03: wire gatekeeper and grill heuristics

## Summary

Phase 03 composes the sibling skills shipped in phases 01 (`/engineering:hspec-research`) and 02 (`/engineering:hspec-ui-research`) into a uniform pre-plan gate. It introduces the declarative `check-gates.sh` script (D10), extends `hspec-state.sh` with the `ui` schema block + lazy migration default (D3 + FINDINGS "Open for planner" item), adds the grill synthesis-check heuristic for UI (D4) and persists `state.json.{ui,research}.required` via `AskUserQuestion`, and turns `hspec-create-plan` into a pure gatekeeper that consumes `check-gates.sh` and accepts `--skip-ui-phase` / `--skip-research` (D12). Out of scope: the sibling skill internals themselves and any state-machine status change (D11).

## Tasks

<task id="T-01">
  <name>Extend hspec-state.sh schema doc with the ui block</name>
  <description><![CDATA[
Extend the in-script schema documentation block (the comment header that already describes `research`) in `plugins/engineering/scripts/hspec-state.sh` to also document the `ui` block as a flat top-level concern with the single field `required: bool`, mirroring the precedent set for `research` by phase 01. This is purely doc/schema — `hspec-state.sh` does not need a new subcommand to write the field: per D3, the value is written by the grill via `add-decision`-adjacent jq mutation (handled in T-04) and read by `check-gates.sh` (T-02). The doc must explicitly state: (a) `ui.required` is a boolean; (b) absence means "unmigrated task" and MUST be treated as `required: false` by readers (D3 default for tasks predating the schema, per FINDINGS "Open for planner"); (c) `ui` completion is inferred from presence of `UI-RESEARCH.md` in the task folder, NOT from a `completed` field; (d) "skip" is a runtime flag of `hspec-create-plan` (`--skip-ui-phase`), never persisted. The script's existing `set-ship-fields`-style subcommands remain unchanged; no new bash subcommand is added here.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/hspec-state.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - <![CDATA[`grep -E '^#.*ui\b' plugins/engineering/scripts/hspec-state.sh` returns at least one line describing the `ui` block.]]>
    - <![CDATA[`grep -E 'required.*bool' plugins/engineering/scripts/hspec-state.sh | grep -i ui` matches.]]>
    - <![CDATA[`grep -E 'UI-RESEARCH\.md' plugins/engineering/scripts/hspec-state.sh` matches the line documenting artifact-on-disk-as-truth.]]>
    - <![CDATA[`bash -n plugins/engineering/scripts/hspec-state.sh` exits 0 (no syntax regression).]]>
  </verification_criteria>
  <notes><![CDATA[Decisions: D3 (schema shape) and FINDINGS "Open for planner" migration default. No behavioural change to subcommands — pure doc/schema update.]]></notes>
</task>

<task id="T-02">
  <name>Implement plugins/engineering/scripts/check-gates.sh</name>
  <description><![CDATA[
Create a new declarative script `plugins/engineering/scripts/check-gates.sh` that hspec-create-plan calls once per invocation to determine which gates block planning. Contract:

INPUT (flags):
- `--skip ui` / `--skip research` (repeatable) — gates excluded from blocking this invocation. Mirrors the CLI surface chosen in D12.
- Operates on the currently active task (resolved exactly like `hspec-state.sh`: walks up to find `.hspec/`, reads `.hspec/state.json.active_task`, then `.hspec/tasks/<slug>/state.json`).

LOGIC (declarative iteration over a hard-coded list `GATES=(ui research)` — order is the human-facing report order):
For each gate G in GATES:
  - skipped := G in --skip list → mark `skipped`
  - required := `jq -r ".${G}.required // false" <task-state>` (default false handles unmigrated tasks per D3 / FINDINGS migration item)
  - artifact_path := `.hspec/tasks/<slug>/UI-RESEARCH.md` for ui; `.hspec/tasks/<slug>/RESEARCH.md` for research
  - has_artifact := test -f <artifact_path>
  - blocking := required && !has_artifact && !skipped

OUTPUT FORMAT (chosen: JSON on stdout). Rationale to record in the script header comment: JSON is trivially consumable from `hspec-create-plan` (already uses jq elsewhere), avoids ambiguity of newline-separated streams when a future gate name contains punctuation, and naturally extends to extra metadata (artifact_path, skill_to_invoke) without a breaking format change. Exit-code-only was rejected because we need to surface per-gate state, not just a binary blocked/clear.

Stdout JSON shape:
```
{
  "active_task": "<slug>",
  "gates": [
    {
      "name": "ui",
      "required": true,
      "skipped": false,
      "has_artifact": false,
      "blocking": true,
      "artifact_path": ".hspec/tasks/<slug>/UI-RESEARCH.md",
      "skill_to_invoke": "/engineering:hspec-ui-research"
    },
    { "name": "research", ... }
  ],
  "any_blocking": true
}
```

EXIT CODES:
- 0: ran successfully (regardless of whether any gate blocks). The caller inspects `any_blocking`.
- 2: usage error (unknown flag, unknown gate name in --skip).
- 4: `.hspec/` not found (mirror hspec-state.sh code 4).
- 5: task state.json missing.
- 6: no active task.

Stderr: pt-BR diagnostics on non-zero. Stdout is always either valid JSON (exit 0) or empty (non-zero).

Implementation MUST source `lib/hspec_common.sh` for `find_hspec_root` to stay consistent with existing scripts. `set -euo pipefail` mandatory. The skill_to_invoke and artifact_path mapping lives in a per-gate case statement at the top of the script so adding a future gate is a one-spot edit.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/check-gates.sh
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - <![CDATA[`test -x plugins/engineering/scripts/check-gates.sh` — file exists and is executable.]]>
    - <![CDATA[`bash -n plugins/engineering/scripts/check-gates.sh` exits 0.]]>
    - <![CDATA[`grep -E 'GATES=\(ui research\)' plugins/engineering/scripts/check-gates.sh` matches the declarative gate list.]]>
    - <![CDATA[`grep -E '"any_blocking"' plugins/engineering/scripts/check-gates.sh` confirms the JSON key is emitted.]]>
    - <![CDATA[`grep -E 'hspec_common\.sh' plugins/engineering/scripts/check-gates.sh` confirms reuse of the common lib.]]>
    - <![CDATA[Manual smoke: against the current task (slug `2026-05-17-ui-research-gate-apos-grill-com-codex-e-visual-co`), `plugins/engineering/scripts/check-gates.sh | jq -e '.gates | length == 2'` returns truthy.]]>
    - <![CDATA[`plugins/engineering/scripts/check-gates.sh --skip ui --skip research | jq -e '.any_blocking == false'` returns truthy regardless of artifact state.]]>
    - <![CDATA[`plugins/engineering/scripts/check-gates.sh --skip bogus; [ $? -eq 2 ]` — unknown gate name in --skip fails with usage error.]]>
  </verification_criteria>
  <notes><![CDATA[Per D10: declarative iteration over [ui, research]. Per D12: --skip ui / --skip research flags. Per D3 + FINDINGS migration item: missing `ui` / `research` block defaults to `required: false` via `jq // false`. The script never WRITES state; that is the grill's job (T-04).]]></notes>
</task>

<task id="T-03">
  <name>Add lazy schema migration in hspec-create-plan gatekeeper preamble</name>
  <description><![CDATA[
Per the FINDINGS "Open for planner" migration item, tasks created before this schema existed have neither `state.json.ui` nor (in the unmigrated cases) `state.json.research`. The `check-gates.sh` script (T-02) treats missing blocks as `required: false` at READ time, but the migration design also requires that on first `hspec-create-plan` invocation the task state.json is rewritten to MATERIALIZE the blocks with `{required: false}` so downstream skills (and the grill on re-entry) can mutate them idempotently without a special-case "create-on-write" branch.

Add a small migration helper inline in `plugins/engineering/skills/hspec-create-plan/SKILL.md` documenting the exact step (NOT a new bash subcommand — keep the surface minimal). The migration step lives between "assert grilled,planning" and the new gatekeeper call (T-05). It is described in SKILL.md as:

```bash
# Lazy schema migration: backfill ui/research blocks with required:false
# for tasks predating the schema. Idempotent (jq // {required:false}).
TS=$(jq -r '.active_task' .hspec/state.json)
SF=".hspec/tasks/$TS/state.json"
TMP="$SF.tmp"
jq '
  .ui = (.ui // {required: false})
  | .research = (.research // (.research // {required: false}))
' "$SF" > "$TMP" && mv "$TMP" "$SF"
```

The migration is documented to run UNCONDITIONALLY at every invocation (the `//` operator makes it a no-op when the blocks already exist with truthy content, since `(.ui // X)` returns `.ui` whenever `.ui` is a non-null object).

This task is documentation-only — the actual SKILL.md edit incorporating the snippet happens together with the gatekeeper wiring in T-05. The purpose of splitting this out as its own task is to make the migration contract auditable and to force verification that the snippet appears exactly once.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-create-plan/SKILL.md
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - <![CDATA[`grep -c 'Lazy schema migration' plugins/engineering/skills/hspec-create-plan/SKILL.md` equals 1.]]>
    - <![CDATA[`grep -E '\.ui = \(\.ui // \{required: false\}\)' plugins/engineering/skills/hspec-create-plan/SKILL.md` matches the migration snippet.]]>
    - <![CDATA[The migration block is anchored between the `assert --expect grilled,planning` step and the `check-gates.sh` call (verifiable by line-number ordering using `grep -n`).]]>
  </verification_criteria>
  <notes><![CDATA[FINDINGS "Open for planner" migration item: tasks predating schema get `required: false` lazily on first `hspec-create-plan` invocation. Implemented as idempotent jq on-disk mutation, not as a new bash subcommand (keeps state-script surface minimal).]]></notes>
</task>

<task id="T-04">
  <name>Add synthesis-check heuristic to hspec-grill SKILL.md</name>
  <description><![CDATA[
Extend `plugins/engineering/skills/hspec-grill/SKILL.md` with a "Synthesis-check" subsection inserted immediately BEFORE the existing "When to conclude" closing `AskUserQuestion`. The synthesis-check is the deterministic step that captures the gate-required flags into `state.json.{ui,research}.required` (D4).

Algorithm (documented prose + bash sketch in SKILL.md):

1. After all decisions are locked and just before the agent would normally trigger the "Concluir/Continuar" AskUserQuestion, run a textual heuristic over TASK.md + decisions.json + FINDINGS.md.

2. UI heuristic — anchor terms travados em D4 (NÃO widen, NÃO add synonyms):
   `tela|component|layout|css|tsx|jsx|ui|botão|formulário|mockup|fluxo de usuário`
   Implementation: a single case-insensitive `grep -E -i` against the concatenated text of the three files. Match → positive signal.

3. Research heuristic — reuse the existing detection precedent from `plugins/engineering/skills/hspec-grill/FINDINGS-FORMAT.md` ("Needs external research" sub-section under "Open for planner"). Positive signal iff that sub-section is present AND non-empty in the FINDINGS.md draft the grill is about to write.

4. For EACH positive signal, fire a dedicated AskUserQuestion BEFORE the final "Concluir/Continuar". Questions are pt-BR, explicit, with a default-safe answer. Concretely:
   - UI signal positive →
     > "Detectei sinais de que essa task toca interface (anchor terms encontrados: <list>). Quer que o /engineering:hspec-create-plan exija o gate /engineering:hspec-ui-research antes de planejar?"
     > Opções: Sim (grava ui.required=true) / Não (grava ui.required=false) / Pular pergunta (grava false).
   - Research signal positive →
     > análogo, gravando research.required.

5. Persist via idempotent jq mutation (NOT a new hspec-state.sh subcommand):
   ```bash
   TS=$(jq -r '.active_task' .hspec/state.json)
   SF=".hspec/tasks/$TS/state.json"
   TMP="$SF.tmp"
   jq --argjson v <true|false> '.ui = (.ui // {}) | .ui.required = $v' "$SF" > "$TMP" && mv "$TMP" "$SF"
   ```
   (Analogous for research.)

6. Zero positive signals → silently write `{required: false}` for both blocks (idempotent migration; same shape as T-03's lazy migration so re-entry is safe).

7. Document the D4 escape hatch explicitly in SKILL.md prose: "Mesmo com `required: false`, o usuário pode invocar `/engineering:hspec-ui-research` ou `/engineering:hspec-research` manualmente. As skills irmãs NÃO exigem a flag; ela apenas força bloqueio em `hspec-create-plan`." This is the planner-defined behavior for the FINDINGS "Open for planner" item about manual invocation with `required: false`.

CRITICAL: the anchor-term list is travada per D4 — do not add synonyms, do not widen to include `react|vue|angular|html|style`. The list is verbatim.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-grill/SKILL.md
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - <![CDATA[`grep -c '## Synthesis-check' plugins/engineering/skills/hspec-grill/SKILL.md` equals 1 (or analogous heading — verify exactly one new section heading was added).]]>
    - <![CDATA[`grep -F 'tela|component|layout|css|tsx|jsx|ui|botão|formulário|mockup|fluxo de usuário' plugins/engineering/skills/hspec-grill/SKILL.md` matches the EXACT anchor-term list (no widening).]]>
    - <![CDATA[`grep -F 'Needs external research' plugins/engineering/skills/hspec-grill/SKILL.md` confirms the research-signal precedent is referenced.]]>
    - <![CDATA[`grep -E 'ui\.required.*= \$v' plugins/engineering/skills/hspec-grill/SKILL.md` shows the persistence jq snippet for ui.required.]]>
    - <![CDATA[`grep -E 'research\.required' plugins/engineering/skills/hspec-grill/SKILL.md` confirms the analogous snippet/reference for research.required.]]>
    - <![CDATA[The synthesis-check section appears BEFORE the "When to conclude" closing AskUserQuestion (line ordering check via `grep -n`).]]>
    - <![CDATA[`grep -F 'escape hatch' plugins/engineering/skills/hspec-grill/SKILL.md` OR equivalent prose confirms the D4 escape-hatch is documented: sibling skills runnable manually even with required:false.]]>
  </verification_criteria>
  <notes><![CDATA[Decisions: D2 (heuristic-then-AskUserQuestion locus is the grill), D4 (anchor-term list travada, escape hatch). The synthesis-check is the SINGLE point where state.json.{ui,research}.required gets written; check-gates.sh (T-02) only reads.]]></notes>
</task>

<task id="T-05">
  <name>Wire hspec-create-plan as gatekeeper consuming check-gates.sh and accepting --skip flags</name>
  <description><![CDATA[
Edit `plugins/engineering/skills/hspec-create-plan/SKILL.md` to:

A) Replace the current inline "Step 1.5 — Research gate (pre-planning)" section (which is already deprecated/removed by phase 01) with a NEW "Step 1.5 — Gatekeeper (pre-planning)" section that is purely a gatekeeper — it does NOT dispatch Codex itself. The new section:

  1. Documents the CLI surface: `--skip-ui-phase` and `--skip-research` per D12. Both are individual, explicit flags; no `--skip-gate <name>` generic form (D12 rationale: discoverability over abstract extensibility). The flags map onto `check-gates.sh --skip ui` / `check-gates.sh --skip research` respectively.

  2. Invokes the gatekeeper:
     ```bash
     plugins/engineering/scripts/check-gates.sh \
       [--skip ui]    # if --skip-ui-phase was passed to hspec-create-plan
       [--skip research]  # if --skip-research was passed
     ```
     Captures stdout JSON into a shell variable; parses with jq.

  3. If `any_blocking == false`: continue to Step 2 (revision loop).

  4. If `any_blocking == true`: abort with a pt-BR message that, for EACH blocking gate, points the user at the relevant sibling skill. Message template:
     ```
     Gate bloqueante: <gate_name> requer <artifact_path>.
     Rode <skill_to_invoke> primeiro, ou passe --skip-<gate-flag> para bypass explícito.
     ```
     The values come straight from the JSON (`skill_to_invoke`, `artifact_path`, `name`). Abort means: do NOT transition to `planning`. Return to caller with non-zero exit context.

  5. Explicit note: the gatekeeper NEVER mutates state. It only reads. The flags `state.json.{ui,research}.required` are written by the grill (T-04). The `--skip-*` flags are pure runtime decisions (D3) — they are NOT persisted.

B) Document the escape hatch from D4 in prose: a user may also invoke `/engineering:hspec-ui-research` or `/engineering:hspec-research` manually irrespective of `required: false`; the sibling skills do not require the flag. This is informational; the gatekeeper here only governs the `hspec-create-plan` block-or-pass decision.

C) Insert the lazy schema migration snippet from T-03 immediately before the `check-gates.sh` call so unmigrated tasks materialize their blocks first.

D) Update the skill's frontmatter `description` field to mention the new flags briefly (one phrase: "Accepts --skip-ui-phase / --skip-research").

E) Add to the "Hard rules" section a new rule: "Gatekeeper is read-only. `state.json.{ui,research}.required` is set by the grill (synthesis-check), never by this skill."

F) Update the "Anti-patterns" section to forbid inline gate execution: "❌ Running Codex / visual companion inline from this skill — gates are sibling skills (`hspec-research`, `hspec-ui-research`)."

Keep all existing behavior around the revision loop, commit-task.sh, multi-phase commits, etc. — those are untouched by phase 03.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-create-plan/SKILL.md
  </files_to_touch>
  <depends_on>T-02,T-03</depends_on>
  <verification_criteria>
    - <![CDATA[`grep -c 'Step 1.5 — Gatekeeper' plugins/engineering/skills/hspec-create-plan/SKILL.md` equals 1.]]>
    - <![CDATA[`grep -F 'check-gates.sh' plugins/engineering/skills/hspec-create-plan/SKILL.md` matches the invocation.]]>
    - <![CDATA[`grep -F -- '--skip-ui-phase' plugins/engineering/skills/hspec-create-plan/SKILL.md` matches the flag documentation.]]>
    - <![CDATA[`grep -F -- '--skip-research' plugins/engineering/skills/hspec-create-plan/SKILL.md` matches the flag documentation.]]>
    - <![CDATA[`grep -F '/engineering:hspec-ui-research' plugins/engineering/skills/hspec-create-plan/SKILL.md` references the sibling UI skill.]]>
    - <![CDATA[`grep -F '/engineering:hspec-research' plugins/engineering/skills/hspec-create-plan/SKILL.md` references the sibling research skill.]]>
    - <![CDATA[`grep -F 'any_blocking' plugins/engineering/skills/hspec-create-plan/SKILL.md` matches the JSON-key consumption documentation.]]>
    - <![CDATA[`grep -F 'Gatekeeper is read-only' plugins/engineering/skills/hspec-create-plan/SKILL.md` confirms the new Hard rule.]]>
    - <![CDATA[`grep -F 'escape hatch' plugins/engineering/skills/hspec-create-plan/SKILL.md` OR equivalent prose confirms D4 manual-invocation hatch is documented.]]>
    - <![CDATA[The OLD "Step 1.5 — Research gate (pre-planning)" Codex-dispatching section has been REMOVED (verifiable by `grep -F 'Codex-only, deterministico' plugins/engineering/skills/hspec-create-plan/SKILL.md` returning no match) — phase 01 already extracted it; phase 03 confirms it is gone and replaced by the gatekeeper section.]]>
    - <![CDATA[`grep -F 'Running Codex / visual companion inline' plugins/engineering/skills/hspec-create-plan/SKILL.md` matches the new anti-pattern entry.]]>
  </verification_criteria>
  <notes><![CDATA[Decisions: D1 (gatekeeper-only), D10 (check-gates.sh single shared script), D12 (per-gate explicit flags), D4 (escape hatch documented here too for completeness). This task assumes phase 01 already removed the inline research-gate Codex flow; phase 03 only re-shapes the surrounding text into a uniform "Gatekeeper" section and adds the UI flag.]]></notes>
</task>

<task id="T-06">
  <name>End-to-end smoke verification of phase 03 wiring</name>
  <description><![CDATA[
Pure verification task — no source edits. Confirms that the four upstream tasks compose correctly against the current active task's on-disk state.

Steps:

1. Run `plugins/engineering/scripts/check-gates.sh` against the active task with NO flags. Confirm:
   - exit 0
   - stdout is valid JSON
   - `.gates | length == 2`
   - `.gates[].name` is exactly `["ui","research"]` in that order
   - each gate's `artifact_path` and `skill_to_invoke` map correctly

2. Run with `--skip ui --skip research`. Confirm `.any_blocking == false`.

3. Manually inspect `.hspec/tasks/<slug>/state.json` of the active task to confirm the lazy migration snippet from T-03, when run via copy-paste against the live state, produces `{ui:{required:false}, research:{...}}` shapes (idempotently).

4. Inspect SKILL.md for `hspec-grill` and confirm the synthesis-check section is reachable from the grill's "When to conclude" flow (textual review).

5. Inspect SKILL.md for `hspec-create-plan` and confirm the Step 1.5 gatekeeper section comes BEFORE Step 2 (revision loop) and AFTER the state assert/migration.

This task produces no artifact other than a written confirmation in the implementer's commit body (handled by the wave executor) that all five checks passed. Failure of any check forces a return to the corresponding upstream task.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/check-gates.sh
    - plugins/engineering/skills/hspec-create-plan/SKILL.md
    - plugins/engineering/skills/hspec-grill/SKILL.md
  </files_to_touch>
  <depends_on>T-02,T-03,T-04,T-05</depends_on>
  <verification_criteria>
    - <![CDATA[`plugins/engineering/scripts/check-gates.sh | jq -e '.gates | map(.name) == ["ui","research"]'` returns truthy.]]>
    - <![CDATA[`plugins/engineering/scripts/check-gates.sh --skip ui --skip research | jq -e '.any_blocking == false'` returns truthy.]]>
    - <![CDATA[`plugins/engineering/scripts/check-gates.sh | jq -e '.gates[] | select(.name == "ui") | .skill_to_invoke == "/engineering:hspec-ui-research"'` returns truthy.]]>
    - <![CDATA[`plugins/engineering/scripts/check-gates.sh | jq -e '.gates[] | select(.name == "research") | .artifact_path | endswith("/RESEARCH.md")'` returns truthy.]]>
    - <![CDATA[Line-ordering check via `grep -n` confirms in plugins/engineering/skills/hspec-create-plan/SKILL.md: `assert --expect grilled,planning` line < `Lazy schema migration` line < `check-gates.sh` line < `## Step 2` line.]]>
    - <![CDATA[Line-ordering check via `grep -n` confirms in plugins/engineering/skills/hspec-grill/SKILL.md: `Synthesis-check` line < `When to conclude` line < `Concluir sessão` line.]]>
  </verification_criteria>
  <notes><![CDATA[Pure verification gate. No file mutations. Catches integration drift between T-02..T-05 before the phase commit.]]></notes>
</task>
