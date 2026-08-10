# Cheatsheet — Software Engineering at Google

## Decision rules

| When… | Do… | Because… |
|---|---|---|
| Choosing engineering practices | Ask the code's expected life span first | Life spans vary ~100,000x; no practice is universal (Ch 1) |
| A repeated task's cost grows with org size | Replace policy with automation or expert-run process | Sublinear human scaling is the survival criterion (Ch 1) |
| An infra change breaks someone | Owe them a fix only if the breakage shows in CI | Beyoncé Rule (Ch 1) |
| Nobody would act on either metric outcome | Don't measure at all | Measurement without a decision always fails (Ch 7) |
| Quant and qual metrics disagree | Distrust the quantitative one | It's usually not capturing the intended signal (Ch 7) |
| A convention is trivia (indentation, imports) | Pick one answer, automate it, stop debating | A decision beats any particular decision (Ch 8) |
| A rule is mechanically checkable | Enforce with tooling, never humans | Tools scale, don't forget, don't bias (Ch 8, Ch 20) |
| Reviewing a change that improves the codebase | Approve; don't hold out for perfect | Consensus-seeking stalls velocity (Ch 9) |
| A reviewer is confused | Treat it as a real defect signal | One confused reviewer predicts many confused readers (Ch 9) |
| A pure refactor breaks tests | Fix the tests' abstraction level, not the refactor | Tests should pin public contracts, not internals (Ch 12) |
| A dependency is fast, deterministic, simple | Use the real thing in tests, not a double | Realism catches production bugs (Ch 13) |
| Only interaction testing fits in a unit test | Add a larger-scope state test too | `verify()` can't prove the outcome happened (Ch 13) |
| Migration benefits are merely incremental | Go compulsory (deadline + staffed team), not advisory | Users won't self-migrate for marginal gains (Ch 15) |
| Adding a dependency | Allow exactly one version, no choice | Choice creates diamond deps and coordination costs (Ch 16, Ch 21) |
| Tempted to fork shared code in place | Rename/repackage it or fix upstream | Unrenamed forks partition the codebase (Ch 1, Ch 16) |
| Evaluating a dependency upgrade | Trust CI evidence over version numbers | SemVer is an estimate, not proof (Ch 21) |
| The build breaks | Roll back first, fix forward later | Rollback restores known-good fastest (Ch 23) |
| Releases feel risky | Release *more* often, cheaper — never slower | Slowing compounds risk instead of reducing it (Ch 24) |
| A feature misses the release train | It catches the next train | Holding the train hurts everyone else (Ch 24) |
| Someone underperforms | Act now: time-boxed, measurable up-or-out plan | Hope is not a strategy; the team is carrying them (Ch 5) |
| Tempted to do a subordinate's task | Delegate unless only you can do it | Leaders must build self-driving teams (Ch 6) |
| An engineer proposes an experiment | Say yes if it's easily undone | More things are reversible than you think (Ch 5) |

## Thresholds & defaults

- **Change size**: ~200 lines; **500+ edits** → use LSC tooling, not hands (Ch 9, Ch 22)
- **Test mix**: ~80% unit / 15% integration / 5% end-to-end (Ch 11)
- **Flakiness**: ~1% breaks trust in the whole suite (Ch 11)
- **Static analysis**: >10% effective false positives → fix or disable the check (Ch 20)
- **Tool latency**: 200 ms hurts, 1 s breaks flow, 10 s loses context (Ch 17)
- **Build horizon**: rebuild every production binary within 6 months (Ch 16)
- **Underperformer plan**: two months, measurable goals (Ch 5)
- **Leader's task triage**: do the top 20%, delegate/drop the rest (20/60/20) (Ch 6)
- **Review gate**: ≥1 LGTM + owner approval + zero unresolved comments (Ch 9, Ch 19)

## Tells & smells

- Everyone fears touching a system → **haunted graveyard**; cure with tests (Ch 3, Ch 22)
- A test broke and you "fixed the test" without a behavior change → wrong abstraction level (Ch 12)
- Mentally stepping through the SUT to write stubs → implementation-coupled test (Ch 13)
- Warnings pile up unfixed → alert fatigue; make them errors or delete them (Ch 15, Ch 20)
- "Please migrate by Q3" email with no staffed team → unfunded mandate; it will fail (Ch 15, Ch 22)
- Metric chosen because the data was handy → streetlight effect (Ch 7)
- Team identity anchored to a product, not a problem → they'll defend the solution past its death (Ch 6)
- One person is the only one who knows X → bus factor 1; document and pair now (Ch 2, Ch 3)
