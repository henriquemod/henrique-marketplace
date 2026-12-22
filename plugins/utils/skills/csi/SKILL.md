---
name: csi
description: "Trigger when investigating an engineering claim, PR review comment, discrepancy, or technical question that needs hard proof before answering, contesting, or deferring (visual prints for UI, logs/tables/numbers for backend, before/after comparisons for regressions or performance). Not for routine coding, style-only nits, or opinion discussions with no testable claim."
---

# CSI

Digest the claim and run the check yourself. Never bounce the burden of proof back to the person who asked or left a review comment.

Reading code is a hypothesis, not proof. Contesting or deferring a point without real evidence lowers trust. Run the code, render the UI, or measure the change, and let the observed data decide the answer.

## Burden of proof

- **Claim holds up.** Reproduce or confirm the issue briefly, then move straight to the fix. Keep proof minimal: enough to confirm the cause and verify the fix.
- **Contesting, deferring, or claiming no impact.** Highest bar. Saying "not an issue", "works as intended", "negligible overhead", or "out of scope" requires proof that you actually executed the scenario, rendered the screen, or measured the delta.
- **Answering an engineering question.** Run the case being asked about and report exact inputs, outputs, and numbers rather than guessing from code.
- **Cannot run or observe locally.** Stop and report `UNPROVEN` with the exact blocker (missing environment, credentials, production-only data, unreachable service). Never upgrade static reading into proof, and never draft a deferral pretending the check ran.

## Investigation workflow

1. **Digest the claim.** Restate the comment or question as concrete, testable assertions: condition, input, and alleged outcome. Split compound comments into separate checks.
2. **Check whether before/after is required.** Any claim about a regression, side effect, performance cost, memory growth, bundle size, query count, or visual breakage needs a controlled comparison between the pre-change state (base branch or parent commit) and the changed state.
3. **Match evidence to the domain.** Pick the proof that directly observes the behavior (see Evidence by domain). Never substitute a weaker medium, such as reading JSX instead of taking a rendered screenshot or reading SQL instead of running `EXPLAIN`.
4. **Execute and capture raw artifacts.** Save raw screenshots, logs, profiles, HTTP captures, query plans, and repro scripts under `/tmp/csi/<slug>/` so the user can inspect what actually ran. Redact tokens, credentials, and PII before saving or sharing.
5. **Call one verdict.**
   - `CONFIRMED`: the claimed bug, regression, or behavior reproduces. Proceed to fix or address it.
   - `REFUTED`: executed evidence disproves the claim or shows the impact stays within acceptable bounds. Ready to answer, contest, or defer with proof.
   - `UNPROVEN`: execution failed, baseline was invalid, or noise exceeded the signal. State the gap honestly.
6. **Package for two readers.** Give the user the exact method, numbers, and artifact paths proving the check ran. Keep the evidence table and conclusion tight enough to reuse directly in a PR reply, ticket, or discussion.

## Evidence by domain

| Domain                               | Required evidence                                                                                                                                                                                         | What does not count                                                                 |
| ------------------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------- |
| **Frontend / UI / layout**           | Real browser screenshots (prints) of the affected states, viewports, and interactions, `before` and `after` when comparing. Add console errors, network status, or computed layout metrics when relevant. | Reading JSX/CSS, `curl` HTML output, or saying "the styles look right".             |
| **Backend / API / CLI**              | Executed repro with real inputs: HTTP status and response payloads, CLI stdout/stderr and exit codes, structured log excerpts, or focused test output.                                                    | Tracing handlers by eye without running them.                                       |
| **Database / queries**               | Query plans (`EXPLAIN` / `EXPLAIN ANALYZE`), query counts (N+1 checks), row counts, and execution timings.                                                                                                | Guessing index usage or query cost from ORM code.                                   |
| **Performance / memory / bundle**    | Controlled before vs. after benchmark on the same machine, dataset, build mode, and warmup. Numbers table with p50/p95 or avg, absolute delta, percentage delta, and sample size `N`.                     | Adjectives like "fast", "minimal impact", or "barely changed" with no measurements. |
| **Logic / edge cases / concurrency** | Minimal repro script or targeted test exercising the exact boundary input or race condition, showing real output. Cite file and line numbers only as supporting context.                                  | Pointing to a line of code alone when the path can be executed.                     |

## Before and after rules

- Hold everything constant except the change under test: same machine, dataset, inputs, build mode (dev vs. prod), and warmup runs.
- Show both sides explicitly. Never present only the "after" number when defending against a regression claim.
- Report sample size and variance for timings. If run-to-run noise is larger than the measured delta, call it out or mark `UNPROVEN` instead of claiming zero impact.
- Keep baseline and changed captures separated so screenshots and raw logs can be compared side by side.

## Artifact layout

```text
/tmp/csi/<slug>/
├── before/    # baseline screenshots, logs, timings (when comparing)
├── after/     # changed-state screenshots, logs, timings
└── repro/     # minimal script, query, or payload used to run the check
```

## Output format

Return this inline summary alongside saved artifact paths:

```markdown
## CSI: <short claim or question>

**Verdict:** CONFIRMED | REFUTED | UNPROVEN
**Claim:** <testable restatement of the claim or question>
**Method:** <exact command, browser flow, or repro run; note baseline vs. changed commit when comparing>

### Evidence

| Metric / Check | Before | After | Delta |
| -------------- | ------ | ----- | ----- |
| ...            | ...    | ...   | ...   |

_(For single-state checks, use `Check | Input | Observed` or a short trimmed log excerpt.)_

**Artifacts:** `/tmp/csi/<slug>/...`

### Conclusion

<1 to 3 factual sentences stating why to fix, contest, defer, or stop as unproven, citing the numbers or visuals above.>
```

## Rules

- Never ask the commenter to prove their claim before you have investigated it yourself.
- Never present static code reading as runtime proof when the code, query, or UI can be run.
- Replace vague qualifiers ("negligible", "should be fine", "looks identical") with measured numbers, deltas, or screenshots.
- Keep scope tight to the specific claim under investigation. Do not turn an evidence check into an unrelated refactor or benchmark suite.
