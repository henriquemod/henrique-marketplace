# Rules 2–8 in full

The binding one-line form of each rule is in [`../SKILL.md`](../SKILL.md), which is enough to apply them. This file carries the reasoning, the examples and the edges — read it when judging someone else's tests, when a rule's boundary is contested, or when a rule needs to be explained rather than cited.

Rule 0 (falsifiability) and Rule 1 (oracle independence) stay in SKILL.md in full. Every rule here is a corollary of Rule 0: *name the single change to the production code that would make this test go red.*

---

## Rule 2 — never assert on a mock you configured

```
❌ gateway.charge.mockReturnValue({ok: true})
   service.pay(order)
   expect(gateway.charge).toHaveBeenCalled()      // proves the test's own setup ran
```

You told the double what to do, then confirmed it did it. The production code between the two lines is never verified — replace its body with `return` and this still passes.

A `toHaveBeenCalledWith` is legitimate **only** when the call itself is the observable behavior being specified — "charging happens exactly once with the order total in cents" is a real business rule about an out-of-process side effect. It is never legitimate as the *only* assertion in a test whose subject returns a value or changes state.

Heuristic: **when the mock setup is longer than the assertion, you are testing the wrong seam.** Move the test to where the real behavior lives.

## Rule 3 — assert observable behavior, never structure

Observable means: what a caller can see. Return values, thrown errors, state readable through the public interface, messages actually emitted at a real boundary.

Not observable: private fields, internal collaborator call counts, the shape of an intermediate value, the name of a method, the order of internal steps.

A test that reaches inside is coupled to the implementation, so it fails on refactors that broke nothing and passes through rewrites that broke everything. If a private method feels like it needs its own test, that is the design telling you it wants to be a public thing somewhere else — extract it, do not reach for it.

## Rule 4 — never weaken an assertion to get green

A new test going red means one of exactly two things: the code is wrong, or the oracle is wrong. Both require investigation.

Loosening the assertion is never the fix. Specifically banned as a response to a red test:

- swapping an exact value for `toBeTruthy`, `not.toBeNull`, `toBeDefined`, `>= 0`, or a type check
- widening a matcher to `expect.anything()` / `expect.any(Object)`
- wrapping the act in try/catch so the failure is swallowed
- deleting the assertion that failed and keeping the ones that passed
- adding a retry, a sleep, or a skip

If the test is genuinely wrong, fix the oracle and say which requirement you re-read to justify it.

## Rule 5 — one behavior, one reason to fail

A test name is a sentence about behavior: `rejects a transfer that would overdraw the account`. Not `test_transfer_2`, not `works correctly`. When the suite goes red in CI, the name alone should say what broke.

No control flow in a test body. No `if`, no loop over cases hiding six behaviors in one, no `try`. A branch in a test means either two tests or untested test code — and test code has no tests.

## Rule 6 — deterministic, or delete it

Banned inside a test: the wall clock, unseeded randomness, real network calls, sleeps, dependence on execution order, dependence on data another test created, dependence on data that already exists in the environment.

Inject the clock and the random source. Wait on conditions, never on durations.

**A flaky test is a failing test.** It trains everyone to re-run red, which is exactly how a real regression ships. Fix it or delete it today. Never configure retries to hide it — a retried test is one nobody reads, so it has stopped being a test and become a delay.

## Rule 7 — coverage is a smell detector, never a target

An uncovered branch is a question worth asking. A coverage percentage is worth nothing: it is trivially satisfiable without asserting anything, which makes it the single easiest metric for an automated test writer to game. The moment coverage becomes the goal it stops measuring safety.

Never write a test whose purpose is to move a number. If you catch yourself adding a test to hit a threshold, that is the signal to say so plainly to the user instead.

Where a mutation testing tool is already installed, it is the only cheap metric that cannot be bluffed: it reports whether the suite notices when the code becomes wrong. Do not install one uninvited.

## Rule 8 — a test costs money forever

Every test is paid for on every CI run, every dependency bump, and every refactor for the rest of the codebase's life. That price buys exactly one thing: a decision to not ship. A test that would never change that decision is a permanent liability with no asset behind it.

So: fewer, sharper, at the lowest level that can still see the bug. Test what breaks — boundaries, error paths, the weird business rule someone will get wrong. Never test getters, framework behavior, library behavior, or the language itself.
