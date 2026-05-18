# Commit type whitelist

Per-stage Conventional-Commit type whitelist enforced by
`plugins/engineering/lib/cmd-commit.sh`. The dispatcher parses this table
at validation time (before forwarding to the legacy backend) and rejects
`--type X --stage Y` combinations where X is not listed in row Y. The
parser is intentionally minimal: it greps for a row beginning with
`| <stage>` and splits the pipe-delimited `allowed` column on commas.
Keep the table well-formed (single-space padding inside cells, lowercase
type tokens, no trailing whitespace) — drift breaks the wiring.

Stage rows mirror the `--stage` labels accepted by `cmd-commit.sh`
(forwarded through `commit-task-impl.sh`), NOT the worktree stage enum
defined in `cmd-state.sh`. The audit briefing conflates these two; see
the notes column for rationale where relevant.

| stage           | allowed                                       | notes                                                                 |
|-----------------|-----------------------------------------------|-----------------------------------------------------------------------|
| new-task        | docs,chore                                    | task scaffolding only; no functional change.                          |
| grill           | docs,chore                                    | decisions + FINDINGS.md; doc-only.                                    |
| create-plan     | docs,chore                                    | PLAN.md authoring; doc-only.                                          |
| plan            | docs,chore                                    | synonym for create-plan; doc-only.                                    |
| implement-plan  | feat,fix,refactor,test,docs,chore,perf        | full build stage; all types permitted.                                |
| implement       | feat,fix,refactor,test,docs,chore,perf        | legacy synonym for implement-plan.                                    |
| audit           | docs,chore                                    | AUDIT.md + DEBRIEFING.md; doc-only.                                   |
| debrief         | docs,chore                                    | synonym for audit; doc-only.                                          |
| archive         | chore,docs                                    | folder move; bookkeeping.                                             |
| update-ticket   | docs,chore                                    | Jira comment payload; doc-only on the repo side.                      |
| pr-review       | feat,fix,refactor,test,docs,chore,perf        | resolution commits can touch any code path.                           |
| nuke            | chore,docs                                    | destructive teardown; bookkeeping only.                               |
| open-ticket     | chore,docs                                    | folder rename after Jira creation; bookkeeping.                       |
