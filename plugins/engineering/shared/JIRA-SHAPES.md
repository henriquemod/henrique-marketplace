# Jira issue shapes

Single authoritative reference for the `jira` block written into per-task `state.json` (and its append-only `jira.updates[]` audit log) across the hspec workflow. Consumer skills MUST reference this file rather than inlining variants.

> Distinctive phrase (do not duplicate elsewhere): **`hspec-jira-block-canonical-shapes-v1`**.

## `jira.origin` enum (closed)

The enum of `jira.origin` is **closed** literally as `{provided-at-new-task, created-by-open-ticket, null}`. Do NOT introduce new values. The "create later" sentinel is the sibling boolean `jira.suggest_open_after_grill=true`, not a new `origin` value.

## Initial-write shapes (`hspec-new-task`)

These shapes describe the `jira` block at the moment the per-task `state.json` is first created. Written atomically via `update_state_jira` (in `plugins/engineering/scripts/lib/jira_common.py`), which accepts unknown keys for forward-compat — so sibling fields like `suggest_open_after_grill` or `opted_out` can be written alongside `origin` in the same write.

### Shape A — Key provided (flag `--ticket` OR option (a) `Já tenho a key`)

```json
"jira": {"ticket": "<KEY>", "summary": "<str-or-null>", "origin": "provided-at-new-task"}
```

`suggest_open_after_grill` MUST NOT be written (or explicitly `false`).

### Shape B — Option (b) `Vou criar depois (no fim do grill)`

```json
"jira": {"ticket": null, "summary": null, "origin": null, "suggest_open_after_grill": true}
```

### Shape C — Option (c) `Não vou usar ticket`

```json
"jira": {"ticket": null, "summary": null, "origin": null, "opted_out": true}
```

`suggest_open_after_grill` MUST NOT be written (or explicitly `false`).

## Post-creation shape (`hspec-open-ticket`)

Written via `jq` atomic mutation (no status transition — D9) after `jira-create-issue.py` returns `ok: true`:

```json
{
  "jira": {
    "ticket": "<KEY>",
    "summary": "<SUMMARY>",
    "origin": "created-by-open-ticket"
  }
}
```

This is the same shape family as Shape A above, but with `origin: "created-by-open-ticket"` denoting in-flow creation rather than pre-existing key.

## Append-only update entry (`hspec-update-ticket`)

Each successful sync appends one entry to `jira.updates[]`. Append-only — never edit or remove existing entries (D6).

```json
{
  "ts": "<ISO8601 UTC now>",
  "kind": "comment",
  "comment_id": "<id returned by jira-add-comment.py>",
  "triggered_by": "hspec-update-ticket",
  "sha": "<git rev-parse HEAD>"
}
```

Field semantics:

- `ts` — ISO8601 UTC timestamp of the successful POST.
- `kind` — literal `"comment"` for this skill. D6 permits future kinds (e.g. `update-pr`).
- `comment_id` — id returned by `jira-add-comment.py`.
- `triggered_by` — literal `"hspec-update-ticket"`.
- `sha` — `git rev-parse HEAD` captured at POST time.

Additional sibling fields the update flow may mutate on the parent `jira` block (outside `updates[]`):

- `jira.transitions_resolved` — cache map `{<status_name>: <transition_id>}`.
- `jira.transitioned_to` — final status applied when Step 4 executed successfully.
