# hspec state schemas

Authoritative reference for the `state.json` shape touched by `hspec state` subcommands.
Externalized from the `hspec-state-impl.sh` front-matter (T-10 / F-PD-11) so the dispatcher
help payloads stay slim. The script itself remains source of truth for runtime behavior.

## Per-task `state.json` shape

Fields written by `hspec state` subcommands on the **per-task** `.hspec/tasks/<slug>/state.json`:

| Field                | Writer                          | Notes                                       |
| -------------------- | ------------------------------- | ------------------------------------------- |
| `status`             | `transition`                    | One of the state-machine statuses.          |
| `updated_at`         | every mutating subcommand       | ISO-8601 UTC.                               |
| `pr_url`             | `set-ship-fields`               | URL of PR opened by hspec-ship.             |
| `shipped_at`         | `set-ship-fields`               | ISO-8601 UTC timestamp of shipping.         |
| `shipped_commit_sha` | `set-ship-fields`               | SHA of the shipped commit.                  |
| `ticket`             | bootstrap                       | External ticket identifier (string).        |
| `research`           | research gate (see below)       | Optional block.                             |
| `ui`                 | grill synthesis-check (see below) | Optional flat top-level block.              |
| `implementation`     | `set-implementation-meta`, `upsert-worktree`, `set-worktree-stage` | See below. |

### `research` block

Optional object written by the research gate inside `hspec-create-plan`.

| Field              | Type                           | Notes                                                      |
| ------------------ | ------------------------------ | ---------------------------------------------------------- |
| `status`           | `completed \| skipped \| failed \| not-needed` | Gate execution outcome.                  |
| `ran_at`           | ISO-8601 UTC or `null`         | When the gate ran.                                         |
| `backend`          | `"codex"` or `null`            | Research backend used.                                     |
| `model`            | string or `null`               | Backend model id (e.g. `gpt-5.4`).                         |
| `reasoning_effort` | `"medium"` or `null`           | Reasoning effort knob.                                     |
| `skipped_reason`   | `flag \| no-marker-in-findings \| user-aborted-after-failure` or `null` | When `status=skipped`. |
| `required`         | bool                           | Written by grill synthesis-check (D4). Readers MUST assume `false` if block or field missing (tasks predating schema). Arms the create-plan gatekeeper; do NOT confuse with `status`. |

### `ui` block

Flat top-level block parallel to `research` (same 5-field shape). The current UI gate does **not** write `status`/`ran_at`/`backend`/`skipped_reason` — completion is inferred by presence of `UI-RESEARCH.md` on disk (artifact-on-disk-as-truth). The block is present in the schema for structural parity.

| Field            | Notes                                                                          |
| ---------------- | ------------------------------------------------------------------------------ |
| `status`         | Not written by current gate. Skip is a runtime decision (`--skip-ui-phase`) and is NEVER persisted. |
| `ran_at`         | Not written by current gate.                                                   |
| `backend`        | Not written by current gate.                                                   |
| `skipped_reason` | Not written by current gate.                                                   |
| `required`       | Written by grill synthesis-check (D4) when UI anchor terms hit `TASK.md`/`FINDINGS.md`/`decisions.json`. Readers MUST treat absent block as `required: false`. |

### `implementation` block

| Field           | Writer                          | Notes                                       |
| --------------- | ------------------------------- | ------------------------------------------- |
| `current_wave`  | `set-implementation-meta`       | Integer.                                    |
| `total_waves`   | `set-implementation-meta`       | Integer.                                    |
| `worktrees[]`   | `upsert-worktree`, `set-worktree-stage` | See worktree record below.        |
| `updated_at`    | implementation mutators         | ISO-8601 UTC.                               |

## Worktree records (`.implementation.worktrees[]`)

| Field                          | Notes                                                            |
| ------------------------------ | ---------------------------------------------------------------- |
| `task_id`                      | Identity key for upsert.                                         |
| `branch`                       | Branch name of the worktree.                                     |
| `path`                         | Filesystem path.                                                 |
| `stage`                        | One of the stage enum below.                                     |
| `verifier_severity`            | Optional severity from verifier; `null` until set.               |
| `executor_started_at`          | ISO-8601 UTC, set on first upsert.                               |
| `last_update_at`               | ISO-8601 UTC, refreshed on each mutation.                        |
| `rebase_conflict_report_path`  | Optional path; required when `stage=blocked_on_rebase_conflict`. |

### Stage enum

`spawned | committed | rebased | merged | removed | failed | blocked_on_rebase_conflict`

Canonical sequence: `spawned → committed → rebased → merged → removed`. `failed` is reachable
from any non-terminal stage (terminal error). `blocked_on_rebase_conflict` is applied by the
orchestrator when an executor leaves a `.hspec-rebase-conflict.json`; preserves the worktree
on disk (NO cleanup); reachable from any non-terminal stage; terminal (no automated exits).
Transitioning to it REQUIRES `--rebase-conflict-report-path` (decision #7, T-08).

## Exit codes

| Code | Meaning                                                                   |
| ---- | ------------------------------------------------------------------------- |
| 0    | ok                                                                        |
| 2    | invalid usage / unknown subcommand                                        |
| 3    | missing dependency (`jq`)                                                 |
| 4    | `.hspec/` not found                                                       |
| 5    | task `state.json` missing                                                 |
| 6    | no `active_task` in `.hspec/state.json`                                   |
| 10   | `assert` failed                                                           |
| 11   | illegal status transition                                                 |
| 12   | `set-ship-fields` called in invalid state                                 |
| 13   | invalid worktree stage (enum violation) in upsert/set-worktree-stage      |
| 14   | worktree entry not found in `set-worktree-stage`                          |
| 15   | illegal worktree stage transition in `set-worktree-stage`                 |
