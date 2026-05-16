# IMPLEMENTATION — 2026-05-16-hspec-jira-ticket-stages

Multi-phase plan, wave-based execution.

## Summary

- Phases executed: 3
- Total tasks: 22 (Phase 01: 10 · Phase 02: 4 · Phase 03: 8)
- Total commits: 23 (one per task + 1 deviation note + scaffold)
- Commit range: `2793ae9..33553d2`

## Per-phase wave breakdown

### Phase 01 — jira-foundation-and-intake (10 tasks, 5 waves)
| Wave | Tasks | Notes |
|------|-------|-------|
| 1 | T-01 | jira_common.py: auth + URL normalize (stdlib only) |
| 2 | T-02 | http_request + format_error + map_http_status |
| 3 | T-03, T-04, T-05, T-06, T-07 | update_state_jira + 4 jira-*.py scripts (parallel) |
| 4 | T-08, T-09 | jira-transition.py + hspec-new-task SKILL.md ticket flow |
| 5 | T-10 | test_jira_common.sh smoke suite (passes 0) |

### Phase 02 — hspec-open-ticket-and-nuke (4 tasks, 3 waves)
| Wave | Tasks | Notes |
|------|-------|-------|
| 1 | T-01, T-03 | build-jira-issue-body.py + hspec-nuke SKILL.md (parallel) |
| 2 | T-02 | hspec-open-ticket SKILL.md |
| 3 | T-04 | hspec-grill SKILL.md conditional open-ticket suggestion |

### Phase 03 — hspec-update-ticket-and-ship-hook (8 tasks, 7 waves)
| Wave | Tasks | Notes |
|------|-------|-------|
| 1 | T-01, T-07 | hspec-update-ticket scaffold + hspec-ship suggestion hook (parallel) |
| 2 | T-02 | Step 1 — idempotency guard |
| 3 | T-03 | Step 2 — 4-section pt-BR draft |
| 4 | T-04 | Step 3 — POST + audit log |
| 5 | T-05 | Step 4 — transition resolution + cache + no-op |
| 6 | T-06 | Step 5 + Hard rules + File outputs + Anti-patterns |
| 7 | T-08 | Orchestration recap TOC |

## Deviations

- **Decision #11 (phase: implementation)** — `hspec-nuke/SKILL.md` (Phase 02 T-03).
  The task spec required the Hard rules to literally mention `NUKE-REASON.md` and `nuked/`
  as prohibited artifacts, but a sibling verification criterion forbade those substrings
  anywhere in the file. The literal mentions were kept inside the prohibition rule
  (preserves clarity of intent); the prohibition is materially enforced.

## Files touched

```
plugins/engineering/scripts/lib/jira_common.py         (T-01, T-02, T-03)
plugins/engineering/scripts/lib/.gitignore             (T-01)
plugins/engineering/scripts/jira-get-issue.py          (T-04)
plugins/engineering/scripts/jira-list-transitions.py   (T-05)
plugins/engineering/scripts/jira-create-issue.py       (T-06)
plugins/engineering/scripts/jira-add-comment.py        (T-07)
plugins/engineering/scripts/jira-transition.py         (T-08)
plugins/engineering/scripts/build-jira-issue-body.py   (P02-T-01)
plugins/engineering/scripts/tests/test_jira_common.sh  (T-10)
plugins/engineering/skills/hspec-new-task/SKILL.md     (T-09)
plugins/engineering/skills/hspec-grill/SKILL.md        (P02-T-04)
plugins/engineering/skills/hspec-ship/SKILL.md         (P03-T-07)
plugins/engineering/skills/hspec-nuke/SKILL.md         (P02-T-03)
plugins/engineering/skills/hspec-open-ticket/SKILL.md  (P02-T-02)
plugins/engineering/skills/hspec-update-ticket/SKILL.md (P03 T-01..T-06,T-08)
```

## Next step

`/engineering:hspec-audit`
