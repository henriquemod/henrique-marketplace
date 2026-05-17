# Scripts Coverage — T-02

Scope: 8 critical scripts under `plugins/engineering/scripts/`. Per-script section + flags against the four internal axes:

- **A** = duplication (esp. text duplicated between a script and a SKILL.md)
- **B** = progressive-disclosure
- **C** = dead-weight (dead code paths, unused branches)
- **D** = cross-skill inconsistency

Axis flags are emitted with `file:line` evidence. Where a flag straddles a script + a skill, both are cited.

---

## 1. `hspec-state.sh`

- **Path:** `plugins/engineering/scripts/hspec-state.sh`
- **Lines:** 550
- **Role:** Single-source state machine for hspec tasks. Three responsibilities collapsed into one script:
  1. Task-level FSM (`get` / `assert` / `transition`) using `legal_transitions` table at `hspec-state.sh:97-112`.
  2. Worktree per-task substate (`upsert-worktree` / `set-worktree-stage` / `read-implementation`) using the `WORKTREE_STAGES` enum at `hspec-state.sh:134-147` and stage transition table at `hspec-state.sh:154-170`.
  3. Ship-field write (`set-ship-fields`) and implementation-meta write (`set-implementation-meta`).
- **Instruction-payload-to-LLM ratio:** Very high. The script is the de-facto contract document for the FSM; the file header at `hspec-state.sh:1-83` enumerates subcommands, exit codes (0,2,3,4,5,6,10-15), every worktree-record field, and per-block schema for `research`/`ui`. The `next_command_for` table at `hspec-state.sh:114-129` is a literal "next prompt to give the LLM" payload — `assert` and `transition` echo it on stderr via `emit_next_step_hint` (`hspec-state.sh:276-285`). This is prompt text shipped from a shell script.

### Flags

- **A (duplication):** The worktree stage enum + canonical sequence comments at `hspec-state.sh:32-39, 132-170` are restated almost verbatim in `plugins/engineering/skills/hspec-implement-plan/SKILL.md:232-245` and `:301-311` (especially the `blocked_on_rebase_conflict` semantics). Updating the enum requires editing two places. The pedagogical "Next step: rode /clear …" prompt template at `hspec-state.sh:284` is also LLM-facing instruction text that lives outside any SKILL.md but conceptually belongs to the workflow contract.
- **B (progressive-disclosure):** The 83-line front-matter (`hspec-state.sh:1-83`) is loaded whenever any caller reads the file; this is a single dense block, not chunked by subcommand. A skill needing only `get` still has to grep through worktree-stage docs, ship-field schema, and the `research`/`ui` blob. Strong candidate for splitting the header into per-subcommand `--help` payloads.
- **C (dead-weight):** Legacy permissive stages `dispatched | executor-finished-verifier-pending | verifier-passed | verifier-flagged-minor | verifier-flagged-major` at `hspec-state.sh:134-147` accept "any stage" transitions per `hspec-state.sh:164-167`. The comment at `:151-153` calls them "legados … permissivos para retrocompatibilidade", yet `hspec-implement-plan/SKILL.md:242-244` still documents them as the active chain. Either the SKILL is stale or these stages should be removed; both reference the dead chain.
- **D (cross-skill inconsistency):** `hspec-state.sh:32-35` states the canonical sequence is `spawned → committed → rebased → merged → removed`, but `hspec-implement-plan/SKILL.md:242-244` documents `dispatched → executor-finished-verifier-pending → verifier-passed/flagged-* → committed → merged`. Two skills cite mutually incompatible chains for the same enum.

---

## 2. `commit-task.sh`

- **Path:** `plugins/engineering/scripts/commit-task.sh`
- **Lines:** 265
- **Role:** Single entry point for every commit emitted by an hspec skill. Enforces Conventional Commits header, forbids `--amend`/`--no-verify`/`--no-gpg-sign`/`-c`, resolves body source (inline > `--body-file` > default `.hspec/tasks/<slug>/.commit-bodies/<stage>.md` > empty), and post-commits a dirty-tree warning.
- **Instruction-payload-to-LLM ratio:** Moderate-high. The `usage()` block at `commit-task.sh:43-65` is a quasi-SKILL paragraph in pt-BR (notes about subject composition, no Spec-* trailers, default body resolution, `--slug` semantics during archive). The exit-code block at `commit-task.sh:25-33` enumerates 8 codes; the post-commit warning at `commit-task.sh:248-263` is multi-line pt-BR instructional text printed to stderr ("Re-staging necessário: rode 'git add <arquivos>' e re-invoque commit-task.sh… NÃO use git commit direto").

### Flags

- **A (duplication):** Stage list `new-task|grill|create-plan|plan|implement-plan|implement|audit|debrief|archive|update-ticket|pr-review` is duplicated three times in this single script (`commit-task.sh:50, :148, :151, :156`) — the validator branch, the usage block, and two pedagogical error messages — and is re-asserted from each consuming SKILL (e.g. `hspec-grill/SKILL.md:89,98`, `hspec-audit/SKILL.md:139,148,216`, `hspec-create-plan/SKILL.md:350-354`). The forbidden-flag list (`--amend, --no-verify, --no-gpg-sign, -c`) is repeated in `commit-task.sh:21, :52, :70` and again narrated in `hspec-grill/SKILL.md:313-317`.
- **B (progressive-disclosure):** The pt-BR usage banner (`commit-task.sh:43-65`) and dirty-tree warning (`:250-262`) are unconditional context blocks every consumer pays for, even when the call is fully scripted. No `--quiet` or machine-readable mode to suppress the prose.
- **C (dead-weight):** `pr-review` stage in the validator (`commit-task.sh:148`) appears with no corresponding skill consumer — only `engineering:hspec-pr-comments-review` exists, and that flow does not call `commit-task.sh --stage=pr-review` in any SKILL.md I could find via grep. Either the stage was added speculatively or the skill stopped using it.
- **D (cross-skill inconsistency):** Default-body convention `${TASK_DIR}/.commit-bodies/<stage>.md` is documented inline at `commit-task.sh:14, :60-61` but is consumed inconsistently across skills — `hspec-grill` writes the file before calling, `hspec-audit/SKILL.md:139-148` passes `--body-file` explicitly. No single skill documents the default-file mechanism; it is a side-channel that lives only in the script header.

---

## 3. `check-gates.sh`

- **Path:** `plugins/engineering/scripts/check-gates.sh`
- **Lines:** 182
- **Role:** Declarative gate checker for `hspec-create-plan`. Reads the two gate blocks (`ui.required`, `research.required`) from the active task's state.json plus artifact-on-disk presence (`UI-RESEARCH.md`, `RESEARCH.md`), honors `--skip <gate>`, and emits a single JSON object on stdout with per-gate metadata plus `any_blocking`.
- **Instruction-payload-to-LLM ratio:** Low-moderate. The script itself is structural — the only LLM-facing payload is `skill_to_invoke` strings at `check-gates.sh:50-54` (`/engineering:hspec-ui-research`, `/engineering:hspec-research`) which the caller is expected to surface verbatim to the user. Header comment at `:1-23` explains the design choice (JSON vs exit codes) and the gate semantics.

### Flags

- **A (duplication):** Artifact filenames (`UI-RESEARCH.md`, `RESEARCH.md`) and the canonical skill invocations (`/engineering:hspec-ui-research`, `/engineering:hspec-research`) at `check-gates.sh:42-54` are also asserted in `hspec-state.sh:60-69` (the `ui`/`research` schema block) and again in the skills `hspec-ui-research/SKILL.md` and `hspec-research/SKILL.md`. Three sources of truth for the same gate metadata.
- **B (progressive-disclosure):** Good — output is structured JSON; only the caller decides what to surface. This is the cleanest of the eight scripts on this axis.
- **C (dead-weight):** None observed. `GATES=(ui research)` is consumed everywhere it appears.
- **D (cross-skill inconsistency):** `hspec-state.sh:54-69` documents `ui` as a *flat* top-level block while documenting `research` as nested with `status/ran_at/backend/...`. `check-gates.sh:150` reads `.${g}.required` uniformly, implicitly requiring the same shape for both — that uniformity is correct for the read, but the heterogeneous schema means a future maintainer reading only `check-gates.sh` would not learn that `ui` lacks `status` while `research` has it. Schema asymmetry lives only in `hspec-state.sh` comments.

---

## 4. `grill_vault.py`

- **Path:** `plugins/engineering/scripts/grill_vault.py`
- **Lines:** 672
- **Role:** "Single Python script with subcommands" (decision D7) for vault mutations: `context get/set` and `adr new/get/set-section`. Implements D5 (vault layout `<vault_root>/<owner>/<repo>/`), D6 (env-aware dual-write to repo + vault), D8 (vault-first reads with repo fallback).
- **Instruction-payload-to-LLM ratio:** Low. This is genuine implementation code (regex parsers, idempotent upsert into `## Language` section, ADR section splice). Only LLM-relevant strings are stderr fallback messages in pt-BR (`grill_vault.py:305-307, 324-327, 329-331, 469-471, 473-475`) that tell the operator which side the vault read fell back to.

### Flags

- **A (duplication):** ADR section enum `ADR_SECTIONS = ("Status", "Context", "Decision", "Consequences")` at `grill_vault.py:552` is a contract the calling skill must mirror; `hspec-grill/SKILL.md:198-222` invokes `--section` with these names but does not re-state the enum, so any rename here silently breaks the skill. Lower-severity duplication than the FSM cases, but still implicit.
- **B (progressive-disclosure):** The 23-line module docstring (`grill_vault.py:1-26`) bundles D5/D6/D7/D8 design rationale into a single block. Each subcommand also has its own argparse `help`/`description` (e.g. `:594-609`), so dual disclosure exists; the docstring could be trimmed to a pointer.
- **C (dead-weight):**
  - `_emit_stub` at `grill_vault.py:137-147` plus its surrounding docstring "Real behavior … lands in P2-T-02/03/04" (`:23-25, :141`) is leftover scaffolding — every real handler is implemented, no subparser is wired to `_emit_stub` any more. Dead helper.
  - `vault_adr_path` at `:92-94` is defined but never called; the actual ADR vault path is built inline at `_vault_adr_dir` + filename concat (`:535`). Dead helper.
- **D (cross-skill inconsistency):** The script's env var is `SPEC_OBSIDIAN_VAULT` (`grill_vault.py:127`), but the module docstring at `:10-14` calls it `HSPEC_VAULT_ROOT` ("…quando o ambiente expõe `HSPEC_VAULT_ROOT` (ou equivalente)"). The docstring lies about the actual contract. Any skill copying the doc-comment phrasing would set the wrong variable.

---

## 5. `research-dispatch.sh`

- **Path:** `plugins/engineering/scripts/research-dispatch.sh`
- **Lines:** 510
- **Role:** Multi-backend (gemini/codex/claude-internal) research dispatcher used by `web-research` and `hspec-ui-research`. Validates briefing JSON, composes the prompt from briefing keys, invokes the backend, validates the response against the canonical `summary/findings/confidence/gaps` schema, retries once on schema miss, falls back to Markdown unless `--strict`, then persists to `.hspec/tasks/<slug>/research/<timestamp>-<slug>.{json,md}`.
- **Instruction-payload-to-LLM ratio:** Very high. The `compose_prompt` heredoc at `research-dispatch.sh:259-277` is a literal LLM prompt template (in pt-BR with section headers `# Pergunta`, `# Sub-perguntas`, `# Contexto`, `# Criterios de sucesso`, `# Schema de saida (siga EXATAMENTE)`, plus the closing instruction "Responda EXCLUSIVAMENTE com JSON conforme o schema acima"). The retry instruction at `:441-442` is also LLM prompt text injected into `.context`. The `validate_schema` function at `:401-428` is a verbatim re-implementation of the schema documented in `web-research/SKILL.md:92`.

### Flags

- **A (duplication):** The output schema is asserted **three times**: (1) `validate_schema` jq predicates at `research-dispatch.sh:401-427`, (2) the canonical schema string the caller is required to paste verbatim into `briefing.output_schema` per `web-research/SKILL.md:75, :92`, (3) the `invoke_claude` sentinel payload at `research-dispatch.sh:365-372` which hard-codes the same keys. Any rename (e.g. `findings` → `claims`) requires three coordinated edits.
- **B (progressive-disclosure):** Pinned model IDs + tuning constants (`GEMINI_MODEL_ID`, `CODEX_MODEL_ID`, `CODEX_REASONING_EFFORT`, `CODEX_SERVICE_TIER`) sit at `research-dispatch.sh:13-26` with multi-line refresh procedure embedded in comments. These are config, not code; would be cleaner as a separate `lib/research-config.sh` so neither the skill nor a maintainer-debugger has to scroll through model-id rotation rationale to read the dispatch logic.
- **C (dead-weight):**
  - The `--background` flag is invoked by `plugins/engineering/skills/hspec-ui-research/SKILL.md:36` but **does not exist** in `research-dispatch.sh`'s argument parser (`:82-123`). Either the flag was dropped from the script or never implemented; the skill call would fall into the "argumento desconhecido" branch at `:118-120` and abort.
  - Comment `T-07 — validacao empirica de sandbox/workdir (2026-05-17)` at `research-dispatch.sh:316-324` is investigation-log prose that has no runtime effect; belongs in a notes file, not in the script body.
  - `STRICT=0` flag (`:77, :478-480`) is implemented but no consumer SKILL.md surveyed (`web-research`, `hspec-research`, `hspec-ui-research`) passes `--strict`. Unreachable in current call graph.
- **D (cross-skill inconsistency):**
  - Caller skill `hspec-research/SKILL.md:72` invokes `research-dispatch.sh codex <briefing> --reasoning-effort medium` (positional `<backend> <briefing>` THEN flag), but the script's pre-filter at `:82-123` accepts the flag anywhere — works, but the call sequence diverges from `hspec-ui-research/SKILL.md:36-39` which passes `--reasoning-effort low` first. No canonical ordering documented anywhere.
  - The script writes diagnostic stderr in **mixed pt-BR/en-US without diacritics** (e.g. "diretorio .hspec/ nao encontrado a partir de" at `:229` vs the SKILL claim at `web-research/SKILL.md:115` that "scripts emit en-US per LANGUAGE-POLICY.md"). Script and stated language policy disagree.

---

## 6. `add-decision.sh`

- **Path:** `plugins/engineering/scripts/add-decision.sh`
- **Lines:** 138
- **Role:** Append a decision record to `.hspec/tasks/<slug>/decisions.json` with auto-incremented id, ISO-8601 timestamp, and inferred `phase` from task status. Used by `hspec-grill` and `hspec-create-plan`.
- **Instruction-payload-to-LLM ratio:** Low. No prompt text emitted; error messages are en-US (`add-decision.sh:34, 39, 44, 59, 63, 69, 78, 90, 93`).

### Flags

- **A (duplication):** Defines its own local `find_hspec_root` at `add-decision.sh:49-57`, duplicating the helper that `hspec-state.sh`, `commit-task.sh`, `check-gates.sh`, and `research-dispatch.sh` all source from `lib/hspec_common.sh`. The other four scripts source the lib (e.g. `hspec-state.sh:88-89`); this one rolls its own. Pure code duplication.
- **B (progressive-disclosure):** OK — short, single-purpose, header is minimal (`:1-17`).
- **C (dead-weight):** Phase inference table at `add-decision.sh:85-94` includes `auditing|audited` which both error out with exit 8. The case branch exists only to emit the pt-BR error; since `decisions.json` is logically frozen after `implemented`, this could be a single guard rather than three states + a wildcard. Minor.
- **D (cross-skill inconsistency):** Error messages here are en-US ("Error: no active task in …" at `:69`) whereas every other script in this set emits pt-BR ("Erro: nenhuma task ativa em …"). Same operator, different language depending on which script trips first. Diverges from the LANGUAGE-POLICY.md reference cited in `web-research/SKILL.md:115`.

---

## 7. `compute-waves.sh`

- **Path:** `plugins/engineering/scripts/compute-waves.sh` (Python, despite `.sh`)
- **Lines:** 135
- **Role:** Kahn topological sort over `extract-plan.sh`'s canonical JSON. Groups tasks into waves by `depends_on`, deterministic alphabetical ordering inside each wave. Used by `hspec-implement-plan` to compute parallel batches. Detects cycles (exit 17) and invalid refs (exit 16).
- **Instruction-payload-to-LLM ratio:** None. Pure algorithm; no LLM-facing prose beyond pt-BR error strings (`compute-waves.sh:55, 58, 61, 72, 82-85, 95-97`).

### Flags

- **A (duplication):** Imports `die` from `lib/hspec_common.py` with an inline fallback definition at `:25-31` — same fallback pattern is mirrored verbatim in `extract-plan.sh:25-31`. Pure copy-paste.
- **B (progressive-disclosure):** Clean. Module docstring (`:1-12`) is tight, one paragraph + usage examples.
- **C (dead-weight):** None observed.
- **D (cross-skill inconsistency):** The `.sh` extension on a Python file (`#!/usr/bin/env python3` at `:1`) is a naming convention inconsistency shared with `extract-plan.sh`. Skills reference these as if they were shell (`hspec-implement-plan/SKILL.md:94, 145` references `read-implementation` not these, but plan-extraction wave-computation paths do call `compute-waves.sh` as a shell command). Minor cosmetic.

---

## 8. `extract-plan.sh`

- **Path:** `plugins/engineering/scripts/extract-plan.sh` (Python, despite `.sh`)
- **Lines:** 177
- **Role:** Parse PLAN.md (YAML frontmatter + `<task>...</task>` XML blocks) into the canonical JSON consumed by `compute-waves.sh`. Validates `<name>`, `<description>`, `<files_to_touch>`, `<depends_on>`, `<verification_criteria>`, optional `<notes>`. Task id must match `^T-\d{2,}$`.
- **Instruction-payload-to-LLM ratio:** Low. The required-children tuple at `extract-plan.sh:73` IS the PLAN.md authoring contract — any plan-authoring skill (`hspec-create-plan`) must produce exactly these tags or the parser dies with a pt-BR message at `:97`. So while the script emits no prompt text, it encodes the document schema that the upstream LLM must satisfy.

### Flags

- **A (duplication):** Same `die` fallback as `compute-waves.sh:25-31` re-pasted at `extract-plan.sh:25-31`. Required-tags list (`_REQUIRED_CHILDREN` at `:73`) is mirrored in `hspec-create-plan/SKILL.md` (any plan template). Single-source: the script. Any tag addition needs the skill template updated in lockstep with no compile-time check.
- **B (progressive-disclosure):** Good — tight, single-purpose.
- **C (dead-weight):** `--validate-only` flag at `:155-158` returns exit 0 without emitting JSON. No consumer SKILL.md surveyed uses it; `compute-waves.sh` invokes `extract-plan.sh` for its stdout JSON (`compute-waves.sh:38-50`). Likely unused.
- **D (cross-skill inconsistency):** Task id regex `^T-\d{2,}$` (`extract-plan.sh:71`) accepts `T-99` and `T-100`, but `commit-task.sh` accepts `--plan-task T-XX` per `commit-task.sh:8` ("XX" implying 2 digits). Plans with `T-100+` would parse here but their commit subjects can't reference them cleanly via the documented `--plan-task` notation.

---

## Minor utilities — opportunistic mentions

- `build-pr-body.sh` (133 lines) and `build-pr-title.sh` (90 lines) embed the PR template scaffolding consumed by `hspec-ship`; these are LLM-payload-heavy and should be considered in a follow-up pass on **A** (likely overlap with `hspec-ship/SKILL.md`).
- `worktree-helpers.sh` (300+ lines): heavy `lib/`-style script sourced by implement-plan flow; carries the `cleanup_worktree_silent` and rebase-conflict-report contract referenced by `hspec-state.sh:25-30`. Future scope.
- `jira-*.py` scripts: pure REST glue, no LLM payload, ignore.
- `test_*.sh` and `build-jira-issue-body.py`: out of scope for this pass.

---

## Cross-cutting observations (cross-script, not per-script)

1. **The FSM contract is fragmented across `hspec-state.sh` + `hspec-implement-plan/SKILL.md` + `commit-task.sh`** — three files independently restate stage names, transition rules, and forbidden subjects. A single `STATE.md` or generated reference would eliminate the legacy-vs-canonical drift flagged under script 1.
2. **`find_hspec_root` and `die` are duplicated in scripts that don't source `lib/hspec_common.{sh,py}`** (`add-decision.sh:49-57`, `compute-waves.sh:25-31`, `extract-plan.sh:25-31`). The library exists; adoption is partial.
3. **Mixed language policy** — most scripts emit pt-BR with non-ASCII diacritics (`hspec-state.sh`, `commit-task.sh`, `check-gates.sh`), some emit pt-BR without diacritics (`research-dispatch.sh`), and `add-decision.sh` emits en-US. `web-research/SKILL.md:115` claims "scripts emit en-US"; reality contradicts.
4. **Prompt-payload scripts vs implementation scripts** — `research-dispatch.sh` (prompt heredoc), `commit-task.sh` (pedagogical stderr), and `hspec-state.sh` (next-step hint) are the three scripts that *ship LLM-facing text*. They are the natural progressive-disclosure (axis B) targets — instructional payload should move to companion files surfaced lazily, leaving the scripts as thin executors.

T-02 done: notes/scripts-coverage.md written
