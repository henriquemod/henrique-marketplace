# Chapter 13: Test Doubles

## Core Idea
Test doubles let you write fast, small tests for code whose real dependencies are slow, flaky, or expensive — but Google learned the hard way that overusing mocking frameworks yields tests that need constant maintenance while rarely finding bugs. The decision hierarchy: real implementation > fake > stubbing > interaction testing.

## Frameworks Introduced
- **The double-decision hierarchy (classical testing)**: Prefer real implementations of dependencies; fall back down the ladder only when forced.
  - When to use: every time a test needs a dependency.
  - How: (1) Use the *real implementation* if it's fast, deterministic, and simple to construct — always for value objects (money, dates, collections). (2) If not feasible, use a *fake* — a lightweight but behaviorally faithful implementation (in-memory database). (3) Use *stubbing* narrowly to force a specific return value that puts the system into a needed state. (4) Use *interaction testing* only when state testing is impossible or when call count/order itself is the contract.
  - Why it works: realistic tests give confidence the code works in production, and public-API-level tests survive refactoring. Failure mode: mockist-style "mock everything" isolates the test to whatever code the author happened to put in one class, duplicates API contracts in thousands of places, and blocks API owners from evolving implementations.
- **Three techniques for using doubles**: Distinguish them precisely — "mocking" conflates all three.
  - *Faking*: a working, simplified implementation of the API (test can add a user to a fake auth service and observe access change).
  - *Stubbing*: giving a behaviorless function hardcoded return values inline in the test (`when(...).thenReturn(...)`).
  - *Interaction testing*: asserting how a function was called — at all, how often, with what arguments (`verify(...)`) — without executing it.
- **Fake fidelity from the test's perspective**: A fake must have perfect fidelity to the real implementation's *API contract* — same outputs and state changes for the same inputs — but not to properties tests don't observe.
  - When to use: writing or evaluating any fake.
  - How: match contract behavior exactly (e.g., if `save(id)` errors on duplicate IDs, the fake must too); skip incidental properties (a fake hash needn't produce identical hash values, only unique-per-input; latency and resource use needn't match — but then the fake can't serve performance tests). For unimplemented paths, fail fast with an error so the test author knows the fake doesn't apply. Verify fidelity with **contract tests**: one suite run against both the real implementation and the fake — fakes must have their own tests, and the owning team of the real implementation should write and maintain the fake.
- **Interaction-testing guardrails**: When you must verify interactions, (a) verify only *state-changing* functions (`sendEmail()`, `saveRecord()`) — never non-state-changing getters, whose return values you can assert on directly; (b) avoid overspecification — verify only the function/arguments relevant to the one behavior under test, using argument matchers (`eq(...)` for the value that matters, `any()` for the rest) and splitting behaviors into separate tests.

## Key Concepts
- **Test double**: An object or function standing in for a real implementation in a test, like a stunt double for an actor.
- **Seam**: A design point that lets tests swap real dependencies for doubles; dependency injection is the standard way to create one.
- **Testability**: Code designed so doubles can be substituted; retrofitting it later means major refactoring — invest early.
- **Fidelity**: How closely a double's behavior matches the real implementation it replaces.
- **Fake**: A lightweight working implementation of an API unsuitable for production (e.g., in-memory filesystem) that the system under test can't distinguish from the real thing.
- **Stubbing**: Specifying inline exactly what values a behaviorless function returns.
- **Interaction testing**: Validating that functions are called correctly (presence, count, arguments) rather than validating results.
- **Classical vs. mockist testing**: Prefer-real-implementations vs. prefer-mocking-frameworks; Google found mockist testing doesn't scale.
- **Change-detector test**: A test (usually interaction-heavy) that fails on any production change even when behavior is unchanged — Googler slang for worthless brittleness.
- **@DoNotMock**: A Java/ErrorProne annotation letting API owners forbid mocking a type and point to the real implementation or fake instead.
- **Hermetic instance**: A test-controlled server instance used when neither a double nor an in-process real implementation works (detailed in Ch 14).

## Mental Models
- Think of each `when(...).thenReturn(...)` as photocopying a fragment of someone else's API contract into your test — with no guarantee the copy is or stays correct.
- Use the "mental stepping" smell: if you must trace through the system under test to understand why something is stubbed, stubbing is the wrong tool.
- Think of a fake as an optimization: build one only when tests-with-real-implementation are too slow, and only if the speedup outweighs building and maintaining it (rule of thumb: worth it for hundreds of users, not a handful). Build it at the root — fake the database API once, not every class that calls it.
- When judging "too slow" for a real implementation, multiply per-test cost by test count (1s × 5 tests fine; × 500 not); start real, swap to a double when it actually hurts.
- A test failing because of a bug in a real dependency is good — it means production would break too; CI makes the cascade easy to trace.

## Anti-patterns
- **Mocking frameworks as hammer-for-every-nail**: Easy to write, expensive forever — Google's years of such tests required constant maintenance and rarely found bugs.
- **Stubbing overuse**: Makes tests unclear (setup code obscures intent), brittle (implementation details leak into tests), and less effective (no state, no contract guarantee — you can't `get()` what you `save()`d).
- **Stub-then-verify the same call**: If you stubbed `getPermission()`, verifying it was called is redundant — a clue interaction testing isn't needed.
- **Interaction tests on non-state-changing functions**: The return value already drives assertable behavior; verifying the call adds brittleness only.
- **Overspecified verifications**: Asserting every argument and incidental call (`setText("Fake User", "Good morning!", "Version 2.1")` plus `setIcon(...)`) makes unrelated changes fail the test.
- **Mocking types you don't own that have fakes or trivial constructors**: Motivated @DoNotMock; mocks of such types routinely violate the real contract (returning null where the API never does).
- **Many stubs in one test**: Sign of overuse or of a system under test too complex and due for refactoring.

## Worked Example
**The over-stubbed payment test.** A test of `PaymentProcessor.processPayment()` passes in mock credit-card-server and transaction-processor doubles, then stubs five calls: server availability returns true, `beginTransaction()` returns a transaction, `initTransaction()` true, `pay(transaction, card, 500)` false, `endTransaction()` true. Because the doubles hold no state, the only possible assertion is `verify(...)` that `pay()` was called — the test cannot tell whether a payment actually happened, and it breaks whenever the internal transaction choreography changes. The rewrite drops all stubbing: construct the processor with a real (or fake) credit card server and transaction processor, call `processPayment(card, $500)`, then assert state — the server's most recent charge for that card equals 500. The test is shorter, exposes no implementation details, and actually verifies the outcome. Since talking to an external card server is off the table, a *fake* credit card server is the right dependency (or a hermetic server instance, at the cost of speed). This before/after is the chapter's whole argument in one test.

## Key Takeaways
1. Default to real implementations for dependencies whenever they're fast, deterministic, and cheap to construct; never mock value objects.
2. Build seams with dependency injection from day one — testability retrofitted late means rewriting.
3. When a real implementation won't work, reach for a fake first; the owning team should write it, test it with contract tests against the real API, and fail fast on unsupported paths.
4. Constrain stubbing to forcing specific return values that set up the state a test needs, with each stub directly tied to the assertions.
5. Avoid interaction testing except when state testing is impossible or call count/order is itself the requirement (e.g., cache must hit the DB at most once) — and then verify only state-changing calls with minimal specification.
6. If a unit test can only do interaction testing, add a larger-scope test that does state testing against the real dependency.
7. As an API owner, publish fakes for hard-to-use APIs and consider @DoNotMock-style enforcement — every mock of your type is a contract copy you can't fix.

## Connects To
- **Ch 12 (Unit Testing)**: "test state, not interactions" and unchanging tests are the principles this chapter operationalizes at the dependency level.
- **Ch 11 (Testing Overview)**: doubles are what let broad-scoped tests stay *small*; mock abuse is the named source of Google's brittle-test epidemic.
- **Ch 14 (Larger Testing)**: hermetic servers and larger-scope state tests pick up where doubles' fidelity runs out.
- **Dependency injection (Guice/Dagger)**: the standard mechanism for creating seams.
- **Classical vs. mockist TDD (Fowler's "Mocks Aren't Stubs")**: Google lands firmly on the classical side at scale.
