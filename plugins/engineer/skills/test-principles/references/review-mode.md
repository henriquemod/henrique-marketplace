# Reviewing tests

Mode B of the standard: the verdict vocabulary, the finding format, and what the review owes the
user. The rules being judged against are in `SKILL.md` — Rule 0 through Rule 8 and the proof
obligation — with the reasoning behind Rules 2–8 in [`rules.md`](./rules.md), worth reading when a
finding needs to be argued rather than cited.

Triggered by "review these tests", "audit the suite", "are these tests any good", "why is this test passing", or a `review` argument.

**Get the scope:** a diff (`git diff HEAD`, a branch merge-base, `gh pr diff <n>`), a path, or the suite.

**Tag every test with exactly one verdict.** Most-damaging tag wins when several apply.

| Tag | Means | Fix |
| --- | --- | --- |
| `noop:` | Nothing asserted that could ever fail. `expect(true)`, assertion-free, only checks a call did not throw | Delete, or give it a real oracle |
| `circular:` | Asserts a value it configured on a double, or an expected value computed by calling the subject | Delete. Rewrite from the requirement |
| `internal:` | Asserts private state, call order, or implementation structure | Rewrite against the public contract |
| `unreachable:` | Assertion cannot execute — after an early return, inside a callback never invoked, swallowed by try/catch | Fix the reachability, then prove it fails |
| `snapshot:` | Rubber-stamp snapshot re-blessed on change. Approves anything | Replace with assertions on the values that carry the contract |
| `overmocked:` | So much is faked that no production code of consequence runs | Delete, or move to the level where the real thing exists |
| `wrong-level:` | Slow test for a rule a cheap one proves, or a cheap test for a risk that only exists at a boundary it faked | Move it |
| `flaky:` | Non-deterministic, order-dependent, sleep-based, or retried | Fix today or delete. Retries are not a fix |
| `duplicate:` | Behavior already pinned by another test | Delete the slower one |
| `missing:` | A real risk with nothing guarding it | Name the behavior and the level. Use sparingly |

**Format** — one line per finding, no preamble:

```
<file>:L<line>: <tag> <what>. <fix>.
```

```
PaymentService.test.ts:L34: circular: asserts gateway.charge was called with what the mock was told to accept. Delete — service.pay() body could be empty.
PaymentService.test.ts:L61: noop: awaits pay() inside try/catch with no assert. Delete.
CartTotal.test.ts:L12: internal: asserts cart.items.length instead of getTotal(). Rewrite against getTotal.
checkout.spec.ts:L88: wrong-level: E2E for "email must contain @". Move to a unit test on the validator.
```

**Deletion is a first-class recommendation.** "Delete this test, it asserts nothing" is the most valuable finding this review produces. A suite that leaves this review smaller and slower to bluff is a better suite. Quantify it when the scope is large — how many tests, how much wall-clock, how many of them can never fail.

**Report; do not apply.** The finding list is the deliverable. Edit only when the user says to fix them — and then every rewritten test still owes the proof obligation.

**Verifying a suspicious test is fast:** break the production code it claims to guard and run it. Still green, the review is over — it is a `noop:` regardless of how it looks.
