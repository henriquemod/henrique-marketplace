# Unit Tests

Read before writing or judging a unit test. The laws in [`../SKILL.md`](../SKILL.md) still apply — this file only adds what is specific to the level.

---

## A unit is a behavior, not a class

The unit under test is **a slice of behavior a business person could name**, not a file, not a class, not a method. "Rejects a transfer that would overdraw the account" is a unit. "`AccountService.transfer`" is a location.

The distinction is not academic — it decides everything downstream. Test a class and every collaborator becomes something to fake, which produces a suite that mirrors the object graph and shatters on any refactor of it. Test a behavior and the collaborators are just how the behavior gets done; they stay real, and the test survives the refactor because the behavior did.

**One behavior may span several classes.** That is fine and normal. A unit test that exercises an entity, its value objects, and a domain service in one go is still a unit test as long as it stays in-process and fast.

**Isolation means isolation between tests**, not isolation of the subject from its collaborators. Tests must not share mutable state or depend on order. That is the isolation that matters.

## The mocking boundary

The default is **use the real thing**. A double is a cost — it is a second implementation to maintain, and it is a place where the test can drift from reality without anyone noticing. Pay it only where the alternative is worse.

**Fake it only when the real thing is one of these:**

| Reason | Examples |
| --- | --- |
| Out of process and not yours | Payment gateway, email provider, third-party API, SMS |
| Non-deterministic by nature | Wall clock, random, UUID generation |
| Slow enough to change the suite's character | A network round trip, a heavy filesystem walk |
| Irreversible or costly to invoke | Sending real email, charging a real card, publishing a real event |

**Never fake:**

- The subject itself. A partial mock or spy on the thing under test means part of the assertion is checking code the test replaced. If the subject is too big to test whole, split the subject — not the test.
- Value objects, DTOs, enums, pure functions. Constructing the real one is shorter than configuring a double.
- Your own domain objects and in-process collaborators. Faking these is what turns a test into a mirror of the implementation.
- The database, in order to call the result a unit test. Either the logic is separable from persistence — separate it and unit test the logic — or the risk lives at the DB boundary and the test belongs in [integration](./integration.md).

**Prefer a fake over a mock.** An in-memory implementation of a real interface (`InMemoryOrderRepository`) is state-verifiable, reusable, and cannot encode a call sequence. A mock with configured returns and asserted calls encodes the implementation's internals into the test. When you must double something, doubling it with a working simple implementation beats scripting it.

**Never mock a concrete class you own.** Mocking a class instead of an interface welds the test to that class's shape. If it needs a seam, give it one.

## The five useless shapes

These are the artifacts that look exactly like tests and are not. Each is a Rule 0 failure: name the production change that reddens it, and there isn't one.

**1. Mock self-assertion.** Configure a double's return, then assert the double was called. The production code between setup and assertion is never verified — empty its body and the test still passes.

**2. Tautological oracle.** The expected value is produced by calling the subject. Both sides of the assertion run the same possibly-broken code, so they are wrong together and the test is permanently green. Includes the softer version: running the code once by hand and pasting the output as the expectation. That is a snapshot of current behavior wearing an assertion's clothes.

**3. Internal state assertion.** Reaches past the public interface to check a private field or an internal collection. `expect(cart.items).toHaveLength(2)` never notices that `getTotal()` returns the wrong number.

**4. Rubber-stamp snapshot.** `toMatchSnapshot()` on a large output, re-blessed whenever it changes. It encodes no notion of correctness, so it approves every change and can never catch a regression on its own. Snapshots are legitimate only when small, reviewed line by line on every change, and covering output whose exact form *is* the contract.

**5. Unreachable assertion.** The assertion never runs: it sits after an early return, inside a callback the code never invokes, or inside a `try` whose `catch` swallows the failure. Also `expect(true).toBe(true)` and asserting a value against itself.

**How to detect all five in one move:** break the production code and run the test. Any of these stays green.

## What deserves a unit test

Test what breaks:

- **Boundaries.** Zero, one, empty, full, maximum, off-by-one, the first and last valid values.
- **Error paths.** The thing that should throw, reject, or return a failure — and *which* error, not merely that something was raised.
- **Branches with business meaning.** Each rule of a discount, a tax, a permission, a state transition.
- **The weird rule.** The clause someone will get wrong in six months because it looks arbitrary. That test is also documentation.
- **Every bug you fix.** A regression test that goes red against the unfixed code is the highest-value test in the codebase — the oracle is known-good and the failure is proven by construction.

Do not test: getters and setters, constructors that only assign, framework behavior, library behavior, language behavior, configuration constants, or anything whose test would be a restatement of the line above it.

## Shape and speed

Arrange, act, assert — visually separate, in that order. One act per test.

A unit test runs in milliseconds and touches no I/O. If a unit suite has become slow, something in it is not a unit test; find it rather than parallelizing around it.

Setup that grows past a few lines is a design signal. Extract a builder with sensible defaults so each test overrides only the field it is about — the test then reads as the one thing that makes it different, which is the thing it tests.

Assert one behavior. Several assertions describing one behavior are fine; several assertions describing three behaviors is three tests that will fail as one and tell you nothing about which.
