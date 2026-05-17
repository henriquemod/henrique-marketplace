---
plan_id: 2026-05-17-ui-research-gate-apos-grill-com-codex-e-visual-co/phase-02
task_slug: 2026-05-17-ui-research-gate-apos-grill-com-codex-e-visual-co
mode: multi-phase
phase: 02-build-hspec-ui-research-skill
generated: 2026-05-17
iteration: 1
---

# PLAN: Phase 02 — build-hspec-ui-research-skill

## Summary

Greenfield build of `/engineering:hspec-ui-research` skill under `plugins/engineering/skills/hspec-ui-research/`. Three concerns: (a) port `brainstorming/scripts/` bundle co-located and apply RESEARCH.md remediations (SIGINT/SIGTERM trap, namespace rename, usage strings); (b) author the skill text files (SKILL.md magro orchestrator, VISUAL-COMPANION.md ported integral, UI-RESEARCH-PROMPT.md Codex briefing); (c) wire orchestration semantics in SKILL.md: background Codex via `research-dispatch.sh --background`, foreground visual companion (brainstorming etapas 2-4 subset only), stamp-file polling with escalating timeout, and synthesis into `UI-RESEARCH.md` at task root with raw outputs preserved under `ui-research/raw/`.

Out of scope (phase 03): `check-gates.sh`, `state.json.ui` schema, grill heuristic, `hspec-create-plan` blocking wiring, `--skip-*` flags. Out of scope (phase 01): touching `hspec-create-plan/SKILL.md` Step 1.5.

Per D11, this skill does NOT transition task status. Per D8, scripts are canonical inside the plugin (no symlinks to `brainstorming/`).

## Tasks

<task id="T-01">
  <name>Create skill directory scaffold</name>
  <description><![CDATA[
Create the empty directory tree for the new skill: `plugins/engineering/skills/hspec-ui-research/` with a `scripts/` subdirectory. This task only establishes the layout — concrete file contents arrive in later tasks. Creating the scaffold as its own task lets later tasks parallelize independent file authoring without racing on `mkdir`.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-ui-research/.gitkeep
    - plugins/engineering/skills/hspec-ui-research/scripts/.gitkeep
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `test -d plugins/engineering/skills/hspec-ui-research/scripts` returns 0.
    - `ls plugins/engineering/skills/hspec-ui-research/` lists at least the scripts directory.
  </verification_criteria>
  <notes><![CDATA[The two .gitkeep files may be deleted by later tasks once real files land in each directory — they exist only to make the empty dirs commitable.]]></notes>
</task>

<task id="T-02">
  <name>Port server.cjs with SIGINT/SIGTERM trap</name>
  <description><![CDATA[
Copy `brainstorming/scripts/server.cjs` to `plugins/engineering/skills/hspec-ui-research/scripts/server.cjs` unchanged in behaviour, then add the RESEARCH.md HIGH-priority remediation: register `process.on('SIGINT', ...)` and `process.on('SIGTERM', ...)` handlers that invoke the existing `shutdown(reason)` function (defined around line 301 in the source). This closes the gap that RESEARCH.md flagged: signals currently kill the Node process without removing `state/server-info` or writing `state/server-stopped`. The asset-loading code (`path.join(__dirname, 'frame-template.html')`, `path.join(__dirname, 'helper.js')`) must remain unchanged — co-location with the other ported files in `scripts/` preserves the contract.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-ui-research/scripts/server.cjs
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - `grep -q "process.on('SIGINT'" plugins/engineering/skills/hspec-ui-research/scripts/server.cjs` returns 0.
    - `grep -q "process.on('SIGTERM'" plugins/engineering/skills/hspec-ui-research/scripts/server.cjs` returns 0.
    - <![CDATA[`grep -q "path.join(__dirname, 'frame-template.html')" plugins/engineering/skills/hspec-ui-research/scripts/server.cjs` returns 0 (asset coupling preserved).]]>
    - `grep -q "function shutdown" plugins/engineering/skills/hspec-ui-research/scripts/server.cjs` returns 0.
    - Both SIGINT and SIGTERM handlers call `shutdown(...)` with a reason string (grep for `shutdown(` inside the handler body).
  </verification_criteria>
  <notes><![CDATA[RESEARCH.md item: "Adicionar tratamento explicito de SIGINT e SIGTERM no processo servidor". Prefer in-process handlers per the recommendation rather than an external wrapper, because stop-server.sh also relies on SIGTERM.]]></notes>
</task>

<task id="T-03">
  <name>Port helper.js and frame-template.html unchanged</name>
  <description><![CDATA[
Copy `brainstorming/scripts/helper.js` and `brainstorming/scripts/frame-template.html` byte-for-byte into `plugins/engineering/skills/hspec-ui-research/scripts/`. RESEARCH.md confirmed these have no CWD coupling: helper.js only uses `window.location.host` for the WS URL, and frame-template.html is loaded by server.cjs via `__dirname`. No edits needed; co-location is the contract.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-ui-research/scripts/helper.js
    - plugins/engineering/skills/hspec-ui-research/scripts/frame-template.html
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - `diff brainstorming/scripts/helper.js plugins/engineering/skills/hspec-ui-research/scripts/helper.js` produces no output.
    - `diff brainstorming/scripts/frame-template.html plugins/engineering/skills/hspec-ui-research/scripts/frame-template.html` produces no output.
    - `grep -q "window.location.host" plugins/engineering/skills/hspec-ui-research/scripts/helper.js` returns 0.
  </verification_criteria>
</task>

<task id="T-04">
  <name>Port start-server.sh with hspec namespace and updated usage</name>
  <description><![CDATA[
Copy `brainstorming/scripts/start-server.sh` to `plugins/engineering/skills/hspec-ui-research/scripts/start-server.sh` and apply RESEARCH.md HIGH-priority remediations:

1. Change the persistent session root (currently around line 81) from `${PROJECT_DIR}/.superpowers/brainstorm/${SESSION_ID}` to an hspec namespace: `${PROJECT_DIR}/.hspec/ui-research-sessions/${SESSION_ID}`. The `/tmp/brainstorm-${SESSION_ID}` ephemeral fallback may be renamed to `/tmp/hspec-ui-research-${SESSION_ID}` for consistency.
2. Rewrite the usage/comment block at lines 3-15 so it no longer references `.superpowers/brainstorm/`; describe it as the hspec UI research visual-companion server.
3. Preserve `SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)` and the `cd "$SCRIPT_DIR"` before `node server.cjs` — that is what makes co-location work and protects against arbitrary CWD.
4. Preserve the `BRAINSTORM_DIR` / `BRAINSTORM_HOST` / `BRAINSTORM_URL_HOST` / `BRAINSTORM_OWNER_PID` env-var contract with server.cjs unchanged (server.cjs still reads those names).
5. Preserve the OWNER_PID derivation logic (grandparent pid) and the `BRAINSTORM_OWNER_PID` export, since server.cjs polls owner liveness.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-ui-research/scripts/start-server.sh
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - `grep -q ".hspec/ui-research-sessions" plugins/engineering/skills/hspec-ui-research/scripts/start-server.sh` returns 0.
    - `grep -q ".superpowers/brainstorm" plugins/engineering/skills/hspec-ui-research/scripts/start-server.sh` returns NON-zero (namespace fully removed).
    - `grep -q 'SCRIPT_DIR=' plugins/engineering/skills/hspec-ui-research/scripts/start-server.sh` returns 0 (co-location preserved).
    - `grep -q 'cd "$SCRIPT_DIR"' plugins/engineering/skills/hspec-ui-research/scripts/start-server.sh` returns 0.
    - `grep -q 'node server.cjs' plugins/engineering/skills/hspec-ui-research/scripts/start-server.sh` returns 0.
    - `grep -q 'BRAINSTORM_OWNER_PID' plugins/engineering/skills/hspec-ui-research/scripts/start-server.sh` returns 0 (env contract with server.cjs preserved).
    - Header/usage comment block does not mention `.superpowers` or `brainstorm/` (manual grep).
    - `test -x plugins/engineering/skills/hspec-ui-research/scripts/start-server.sh` returns 0 (executable bit preserved).
  </verification_criteria>
  <notes><![CDATA[The BRAINSTORM_* env-var names are intentionally NOT renamed in this phase: server.cjs reads them as-is and renaming would balloon the diff. RESEARCH.md confirms the env-var contract is portable; only the on-disk namespace and the human-facing comments must change.]]></notes>
</task>

<task id="T-05">
  <name>Port stop-server.sh with updated usage string</name>
  <description><![CDATA[
Copy `brainstorming/scripts/stop-server.sh` to `plugins/engineering/skills/hspec-ui-research/scripts/stop-server.sh` and rewrite the usage/comment block at lines 5-7 to remove references to `.superpowers/brainstorm/`. Preserve the SIGTERM-then-SIGKILL kill ladder, the `<session_dir>` positional argument contract, and the `/tmp/*`-only auto-delete guard (lines 49-50). With T-02 in place, the SIGTERM step now triggers the new SIGINT/SIGTERM handler in server.cjs, so cleanup becomes graceful.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-ui-research/scripts/stop-server.sh
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - `grep -q ".superpowers/brainstorm" plugins/engineering/skills/hspec-ui-research/scripts/stop-server.sh` returns NON-zero.
    - `grep -q "kill" plugins/engineering/skills/hspec-ui-research/scripts/stop-server.sh` returns 0 (kill ladder preserved).
    - `grep -q "/tmp/" plugins/engineering/skills/hspec-ui-research/scripts/stop-server.sh` returns 0 (tmp auto-delete guard preserved).
    - `test -x plugins/engineering/skills/hspec-ui-research/scripts/stop-server.sh` returns 0.
    - Usage comment block does not mention `.superpowers` (manual grep).
  </verification_criteria>
</task>

<task id="T-06">
  <name>Port VISUAL-COMPANION.md auxiliary integral</name>
  <description><![CDATA[
Copy `brainstorming/visual-companion.md` (local, gitignored) byte-for-byte to `plugins/engineering/skills/hspec-ui-research/VISUAL-COMPANION.md`. Per D6 this auxiliary is ported integralmente — it is the canonical guide for when/how to invoke the visual companion server and how to frame visual decisions. SKILL.md (T-08) will reference it the same way `hspec-create-plan/SKILL.md` references `PLAN-FORMAT.md`.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-ui-research/VISUAL-COMPANION.md
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - `diff brainstorming/visual-companion.md plugins/engineering/skills/hspec-ui-research/VISUAL-COMPANION.md` produces no output.
    - `test -s plugins/engineering/skills/hspec-ui-research/VISUAL-COMPANION.md` returns 0 (non-empty).
  </verification_criteria>
  <notes><![CDATA[brainstorming/ is .gitignored as historical reference per D6/D8; the ported copy inside the plugin is the canonical runtime artifact.]]></notes>
</task>

<task id="T-07">
  <name>Author UI-RESEARCH-PROMPT.md for Codex briefing</name>
  <description><![CDATA[
Create `plugins/engineering/skills/hspec-ui-research/UI-RESEARCH-PROMPT.md` — the Codex briefing template that the skill passes to `research-dispatch.sh --background`. Use `plugins/engineering/skills/hspec-create-plan/RESEARCH-PROMPT.md` as the structural precedent. The prompt must:

- Identify inputs: TASK.md, FINDINGS.md, decisions.json, and any frontend-relevant paths the agent discovered (component dirs, design system entry points, CSS modules, etc.).
- Frame the question for the UI angle: existing frontend patterns, component conventions, design tokens, accessibility constraints, framework idioms, prior UI decisions in the codebase.
- Specify the output schema: Codex writes raw output to `.hspec/tasks/<slug>/ui-research/programmatic/` (file naming consistent with research-dispatch.sh conventions — read research-dispatch.sh to confirm).
- Specify model knobs (gpt-5 low effort, fast mode) per TASK.md raw intent.
- Be self-contained: the prompt file is read at dispatch time; it cannot rely on agent context.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-ui-research/UI-RESEARCH-PROMPT.md
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - `test -s plugins/engineering/skills/hspec-ui-research/UI-RESEARCH-PROMPT.md` returns 0.
    - File mentions all four inputs: `grep -q TASK.md`, `grep -q FINDINGS.md`, `grep -q decisions.json`, and references frontend paths or components.
    - `grep -qi "low effort" plugins/engineering/skills/hspec-ui-research/UI-RESEARCH-PROMPT.md` returns 0 OR `grep -qi "fast" ...` returns 0 (model knobs mentioned).
    - `grep -q "ui-research/programmatic" plugins/engineering/skills/hspec-ui-research/UI-RESEARCH-PROMPT.md` returns 0 (output location specified).
    - Structural mirror of RESEARCH-PROMPT.md verifiable by section-header overlap: at least two top-level headings match by intent (inputs, deliverable/output, constraints).
  </verification_criteria>
  <notes><![CDATA[Read research-dispatch.sh first to confirm the exact stamp-file path convention (RESEARCH.md and decisions reference .done sentinel + exit code persistence). The prompt must align with what research-dispatch.sh emits, not invent a parallel convention.]]></notes>
</task>

<task id="T-08">
  <name>Author SKILL.md orchestrator</name>
  <description><![CDATA[
Author `plugins/engineering/skills/hspec-ui-research/SKILL.md` as the magro orchestrator following the hspec pattern (cf. hspec-grill, hspec-audit, hspec-ship, hspec-create-plan). Required sections and semantics:

1. **Skill identity & invocation.** Name `/engineering:hspec-ui-research`. Takes a task slug. Per D11, does NOT transition task status — task remains `grilled`.
2. **Preconditions.** Task exists at `.hspec/tasks/<slug>/`. Skill may run even when `state.json.ui.required` is false (escape-hatch per D4 — phase 03 wires the flag; this phase tolerates absence).
3. **Step 1 — Dispatch Codex (background).** Invoke `plugins/engineering/scripts/research-dispatch.sh --background` with `UI-RESEARCH-PROMPT.md` (auxiliary, this skill dir) and output dir `.hspec/tasks/<slug>/ui-research/programmatic/`. Stamp file path is determined by research-dispatch.sh convention (`.done` with persisted exit code, per D7 and commits 4e02a7b/04c64a5).
4. **Step 2 — Run visual companion (foreground).** Reference `VISUAL-COMPANION.md` for the full guide. Inline only the brainstorming etapas 2-4 subset per D6: (a) offer the visual companion as its own message; (b) ask one question at a time with multiple-choice when possible; (c) for each design choice present 2-3 approaches with trade-offs and a recommendation. Outputs land under `.hspec/tasks/<slug>/ui-research/visual/`. Explicitly NOT included: brainstorming etapas 5-9 (design doc, spec review, handoff to writing-plans), HARD-GATE of implementation.
5. **Step 3 — Stamp-file poll with escalating timeout.** When visual companion concludes, poll the Codex `.done` stamp file. Default 60s timeout; on expiry, AskUserQuestion with three options: "Aguardar mais Xs", "Cancelar Codex e sintetizar sem ele", "Abortar gate". Polling interval: 2s (concrete, not a placeholder). On Codex failure (non-zero exit code in stamp file), surface the failure to the user and offer the same three options.
6. **Step 4 — Synthesis.** Produce `.hspec/tasks/<slug>/UI-RESEARCH.md` at task root with exactly two top-level sections: `## Programmatic` (synthesized from `ui-research/programmatic/` Codex output) and `## Visual` (synthesized from `ui-research/visual/` notes). Raw artifacts under `ui-research/programmatic/` and `ui-research/visual/` are preserved; `ui-research/raw/` is the umbrella for auditability (you may choose to symlink or simply document that both subdirs constitute "raw"). Per D5, the gate checks only presence of `UI-RESEARCH.md` at task root.
7. **Server lifecycle.** When the visual companion needs the browser surface, invoke `scripts/start-server.sh` (relative to skill root) and `scripts/stop-server.sh` on exit. Document that SIGINT/SIGTERM are now handled gracefully (T-02). Document that the persistent session root is now `.hspec/ui-research-sessions/<session_id>` (T-04), not `.superpowers/brainstorm/...`.
8. **No status transition.** Re-state explicitly that the skill does not modify `state.json.status` per D11. Re-entrance after interruption is handled via the Codex stamp file (D7), not via status.
9. **Manual invocation tolerance.** Per the FINDINGS "Open for planner" question on escape hatch: when invoked manually with `ui.required: false`, the skill executes normally (does not refuse, does not mutate the flag). Phase 03 may revisit, but this phase commits to "execute silently".
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-ui-research/SKILL.md
  </files_to_touch>
  <depends_on>T-02, T-03, T-04, T-05, T-06, T-07</depends_on>
  <verification_criteria>
    - `test -s plugins/engineering/skills/hspec-ui-research/SKILL.md` returns 0.
    - `grep -q "research-dispatch.sh" plugins/engineering/skills/hspec-ui-research/SKILL.md` returns 0.
    - `grep -q -- "--background" plugins/engineering/skills/hspec-ui-research/SKILL.md` returns 0.
    - `grep -q "VISUAL-COMPANION.md" plugins/engineering/skills/hspec-ui-research/SKILL.md` returns 0.
    - `grep -q "UI-RESEARCH-PROMPT.md" plugins/engineering/skills/hspec-ui-research/SKILL.md` returns 0.
    - `grep -q "ui-research/programmatic" plugins/engineering/skills/hspec-ui-research/SKILL.md` returns 0.
    - `grep -q "ui-research/visual" plugins/engineering/skills/hspec-ui-research/SKILL.md` returns 0.
    - `grep -q "UI-RESEARCH.md" plugins/engineering/skills/hspec-ui-research/SKILL.md` returns 0.
    - `grep -q "scripts/start-server.sh" plugins/engineering/skills/hspec-ui-research/SKILL.md` returns 0.
    - `grep -q "scripts/stop-server.sh" plugins/engineering/skills/hspec-ui-research/SKILL.md` returns 0.
    - `grep -qi "stamp" plugins/engineering/skills/hspec-ui-research/SKILL.md` returns 0 AND `grep -qi "polling" plugins/engineering/skills/hspec-ui-research/SKILL.md` returns 0.
    - `grep -qi "60s\|60 ?seconds" plugins/engineering/skills/hspec-ui-research/SKILL.md` returns 0 (escalating timeout default explicit).
    - `grep -qi "AskUserQuestion" plugins/engineering/skills/hspec-ui-research/SKILL.md` returns 0 (timeout escalation present).
    - `grep -qi "status" plugins/engineering/skills/hspec-ui-research/SKILL.md | grep -qi "not\|nao\|não"` returns 0 (D11 invariant stated).
    - `grep -qi "grilled" plugins/engineering/skills/hspec-ui-research/SKILL.md` returns 0 (task status invariant referenced).
    - SKILL.md does NOT instruct the skill to mutate `state.json` (manual review: no `hspec-state.sh` invocation, no `jq` writes to state.json).
  </verification_criteria>
  <notes><![CDATA[Depends on all asset/auxiliary tasks so the SKILL.md is authored last with concrete cross-references that actually resolve on disk. Phase 03 will read this file unchanged to wire check-gates.sh and the grill heuristic — keep references stable.]]></notes>
</task>

<task id="T-09">
  <name>Smoke-validate skill bundle</name>
  <description><![CDATA[
End-to-end smoke check that the ported scripts run together inside the new skill dir without depending on `brainstorming/`. Does not exercise the full agent flow (that is phase 03 territory) — just proves the bundle is internally consistent: start-server.sh launches, server.cjs serves frame-template.html and helper.js, stop-server.sh shuts it down gracefully via the new SIGTERM handler.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-ui-research/scripts/server.cjs
    - plugins/engineering/skills/hspec-ui-research/scripts/start-server.sh
    - plugins/engineering/skills/hspec-ui-research/scripts/stop-server.sh
  </files_to_touch>
  <depends_on>T-02, T-03, T-04, T-05</depends_on>
  <verification_criteria>
    - <![CDATA[Run from a clean tmp dir: `SESSION_ID=smoke-$$ bash plugins/engineering/skills/hspec-ui-research/scripts/start-server.sh --session-id "$SESSION_ID"` — script exits 0 and emits a session dir path on stdout (or the conventional state file is created).]]>
    - The session root resolves under `.hspec/ui-research-sessions/` (when `--project-dir` is used) or `/tmp/hspec-ui-research-*` — NEVER under `.superpowers/`.
    - <![CDATA[`bash plugins/engineering/skills/hspec-ui-research/scripts/stop-server.sh <session_dir>` exits 0 and the server process exits via the new SIGTERM handler (check server.log for the shutdown reason emitted by `shutdown(...)`).]]>
    - After stop, no orphan node process bound to the chosen port remains (`lsof -i` or `pgrep -f server.cjs` for the SESSION_ID returns nothing).
    - <![CDATA[`node -e "require('./plugins/engineering/skills/hspec-ui-research/scripts/server.cjs')"` does not throw a MODULE_NOT_FOUND error for frame-template.html or helper.js when the env vars BRAINSTORM_DIR/HOST are absent (the require itself may fail for other reasons; the asset paths must resolve via __dirname).]]>
  </verification_criteria>
  <notes><![CDATA[If the smoke run reveals that the SCRIPT_DIR cd or env-var contract regressed during port, revisit T-04. This task is the integration net for the four script-port tasks.]]></notes>
</task>
