---
name: test-principles
description: The standard for writing and judging tests — unit, integration and end-to-end. Use before writing, modifying or reviewing any test, and whenever the user says "write tests", "add tests", "add coverage", "review these tests", "are these tests any good", "audit the test suite", "why does this test pass", "make the tests pass", "fix this failing test", or invokes /test-principles. Enforces one rule above all — a test that cannot fail is worthless — so every new test must be proven to fail against deliberately broken code. Catches the failure modes automated test writing falls into — asserting on a mock you configured, deriving the expected value from the implementation under test, asserting private state, rubber-stamp snapshots, unreachable assertions, and suites that are slow without being safe. Do NOT use for choosing a test framework, CI pipeline configuration, or load and performance testing.
license: CC-BY-4.0
metadata:
  author: Henrique Souza
  version: 1.0.0
---

<!-- argument-hint: [optional: "review" plus a path, PR, or branch — defaults to writing mode on the current work] -->

# Test Principles

One test that can fail is worth more than ten that cannot. Ten that cannot are worse than none: they cost CI minutes on every push, they break on every refactor, and they report safety that does not exist.

The laws below are stack-independent — they hold in a language this file never names. Read [`references/languages.md`](./references/languages.md) only when you need the concrete idiom in TypeScript, PHP or Python.

---

## Rule 0 — the falsifiability test

Before a test is written, and again before it is called done, answer this out loud:

> **Name the single change to the production code that would make this test go red.**

- Cannot name one → the test is worthless. Do not write it.
- The only one you can name is "delete the function" → it tests existence, not behavior. Worthless.
- The one you name is "rename a private method" → it tests structure, not behavior. Worse than worthless; it will break on a refactor that changed nothing.
- You can name a specific wrong return value, a missed branch, a swallowed error → real test. Write it.

Every rule that follows is a corollary of Rule 0.

## Rule 1 — the oracle must be independent of the implementation

The expected value comes from the **requirement**: the ticket, the spec, the API contract, the business rule, the user's own words. It never comes from running the code and writing down what came back.

```
✅ expect(vatFor(100, 'PT')).toBe(123)     // 23% is in the tax table, not in the code
❌ expect(vatFor(100, 'PT')).toBe(vatFor(100, 'PT'))
❌ expected = calculateTotal(cart); expect(calculateTotal(cart)).toBe(expected)
❌ // ran it, got 118.5, pasted 118.5
```

This is the failure mode that matters most, and it is invisible in review because the artifact looks identical to a real test. When the same agent writes the implementation and the test, the test can only encode the implementation's own assumptions — including its bugs. A caching function with a race condition gets a full green suite from the model that wrote the race condition.

**Therefore: when you wrote the code under test in this same session, you are the highest-risk author of its tests.** State the requirement in words *before* opening the implementation. If no requirement is available anywhere and you cannot derive one, say so and ask — do not invent an oracle by reading the code.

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

---

## The proof obligation

**No test counts as done until it has been observed failing.** This is not optional and it is not a nice-to-have — it is the only mechanical check that separates a real test from a plausible-looking one, and it costs about thirty seconds.

For each new or modified test:

1. Run it. It is green.
2. **Break the production code in the exact way the test claims to guard.** Invert the condition, return a wrong constant, delete the line, drop the error case. Break the *behavior under test*, not something adjacent.
3. Run it again. It **must** be red, and the failure message must name the actual wrong behavior — not `undefined is not a function`, not a timeout, not an unrelated collapse.
4. Restore the code exactly. Re-run. Green.

Still green at step 3 → the test does not test anything. Delete it or rewrite it. Do not ship it and do not explain it away.

Red for the wrong reason at step 3 → the test is coupled to something other than the behavior it claims. Rewrite.

For a batch of tests, break one thing per behavior claimed rather than one thing total — a single break that reddens fifteen tests proves those fifteen are one test wearing fifteen names.

**Report this honestly.** Say which line was broken and which tests went red. If the proof was skipped because the suite could not run, say that explicitly and say the tests are unverified. Never claim a test is proven when it is not.

---

## Choosing the level

Answer one question: **what could actually be wrong here?**

| The risk is in | Level | Real, not faked |
| --- | --- | --- |
| A decision, a calculation, a rule, a state transition | **Unit** | The logic itself and everything in-process it touches |
| A seam your unit tests faked — schema, SQL, serialization, transactions, routing, auth, framework wiring | **Integration** | The database, the ORM, the router, the real HTTP layer |
| A user journey whose failure has a named business consequence | **E2E** | Everything |

Two rules bind the table:

- **Push down.** Anything provable at a lower level is a defect at a higher one — slower, flakier, and vaguer about what broke. An E2E test for a validation rule is a twenty-second way to learn what a two-millisecond test would have said better.
- **Do not push below the risk.** A rule that only breaks at the database boundary cannot be caught by a unit test with a mocked repository, no matter how many you write. Green unit tests plus a production incident is the signature of testing below the risk.

Depth per level, read the one you need:

- [`references/unit.md`](./references/unit.md) — what a unit actually is, the mocking boundary, the five useless shapes
- [`references/integration.md`](./references/integration.md) — real dependencies, state isolation, crossing the seam to assert
- [`references/e2e.md`](./references/e2e.md) — journey budget, determinism, selectors, flake policy
- [`references/languages.md`](./references/languages.md) — the idioms in TypeScript, PHP and Python

---

## Mode A — writing tests

Triggered by any request to write, add, or extend tests, and by finishing a change that needs them.

**Step 1 — state the requirement in words, before reading the implementation.** One sentence per behavior, sourced from the ticket, the spec, the contract, the user's request, or the docs. This is the oracle. If you just wrote the code in this session, this step is mandatory and cannot be satisfied by paraphrasing what the code does.

No requirement available anywhere → say so and ask which behaviors matter. Do not proceed by reverse-engineering intent from the implementation; that produces Rule 1's failure exactly.

**Step 2 — list the behaviors worth testing, and pick the level for each.** Use the table above. Say out loud what could be wrong. Boundaries and error paths first — the happy path is the one the developer already ran by hand.

**Step 3 — write them.** Shortest test that proves the behavior. Real collaborators wherever they are in-process, deterministic, and named as a sentence. Follow the level's reference file for what may be faked.

**Step 4 — run the proof obligation on every one.** Break the code, watch it go red, restore.

**Step 5 — report.** Behaviors covered, what was broken to prove each, anything deliberately left untested and why. If the suite grew slower than it grew safer, say so.

The deliverable is not a number of tests. Three tests that each pin a real rule is a better outcome than twelve, and saying "these two behaviors are all that is worth testing here" is a valid, complete answer.

## Mode B — reviewing tests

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

---

## Troubleshooting

**"The test is red and I cannot tell why."** Do not touch the assertion. Read the failure message, then confirm the oracle against the requirement. Only after the requirement is confirmed is the production code the suspect.

**"Making this testable requires changing the production code."** Usually correct and usually worth it — hard-to-test is a design signal, most often a hidden dependency that should be a parameter. Propose the change; do not reach for a partial mock of the subject to avoid it.

**"The user asked for 100% coverage."** Say plainly what the number will and will not buy, then write the tests that pin real behavior and report which paths are covered by tests that could actually fail. Do not manufacture assertion-free tests to reach a threshold.

**"The existing suite is all mocks and I am asked to add one more like it."** Add the useful test at the right level and flag the pattern in one line. Do not silently propagate the anti-pattern, and do not refactor the whole suite uninvited.
