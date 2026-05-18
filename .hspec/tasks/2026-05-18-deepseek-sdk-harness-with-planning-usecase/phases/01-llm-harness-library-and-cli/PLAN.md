---
plan_id: phase-01-llm-harness-library-and-cli
task_slug: 2026-05-18-deepseek-sdk-harness-with-planning-usecase
mode: multi-phase
phase: "01-llm-harness-library-and-cli"
generated: 2026-05-18
iteration: 1
---

# PLAN: Phase 01 — llm_harness library and CLI

## Tasks

<task id="T-01">
  <name>Scaffold llm_harness package with briefing schema</name>
  <description><![CDATA[
Create the Python package `plugins/engineering/shared/lib/llm_harness/` with the empty submodule files declared in decision #5 / FINDINGS §Scope: `__init__.py`, `providers.py`, `loop.py`, `reasoning.py`, `tools/__init__.py`, `tools/fs.py`, `trajectory.py`, `telemetry.py`, `schema.py`. In this task only `schema.py` and `__init__.py` carry real logic.

`schema.py` defines and validates the briefing JSON consumed by `harness.run`. Required keys (cross-referencing the style of `plugins/engineering/shared/lib/research-schema.json`):

- `provider` (string, non-empty) — provider registry key (e.g. `"deepseek"`).
- `model` (string, non-empty) — model id (e.g. `"deepseek-v4-pro"`).
- `messages` (array of objects with `role` in `{"system","user","assistant","tool"}` and `content` string) — initial chat history.
- `output_path` (string, absolute or task-relative) — where the harness writes the final artifact.
- `purpose` (string, slug `[a-z0-9-]{1,40}`) — used to name the run directory `<utc-ts>-<purpose>/`.

Optional:

- `output_schema` (object, JSON Schema) — validated before writing the artifact.
- `tools` (object) with `allowlist_root` (string path), `max_calls` (integer, default 32), `enabled` (array subset of `["read_file","list_dir","grep"]`, default all three).
- `reasoning_effort` (string, one of `minimal|low|medium|high|max`).
- `streaming` (bool, default true).

The public surface is two functions: `load_briefing(path: str) -> dict` (reads JSON, validates, returns dict) and `validate_briefing(obj: dict) -> None` (raises `BriefingError` with a pt-BR message on the first failing key, matching the style of `research-dispatch-impl.sh`). Define a `BriefingError(Exception)` in the same module. The package `__init__.py` re-exports `BriefingError`, `load_briefing`, `validate_briefing`, and a stub `run(briefing_path: str) -> str` raising `NotImplementedError` (filled in by T-06).

Do NOT make any network calls or write any artifact in this task — purely structural.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/shared/lib/llm_harness/__init__.py
    - plugins/engineering/shared/lib/llm_harness/providers.py
    - plugins/engineering/shared/lib/llm_harness/loop.py
    - plugins/engineering/shared/lib/llm_harness/reasoning.py
    - plugins/engineering/shared/lib/llm_harness/trajectory.py
    - plugins/engineering/shared/lib/llm_harness/telemetry.py
    - plugins/engineering/shared/lib/llm_harness/schema.py
    - plugins/engineering/shared/lib/llm_harness/tools/__init__.py
    - plugins/engineering/shared/lib/llm_harness/tools/fs.py
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria><![CDATA[
    - `test -f plugins/engineering/shared/lib/llm_harness/__init__.py` and the same for `providers.py`, `loop.py`, `reasoning.py`, `tools/fs.py`, `tools/__init__.py`, `trajectory.py`, `telemetry.py`, `schema.py`.
    - `python -c "from plugins.engineering.shared.lib import llm_harness; print(llm_harness.validate_briefing)"` succeeds.
    - `python -c "from plugins.engineering.shared.lib.llm_harness.schema import BriefingError, load_briefing, validate_briefing"` succeeds.
    - `python -c "from plugins.engineering.shared.lib.llm_harness import run; run('/tmp/none.json')"` raises `NotImplementedError`.
    - `grep -nE 'allowlist_root|max_calls|output_schema|purpose' plugins/engineering/shared/lib/llm_harness/schema.py` returns at least 4 hits.
  
  ]]></verification_criteria>
</task>

<task id="T-02">
  <name>Hardcoded provider registry with DeepSeek entry</name>
  <description><![CDATA[
Implement `providers.py` as the hardcoded registry described in decisions #1, #2, #6, #12. Define:

- A `Provider` dataclass / typed namespace with fields: `name: str`, `base_url: str`, `api_key_env: str`, `default_model: str`, `capabilities: dict` (keys `reasoning: bool`, `streaming: bool`, `tools: bool`, `reasoning_resend_in_tool_loop: bool`).
- A module-level `REGISTRY: dict[str, Provider]` containing the `"deepseek"` entry: `base_url="https://api.deepseek.com"`, `api_key_env="DEEPSEEK_API_KEY"`, `default_model="deepseek-v4-pro"`, capabilities all True (DeepSeek requires reasoning resend in multi-turn tool loops per the codex research record).
- `get_provider(name: str) -> Provider` raising `ProviderError` (defined here) when missing.
- `get_api_key(provider: Provider) -> str` reading `os.environ[provider.api_key_env]` and raising `ProviderError` with a pt-BR message if unset. Key is never logged.
- `build_client(provider: Provider)` returning an `openai.OpenAI(base_url=..., api_key=...)` client. Import `openai` lazily inside the function so unit tests that don't need network can import the module without the dependency installed (raise `ProviderError` with a clear message if the import fails).

No other providers are added in this task.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/shared/lib/llm_harness/providers.py
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria><![CDATA[
    - `python -c "from plugins.engineering.shared.lib.llm_harness.providers import get_provider; p=get_provider('deepseek'); assert p.base_url=='https://api.deepseek.com' and p.api_key_env=='DEEPSEEK_API_KEY' and p.default_model=='deepseek-v4-pro'"`.
    - `python -c "from plugins.engineering.shared.lib.llm_harness.providers import get_provider; assert get_provider('deepseek').capabilities['reasoning_resend_in_tool_loop'] is True"`.
    - `python -c "import os; os.environ.pop('DEEPSEEK_API_KEY', None); from plugins.engineering.shared.lib.llm_harness.providers import get_provider, get_api_key, ProviderError; p=get_provider('deepseek'); raised=False
try:
    get_api_key(p)
except ProviderError:
    raised=True
assert raised"` exits 0.
    - `grep -q 'os.environ\\[' plugins/engineering/shared/lib/llm_harness/providers.py` (key sourced from env).
    - `grep -nE '\"openrouter\"|\"openai\"' plugins/engineering/shared/lib/llm_harness/providers.py` returns empty (no out-of-scope providers added).
  
  ]]></verification_criteria>
</task>

<task id="T-03">
  <name>Reasoning trace normalization for DeepSeek</name>
  <description><![CDATA[
Implement `reasoning.py` per decision #13. Provide pure functions (no IO, no network) covering both DeepSeek shapes:

- `extract_reasoning_from_message(message: dict) -> str | None` — reads `message.reasoning_content` from a non-stream completion choice. Returns `None` when absent or empty.
- `extract_reasoning_from_delta(delta: dict) -> str | None` — reads `delta.reasoning_content` from a streaming chunk delta.
- `accumulate_stream_reasoning(deltas: Iterable[dict]) -> str` — concatenates non-None deltas in order.
- `prepare_assistant_message_for_resend(assistant_message: dict, has_tool_calls: bool, provider_capabilities: dict) -> dict` — when `provider_capabilities['reasoning_resend_in_tool_loop']` is true AND `has_tool_calls` is true, returns a copy of `assistant_message` that PRESERVES `reasoning_content` (DeepSeek multi-turn rule); otherwise returns a copy with `reasoning_content` STRIPPED.
- A `ReasoningEvent` dataclass `{type: "reasoning", step: int, content: str}` matching the trajectory event shape declared in decision #13.

All functions accept plain dicts (the OpenAI SDK objects expose `.model_dump()`); they MUST NOT call into the SDK. Document the DeepSeek pitfall in module docstring with a citation to the research record file under `.hspec/tasks/<slug>/research/`.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/shared/lib/llm_harness/reasoning.py
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria><![CDATA[
    - `python -c "from plugins.engineering.shared.lib.llm_harness.reasoning import extract_reasoning_from_message, extract_reasoning_from_delta, accumulate_stream_reasoning, prepare_assistant_message_for_resend, ReasoningEvent"` succeeds.
    - `python -c "from plugins.engineering.shared.lib.llm_harness.reasoning import extract_reasoning_from_message as f; assert f({'reasoning_content':'thinking'})=='thinking' and f({})is None and f({'reasoning_content':''}) is None"`.
    - `python -c "from plugins.engineering.shared.lib.llm_harness.reasoning import prepare_assistant_message_for_resend as p; m={'role':'assistant','content':'x','reasoning_content':'r'}; assert 'reasoning_content' in p(m, True, {'reasoning_resend_in_tool_loop':True}); assert 'reasoning_content' not in p(m, False, {'reasoning_resend_in_tool_loop':True}); assert 'reasoning_content' not in p(m, True, {'reasoning_resend_in_tool_loop':False})"`.
    - `grep -q 'reasoning_content' plugins/engineering/shared/lib/llm_harness/reasoning.py`.
  
  ]]></verification_criteria>
</task>

<task id="T-04">
  <name>Read-only filesystem tools with path allowlist</name>
  <description><![CDATA[
Implement `tools/fs.py` with three READ-ONLY tools as locked by decision #3: `read_file(path)`, `list_dir(path)`, `grep(pattern, path, *, max_matches=200)`.

Each tool is a plain Python function. Wrap them with a `make_tool_registry(allowlist_root: str, enabled: list[str]) -> dict[str, callable]` factory that returns a name-to-callable mapping for the loop to invoke. Every callable enforces:

- Path canonicalization via `os.path.realpath`.
- `realpath(target).startswith(realpath(allowlist_root) + os.sep)` (or equal) — else raises `ToolPermissionError`.
- No symlink escape — if the realpath diverges outside the allowlist after resolution, deny.
- Read-only: opening files with mode `"r"`; never `"w"`/`"a"`/`"x"`; no `subprocess`, no shell, no `os.system`.

Also export `TOOL_SCHEMAS: list[dict]` in OpenAI tool-calling JSON-Schema format, one entry per tool, so `loop.py` can pass them through to the SDK `tools=` argument. Each tool returns a JSON-serializable dict `{"ok": True, ...}` on success and `{"ok": False, "error": "<pt-BR message>"}` on a controlled failure (path not found, binary file, etc.). Uncontrolled exceptions propagate.

Explicitly NO `write_file`, NO `bash`, NO `exec` (decision #3 / FINDINGS §Scope-out). A guard test will verify this absence.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/shared/lib/llm_harness/tools/fs.py
    - plugins/engineering/shared/lib/llm_harness/tools/__init__.py
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria><![CDATA[
    - `python -c "from plugins.engineering.shared.lib.llm_harness.tools.fs import make_tool_registry, TOOL_SCHEMAS, ToolPermissionError; r=make_tool_registry('/tmp', ['read_file','list_dir','grep']); assert set(r.keys())=={'read_file','list_dir','grep'}; assert len(TOOL_SCHEMAS)==3"`.
    - `python -c "from plugins.engineering.shared.lib.llm_harness.tools.fs import make_tool_registry, ToolPermissionError; r=make_tool_registry('/tmp', ['read_file']); raised=False
try:
    r['read_file']('/etc/passwd')
except ToolPermissionError:
    raised=True
assert raised"` exits 0.
    - `grep -nE 'write_file|subprocess|os\\.system|shell=True|open\\([^,]+,\\s*[\"\\\x27](w|a|x)' plugins/engineering/shared/lib/llm_harness/tools/fs.py` returns no matches.
    - `grep -q 'realpath' plugins/engineering/shared/lib/llm_harness/tools/fs.py`.
  
  ]]></verification_criteria>
</task>

<task id="T-05">
  <name>Trajectory, telemetry, and 3-channel streaming writers</name>
  <description><![CDATA[
Implement `trajectory.py` and `telemetry.py` per decisions #10, #13, #14.

`trajectory.py`:

- `RunDir` helper with class method `create(task_slug: str, purpose: str, base: str = ".hspec") -> RunDir` that computes `<base>/tasks/<task_slug>/runs/<UTC YYYYMMDDTHHMMSSZ>-<purpose>/`, creates it, and stores `path`, `trajectory_path` (`trajectory.jsonl`), `telemetry_path` (`telemetry.jsonl`), `live_path` (`live.txt`).
- `TrajectoryWriter(run_dir: RunDir)` exposing `write_event(event: dict)` that appends a single JSON line. Event `type` is one of `response | thought | reasoning | tool_call | observation | state` (reasoning is a first-class event per decision #13).
- `LiveStream(run_dir: RunDir, stderr_enabled: bool = True)` exposing `emit(kind: str, text: str)` where `kind` ∈ `{"reasoning","content","tool_call","tool_result"}`. Writes a prefixed line `[<kind>] <text>` to BOTH `live.txt` (always, append mode) AND `sys.stderr` when `stderr_enabled`. Stdout MUST NOT be touched (decisions #4, #14). Document the fallback "set `stderr_enabled=False` if Bash tool of the orchestrator captures stderr" in the module docstring.

`telemetry.py`:

- `TelemetryWriter(run_dir: RunDir)` with `record(call: dict)` appending one JSON line per LLM call: `{ts, model, latency_ms, tokens_in, tokens_out, retries, error}`. `error` is `null` on success.

Neither module imports `openai`. Both use only stdlib.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/shared/lib/llm_harness/trajectory.py
    - plugins/engineering/shared/lib/llm_harness/telemetry.py
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria><![CDATA[
    - `python -c "import tempfile, os; from plugins.engineering.shared.lib.llm_harness.trajectory import RunDir, TrajectoryWriter, LiveStream
with tempfile.TemporaryDirectory() as d:
    rd = RunDir.create('slug-x','plan', base=d)
    assert os.path.isdir(rd.path)
    tw = TrajectoryWriter(rd); tw.write_event({'type':'reasoning','step':1,'content':'r'})
    ls = LiveStream(rd, stderr_enabled=False); ls.emit('reasoning','hello')
    assert os.path.exists(rd.live_path)
    assert open(rd.live_path).read().startswith('[reasoning]')"` exits 0.
    - `python -c "from plugins.engineering.shared.lib.llm_harness.telemetry import TelemetryWriter"` succeeds.
    - `grep -nE 'sys\\.stdout|print\\(' plugins/engineering/shared/lib/llm_harness/trajectory.py | grep -v '#'` returns no matches (no stdout writes).
    - `grep -q 'YYYYMMDDTHHMMSSZ\\|strftime' plugins/engineering/shared/lib/llm_harness/trajectory.py`.
  
  ]]></verification_criteria>
</task>

<task id="T-06">
  <name>Agent loop with tool dispatch, streaming, and retry</name>
  <description><![CDATA[
Implement `loop.py` and wire the public `harness.run(briefing_path: str) -> str` in `__init__.py`. This is the integration core; it composes T-02..T-05.

Flow:

1. `load_briefing(briefing_path)` (T-01).
2. `provider = get_provider(briefing['provider'])`; `client = build_client(provider)` (T-02).
3. `run_dir = RunDir.create(task_slug, briefing['purpose'])` — `task_slug` resolved from `.hspec/state.json` via a small helper added here (mirror the lookup in `research-dispatch-impl.sh`: read `.hspec/state.json` `.active_task`).
4. Build the tool registry from `briefing.tools.allowlist_root` and `briefing.tools.enabled` (default to all three). Pass `TOOL_SCHEMAS` filtered by `enabled` to the SDK call.
5. Loop: call `client.chat.completions.create(..., stream=briefing.get('streaming', True), extra_body={"thinking":{"type":"enabled"}}, reasoning_effort=briefing.get('reasoning_effort','high'))`. On stream chunks, route `delta.reasoning_content` to `LiveStream.emit('reasoning', ...)` and `delta.content` to `LiveStream.emit('content', ...)`; accumulate full text + reasoning. Persist a `reasoning` event per assistant turn in trajectory.
6. If the assistant returns tool calls, invoke each via the registry, emit `[tool_call]` and `[tool_result]` lines, append `tool_call`/`observation` events, and re-enter the loop with the assistant message prepared by `prepare_assistant_message_for_resend(..., has_tool_calls=True, provider.capabilities)` (T-03). Stop on `max_calls` (briefing `tools.max_calls`, default 32) — raise `LoopBudgetExceeded` on overflow.
7. When the assistant returns final content with no tool calls, the loop exits.
8. Optional: if `briefing.output_schema` is present, validate the final text-as-JSON (or treat as Markdown when schema absent) before writing. On schema failure, abort with a clear pt-BR error — no auto-retry beyond the per-call retry below.
9. Write the final artifact to `briefing['output_path']`, creating parent dirs. Also copy it into `run_dir.path` for run-self-containment.
10. Return the absolute path to the artifact.

Retry: each `client.chat.completions.create` call is wrapped in exponential backoff (e.g. 1s, 2s, 4s) capped at 3 attempts. On exhaustion, raise `HarnessError` with the last upstream message; record retries in telemetry.

Errors: define `HarnessError`, `LoopBudgetExceeded`, both subclasses of `Exception`.

Make sure stdout stays untouched anywhere in this module (decision #4 / #14). All human-readable output goes through `LiveStream`.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/shared/lib/llm_harness/loop.py
    - plugins/engineering/shared/lib/llm_harness/__init__.py
  </files_to_touch>
  <depends_on>T-02,T-03,T-04,T-05</depends_on>
  <verification_criteria><![CDATA[
    - `python -c "from plugins.engineering.shared.lib.llm_harness import run; import inspect; assert callable(run) and 'briefing_path' in inspect.signature(run).parameters"`.
    - `grep -nE 'sys\\.stdout|print\\(' plugins/engineering/shared/lib/llm_harness/loop.py | grep -v '^\\s*#'` returns no matches.
    - `grep -nE 'max_attempts|range\\(3\\)|attempts\\s*<\\s*3' plugins/engineering/shared/lib/llm_harness/loop.py` returns at least one hit (retry cap visible).
    - `grep -q 'prepare_assistant_message_for_resend' plugins/engineering/shared/lib/llm_harness/loop.py`.
    - `grep -q 'output_schema' plugins/engineering/shared/lib/llm_harness/loop.py`.
    - `grep -q 'LoopBudgetExceeded\\|max_calls' plugins/engineering/shared/lib/llm_harness/loop.py`.
  
  ]]></verification_criteria>
</task>

<task id="T-07">
  <name>Bash CLI wrapper `harness-dispatch-impl.sh`</name>
  <description><![CDATA[
Create `plugins/engineering/scripts/harness-dispatch-impl.sh` modeled on `research-dispatch-impl.sh` (FINDINGS §Suggested entry points). Shape:

- `set -euo pipefail`, source `lib/hspec_common.sh`.
- Usage: `harness-dispatch-impl.sh <provider> <briefing.json>`. Exit 2 on arg-count error, 3 on missing/invalid briefing, 4 on missing python or missing `openai` package, 5 on harness runtime failure.
- Validates the briefing file exists and is JSON (via `jq -e`).
- Validates that `<provider>` matches `briefing.provider` (consistency check); error in pt-BR otherwise.
- Resolves the task slug via `.hspec/state.json` `.active_task` (same pattern as `research-dispatch-impl.sh`).
- Invokes `python -c "from plugins.engineering.shared.lib.llm_harness import run; import sys; print(run(sys.argv[1]))" "$BRIEFING_PATH"`.
- The ONLY thing written to stdout is the final absolute path printed by the Python call. All informational messages go to stderr.
- Make it executable (`chmod +x`).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/harness-dispatch-impl.sh
  </files_to_touch>
  <depends_on>T-06</depends_on>
  <verification_criteria><![CDATA[
    - `test -x plugins/engineering/scripts/harness-dispatch-impl.sh`.
    - `bash plugins/engineering/scripts/harness-dispatch-impl.sh 2>&1 >/dev/null; test $? -eq 2`.
    - `bash plugins/engineering/scripts/harness-dispatch-impl.sh deepseek /no/such/file.json; test $? -eq 3`.
    - `grep -q 'set -euo pipefail' plugins/engineering/scripts/harness-dispatch-impl.sh`.
    - `grep -q 'from plugins.engineering.shared.lib.llm_harness import run' plugins/engineering/scripts/harness-dispatch-impl.sh`.
    - `grep -nE '^\\s*echo\\s+[^>]*$' plugins/engineering/scripts/harness-dispatch-impl.sh` returns no matches (informational lines must go to stderr, i.e. `>&2`).
  
  ]]></verification_criteria>
</task>

<task id="T-08">
  <name>Wire `hspec harness` namespace into the dispatcher</name>
  <description><![CDATA[
Add `harness` as a top-level namespace of the `hspec` CLI. Touch:

1. `plugins/engineering/bin/hspec` — append `harness` to the `HSPEC_NAMESPACES` array and add a one-line entry in the usage block.
2. `plugins/engineering/lib/cmd-harness.sh` — new file exposing `cmd_harness_main` that implements the `run` subcommand: `hspec harness run <provider> <briefing.json>` shells out to `harness-dispatch-impl.sh` from T-07, preserving its stdout/stderr/exit-code verbatim. `--help` prints a pt-BR usage block. Unknown subcommand → exit 2.

Pattern-match `cmd-research.sh` for style.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/bin/hspec
    - plugins/engineering/lib/cmd-harness.sh
  </files_to_touch>
  <depends_on>T-07</depends_on>
  <verification_criteria><![CDATA[
    - `grep -q 'harness' plugins/engineering/bin/hspec` and `grep -q 'HSPEC_NAMESPACES=.*harness' plugins/engineering/bin/hspec`.
    - `test -f plugins/engineering/lib/cmd-harness.sh`.
    - `grep -q 'cmd_harness_main' plugins/engineering/lib/cmd-harness.sh`.
    - `bash plugins/engineering/bin/hspec harness --help >/dev/null 2>&1; test $? -eq 0`.
    - `bash plugins/engineering/bin/hspec harness run 2>&1 >/dev/null; test $? -eq 2` (missing args, propagated from dispatch-impl).
    - `bash plugins/engineering/bin/hspec harness bogus 2>&1 >/dev/null; test $? -eq 2`.
  
  ]]></verification_criteria>
</task>

<task id="T-09">
  <name>Unit tests for schema, providers, and reasoning</name>
  <description><![CDATA[
Add `pytest`-style unit tests under `plugins/engineering/shared/lib/llm_harness/tests/` (with `__init__.py`). No network. Three files:

- `test_schema.py` — happy-path + at least one failure case per required key (`provider`, `model`, `messages`, `output_path`, `purpose`), `purpose` slug regex enforcement, optional `tools.max_calls` defaulting, `reasoning_effort` enum check.
- `test_providers.py` — `get_provider("deepseek")` returns expected values; `get_provider("nope")` raises `ProviderError`; `get_api_key` reads from env (use `monkeypatch.setenv`) and raises when unset.
- `test_reasoning.py` — `extract_reasoning_from_message` / `extract_reasoning_from_delta` shapes; `accumulate_stream_reasoning` order; `prepare_assistant_message_for_resend` truth table over `(has_tool_calls, provider_capabilities['reasoning_resend_in_tool_loop'])`.

These tests MUST pass with `pytest` invoked locally with no `DEEPSEEK_API_KEY` set.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/shared/lib/llm_harness/tests/__init__.py
    - plugins/engineering/shared/lib/llm_harness/tests/test_schema.py
    - plugins/engineering/shared/lib/llm_harness/tests/test_providers.py
    - plugins/engineering/shared/lib/llm_harness/tests/test_reasoning.py
  </files_to_touch>
  <depends_on>T-02,T-03</depends_on>
  <verification_criteria><![CDATA[
    - `pytest plugins/engineering/shared/lib/llm_harness/tests/test_schema.py plugins/engineering/shared/lib/llm_harness/tests/test_providers.py plugins/engineering/shared/lib/llm_harness/tests/test_reasoning.py -q` exits 0.
    - `grep -q 'def test_' plugins/engineering/shared/lib/llm_harness/tests/test_schema.py`.
    - `grep -q 'monkeypatch' plugins/engineering/shared/lib/llm_harness/tests/test_providers.py`.
    - `grep -q 'reasoning_resend_in_tool_loop' plugins/engineering/shared/lib/llm_harness/tests/test_reasoning.py`.
  
  ]]></verification_criteria>
</task>

<task id="T-10">
  <name>Integration test against DeepSeek (gated live)</name>
  <description><![CDATA[
Add `plugins/engineering/shared/lib/llm_harness/tests/test_integration_deepseek.py` and a fixture briefing at `plugins/engineering/shared/lib/llm_harness/tests/fixtures/briefing_smoke.json`.

Decision: **gated live test** (no cassette library introduced in this phase to avoid adding a new test dependency the codebase doesn't currently use; recorded fixtures are deferred to a future task). The test is decorated with `@pytest.mark.skipif(not os.environ.get('DEEPSEEK_API_KEY'), reason='live test; requires DEEPSEEK_API_KEY')`. When skipped (default in CI / dev without key) it does NOT fail.

When the key is present, the test:

1. Loads the fixture briefing (one `user` message asking `"Say only the word: pong"`, `provider="deepseek"`, `model="deepseek-v4-flash"`, `output_path` in a tmp dir, `purpose="smoke"`, `tools.allowlist_root` in tmp, `streaming=True`).
2. Calls `llm_harness.run(briefing_path)`.
3. Asserts the returned path exists, contains `pong` (case-insensitive), and that the corresponding `runs/<utc-ts>-smoke/` directory contains `trajectory.jsonl`, `telemetry.jsonl`, `live.txt`.

Document the decision in the test module docstring including the words "gated live test" and "recorded cassette deferred". Document in the same docstring how to enable: `DEEPSEEK_API_KEY=... pytest -k integration_deepseek`.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/shared/lib/llm_harness/tests/test_integration_deepseek.py
    - plugins/engineering/shared/lib/llm_harness/tests/fixtures/briefing_smoke.json
  </files_to_touch>
  <depends_on>T-06</depends_on>
  <verification_criteria><![CDATA[
    - `test -f plugins/engineering/shared/lib/llm_harness/tests/fixtures/briefing_smoke.json` and `jq -e . plugins/engineering/shared/lib/llm_harness/tests/fixtures/briefing_smoke.json >/dev/null`.
    - `grep -q 'skipif' plugins/engineering/shared/lib/llm_harness/tests/test_integration_deepseek.py`.
    - `grep -q 'DEEPSEEK_API_KEY' plugins/engineering/shared/lib/llm_harness/tests/test_integration_deepseek.py`.
    - `grep -q 'gated live test' plugins/engineering/shared/lib/llm_harness/tests/test_integration_deepseek.py`.
    - `grep -q 'recorded cassette deferred' plugins/engineering/shared/lib/llm_harness/tests/test_integration_deepseek.py`.
    - With no `DEEPSEEK_API_KEY` in env, `pytest plugins/engineering/shared/lib/llm_harness/tests/test_integration_deepseek.py -q` exits 0 and reports the test as skipped (not failed).
  
  ]]></verification_criteria>
  <notes><![CDATA[
If the implementer discovers a lightweight cassette library already present in the repo (e.g. `vcrpy`), they MAY upgrade this task to a recorded fixture instead of a gated live test — but adding a new dependency is out of scope for phase 01.
  ]]></notes>
</task>
