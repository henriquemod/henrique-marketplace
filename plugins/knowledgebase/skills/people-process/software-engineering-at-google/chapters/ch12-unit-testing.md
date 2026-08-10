# Chapter 12: Unit Testing

## Core Idea
The value of a unit test suite is capped by its maintainability: tests should "just work" until they fail for a real bug with an obvious cause. Achieve this by fighting two enemies — brittleness (failing on harmless changes) and unclarity (failing without telling you why).

## Frameworks Introduced
- **The Unchanging Test (four kinds of change)**: The ideal test never needs modification unless the system's requirements change. Classify every production change and know what tests should do:
  - When to use: reviewing any change that touches existing tests; diagnosing brittle suites.
  - How: (1) *Pure refactoring* — existing tests must not change; if they do, the refactoring isn't pure or the tests are at the wrong abstraction level. (2) *New feature* — write new tests; existing ones untouched. (3) *Bug fix* — add the missing test case; existing tests untouched. (4) *Behavior change* — the only legitimate reason to update existing tests, and it's expensive because you're breaking an explicit contract with users.
  - Why it works: it makes system growth cost only the tests for the new change, not a sweep of every test ever written. Failure mode: tests pinned to internals turn every refactoring into a day of test-fixing busywork.
- **Test via Public APIs ("use the front door first")**: Invoke the system the way its users do — never test private methods or peer into internal state.
  - When to use: always; and when deciding what a "unit" is.
  - How: the public API is what the unit exposes to third parties *outside the owning team*, not what the language marks `public`. Rules of thumb: a helper class supporting one or two others is not its own unit — test it through them; anything usable without consulting its owners is a unit — test it directly; a support library owned by you but general-purpose is also a unit (redundant coverage with its callers is a feature, not waste).
  - Why it works: if a public-API test breaks, a real user would break too — the test verifies the contract, freeing internal refactoring. Failure mode: relaxing visibility modifiers to test internals makes every rename or serialization change a test failure invisible to real users.
- **Test State, Not Interactions**: Verify what the system's observable state is after the call, not the sequence of calls it made to collaborators.
  - When to use: choosing assertion strategy; whenever a mocking framework tempts you to `verify(...)`.
  - How: prefer asserting on results (`getUser("foobar")` is not null) over verifying calls (`verify(database).put("foobar")`). Interaction tests fail both ways: they pass when a later bug deletes the record (false negative) and fail when a refactor calls an equivalent API (false positive). Prefer real objects over mocks when they're fast and deterministic.
- **Test Behaviors, Not Methods (given/when/then)**: One test per behavior — a guarantee about how the system responds to inputs in a given state — not one test per production method.
  - When to use: structuring and naming every unit test.
  - How: methods-to-behaviors is many-to-many. Express each behavior as given (setup) / when (action) / then (assertion) — a.k.a. arrange/act/assert — with whitespace or comments marking the blocks. Most tests need exactly one when and one then; multistep processes may alternate when/then blocks. Name the test after the behavior (a "should…" name reading as a sentence with the class name); needing "and" in a name means you're testing two behaviors.
- **DAMP, Not DRY**: Test code should favor "Descriptive And Meaningful Phrases" — tolerate duplication when it makes a test complete and self-evident.
  - When to use: any code-sharing decision in tests (constants, setup, helpers).
  - How: tests have no tests of their own, so they must be trivially correct on inspection; DRY's reference-chasing cost outweighs its change-amortizing benefit there. DAMP complements DRY — still factor out repetitive steps *irrelevant to the behavior*, never the details the behavior depends on.

## Key Concepts
- **Maintainable test**: One you never think about after writing it until it fails for a real, clearly-caused bug.
- **Brittle test**: Fails on an unrelated, bug-free production change (distinct from flaky: nondeterministic failure with no change).
- **Clear test**: Its purpose and reason for failing are immediately obvious to the diagnosing engineer — vital because tests outlive their authors and unclear ones get deleted, revealing they provided zero value all along.
- **Complete test**: The body contains everything needed to understand how it reaches its result.
- **Concise test**: The body contains no distracting or irrelevant information.
- **Behavior**: A guarantee the system makes about its response to a series of inputs in a particular state; a product feature is a collection of behaviors.
- **State testing vs. interaction testing**: Observing the system after invocation vs. checking the sequence of actions taken on collaborators.
- **Test infrastructure**: Code shared across multiple test suites; treat it as a product — it must have its own tests.
- **Helper-with-defaults**: A construction helper (named params or Builder) supplying reasonable defaults so each test states only the values it cares about.

## Mental Models
- Think of each test as a contract clause: it should break only when you break a promise to users, never when you rearrange the machinery behind the promise.
- Use "would I need a test for this test?" as the complexity alarm — any operator, loop, conditional, or even a string concatenation in a test can hide a bug the test then can't catch.
- Read a test at three zoom levels: name → given/when/then comments → code. If any level fails to tell the story, restructure.
- When choosing between duplication and a helper, ask "does this hide detail the behavior depends on, or detail nobody cares about?" Hide only the latter.
- A failure message should let you diagnose without opening the test: expected outcome, actual outcome, relevant parameters ("Expected account in state CLOSED, but got {state: OPEN}"), not "expected true but was false."

## Anti-patterns
- **Testing private methods / internal state**: Any rename, extraction, or format change breaks tests without affecting users.
- **Mock-verification-heavy interaction tests**: Assert *how* instead of *what*; brittle to refactors and blind to real bugs.
- **Method-driven tests that accrete**: One `testFoo` per method grows convoluted as the method grows; sets the precedent of piling assertions into existing tests.
- **Logic in tests**: Loops, conditionals, and computed expected values force mental execution and conceal bugs (e.g., a concatenated URL hiding a double slash).
- **Ambiguous shared constants** (`ACCOUNT_1`, `ACCOUNT_2`): Force readers to scroll for meaning and get reused where they don't quite fit; use construction helpers with defaults instead.
- **Setup methods hiding load-bearing values**: If a test asserts on "Donald Knuth", set that value in the test body, overriding the setup default.
- **The universal `validate()` helper**: A fixed check-everything method run at the end of every test destroys behavior focus and makes one bug fail dozens of tests. Focused helpers asserting a single conceptual fact are fine.
- **Fragmented test tooling**: Standardize early on one framework per niche — Google mandated Mockito as the only Java mocking framework; the grumbling faded, the consistency paid off.

## Worked Example
**Mary's ruined day (why maintainability matters).** Mary adds a small feature — a couple dozen lines — and check-in triggers a wall of test failures. None represent real bugs: her change broke assumptions the tests made about internal structure. She spends the day deciphering what each test was even trying to verify, and the hacks she applies to silence them make the tests worse for the next person. A quick job becomes days of busywork. Diagnosis: the tests were *brittle* (broke on harmless change) and *unclear* (couldn't tell her what was wrong or why they existed). The chapter's cure, in miniature, is the transaction-processor example: the naive approach strips `private` modifiers and asserts that `isValid` returns false and that the saved record serializes as `"me,you,100"` — so renaming a method or changing the serialization format breaks everything. The robust version calls only the public API: set two account balances, `processTransaction(...)`, then assert the resulting balances moved (or didn't, for an invalid transaction). Same coverage, zero coupling to internals — the processor can be gutted and rebuilt without touching a test.

## Key Takeaways
1. Write each test so you never touch it again except for genuine behavior changes — refactors, features, and bug fixes should only *add* tests.
2. Test through the public API of the unit (as its outside users see it); test helper classes through their callers.
3. Assert on resulting state, not on interactions with collaborators; reach for real objects before mocks.
4. Write one test per behavior with explicit given/when/then structure and a name that reads as "ClassName should …".
5. Keep tests straight-line: no loops, no conditionals, no computed expectations — duplication that reveals a bug beats abstraction that hides one.
6. Be DAMP: complete (all relevant info in the body) and concise (nothing else); factor out only irrelevant boilerplate, via construction helpers with sensible defaults.
7. Make failure messages self-sufficient — expected, actual, and context — using assertion libraries like Truth where available.
8. Treat cross-suite test infrastructure as a product with its own tests, and standardize on one framework per job organization-wide.

## Connects To
- **Ch 11 (Testing Overview)**: unit tests are the ~80% base of the suite this chapter teaches you to keep healthy; brittleness is the "pitfall of a large test suite" made concrete.
- **Ch 13 (Test Doubles)**: "prefer real objects, state over interactions" is the doorway into when doubles are justified and how mocking went wrong at Google.
- **Ch 22 (Large-Scale Changes)**: unchanging tests are what make automated codebase-wide refactoring possible at all.
- **BDD (Dan North)**: given/when/then behavior framing descends directly from behavior-driven development.
- **DRY (The Pragmatic Programmer)**: DAMP is the deliberate, scoped exception to DRY for code that must be self-evidently correct.
