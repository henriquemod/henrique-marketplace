# Reviewing tests

Scope: a diff (`git diff HEAD`, merge-base, `gh pr diff <n>`), a path, or the suite. Limit claims to inspected scope. Report findings only — apply edits only when asked.

Tag **actionable findings only** (most-damaging tag wins):

| Tag            | Meaning                                                                      | Fix                                                                      |
| -------------- | ---------------------------------------------------------------------------- | ------------------------------------------------------------------------ |
| `noop:`        | Asserts nothing that can distinguish right from wrong behavior               | Delete, or assert a requirement-derived outcome                          |
| `circular:`    | Asserts a double's own setup, copied output, or subject-computed expectation | Rewrite from the requirement, or delete                                  |
| `internal:`    | Coupled to private state, step order, or internal wiring                     | Rewrite against the public contract                                      |
| `unreachable:` | Assertion never executes (early return, uninvoked callback, swallowed error) | Make reachable and verify a meaningful red                               |
| `snapshot:`    | Large or rubber-stamp snapshot re-blessed on change                          | Assert the contracted values explicitly                                  |
| `overmocked:`  | Doubles replace so much that no real risk executes                           | Delete, or test against real collaborators/boundary                      |
| `wrong-level:` | Too high for a local rule, or too low for a boundary risk                    | Move to the smallest level that can expose the failure                   |
| `flaky:`       | Time-, order-, network-, or shared-state-dependent, or hidden behind retries | Fix determinism or quarantine; never hide with retries                   |
| `duplicate:`   | Regression already guarded by an existing test (cite the surviving guard)    | Delete the slower or weaker copy                                         |
| `missing:`     | Consequential unguarded regression in scope                                  | Name the failure, why it matters, and the smallest level — use sparingly |

**Format** — one line per finding, no preamble: `<file>:L<line>: <tag> <wrong behavior that escapes or false alarm>. <smallest fix>.`

Example: `PaymentService.test.ts:L34: circular: asserts gateway.charge was called with stubbed defaults; charging the wrong amount still passes. Assert receipt and contracted amount/count.`

Deletion is a first-class finding once every unique guarantee is accounted for. Breaking one production line and seeing a test stay green proves _that_ fault escaped (not automatically `noop:`) — verify the fault was meaningful and reached.
