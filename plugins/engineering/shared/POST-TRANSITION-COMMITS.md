# POST-TRANSITION-COMMITS — canonical register of `post_transition_commit_required`

Source of truth for which hspec stage transitions are expected to be
followed by a closing commit. This register is *observability, not
enforcement*: `hspec state transition --to <status>` reads this table
and emits a non-fatal stderr warning when `commit_required: yes` for the
transition being attempted. Exit code is unchanged.

The transition enum is the one defined by `legal_transitions()` in
`plugins/engineering/scripts/hspec-state-impl.sh`. Note that the
canonical sequence threads through `*ing` intermediate statuses
(grilling, planning, implementing, auditing) — these are short-lived
in-flight states; the closing commit lands on the terminal status
transition (grilled, planned, implemented, audited, shipped).

| from_stage   | to_stage     | commit_required | notes                                                                                       |
|--------------|--------------|-----------------|---------------------------------------------------------------------------------------------|
| initialized  | grilling     | no              | Stage entry; no on-disk artefact change yet.                                                |
| grilling     | grilled      | yes             | Grill skill produces FINDINGS.md + decisions; closing commit captures them.                 |
| grilled      | planning     | no              | Stage entry into plan creation; no artefact closure.                                        |
| planning     | planned      | yes             | create-plan skill commits PLAN.md.                                                          |
| planning     | grilled      | no              | Revert / re-grill loop; no closing commit (planning artefacts discarded).                   |
| planned      | implementing | no              | Stage entry into execution; no artefact closure.                                            |
| implementing | implemented  | yes             | implement-plan skill commits implementation atomically.                                     |
| implemented  | auditing     | no              | Stage entry into audit; no artefact closure.                                                |
| auditing     | audited      | yes             | Audit skill commits AUDIT.md.                                                               |
| audited      | shipped      | yes             | ship skill records pr_url / shipped_commit_sha; closing commit captures DEBRIEFING.md etc.  |
| audited      | archived     | no              | Escape-hatch archive without ship; archival is a folder move, not a substantive commit.     |
| shipped      | archived     | no              | Post-ship archival; folder move only.                                                       |

Consumers:
- `plugins/engineering/lib/cmd-state.sh` — reads this table at
  `transition` time to emit the non-fatal `commit_required` warning.
- Stage skills — cite this file via `shared/COMMIT-PROTOCOL.md` rather
  than restating per-stage commit obligations.
