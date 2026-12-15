---
name: test-principles
description: Trigger this when deciding what coverage a change needs or when writing, changing, debugging, or reviewing tests.
---

<!-- argument-hint: [optional: "review" plus a path, PR, or branch — defaults to coverage and writing mode] -->

# Test Principles

Every test costs CI time and refactor friction forever; it buys one thing — catching a regression before it ships. Stack-independent.

## Rule 0 — what consequential regression would get through today?

**Default to no new test.** Keep a test only when you can name: (1) a credible wrong outcome, (2) why it matters, and (3) what existing tests, types, or checks miss. A bug that escaped is strong evidence of a gap; trivial glue, getters, framework/library/language behavior, and coverage targets are not.

**Verify every change; keep only guards.** Run the relevant existing suite, typecheck, or a disposable one-off probe to validate your work. A successful probe earns no place in the suite.

## Stewardship — check existing coverage first

Inspect the nearest tests _by behavior_ across levels, including shared cases. Check what they actually assert and whether the triggering input reaches it — a matching filename or covered line proves nothing.

| Finding                              | Action                                                                                           |
| ------------------------------------ | ------------------------------------------------------------------------------------------------ |
| Already guarded                      | Run the named test and stop.                                                                     |
| Contract changed                     | Update the existing expectation and cite the requirement — never leave old and new side by side. |
| New boundary on an existing behavior | Extend the existing test or add a case/row while preserving prior guarantees.                    |
| Distinct failure mode                | Add a new test when merging would hide _what_ broke.                                             |
| Obsolete or redundant (in scope)     | Delete it only after verifying every unique guarantee is still covered.                          |

## Expectations and assertions

- **Independent oracle.** Derive expectations from the requirement (ticket, spec, contract, user words) _before_ consulting the implementation — especially when you wrote the code in this session. Never copy observed output, mirror the production algorithm, or refresh a snapshot as evidence of correctness. (An explicit characterization test may pin current behavior before a refactor, labeled honestly with no claim it is right.)
- **Assert observable outcomes, not internals.** Assert return values, errors, state readable through the public contract, or real external effects — including negative invariants (e.g., a declined payment returns the error _and_ leaves balance unchanged; both describe one outcome). Never assert private fields, internal step order, or call counts on in-process collaborators.
- **Real collaborators by default.** Double only out-of-process, non-deterministic, slow, or costly boundaries. Keep doubles bound to the real contract so renames break them. A call assertion is valid only when the external call _is_ the specified behavior — assert the contracted payload and count, not merely that a stub ran.
- **Coverage is a smell detector, never a target.** Push back plainly on percentage goals instead of writing filler tests. In an all-mock suite, add a useful test at the right level and note the pattern in one line rather than propagating it or refactoring uninvited.

## Choose the smallest test that can expose the failure

Push down; never test below the risk.

| Level           | Risk                 | What the test must show                                                                                  |
| --------------- | -------------------- | -------------------------------------------------------------------------------------------------------- |
| **Unit**        | A rule or decision   | Exercise one public behavior (even across classes) with real in-process collaborators.                   |
| **Integration** | A boundary           | Cross the real boundary and observe the far side (e.g., reload in a fresh session to prove persistence). |
| **E2E**         | An assembled journey | Name the business consequence of failure and assert the outcome the user sees.                           |

## Determinism and handling red

- **Deterministic, no shared state.** Each test owns its data, controls time and randomness, and waits on state — never durations. Flakiness is a failing signal to fix or escalate, not a reason to add retries or blindly delete a real guard.
- **Never game red.** Never loosen assertions (`toBeTruthy`, `toBeDefined`, `expect.anything()`), swallow errors, skip, retry, or regenerate snapshots just to get green. Investigate requirement, test, environment, and production code.

## Proof of failure

Require concrete red-to-green evidence for regression claims and self-authored new behavior, without ritual mutation of every test:

- **Prefer red-first:** reproduce the bug red on unfixed code, or write the test before the behavior, then watch it pass for the intended assertion.
- **If code came first:** run the check against the prior version, or introduce one isolated, reversible fault per distinct behavior still lacking failure evidence — especially where doubles or async paths could mask the bug (keep double replies fixed and break the production decision).
- **A missing symbol or broken setup does not count.** Restore cleanly and confirm discovery and green. If safe failure proof is unavailable, report honestly what ran green-only and which failure remains unverified.

## Report and review mode

- **Report briefly:** coverage decision (reused, updated, extended, added, or skipped and why), red-to-green evidence (or unverified gaps), and any deliberate non-test.
- **Reviewing tests** ("review these tests", "audit the suite", or `review` arg): read [`references/review-mode.md`](./references/review-mode.md). Report findings; apply edits only when asked.
