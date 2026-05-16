---
plan_id: phase-01-jira-foundation-and-intake
task_slug: 2026-05-16-hspec-jira-ticket-stages
mode: multi-phase
phase: "01-jira-foundation-and-intake"
generated: 2026-05-16
iteration: 3
---

# PLAN: Phase 01 — Jira foundation + new-task intake

This phase lands the reusable Jira maquinaria (env-var auth, HTTP, error
mapping, state I/O), the five low-level `jira-*.py` scripts that speak the
Atlassian REST API with the D10 JSON contract, and extends `hspec-new-task`
to capture a ticket key at bootstrap (D8) including the TICKET-slug folder
naming for cenário A (D4). All higher-level skills
(`hspec-open-ticket`, `hspec-update-ticket`, `hspec-nuke`) and the
conditional suggestion lines in `hspec-grill` / `hspec-ship` are deferred
to phases 02 and 03.

## Tasks

<task id="T-01">
  <name>Create jira_common.py with env-var auth + URL normalize</name>
  <description>
Create the helper module `plugins/engineering/scripts/lib/jira_common.py`
with the auth and URL primitives that every `jira-*.py` script depends on.

Surface to expose (Python, stdlib only, no third-party imports):

- `normalize_url(raw)` returning a string. Strips trailing slash, prepends
  `https://` when no scheme is present, lowercases the host portion.
- `load_jira_env()` returning a dict. Reads `JIRA_API_TOKEN`,
  `JIRA_USERNAME`, `JIRA_URL` from `os.environ`. If any is missing or
  empty, prints the D10 stderr JSON with shape `ok=false`,
  `code=AUTH_MISSING`, and a pt-BR `msg` instructing the user to export
  the three env vars (JIRA_API_TOKEN, JIRA_USERNAME, JIRA_URL) on a single
  line, and exits with non-zero status. Otherwise returns a dict with keys
  `token`, `username`, and `url` (the last normalized).
- `auth_header(env)` returning a dict with `Authorization` header
  `Basic base64(username:token)`, `Accept` and `Content-Type` both
  `application/json`.

Reuse `die()` style from `hspec_common.py` only for non-Jira fatal paths;
for any Jira-domain failure use the JSON-on-stderr contract from D10.
Module must not perform any network I/O at import time.
  </description>
  <files_to_touch>
    - plugins/engineering/scripts/lib/jira_common.py
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `test -f plugins/engineering/scripts/lib/jira_common.py`.
    - Python import check confirms attributes `normalize_url`, `load_jira_env`, `auth_header` exist on the module.
    - `normalize_url` round-trip check: input `foo.atlassian.net/` yields `https://foo.atlassian.net`; mixed-case host yields lowercase host.
    - With `JIRA_API_TOKEN`, `JIRA_USERNAME`, `JIRA_URL` all unset, invoking `load_jira_env()` exits non-zero and writes single-line JSON to stderr where `ok` is false and `code` equals `AUTH_MISSING`.
    - Grep confirms no imports of `requests`, `atlassian`, or `httpx` (stdlib only).
  </verification_criteria>
  <notes>D2 (Python + stdlib), D3 (env-var auth + URL normalization), D10 (stderr JSON enum codes).</notes>
</task>

<task id="T-02">
  <name>Add http_request() and format_error() to jira_common.py</name>
  <description>
Extend `jira_common.py` with the HTTP and error-mapping layer used by all
`jira-*.py` scripts.

Add:

- `http_request(method, path, env, body=None, query=None, verbose=False)`
  returning a tuple of status_code and parsed JSON body dict. Uses
  `urllib.request.Request` plus `urllib.request.urlopen` with the
  `auth_header(env)` headers. Concatenates `env[url] + path`. On success
  returns the pair status_code and parsed JSON (empty dict if body is
  empty). On `urllib.error.HTTPError`, returns status_code and parsed
  body so callers can decide which `code` to map. On
  `urllib.error.URLError` or socket failure, raises a sentinel
  `JiraNetworkError` carrying the original message. When `verbose=True`,
  prints the request line and raw response body to `sys.stderr` before
  returning (D10: `--verbose` exposes raw payload).
- `format_error(code, msg=None)` returning a single-line JSON string of
  shape `ok=false`, `code=CODE`, `msg=pt-BR text`. `code` must be one of
  the closed enum: `AUTH_MISSING`, `NOT_FOUND`, `FORBIDDEN`,
  `INVALID_TICKET`, `NETWORK`, `UNKNOWN`. Provides a default pt-BR `msg`
  per code when caller omits it; the AUTH_MISSING text MUST enumerate the
  three env vars to export.
- `map_http_status(status)` helper translating an HTTP status code into an
  enum code: 401 and 403 map to FORBIDDEN, 404 maps to NOT_FOUND, 400 maps
  to INVALID_TICKET, all others map to UNKNOWN.

No network calls at import time. All output strictly single-line JSON.
  </description>
  <files_to_touch>
    - plugins/engineering/scripts/lib/jira_common.py
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - Python import check confirms `http_request`, `format_error`, `map_http_status`, and `JiraNetworkError` are all attributes of the module.
    - `format_error("AUTH_MISSING")` returns valid JSON parseable to a dict where `ok` is false, `code` equals `AUTH_MISSING`, and `msg` contains the literal string `JIRA_API_TOKEN`.
    - `map_http_status` returns `NOT_FOUND` for 404, `FORBIDDEN` for 401 and 403, `INVALID_TICKET` for 400, `UNKNOWN` for 500.
    - Grep confirms still no imports of `requests` or `httpx` (stdlib only).
    - `format_error` output contains no newline character (single-line guarantee).
  </verification_criteria>
  <notes>D2, D3, D10. Keep all six enum codes in sync with map_http_status defaults.</notes>
</task>

<task id="T-03">
  <name>Add update_state_jira() helper for atomic task state writes</name>
  <description>
Extend `jira_common.py` with `update_state_jira(slug, patch, root=None)`
returning the new task-state dict. It performs an atomic
read-modify-write on `.hspec/tasks/SLUG/state.json`, merging `patch` into
the top-level `jira` block (creating it when absent).

Requirements:

- Resolve the hspec root via `find_hspec_root()` from `hspec_common.py`
  when `root` is None (import sibling module from the same lib folder).
- Atomic write: write to `state.json.tmp` in the same directory then
  `os.replace()` onto the target. Never partially overwrites on crash.
- Patch semantics: shallow merge into the `jira` block in state. For
  example, patching with key `ticket=AIP-1` over an existing block with
  key `summary=x` yields a block containing both `ticket=AIP-1` and
  `summary=x`.
- Allowed top-level keys inside the `jira` block at this phase are
  `ticket`, `summary`, and `origin`. Unknown keys are still written
  through (forward-compat for phases 02 and 03), but the helper MUST
  validate that when `origin` is set it equals exactly one of
  `provided-at-new-task`, `created-by-open-ticket`, or null; any other
  value raises `ValueError`.
- Refuses to run if `state.json` does not exist (raises FileNotFoundError);
  never creates the task state file from scratch.
  </description>
  <files_to_touch>
    - plugins/engineering/scripts/lib/jira_common.py
  </files_to_touch>
  <depends_on>T-02</depends_on>
  <verification_criteria>
    - Python import check confirms `update_state_jira` is an attribute of the module.
    - End-to-end shell test: create a tmpdir with `.hspec/state.json` containing `active_task=t` and `.hspec/tasks/t/state.json` containing `status=initialized`, call `update_state_jira("t", {"ticket":"AIP-1","origin":"provided-at-new-task"}, root=tmp)`, then `jq` confirms `jira.ticket` equals `AIP-1` and `jira.origin` equals `provided-at-new-task`.
    - Calling `update_state_jira` with `origin=bogus` exits non-zero with `ValueError` in stderr.
    - Grep finds at least one occurrence of `os.replace` or `.tmp` inside the body of `update_state_jira`.
  </verification_criteria>
  <notes>D8 (jira block shape: ticket/summary/origin), D9 (orthogonal block, not new statuses).</notes>
</task>

<task id="T-04">
  <name>jira-get-issue.py — fetch ticket summary, status, project</name>
  <description>
Create `plugins/engineering/scripts/jira-get-issue.py`. CLI accepts
`--ticket KEY` and optional `--verbose`.

Behaviour:

1. Validates `--ticket` locally first against the regex pattern
   `^[A-Z][A-Z0-9]+-[0-9]+$`. On mismatch, exit non-zero with stderr
   `format_error("INVALID_TICKET")`.
2. Calls `load_jira_env()` (which itself handles AUTH_MISSING).
3. GET request to path `/rest/api/3/issue/KEY` with query fields
   `summary,status,project` via `http_request()`.
4. On 2xx: print to stdout one-line JSON with keys `ok=true`, `ticket`,
   `summary`, `status`, `project_key`, then exit 0.
5. On 4xx or 5xx: print `format_error(map_http_status(status))` to stderr,
   exit 1.
6. On network error: print `format_error("NETWORK", msg)` to stderr, exit 1.
7. `--verbose` mirrors stdout to stderr and dumps the raw API JSON body.

Script must be `chmod +x` and start with the shebang
`#!/usr/bin/env python3`.
  </description>
  <files_to_touch>
    - plugins/engineering/scripts/jira-get-issue.py
  </files_to_touch>
  <depends_on>T-02</depends_on>
  <verification_criteria>
    - `test -x plugins/engineering/scripts/jira-get-issue.py`.
    - First line of the file is `#!/usr/bin/env python3`.
    - Invoking the script with `--ticket bogus` exits non-zero and stderr JSON has `code=INVALID_TICKET` (regex caught before any network call).
    - With env vars unset, invoking with `--ticket AIP-1` exits non-zero with stderr `code=AUTH_MISSING`.
    - The regex literal `^[A-Z][A-Z0-9]+-[0-9]+$` is present in the file (grep with escaped pattern).
    - `python3 -m py_compile plugins/engineering/scripts/jira-get-issue.py` exits 0.
  </verification_criteria>
  <notes>D10 stdout schema; D8 local regex shared with new-task validation.</notes>
</task>

<task id="T-05">
  <name>jira-list-transitions.py — enumerate available transitions</name>
  <description>
Create `plugins/engineering/scripts/jira-list-transitions.py`. CLI
accepts `--ticket KEY` and optional `--verbose`.

Behaviour:

1. Same env, auth, and regex preflight as T-04.
2. GET request to `/rest/api/3/issue/KEY/transitions` via `http_request()`.
3. Maps the response into one-line stdout JSON with `ok=true` and an array
   `transitions`, each element a dict with keys `id`, `name`, `to_status`.
4. Error contract identical to T-04 (stderr enum JSON, non-zero exit).
5. `--verbose` flag mirrors stdout to stderr and dumps raw API payload.
  </description>
  <files_to_touch>
    - plugins/engineering/scripts/jira-list-transitions.py
  </files_to_touch>
  <depends_on>T-02</depends_on>
  <verification_criteria>
    - `test -x plugins/engineering/scripts/jira-list-transitions.py`.
    - First line is `#!/usr/bin/env python3`.
    - `python3 -m py_compile plugins/engineering/scripts/jira-list-transitions.py` exits 0.
    - With env vars unset, stderr JSON has `code=AUTH_MISSING` and exit code is non-zero.
    - Passing a lowercase `--ticket` value yields stderr JSON with `code=INVALID_TICKET`.
  </verification_criteria>
  <notes>D10 stdout schema for jira-list-transitions.</notes>
</task>

<task id="T-06">
  <name>jira-create-issue.py — POST new issue with pre-built ADF body</name>
  <description>
Create `plugins/engineering/scripts/jira-create-issue.py`. CLI accepts
`--project KEY`, `--summary STR`, `--body-file PATH`, optional
`--issue-type Task`, optional `--verbose`.

Behaviour:

1. Env and auth preflight via `load_jira_env()`.
2. Reads `--body-file` as a UTF-8 file containing a pre-built ADF JSON
   document (single root with `type=doc`, `version=1`). This phase does
   NOT implement Markdown to ADF conversion; producing the ADF is the
   caller's responsibility (planned for phase 02). Validates the file
   parses as JSON and root `type` equals `doc`; otherwise emit stderr
   `format_error("INVALID_TICKET", "ADF body inválido")` and exit 1.
3. POST `/rest/api/3/issue` with payload nesting `fields.project.key`,
   `fields.summary`, `fields.issuetype.name=Task`, and
   `fields.description` containing the ADF document.
4. Default `--issue-type` is `Task` (D5 narrative is type-agnostic;
   surfaced as a flag per FINDINGS open-for-planner).
5. On 2xx: stdout JSON with `ok=true`, `ticket=KEY`, and `url` equal to
   the env URL plus `/browse/KEY`. Exit 0.
6. Error contract: stderr enum JSON plus non-zero exit (T-04 pattern).
7. `--verbose` mirrors stdout to stderr plus raw API payload.

This script is wired but not invoked by any skill in phase 01.
  </description>
  <files_to_touch>
    - plugins/engineering/scripts/jira-create-issue.py
  </files_to_touch>
  <depends_on>T-02</depends_on>
  <verification_criteria>
    - `test -x plugins/engineering/scripts/jira-create-issue.py`.
    - `python3 -m py_compile plugins/engineering/scripts/jira-create-issue.py` exits 0.
    - Invoking with `--project X --summary y --body-file /dev/null` exits non-zero and stderr JSON has `code` equal to either `INVALID_TICKET` or `AUTH_MISSING`.
    - Grep finds the substring `browse/` in the file (URL construction present).
    - Grep finds the substring `doc` in the file (ADF validation hint present).
  </verification_criteria>
  <notes>D5 (template lives in phase 02), D10 stdout schema, FINDINGS open-for-planner prefers pre-built ADF over MD-to-ADF converter.</notes>
</task>

<task id="T-07">
  <name>jira-add-comment.py — POST ADF comment to existing ticket</name>
  <description>
Create `plugins/engineering/scripts/jira-add-comment.py`. CLI accepts
`--ticket KEY`, `--body-file PATH`, optional `--verbose`.

Behaviour mirrors T-06 (env, auth, regex preflight, plus ADF JSON body
file validation), but POSTs to path `/rest/api/3/issue/KEY/comment` with
payload `body` set to the ADF document. On 2xx: stdout one-line JSON with
`ok=true` and `comment_id`. Exit 0. Error contract identical to other
scripts.

Script is wired but not invoked by any skill in phase 01.
  </description>
  <files_to_touch>
    - plugins/engineering/scripts/jira-add-comment.py
  </files_to_touch>
  <depends_on>T-02</depends_on>
  <verification_criteria>
    - `test -x plugins/engineering/scripts/jira-add-comment.py`.
    - `python3 -m py_compile plugins/engineering/scripts/jira-add-comment.py` exits 0.
    - Invoking with `--ticket bogus --body-file /dev/null` exits non-zero with stderr `code=INVALID_TICKET`.
    - Grep finds the substring `/comment` in the file.
  </verification_criteria>
  <notes>D6 (consumer in phase 03), D10 stdout schema.</notes>
</task>

<task id="T-08">
  <name>jira-transition.py — execute transition by id</name>
  <description>
Create `plugins/engineering/scripts/jira-transition.py`. CLI accepts
`--ticket KEY`, `--transition-id ID`, optional `--verbose`.

Behaviour:

1. Env, auth, and regex preflight.
2. Before POST, GET current `status` (reuse `http_request()`; same call
   as jira-get-issue trimmed to fields `status`).
3. GET `/rest/api/3/issue/KEY/transitions` to resolve the `to_status`
   name for `--transition-id`.
4. POST `/rest/api/3/issue/KEY/transitions` with body containing nested
   `transition.id` set to the provided id.
5. On 2xx: stdout one-line JSON with `ok=true`, `transition_id`, `from`
   (old status), and `to` (new status). Exit 0.
6. Error contract identical to other scripts.

Wired but unused by skills in phase 01.
  </description>
  <files_to_touch>
    - plugins/engineering/scripts/jira-transition.py
  </files_to_touch>
  <depends_on>T-02,T-05</depends_on>
  <verification_criteria>
    - `test -x plugins/engineering/scripts/jira-transition.py`.
    - `python3 -m py_compile plugins/engineering/scripts/jira-transition.py` exits 0.
    - Invoking with `--ticket bogus --transition-id 11` exits non-zero with stderr `code=INVALID_TICKET`.
    - Grep finds the substring `/transitions` in the file.
  </verification_criteria>
  <notes>D3 (transitions via list-plus-LLM-infer cached by consumer in phase 03), D10 stdout schema.</notes>
</task>

<task id="T-09">
  <name>Extend hspec-new-task SKILL.md with --ticket flow, jira block, folder naming</name>
  <description>
Replace the current optional `--ticket` flag section and adjust the
bootstrap and state-write sections of
`plugins/engineering/skills/hspec-new-task/SKILL.md` so the skill
implements D8 and D4 cenário A.

1. Flag. `--ticket KEY` is parsed at invocation. If present, the skill
   validates locally against the regex `^[A-Z][A-Z0-9]+-[0-9]+$`. On
   format failure, abort with pt-BR message asking for the expected
   shape.
2. AskUserQuestion fallback. When the flag is absent the skill MUST ask
   exactly three options:
   - (a) `Já tenho a key` — free-form input, validated by the same regex;
     same remote-validation flow as the flag path.
   - (b) `Vou criar depois (no fim do grill)` — no ticket persisted;
     `jira.origin` set to null AND the sibling boolean field
     `jira.suggest_open_after_grill` MUST be set to `true`. This sibling
     flag (NOT a new value of `jira.origin`) is the sentinel that
     downstream phases 02 and 03 read to know the user opted into
     `hspec-open-ticket` at the end of grill. D8's `jira.origin` enum
     stays closed at exactly `{provided-at-new-task, created-by-open-ticket, null}`
     — do not widen it.
   - (c) `Não vou usar ticket` — no ticket; `jira.origin` set to null,
     `jira.suggest_open_after_grill` MUST NOT be set (or explicitly
     false), and `jira.opted_out=true` is persisted to silence later
     suggestions (forward-compat for phase 02 suggestion line).
   For option (a) and the `--ticket` flag path, `jira.suggest_open_after_grill`
   MUST NOT be set (or explicitly false) — the user already has a ticket
   so no later prompt is needed.
3. Optional remote validation. When a ticket key is supplied (flag or
   option a), the skill calls
   `plugins/engineering/scripts/jira-get-issue.py --ticket KEY` and:
   - On `ok=true`, captures `summary` for the state block.
   - On any failure (auth, network, not-found, etc.), the skill MUST NOT
     hard-fail; instead it dispatches a pt-BR AskUserQuestion with two
     options `Continuar mesmo assim` and `Cancelar`. Cancel aborts task
     creation. Continue persists the ticket with `summary=null`.
4. Folder naming (D4 cenário A). When a validated ticket key exists at
   this point, the task directory is named with the literal ticket key,
   a dash, and the slug from `gen-slug.sh` (pattern `TICKET-slug/`).
   Otherwise keep the current `YYYY-MM-DD-slug/` naming. The same string
   is used as `active_task` in `.hspec/state.json`.
5. State block (D8). The per-task `state.json` initial write becomes a
   dict with keys `status=initialized`, `updated_at=ISO`, and a `jira`
   block. When a key was provided (flag or option a), the block is
   `ticket=KEY`, `summary=str-or-null`, `origin=provided-at-new-task`.
   For option (b) the block is `ticket=null`, `summary=null`,
   `origin=null`, `suggest_open_after_grill=true`. For option (c) the
   block is `ticket=null`, `summary=null`, `origin=null`,
   `opted_out=true` (and no `suggest_open_after_grill`). Persist the
   sibling field alongside `jira.origin` in the same atomic write
   (T-03's `update_state_jira` accepts unknown keys for forward-compat).
6. Hard rules update. Add a hard-rule line in pt-BR: quando há ticket
   validado, o nome da pasta segue o padrão `TICKET-slug/`; quando não
   há, segue `YYYY-MM-DD-slug/`. Nunca persista o slug como dado em
   `TASK.md` nem em `state.json` (D4).

All user-facing strings are pt-BR. Keep `gen-slug.sh` ownership of slug
normalization unchanged — only the directory prefix changes.
  </description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-new-task/SKILL.md
  </files_to_touch>
  <depends_on>T-04</depends_on>
  <verification_criteria>
    - Grep finds the regex literal `^[A-Z][A-Z0-9]+-[0-9]+$` (or an equivalent visible regex) in `plugins/engineering/skills/hspec-new-task/SKILL.md`.
    - Grep finds each of the three option strings `Já tenho a key`, `Vou criar depois`, and `Não vou usar ticket` in the file.
    - Grep finds `jira-get-issue.py` in the file.
    - Grep finds `provided-at-new-task` in the file.
    - Grep finds the literal `suggest_open_after_grill` in the file at least twice (option-b description plus state-block specification).
    - Grep confirms the file does NOT contain the string `pending-at-new-task` (rejected sentinel value — must never appear).
    - Grep finds the literal `TICKET-slug` (or equivalent placeholder pattern documenting the folder naming) in the file.
    - Grep finds both `Continuar mesmo assim` and `Cancelar` in the file.
    - Manual inspection: option (b) explicitly states `jira.suggest_open_after_grill=true` is written alongside `jira.origin=null`; options (a), (c), and the `--ticket` flag path explicitly state the sibling flag is NOT set (or false); the `jira.origin` enum is documented as the closed set `{provided-at-new-task, created-by-open-ticket, null}` with no fourth value.
    - Manual inspection: the three AskUserQuestion options, the regex, the folder-naming hard rule, the remote-validation prompt-on-failure behaviour, and the jira block shape are documented explicitly (not deferred to the agent).
  </verification_criteria>
  <notes>D4 cenário A (folder naming with ticket), D8 (3-option intake + jira block + CLOSED origin enum `{provided-at-new-task, created-by-open-ticket, null}`), D10 (consumes jira-get-issue.py JSON contract). Cross-phase fix (iter-3): phase 02 alignment judge BLOCKED on using `jira.origin = "pending-at-new-task"` as the "criar depois" sentinel, which would widen D8's closed enum. Resolution: keep D8 enum intact and persist a sibling boolean `jira.suggest_open_after_grill` to carry the option-(b) signal. D4 cenário B (rename via git mv) is OUT of this phase — it lives in phase 02 with hspec-open-ticket.</notes>
</task>

<task id="T-10">
  <name>Smoke test script for jira_common plus new-task ticket flow</name>
  <description>
Add `plugins/engineering/scripts/tests/test_jira_common.sh` following the
pattern of the existing tests (`test_hspec_state.sh`,
`test_gen_slug.sh`). It must:

1. Create a tmp `.hspec/` workspace with a minimal active task.
2. Run `python3 -c "..."` snippets that:
   - Import `jira_common` from the lib folder.
   - Assert `normalize_url`, `format_error`, `map_http_status`,
     `update_state_jira` behave per their contracts (cases covered in
     T-01 through T-03 verification, consolidated here).
3. Run each `jira-*.py` script with `--ticket bogus` or with missing
   args, and assert non-zero exit plus stderr JSON has the expected
   `code` (`INVALID_TICKET` for bogus-ticket scripts, `AUTH_MISSING` when
   env unset, `INVALID_TICKET` for jira-create-issue with empty body
   file).
4. Asserts no network calls are reached on any of those paths (proxy:
   they all fail before reaching `http_request()` invocation, which is
   guaranteed by the regex, env, and file-parse preflights).

Exits 0 on full success; prints a clear failure marker per assertion.
Must be runnable from repo root via
`bash plugins/engineering/scripts/tests/test_jira_common.sh` and require
zero env vars to be set.
  </description>
  <files_to_touch>
    - plugins/engineering/scripts/tests/test_jira_common.sh
  </files_to_touch>
  <depends_on>T-03,T-04,T-05,T-06,T-07,T-08</depends_on>
  <verification_criteria>
    - `test -x plugins/engineering/scripts/tests/test_jira_common.sh`.
    - `bash plugins/engineering/scripts/tests/test_jira_common.sh` exits 0 with no env vars set.
    - Grep finds both `AUTH_MISSING` and `INVALID_TICKET` in the test file.
    - Grep finds `update_state_jira` in the test file.
    - Each of the five `jira-*.py` script names appears at least once in the test file (loop over jira-get-issue, jira-list-transitions, jira-create-issue, jira-add-comment, jira-transition, asserting each `.py` filename via grep).
  </verification_criteria>
  <notes>Mirrors lib test convention surfaced by `plugins/engineering/scripts/tests/`. No live Jira contact — purely preflight-failure paths. D10 enum codes drive all assertions.</notes>
</task>
