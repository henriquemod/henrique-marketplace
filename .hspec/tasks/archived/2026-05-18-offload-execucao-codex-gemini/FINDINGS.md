# FINDINGS: 2026-05-18-offload-execucao-codex-gemini

**Generated:** 2026-05-18 | **Grilled decisions:** 11

## 1. Narrative thread

The user wants to reduce Anthropic subscription consumption by routing the most token-heavy phases of the hspec framework to the OpenAI Codex CLI. We deliberately narrowed the first migration to the two highest-cost surfaces — the per-task executor inside `hspec-implement-plan` and the technical judge inside `hspec-audit` (see decision #1) — rather than rewiring the whole framework at once. Everything else (create-plan judges, plan-vs-code-verifier, research/UI gates, grill) stays on Claude for now; the schema we are introducing leaves room for those to be migrated later without a structural change.

Configuration surface follows the precedent already established by `use_worktrees` in `.hspec/config.json`: we add an `agents` object with `implement_plan_executor` and `audit` keys, accepting `"claude" | "codex"` today and `"gemini"` in the future (decision #2). No YAML, no root-level config, no interactive prompt in `hspec-new-task` — the user edits the file when they want to override. Default stays `"claude"` so the migration is opt-in and backward-compatible.

Research via the Codex CLI itself (linked in decision #4) anchored the model and effort choices factually: `gpt-5.3-codex` for coding, `gpt-5.5` for audit (the model OpenAI explicitly positions for "security and code review"), with reasoning effort configured exclusively via the `-c model_reasoning_effort=<tier>` override — there is no dedicated CLI flag or env var. An initial Gemini research run returned stale information (claimed gpt-5.5 didn't exist and that the Codex CLI wasn't a real product); we discarded that artifact and re-ran via the Codex CLI, which returned citations to `developers.openai.com/codex/*`.

The effort ladder (decision #3) is tied to the existing major-deviation flow in `hspec-implement-plan`: first dispatch is always `low`; the user choosing "Refazer task" after a verifier failure escalates one tier (`low → medium → high`), with a hard ceiling at `high` after which no automatic retry is offered. The auditor does not escalate — it runs at fixed `high` effort, which the OpenAI docs map to code-review workloads. Both agents are named by the binary they invoke (`codex-executor`, `codex-auditor`) rather than by their internal model, mirroring the framework's existing naming style (`gsd-executor`, `plan-vs-code-verifier`) (decision #5).

Isolation, output, and lifecycle contracts are scoped to keep the orchestrator in charge. The orchestrator continues to own the worktree (`git worktree add/remove`) and invokes `codex exec` with `cwd` pointing into the worktree (decision #6). The codex-executor's stdout is captured to a per-task log file but never parsed; structured signals stay on disk (`.hspec-rebase-conflict.json`, commits on the worktree branch), and the existing `plan-vs-code-verifier` runs against `git diff` unchanged (decision #7). Auth is the user's responsibility — no pre-flight check (decision #9). Gemini is explicitly out of scope for this task (decision #10), and we add a JSONL telemetry file per task to measure offload empirically before deciding whether to expand the migration (decision #11).

## 2. Scope (resolved)

**In:**

- Add `agents.implement_plan_executor` and `agents.audit` keys to `.hspec/config.json`, accepting `"claude" | "codex"`. Default `"claude"` (backward-compatible). Schema also accepts `"gemini"` as a forward-looking value (not implemented).
- Extend `init-hspec.sh` so newly created `.hspec/config.json` files include the `agents` block with defaults.
- Update `hspec-config.sh` (or equivalent reader) to expose `agents.implement_plan_executor` and `agents.audit` to consuming skills.
- Create a `codex-executor` subagent definition under `plugins/engineering/agents/` (or equivalent location) that the orchestrator dispatches when `agents.implement_plan_executor == "codex"`.
- Author `CODEX-EXECUTOR-PROMPT.md` next to `EXECUTOR-PROMPT.md` mirroring: path-safety contract, `hspec commit run --stage implement-plan` invocation, pre-merge rebase + `.hspec-rebase-conflict.json` contract, FORBIDDEN list (`git stash`, `git reset --hard`, `git rebase --abort`, `cd` out).
- Wire `hspec-implement-plan` orchestrator to: (a) read `agents.implement_plan_executor`; (b) when `"codex"`, create the worktree as today, then invoke `codex exec -c model="gpt-5.3-codex" -c model_reasoning_effort=<tier>` with `cwd=<worktree>`; (c) escalate `<tier>` low→medium→high on the human-approved "Refazer task" path, capped at `high`; (d) persist `executor_attempts` and `last_effort` per task in `state.json`.
- Capture stdout of each `codex exec` invocation to `.hspec/tasks/<slug>/logs/codex-executor-<task-id>.log`.
- Create a `codex-auditor` subagent definition that substitutes `debriefing-code-judge` when `agents.audit == "codex"`. Invokes `codex review -c model="gpt-5.5" -c model_reasoning_effort="high"` (or `codex exec` if `review` subcommand doesn't fit — planner decides).
- Wire `hspec-audit` orchestrator to dispatch `codex-auditor` + `debriefing-narrative-judge` (Claude) in parallel when `agents.audit == "codex"`. Consolidate verdict in the same `AUDIT.md` format.
- Add a `agents.executor_effort_ladder` key with default `["low","medium","high"]` for users who want to customize the escalation sequence.
- Append a JSONL telemetry line per Codex dispatch to `.hspec/tasks/<slug>/codex-runs.jsonl`: `{task_id, agent, model, effort, exit_code, duration_s, attempt}`. Versioned (no `.gitignore`).

**Out:**

- Migrating `plan-alignment-judge`, `plan-feasibility-judge`, `debriefing-narrative-judge`, or `plan-vs-code-verifier` to Codex.
- Migrating `hspec-grill`, `hspec-research`, or `hspec-ui-research` to Codex as primary backend.
- Implementing Gemini as a provider option for any agent (schema accepts the literal, no code wiring).
- Pre-flight authentication check for the Codex CLI.
- Migration tooling / rewriting existing tasks' historical artifacts.

## 3. Out of scope (for this task)

- **`.hspec.yaml` at repo root.** Considered as the config surface; rejected in favor of extending `.hspec/config.json`. Reason: JSON is the canonical format across `config.json`/`state.json`/`decisions.json`; `.hspec/` is the framework vault; tooling for the JSON path already exists.
- **Interactive prompt in `hspec-new-task` to pick agents.** Rejected to keep new-task short and because the choice is repository-wide, not per-task.
- **Automatic 3-attempt internal loop with effort escalation per attempt.** Rejected because the real flow is 1-dispatch + verifier-inline + human AskUserQuestion on major deviation; coupling escalation to the human-approved "Refazer" path preserves the existing control gate.
- **Auditor effort `medium`** (the user's original proposal). Bumped to `high` per OpenAI's positioning of code review under `high`/`xhigh`.
- **Auditor effort `xhigh`.** Considered for full alignment with OpenAI's recommendation; deferred until we have telemetry showing whether `high` already gives a good enough verdict.
- **Codex-driven `git worktree add`.** Rejected to avoid orphan worktrees on Codex crashes.
- **Parsing the codex-executor's stdout for structured signals.** Rejected — disk-based signals are the framework's canonical pattern.
- **Pre-flight `codex login` check.** Rejected per user instruction: assume the CLI is operational when the user opts in.
- **Telemetry in SQLite or a separate metrics service.** Overkill for the volume; JSONL append-only is enough.

## 4. Open for planner

- **Where exactly do `codex-executor` and `codex-auditor` agent definitions live in the repo layout?** Constraint: must be discoverable by the orchestrator dispatching them; the existing pattern (`plugins/engineering/agents/*.md`) suggests adding two new files there, but the planner should confirm that location vs. a Codex-specific subfolder.
- **Should `codex review` be used for the auditor, or `codex exec` with a review-style prompt?** Constraint: D8 says the agent must produce a verdict consumable by `hspec-audit` in the same AUDIT.md schema. The planner needs to verify `codex review`'s output format against that schema before deciding.
- **How does the orchestrator detect that `codex exec` produced no commit on the worktree branch (silent failure, no changes)?** Constraint: D7 says structured signals come from disk; the planner needs to define the canonical "no-op detection" — likely `git log worktree-agent-<id>` showing zero new commits over the base.
- **Format of the per-task log file rotation/retention.** Constraint: D7 says the file lives at `.hspec/tasks/<slug>/logs/codex-executor-<task-id>.log` and is captured stdout. Planner decides whether to truncate, append (multiple attempts → multiple sections), or one file per attempt.
- **Exact JSONL schema enforcement.** Constraint: D11 fixes the keys, but the planner decides whether to add a JSON Schema file, validation script, or just informal append.

## 5. Suggested entry points

- `plugins/engineering/skills/hspec-implement-plan/SKILL.md` — orchestrator surface to wire `agents.implement_plan_executor` branch.
- `plugins/engineering/skills/hspec-implement-plan/EXECUTOR-PROMPT.md` — template to mirror into `CODEX-EXECUTOR-PROMPT.md`.
- `plugins/engineering/skills/hspec-implement-plan/WORKTREE-LANE.md` — defines the worktree lane the codex-executor will inherit (cwd-based, not native `isolation=worktree`).
- `plugins/engineering/skills/hspec-implement-plan/rebase-conflict-report.md` — `.hspec-rebase-conflict.json` schema the codex-executor must honor on pre-merge rebase failure.
- `plugins/engineering/skills/hspec-audit/` — orchestrator to wire `agents.audit` branch and replace `debriefing-code-judge` dispatch with `codex-auditor`.
- `plugins/engineering/agents/debriefing-code-judge.md` — current judge prompt; basis for the codex-auditor's prompt.
- `plugins/engineering/agents/debriefing-narrative-judge.md` — stays on Claude; must continue to be dispatched in parallel.
- `plugins/engineering/scripts/init-hspec.sh` — where the new `agents` block is added to the generated `.hspec/config.json`.
- `plugins/engineering/scripts/hspec-config.sh` — reader to extend for the new keys.
- `plugins/engineering/scripts/test_hspec_config_worktree.sh` — precedent for testing config keys; new tests likely mirror this pattern.
- `.hspec/tasks/<slug>/research/20260518T135428Z-what-models-does-the-openai-codex-cli-currently-support-and-.json` — locked research artifact citing the Codex CLI model list and effort syntax (referenced by decision #4).
