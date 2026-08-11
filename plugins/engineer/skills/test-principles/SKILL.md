---
name: test-principles
description: The standard for writing and judging tests — unit, integration and end-to-end. Use before writing, changing or reviewing any test, and when asked to add coverage, audit a suite or fix a failing test. Not for choosing a test framework, CI configuration, or load testing.
license: CC-BY-4.0
metadata:
  author: Henrique Souza
  version: 2.1.0
---

<!-- argument-hint: [optional: "review" plus a path, PR, or branch — defaults to writing mode] -->

# Test Principles

One test that can fail is worth more than ten that cannot. Ten that cannot are worse than none: they cost CI minutes on every push, break on every refactor, and report safety that does not exist.

The laws are stack-independent — they hold in a language never named here.

## Rule 0 — falsifiability

Before writing a test, and again before calling it done: **name the single change to the production code that would make it go red.**

- Cannot name one → worthless. Do not write it.
- Only "delete the function" → tests existence, not behavior. Worthless.
- Only "rename a private method" → tests structure. Worse than worthless; it breaks on a refactor that changed nothing.
- A specific wrong return value, a missed branch, a swallowed error → real test. Write it.

Every rule below is a corollary.

## Rule 1 — the oracle is independent of the implementation

The expected value comes from the **requirement**: the ticket, the spec, the API contract, the business rule, the user's own words. Never from running the code and writing down what came back.

```
✅ expect(vatFor(100, 'PT')).toBe(123)   // 23% from the tax table, not from the code
❌ expected = calculateTotal(cart); expect(calculateTotal(cart)).toBe(expected)
❌ // ran it, got 118.5, pasted 118.5
```

This is the failure mode that matters most, and it is invisible in review — the artifact looks identical to a real test. When the same agent writes the implementation and the test, the test can only encode the implementation's assumptions, bugs included: a caching function with a race condition gets a green suite from the model that wrote the race condition.

**Therefore: having written the code under test in this same session makes you the highest-risk author of its tests.** State the requirement in words *before* opening the implementation. No requirement available anywhere → say so and ask. Never invent an oracle by reading the code.

## Rules 2–8

Each line binds on its own. Reasoning, examples and edges: [`references/rules.md`](./references/rules.md) — read it when judging someone else's tests, or when a rule is contested rather than applied.

**2 — Never assert on a mock you configured.** Configuring `charge` and then asserting `charge` was called proves only that the setup ran; empty the production body and it still passes. A call assertion is legitimate only when the call *is* the specified behavior at an out-of-process boundary, never as the only assertion in a test whose subject returns a value or changes state. Mock setup longer than the assertion means the wrong seam.

**3 — Assert observable behavior, never structure.** Observable: return values, thrown errors, state readable through the public interface, messages emitted at a real boundary. Not observable: private fields, collaborator call counts, intermediate shapes, method names, internal step order. A private method that seems to need its own test wants to be public somewhere else — extract it.

**4 — Never weaken an assertion to get green.** Red means the code is wrong or the oracle is wrong; both require investigation. Banned as a response: `toBeTruthy` / `not.toBeNull` / `toBeDefined` / `>= 0` / a type check in place of an exact value, widening to `expect.anything()`, try/catch around the act, deleting the assertion that failed, a retry, a sleep, a skip. Oracle genuinely wrong → fix it and say which requirement justified the change.

**5 — One behavior, one reason to fail.** The name is a sentence about behavior — `rejects a transfer that would overdraw the account` — and must say what broke without reading the body. No `if`, no loop over cases, no `try` in a test.

**6 — Deterministic, or delete it.** Banned: the wall clock, unseeded randomness, real network calls, sleeps, execution order, data another test created, data already in the environment. Inject the clock and the random source; wait on conditions, never durations. **A flaky test is a failing test** — it trains everyone to re-run red, which is how a real regression ships. Fix or delete today; retries hide it.

**7 — Coverage is a smell detector, never a target.** An uncovered branch is a question worth asking; a percentage is trivially satisfiable without asserting anything, which makes it the easiest metric for an automated test writer to game. Never write a test whose purpose is to move a number — say so plainly to the user instead.

**8 — A test costs money forever.** Paid on every CI run, dependency bump and refactor; it buys exactly one thing, a decision to not ship. Fewer, sharper, at the lowest level that can still see the bug. Test boundaries, error paths, the weird business rule someone will get wrong. Never getters, framework behavior, library behavior, or the language itself.

---

## The proof obligation

**No test counts as done until it has been observed failing.** Not optional: it is the only mechanical check separating a real test from a plausible-looking one, and it costs about thirty seconds.

1. Run it. It is green.
2. **Break the production code in the exact way the test claims to guard** — invert the condition, return a wrong constant, delete the line, drop the error case. Break the *behavior under test*, not something adjacent.
3. Run it again. It **must** be red, and the message must name the actual wrong behavior — not `undefined is not a function`, not a timeout, not an unrelated collapse.
4. Restore the code exactly. Re-run. Green.

Still green at step 3 → the test does not test anything. Delete or rewrite it; do not ship it and do not explain it away. Red for the wrong reason → it is coupled to something other than the behavior it claims. Rewrite.

For a batch, break one thing per behavior claimed rather than one thing total — a single break that reddens fifteen tests proves those fifteen are one test wearing fifteen names.

**Report this honestly.** Say which line was broken and which tests went red. If the proof was skipped because the suite could not run, say so and say the tests are unverified. Never claim a test is proven when it is not.

---

## Choosing the level

Answer one question: **what could actually be wrong here?**

| The risk is in | Level | Real, not faked |
| --- | --- | --- |
| A decision, a calculation, a rule, a state transition | **Unit** | The logic itself and everything in-process it touches |
| A seam the unit tests faked — schema, SQL, serialization, transactions, routing, auth, framework wiring | **Integration** | The database, the ORM, the router, the real HTTP layer |
| A user journey whose failure has a named business consequence | **E2E** | Everything |

- **Push down.** Anything provable at a lower level is a defect at a higher one — slower, flakier, vaguer about what broke.
- **Never below the risk.** A rule that only breaks at the database boundary cannot be caught by a unit test with a mocked repository. Green unit tests plus a production incident is the signature of testing below the risk.

Read the one file the work needs:

- [`references/unit.md`](./references/unit.md) — what a unit is, the mocking boundary, the five useless shapes
- [`references/integration.md`](./references/integration.md) — real dependencies, state isolation, crossing the seam to assert
- [`references/e2e.md`](./references/e2e.md) — journey budget, determinism, selectors, flake policy
- [`references/languages.md`](./references/languages.md) — TypeScript, PHP and Python idiom, and the run-one-test command per stack
- [`references/troubleshooting.md`](./references/troubleshooting.md) — red with no obvious cause, production code that resists testing, a coverage-percentage request, an all-mock suite

---

## Mode A — writing tests

Triggered by any request to write, add or extend tests, and by finishing a change that needs them.

1. **State the requirement in words, before reading the implementation** (Rule 1). One sentence per behavior, from the ticket, spec, contract, request or docs.
2. **List the behaviors worth testing and pick the level for each.** Say out loud what could be wrong. Boundaries and error paths first — the happy path is the one already run by hand.
3. **Write them.** Shortest test that proves the behavior. Real collaborators wherever they are in-process, deterministic, named as a sentence. Follow the level's reference file for what may be faked.
4. **Run the proof obligation on every one.**
5. **Report.** Behaviors covered, what was broken to prove each, anything deliberately left untested and why. If the suite grew slower than it grew safer, say so.

The deliverable is not a number of tests. Three that each pin a real rule beat twelve, and "these two behaviors are all that is worth testing here" is a valid, complete answer.

## Mode B — reviewing tests

Triggered by "review these tests", "audit the suite", "are these tests any good", "why is this test passing", or a `review` argument.

Read [`references/review-mode.md`](./references/review-mode.md) for the scope commands, the verdict vocabulary and the finding format. Report findings; apply edits only when asked.
