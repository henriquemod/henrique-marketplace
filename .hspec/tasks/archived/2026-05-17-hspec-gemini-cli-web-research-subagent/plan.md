---
plan_id: 2026-05-17-hspec-gemini-cli-web-research-subagent/plan
task_slug: 2026-05-17-hspec-gemini-cli-web-research-subagent
mode: single-plan
generated: 2026-05-16
iteration: 1
---

# PLAN: hspec web-research delegated capability

## Tasks

<task id="T-01">
  <name>Create research-dispatch.sh skeleton with CLI, briefing validation, and pt-BR stderr</name>
  <description><![CDATA[
Create `plugins/engineering/scripts/research-dispatch.sh`, a bash script that is the single entry point used by the consumer skills (hspec-grill, hspec-create-plan, hspec-audit).

CLI contract:
  research-dispatch.sh <backend> <path-to-briefing.json>

Where `<backend>` is one of `gemini`, `codex`, or `claude` (claude is an internal sentinel — see T-03). The briefing JSON conforms to the contract documented in T-02.

Responsibilities for this task (scoped to skeleton + briefing validation only; backend invocation lands in T-03, schema validation in T-04, persistence in T-05):
- Strict mode: `set -euo pipefail`, `IFS=$'\n\t'`.
- Argument parsing: exactly two positional args; otherwise print pt-BR usage to stderr and exit 2.
- Validate that `<backend>` is in the allowed set (`gemini|codex|claude`). Reject with pt-BR stderr "backend desconhecido: <x>. Esperado: gemini, codex ou claude." and exit 2.
- Validate that `<briefing.json>` exists and parses as JSON (use `jq -e . <file>`); on failure emit pt-BR stderr "briefing invalido: <path> nao e JSON valido" and exit 3.
- Validate the briefing has the required keys: `question` (string, non-empty), `sub_questions` (array, may be empty), `context` (string), `success_criteria` (array of strings), `output_schema` (string — the literal schema embedded into the backend prompt). On missing keys emit pt-BR stderr indicating which key is missing and exit 3.
- Resolve `TASK_SLUG` and base task dir via `plugins/engineering/scripts/hspec-state.sh` helpers (read that file first to confirm the helper name; reuse rather than re-implement).
- Source a tiny helper function `slugify_query()` that lowercases, strips punctuation, collapses spaces to `-` and truncates to 60 chars (used later by T-05).
- Echo a stub success line for now so the script is wireable while T-02..T-07 land; the final output (path to artifact on stdout) is finalized in T-05.

Follow the conventions in `commit-task.sh`, `add-decision.sh`, `validate-verdict.sh`: shebang `#!/usr/bin/env bash`, pt-BR error messages on stderr, English variable names, top-of-file usage comment, `die()` helper.

Reference decisions: 6 (transversal), 10 (scripts-only, no subagent).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/research-dispatch.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - File `plugins/engineering/scripts/research-dispatch.sh` exists and is executable (`test -x plugins/engineering/scripts/research-dispatch.sh`).
    - `bash -n plugins/engineering/scripts/research-dispatch.sh` returns 0 (syntax ok).
    - `head -1 plugins/engineering/scripts/research-dispatch.sh` matches `#!/usr/bin/env bash`.
    - `grep -q 'set -euo pipefail' plugins/engineering/scripts/research-dispatch.sh`.
    - Running with no args exits non-zero and prints pt-BR usage to stderr.
    - Running with an unknown backend exits with code 2 and pt-BR stderr mentioning `gemini`, `codex`, `claude`.
    - Running with a non-existent or invalid briefing exits with code 3 and pt-BR stderr mentioning `briefing`.
  </verification_criteria>
  <notes><![CDATA[
Decisions 6, 10. This task is intentionally scoped to wiring and validation so downstream tasks can be developed in parallel against the stable CLI contract.
  ]]></notes>
</task>

<task id="T-02">
  <name>Document briefing JSON contract and fixed output schema</name>
  <description><![CDATA[
Add an in-repo, human-readable contract for both (a) the briefing JSON consumed by `research-dispatch.sh` and (b) the fixed output JSON schema validated against backend responses.

Create `plugins/engineering/skills/web-research/CONTRACTS.md` with two sections:

1. "Briefing input" — documents the keys passed into research-dispatch.sh:
   - `question` (string, required) — the main question to research.
   - `sub_questions` (array of strings, required, may be empty) — decomposition.
   - `context` (string, required) — narrative context curated by the consumer skill (why the question came up, what was already discarded).
   - `success_criteria` (array of strings, required) — what makes a good answer.
   - `output_schema` (string, required) — literal JSON schema text pasted verbatim into the prompt sent to the backend. The consumer skill embeds a copy of section 2 below into this field at briefing-construction time.

2. "Output schema (fixed)" — the JSON the backend is asked to produce, validated by T-04:
   - `summary` (string) — short synthesis.
   - `findings` (array) — each item is an object with `claim` (string) and `source` (string, URL or citation).
   - `confidence` (string) — one of `high|medium|low`.
   - `gaps` (array of strings) — what was NOT answered.

Include a worked example briefing and a worked example expected output as fenced JSON code blocks. The example output_schema field should contain the exact schema string used by T-04 (define it once here, reused by T-04 and by the SKILL prompt template in T-07).

Reference decisions: 3 (fixed schema + retry + fallback), 4 (briefing contract + schema-in-prompt), 5 (1M models — note "model id pinned at implementation time, see T-03").
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/web-research/CONTRACTS.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - File `plugins/engineering/skills/web-research/CONTRACTS.md` exists.
    - File contains the literal headers `## Briefing input` and `## Output schema (fixed)`.
    - File documents all five briefing keys (`question`, `sub_questions`, `context`, `success_criteria`, `output_schema`).
    - File documents all four output keys (`summary`, `findings`, `confidence`, `gaps`).
    - File contains at least one fenced JSON code block (grep for triple-backtick + `json`).
  </verification_criteria>
  <notes><![CDATA[
Decisions 3, 4, 5. CONTRACTS.md is the single source of truth for the schema strings reused by the dispatcher (T-04) and the skill prompt (T-07).
  ]]></notes>
</task>

<task id="T-03">
  <name>Implement backend invocations: gemini, codex, and claude-sentinel</name>
  <description><![CDATA[
Extend `research-dispatch.sh` (T-01) with the actual backend dispatch. Implement the three backends as internal shell functions inside a single `research-dispatch.sh` (no separate `research-gemini.sh` / `research-codex.sh`); the trade-off vs separate scripts is captured in the notes.

Per-backend behavior:

- `invoke_gemini`:
  - Precondition: `command -v gemini` must succeed. If not, exit 4 with pt-BR stderr "gemini CLI nao instalado".
  - Compose the prompt: concatenate `question`, `sub_questions`, `context`, `success_criteria`, and the literal `output_schema` from the briefing, with clear section headers and an explicit instruction "Responda EXCLUSIVAMENTE com JSON conforme o schema acima."
  - Invoke: `gemini -p "<prompt>" -o json --model <PINNED_1M_MODEL_ID>`. The exact model id is looked up at implementation time by inspecting `gemini --help` and the provider docs for the current 1M-context model; expose it as a top-of-script constant `GEMINI_MODEL_ID` with a comment explaining how to refresh it.
  - Capture stdout into a variable; capture stderr to a tempfile. On non-zero exit, emit pt-BR stderr that includes the captured backend stderr (so the consumer skill can surface the reason — see decision 7) and exit 5.

- `invoke_codex`:
  - Symmetric to gemini using the codex CLI. Precondition `command -v codex`; pinned model id constant `CODEX_MODEL_ID`. Invocation flags determined at implementation time from `codex --help`.

- `invoke_claude`:
  - This is an internal sentinel meaning "do not delegate; the caller (Claude session) will do the search inline". Emit a structured stub JSON of the form `{"summary":"<delegated to inline Claude>", "findings":[], "confidence":"low", "gaps":["search not performed; caller must execute inline"], "delegated":"claude-internal"}` so the schema validator (T-04) accepts it. Exit 0. This branch exists so the consumer skill always invokes the dispatcher uniformly even when the user picks "Claude interno" from the AskUserQuestion menu — keeping persistence (T-05) and links (T-07) uniform.

Implement a top-level `dispatch <backend>` function that calls `invoke_<backend>` and writes the captured stdout (raw, before schema validation) to a tempfile that is consumed by T-04.

Hard rule: NO cascade between external CLIs (decision 7). On external backend failure the script exits non-zero and the consumer skill is responsible for asking the user whether to fall back to claude-internal — the dispatcher does not auto-retry on another backend.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/research-dispatch.sh
  </files_to_touch>
  <depends_on>T-01,T-02</depends_on>
  <verification_criteria>
    - `grep -q 'invoke_gemini' plugins/engineering/scripts/research-dispatch.sh`.
    - `grep -q 'invoke_codex' plugins/engineering/scripts/research-dispatch.sh`.
    - `grep -q 'invoke_claude' plugins/engineering/scripts/research-dispatch.sh`.
    - `grep -q 'GEMINI_MODEL_ID' plugins/engineering/scripts/research-dispatch.sh`.
    - `grep -q 'CODEX_MODEL_ID' plugins/engineering/scripts/research-dispatch.sh`.
    - `grep -q 'command -v gemini' plugins/engineering/scripts/research-dispatch.sh`.
    - `grep -q 'command -v codex' plugins/engineering/scripts/research-dispatch.sh`.
    - Running the script with backend `gemini` when `gemini` is masked off PATH exits with code 4 and pt-BR stderr mentioning "nao instalado".
    - The chosen `GEMINI_MODEL_ID` and `CODEX_MODEL_ID` are documented at top of file with a comment pointing to how to refresh (e.g., `gemini --help` / provider docs URL); the constants are non-empty strings.
    - No cascade: `grep` for "fallback" / "cascade" between external backends returns nothing (only the claude-internal sentinel branch is allowed).
  </verification_criteria>
  <notes><![CDATA[
Decisions 5 (1M models), 6 (transversal), 7 (no inter-CLI cascade), 10 (scripts only).

Layout justification: a single dispatcher with internal functions is preferred over separate `research-gemini.sh` / `research-codex.sh` because the shared scaffolding (briefing parse, prompt composition, schema validation, persistence) is the bulk of the code — splitting would force re-sourcing or duplication. Testability is preserved because each `invoke_*` function is shell-callable in isolation from the test harness (T-06) which sources the dispatcher and exercises the functions directly.

Implementation-time lookup of model IDs is intentional: pre-picking now risks bit-rot. The implementer MUST verify the chosen id appears in `gemini --help` / `codex --help` (or the provider's current model catalog) and document the verification step in a comment.
  ]]></notes>
</task>

<task id="T-04">
  <name>Schema validation with one retry and Markdown fallback</name>
  <description><![CDATA[
Extend `research-dispatch.sh` with the JSON schema validation pipeline that runs on the captured backend output from T-03.

Steps:

1. Define a shell function `validate_schema <file>` that uses `jq -e` to assert:
   - top-level is an object;
   - `.summary` is a string;
   - `.findings` is an array, and every element has `.claim` (string) and `.source` (string);
   - `.confidence` is one of the strings `"high"`, `"medium"`, `"low"`;
   - `.gaps` is an array of strings.
   Return 0 on success, non-zero on failure with a pt-BR stderr explaining which assertion failed.

2. Main flow (after `dispatch <backend>` returns successfully with a captured stdout file):
   - Run `validate_schema` on the captured output.
   - If it fails, perform ONE retry: re-invoke the same backend (same prompt + an additional instruction line "ATENCAO: a tentativa anterior nao respeitou o schema. Responda APENAS com JSON conforme o schema.") and re-validate.
   - If the retry also fails, persist the raw backend output as Markdown (the "graceful Markdown fallback" of decision 3). The script in this branch exits 0 (graceful degradation — the consumer skill checks the file extension to know whether validation succeeded).
   - If `<backend>` is `claude` (internal sentinel from T-03), the stub is already valid by construction — no retry path is reachable.

3. Add a `--strict` flag that disables the Markdown fallback (so tests can assert hard failure on double schema miss). Without `--strict`, fallback is the default per decision 3.

Reference decisions: 3 (schema + 1 retry + Markdown fallback), 5 (model quality assumption — 1M-context models are expected to obey the schema, retry rate should be low).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/research-dispatch.sh
  </files_to_touch>
  <depends_on>T-03</depends_on>
  <verification_criteria>
    - `grep -q 'validate_schema' plugins/engineering/scripts/research-dispatch.sh`.
    - `grep -qE '"high"|"medium"|"low"' plugins/engineering/scripts/research-dispatch.sh`.
    - `grep -q -- '--strict' plugins/engineering/scripts/research-dispatch.sh`.
    - The retry path is invoked exactly once on schema failure (verified by test in T-06, scenario d).
    - The Markdown fallback path triggers only after the second failure (verified by test in T-06, scenario e).
    - Running with `--strict` and a double schema failure exits non-zero (rather than persisting Markdown).
  </verification_criteria>
  <notes><![CDATA[
Decisions 3, 5.
  ]]></notes>
</task>

<task id="T-05">
  <name>Persist artifact under .hspec/tasks/&lt;slug&gt;/research/ and echo path on stdout</name>
  <description><![CDATA[
Extend `research-dispatch.sh` so that, after validation (T-04) succeeds OR the Markdown fallback path is taken, the result is persisted under `.hspec/tasks/<slug>/research/` and the absolute path is echoed on stdout (this is the value consumed by the calling skill).

Rules:
- Directory: `<task_dir>/research/`, created with `mkdir -p` if missing.
- Filename: `<UTC-timestamp>-<query-slug>.<ext>` where:
  - `<UTC-timestamp>` is `date -u +%Y%m%dT%H%M%SZ`;
  - `<query-slug>` is `slugify_query "$question"` (helper from T-01);
  - `<ext>` is `json` when schema validation passed, `md` when the Markdown fallback was used.
- On success, the LAST line of stdout MUST be the absolute path to the persisted artifact (nothing else after it). Earlier stdout lines, if any, must go to stderr instead so the calling skill can `path=$(research-dispatch.sh ...)` cleanly.
- Verify that `plugins/engineering/scripts/archive-task.sh` already includes `.hspec/tasks/<slug>/research/` in the artifacts it sweeps (read that script and confirm; if it sweeps the whole task dir, no change is needed and the test in T-06 just asserts presence). If archive-task.sh would miss the directory, surface it in <notes> rather than silently editing — but the expected reading is that it already picks up everything under `.hspec/tasks/<slug>/`.
- Confirm `.gitignore` does not exclude `.hspec/tasks/<slug>/research/` (it should not — the artifacts are committed alongside FINDINGS/decisions for audit reconstruction per decision 9).

Reference decisions: 9 (persistence path + link convention).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/research-dispatch.sh
  </files_to_touch>
  <depends_on>T-04</depends_on>
  <verification_criteria>
    - `grep -q 'research/' plugins/engineering/scripts/research-dispatch.sh`.
    - `grep -q 'mkdir -p' plugins/engineering/scripts/research-dispatch.sh`.
    - `grep -qE 'date -u .+%Y%m%dT%H%M%SZ' plugins/engineering/scripts/research-dispatch.sh`.
    - In the test harness (T-06), the path echoed on stdout matches `.*\.hspec/tasks/.*/research/[0-9]{8}T[0-9]{6}Z-.*\.(json|md)$`.
    - `git check-ignore` against a sample path like `.hspec/tasks/x/research/y.json` returns non-zero (not ignored).
    - `grep -q 'research' plugins/engineering/scripts/archive-task.sh` returns 0 OR archive-task.sh sweeps the entire task dir (whichever applies — implementer documents which in notes).
  </verification_criteria>
  <notes><![CDATA[
Decision 9.
  ]]></notes>
</task>

<task id="T-06">
  <name>Test harness for research-dispatch.sh</name>
  <description><![CDATA[
Create `plugins/engineering/scripts/tests/test_research_dispatch.sh` following the style of `test_extract_plan.sh`, `test_validate_verdict.sh`, and `test_commit_task.sh`:

- Plain bash test script, no framework; `set -euo pipefail`; one assert helper; one `tmpdir` per scenario via `mktemp -d`.
- Each scenario writes a stub `gemini` (or `codex`) executable into a temp dir prepended to `PATH` so the real CLI is never invoked.
- All assertions on stderr check pt-BR substrings.

Scenarios:

(a) Invalid briefing JSON → non-zero exit + pt-BR stderr.
    - Briefing file contains malformed JSON. Assert exit code 3 and stderr contains the substring "briefing".

(b) Backend not installed → non-zero exit + pt-BR stderr.
    - PATH is set to a dir that has neither `gemini` nor `codex`. Invoke with backend `gemini`. Assert exit code 4 and stderr contains "nao instalado".

(c) Happy path with stub backend → JSON persisted, path echoed.
    - Stub `gemini` on PATH writes a valid JSON conforming to the output schema to stdout and exits 0. Invoke dispatcher. Assert: exit 0; last line of stdout is an existing file path ending in `.json` under a `research/` directory; the file contents parse as JSON and pass `jq -e` for required keys.

(d) Schema failure → retry path triggers.
    - Stub `gemini` writes invalid JSON on first call, valid JSON on second call (use a counter file). Invoke dispatcher. Assert exit 0; the stub was invoked exactly twice; persisted file extension is `.json`.

(e) Double schema failure → Markdown fallback.
    - Stub `gemini` writes invalid JSON on both calls. Invoke dispatcher (without `--strict`). Assert exit 0; persisted file extension is `.md`; file contains the raw stub output. Then re-run with `--strict` and assert non-zero exit.

(f) claude-internal sentinel → stub JSON persisted.
    - Invoke dispatcher with backend `claude`. Assert exit 0; persisted file is a `.json` whose `delegated` field equals `claude-internal`.

The test script must be wired into the existing test conventions: place it next to other tests and ensure it is runnable standalone (`bash plugins/engineering/scripts/tests/test_research_dispatch.sh`).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/tests/test_research_dispatch.sh
  </files_to_touch>
  <depends_on>T-05</depends_on>
  <verification_criteria>
    - File `plugins/engineering/scripts/tests/test_research_dispatch.sh` exists and is executable.
    - `bash -n plugins/engineering/scripts/tests/test_research_dispatch.sh` returns 0.
    - Running `bash plugins/engineering/scripts/tests/test_research_dispatch.sh` exits 0 with all six scenarios reporting pass.
    - `grep -c 'SCENARIO' plugins/engineering/scripts/tests/test_research_dispatch.sh` (or equivalent marker) is >= 6.
    - The test does NOT depend on `gemini` or `codex` being installed on the host (verified by running with `PATH` scrubbed to only the stub dir + `/usr/bin:/bin`).
  </verification_criteria>
  <notes><![CDATA[
Decision from plan-phase: yes, fixtures + stubbed tests over manual validation — the dispatcher has enough branches (validation x 2, schema validation x 2, fallback, sentinel) to warrant automated tests, and the existing `tests/` directory establishes the pattern.
  ]]></notes>
</task>

<task id="T-07">
  <name>Author plugins/engineering/skills/web-research/SKILL.md (shared protocol)</name>
  <description><![CDATA[
Author the shared skill that hspec-grill, hspec-create-plan, and hspec-audit reference (decision 11). The file is `plugins/engineering/skills/web-research/SKILL.md` and documents the full protocol.

Required sections, in order:

1. "When to offer" — heuristics that signal external research is warranted (open question requires current facts; user explicitly asks; finding mentions an external system whose docs the agent does not have in context). Explicitly does NOT cover questions answerable from the codebase or from the current conversation.

2. "Detecting available backends" — runtime detection snippet using `command -v gemini` and `command -v codex`. Order of preference is hardcoded `gemini > codex > claude-internal` (decision 8). Claude internal is always available because the agent is running inside Claude.

3. "AskUserQuestion template" — verbatim template the consumer skill renders. Header text in pt-BR, options built dynamically from step 2, default = first external CLI available (decision 8 + 2). Includes the explicit option "Claude interno (busca na propria sessao)" always. If no external CLI is available, skip the AskUserQuestion and proceed directly with `claude` backend (decision 2).

4. "Assembling the briefing JSON" — instructs the agent to produce a file at `.hspec/tasks/<slug>/research/_briefing-<timestamp>.json` with the five keys defined in CONTRACTS.md (T-02). The `output_schema` field MUST be a literal copy of the schema string from CONTRACTS.md. Provide an inline example.

5. "Invoking research-dispatch.sh" — one-line Bash invocation:
   `path=$(plugins/engineering/scripts/research-dispatch.sh "$backend" "$briefing_path")`
   and the contract that `$path` is the absolute path to the persisted artifact. Mention the `.json` vs `.md` extension semantics from T-05.

6. "Handling failure" — if research-dispatch.sh exits non-zero with stderr starting with the backend's failure (decision 7), surface the stderr to the user via a second AskUserQuestion: "<backend> falhou: <stderr>. Tentar com Claude interno / Cancelar busca". On "Tentar com Claude interno", re-invoke the dispatcher with backend `claude`. NO automatic cascade.

7. "Surfacing the result to the user" — read the `summary` and `gaps` from the persisted JSON and present concisely. Do NOT dump the whole file.

8. "Linking from decisions.json" — when the research feeds a locked decision, call `plugins/engineering/scripts/add-decision.sh` with `--links research:<basename-without-ext>` so `hspec-audit` reconstructs the chain (decision 9).

The file should also reference CONTRACTS.md (T-02) at the top with a one-liner: "Contracts: see ./CONTRACTS.md".

Reference decisions: 1, 2, 3, 4, 6, 7, 8, 9, 10, 11.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/web-research/SKILL.md
  </files_to_touch>
  <depends_on>T-02,T-05</depends_on>
  <verification_criteria>
    - File `plugins/engineering/skills/web-research/SKILL.md` exists.
    - File contains all eight section headers listed in the description (grep for each H2/H3 literal).
    - File contains the literal invocation example `research-dispatch.sh` (grep).
    - File references `command -v gemini` and `command -v codex` (grep).
    - File references `add-decision.sh` and the link prefix `research:` (grep).
    - File references `./CONTRACTS.md` (grep).
    - File contains the pt-BR substring "Claude interno" (grep).
    - File explicitly states no automatic cascade between external CLIs (grep for a phrase like "sem cascata" or "nao cascata").
  </verification_criteria>
  <notes><![CDATA[
Decisions 1, 2, 3, 4, 6, 7, 8, 9, 10, 11. This is the central artifact that the consumer skills (T-08) point at, so it must be self-contained and unambiguous.
  ]]></notes>
</task>

<task id="T-08">
  <name>Reference the shared web-research skill from hspec-grill, hspec-create-plan, hspec-audit SKILL.md</name>
  <description><![CDATA[
Add a short subsection to each of the three consumer skills that references the shared `web-research` skill (decision 11). The subsection is identical in shape across the three files — only the one-liner about when it's relevant in that phase differs.

For each of the three files below:
- `plugins/engineering/skills/hspec-grill/SKILL.md`
- `plugins/engineering/skills/hspec-create-plan/SKILL.md`
- `plugins/engineering/skills/hspec-audit/SKILL.md`

Append (or insert at the most natural place — read each file first to choose) a subsection:

  ### External web research

  When this phase needs facts that are not in the codebase or in the current conversation, do not search the web inline. Delegate via the shared skill: see `plugins/engineering/skills/web-research/SKILL.md`.

  <one-liner about when it is relevant in this phase>

Per-phase one-liner suggestions (implementer may refine wording but the intent must match):
- grill: "Tipico no grill quando uma pergunta aberta exige documentacao externa atual antes de travar uma decisao."
- hspec-create-plan: "Util no plan-phase quando a viabilidade de uma task depende de uma API ou biblioteca externa cuja documentacao nao esta em contexto."
- hspec-audit: "Util no audit quando reconstruir a cadeia causal exige confirmar um fato externo citado em uma decisao."

Reference decisions: 6 (transversal availability), 11 (shared-skill referencing pattern).

This task does NOT modify any logic in those skills — it only inserts the cross-reference subsection.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-grill/SKILL.md
    - plugins/engineering/skills/hspec-create-plan/SKILL.md
    - plugins/engineering/skills/hspec-audit/SKILL.md
  </files_to_touch>
  <depends_on>T-07</depends_on>
  <verification_criteria>
    - All three files contain the literal header `### External web research` (grep each).
    - All three files reference the path `plugins/engineering/skills/web-research/SKILL.md` (grep each).
    - The pre-existing content of each file is preserved (line count after edit is greater than or equal to line count before edit; no removed sections — verify with `git diff` showing only insertions).
  </verification_criteria>
  <notes><![CDATA[
Decisions 6, 11.
  ]]></notes>
</task>
