# Chapter 4: Building Tests

## Core Idea

Refactoring cannot stand alone: it demands a robust test suite to catch the mistakes you will inevitably make. But the payoff of tests goes far beyond refactoring safety. Most programmer time is not spent writing code — it's spent debugging. Finding a bug is the nightmare; fixing it is usually quick. A suite of self-testing, fully automated tests turns the codebase into a bug detector: run the tests every few minutes, and any new failure must live in the code you wrote since the last green run. Bugs that used to cost an hour now cost minutes, because the search space collapses to what's fresh in your head.

The chapter's thesis in one line: **make tests fully automated and self-checking**, run them constantly, and prioritize them by risk — not by coverage metrics or completeness ideals.

## Frameworks Introduced

### Self-Testing Code
**When to use:** Always. It's a precondition for refactoring and a productivity multiplier even without it.
**How:** Embed tests in the codebase alongside production code. Each test states its expected output and checks itself — the runner reports only pass/fail summaries ("1 passing"), never console output a human must eyeball. Run tests as easily and as often as you compile.
**Why it works:** Frequent runs shrink the window between introducing a bug and detecting it, so the culprit is always recent, small, and memorable. **Failure mode:** tests that require manual inspection of output, or tests you don't trust — once developers doubt the suite, it stops being a safety net and refactoring stalls.

### The "Prove the Test Can Fail" Workflow
**When to use:** Every time you add a test to existing (already working) code.
**How:** Fowler's four-step pattern: (1) write the assertion with a placeholder expected value, (2) replace the placeholder with the value the program actually produces, (3) deliberately inject a fault into production code (e.g., multiply by a spurious `* 2`) and confirm the test goes red with a useful diagnostic, (4) remove the fault and watch it go green.
**Why it works:** A test that has never failed is unverified — it may not be exercising the code path you believe it is, and will silently miss the bug it was written to catch. **Failure mode:** skipping step 3 breeds false confidence; a suite full of never-failed tests can be green while broken.

### Risk-Driven Testing
**When to use:** Deciding what to test and when to stop.
**How:** Test everything the class *should do*, under any condition that could make it fail — not every public method. Skip trivial accessors that merely read/write a field; concentrate on complex logic (like `Producer`'s `production` setter that mutates derived state in `Province`). Look at the code, find where it gets complicated, and put tests there.

### Boundary Probing
**When to use:** After the happy path is covered.
**How:** Play the enemy of your own code. For collections, test empty (`producers: []`). For numbers, test zero and negatives. For UI-fed string setters, test the empty string. For structured input, test the wrong type (a string where an array belongs). These tests often surface domain questions ("should negative demand even be allowed?") — that's a feature, not a distraction.

### Setup–Exercise–Verify (with beforeEach)
**When to use:** Structuring every test.
**How:** Three phases (also known as given-when-then or arrange-act-assert): build the fixture, exercise it, verify the outcome. Put shared fixture *construction* in `beforeEach` so each test gets a fresh copy; teardown then comes for free from the framework.

### Bug Report → Test First
**When to use:** Every incoming bug report.
**How:** Before fixing, write a unit test that clearly exposes the bug. The fix then has a permanent tripwire, and the bug hints at other gaps in the suite worth filling.

## Key Concepts

- **Self-testing code** — code shipped with fully automated tests that check their own results and report only pass/fail.
- **Test fixture** — the data and objects a test needs in place before it exercises anything (here, a loaded `Province`).
- **Shared fixture pitfall** — a fixture created once and reused across tests, letting one test's mutation leak into another and produce order-dependent, nondeterministic failures.
- **Happy path** — the everyday, everything-goes-right usage that first tests should cover before probing edges.
- **Boundary conditions** — empty collections, zeros, negatives, blanks, wrong types: the edges where code most often breaks.
- **Failure vs. error** — a failure is an assertion whose value fell outside expectations; an error is an unanticipated exception thrown in an earlier phase (often a sign the authors never considered that input).
- **Green bar / red bar** — suite state shorthand: never refactor on red; "get back to green" means revert to the last fully passing checkpoint.
- **Regression bug** — a reintroduced defect that a previously passing test catches the moment it appears.
- **Test coverage** — useful only for spotting untested areas; useless as a measure of suite quality.
- **Test-Driven Development (TDD)** — Kent Beck's cycle of test-fail-code-refactor many times per hour; recommended by Fowler but out of scope for the book.

## Mental Models

1. **A test suite is a bug detector, not a correctness proof.** You can't prove absence of bugs — irrelevant. What matters is that the detector reduces time-to-find, which is where debugging cost actually lives.
2. **Play the enemy of your code.** Actively scheme about how to break it — empty lists, blanks, wrong types. Fowler calls this using "the evil part of my psyche," and finds it both productive and fun.
3. **Diminishing returns govern testing.** Trying to test everything discourages you into testing nothing. Incomplete tests that run beat complete tests that don't exist.
4. **The real adequacy metric is confidence.** The suite is good enough when you believe that if someone introduces a defect, some test will go red — that subjective confidence, not a coverage number, is the goal of self-testing code.

## Anti-patterns

- **Shared mutable fixture across tests** — hoisting `const asia = new Province(...)` to the `describe` scope (the book literally comments it "DON'T DO THIS"): `const` only pins the reference, so any test that mutates the object poisons the rest, causing order-dependent, intermittent failures and — worst case — loss of trust in the suite.
- **Testing every public method uniformly** — mechanical completeness instead of risk focus; you burn effort on trivial accessors while complex logic stays thin.
- **Coverage as a quality goal** — coverage finds untested regions; it says nothing about whether the tests would catch a defect.
- **Manual-inspection tests** — tests whose output a human must read defeat the whole point; automation makes testing fast and even fun.
- **Never seeing a test fail** — a test unverified by an injected fault may not exercise what you think.
- **Multiple unrelated verifications in one `it`** — the test stops at the first failing assertion, hiding the rest; acceptable only when the checks are intimately related (Fowler knowingly does this for shortfall + profit after a production change).
- **Redundant validation between trusted internal modules** — duplicated checks cause more trouble than they prevent; validate hard only at external boundaries (e.g., JSON from outside).
- **Too many tests** — real but rare; the symptom is spending more time changing tests than code. Under-testing is overwhelmingly the more common disease.

## Code Examples

The evolved suite with a fresh fixture per test:

```js
describe('province', function() {
  let asia;
  beforeEach(function() {
    asia = new Province(sampleProvinceData());
  });
  it('shortfall', function() {
    expect(asia.shortfall).equal(5);
  });
  it('profit', function() {
    expect(asia.profit).equal(230);
  });
});
```

What it demonstrates: `beforeEach` rebuilds the fixture before every `it`, keeping tests isolated and deterministic while signaling to the reader that all tests in the block start from the same standard data.

## Worked Example

**The system:** a production-plan app. A `Province` has demand, price, and a list of `Producer`s (each with cost and production). Derived values: `shortfall` (demand − total production) and `profit` (demand value − demand cost, where cheapest producers satisfy demand first). One smell is flagged up front: `Producer`'s `production` setter reaches back into the province to patch `_totalProduction` — ugly, refactor-worthy, but *tests come before refactoring*.

**The fixture:** a factory function returning plain JSON-ish data —

```js
function sampleProvinceData() {
  return {
    name: "Asia",
    producers: [
      {name: "Byzantium", cost: 10, production: 9},
      {name: "Attalia",   cost: 12, production: 10},
      {name: "Sinope",    cost: 10, production: 6},
    ],
    demand: 30,
    price: 20
  };
}
```

**Step 1 — first test:** construct `new Province(sampleProvinceData())`, assert `shortfall` equals 5 (demand 30 − production 25). Two phases: set up the fixture, verify a property of it.

**Step 2 — prove it can fail:** temporarily corrupt `get shortfall()` with `* 2`, watch Mocha report `expected -20 to equal 5` pointing at the failing test, then revert. Rule: *always make sure a test will fail when it should.*

**Step 3 — second output, second test:** `profit` — expected value obtained by running the code and trusting it for now (placeholder → observed 230 → inject fault → confirm red → remove fault).

**Step 4 — kill the duplication safely:** both tests build the same province. The tempting hoist to `describe` scope is the shared-fixture trap; instead, `beforeEach` recreates `asia` per test (the Code Example above). The speed worry is almost never real; if it ever is, a shared fixture is tolerable only if provably immutable or never mutated.

**Step 5 — exercise mutation:** the risky `production` setter gets a test — set `asia.producers[0].production = 20`, expect `shortfall` −6 and `profit` 292. Setup–exercise–verify, with setup living in `beforeEach`.

**Step 6 — probe boundaries:** a `no producers` describe block with an empty producers array (shortfall 30, profit 0); `zero demand` (shortfall −25, profit 0); `negative demand` (shortfall −26, profit −10) — which immediately raises the domain question of whether negative demand should error or clamp to zero; `empty string demand` from a blank UI field (both values NaN); and `producers: ""` — which doesn't fail an assertion but *errors* in setup with `doc.producers.forEach is not a function`, exposing input the authors never anticipated. Whether to harden that depends on the input's origin: trusted internal caller → leave it (and don't block refactoring on it, since it's outside observable behavior — use Introduce Assertion if bad data would hide); external source → validate and test the validation.

## Key Takeaways

1. Make every test fully automated and self-checking; run tests that cover your working code every few minutes, and the whole suite at least daily.
2. Never trust a test you haven't seen fail — inject a temporary fault, confirm red, remove it.
3. Never refactor on a red bar; get back to green (revert to a checkpoint if needed) first.
4. Give every test a fresh fixture via `beforeEach`; shared mutable fixtures buy nondeterminism and destroyed trust.
5. Test by risk: skip trivial accessors, target complex logic and derived data, then attack boundaries — empty, zero, negative, blank, wrong type.
6. When a bug is reported, write the unit test that exposes it before fixing it.
7. Stop when you're confident a introduced defect would turn something red — not at a coverage number; imperfect tests you run beat perfect tests you never write.

## Connects To

- **Chapter 1** — the opening example's first step is "make sure you have a solid suite of tests" before touching anything.
- **Chapter 2** — refactoring's definition (behavior-preserving) is only checkable against observable behavior, which tests pin down; testability is also a fair judge of architecture.
- **Chapter 3 (Code Smells)** — the `production` setter's derived-data ugliness is spotted here but deliberately deferred until tests exist; smells tell you *where*, tests let you *act*.
- **Introduce Assertion (Chapter 10)** — the tool for making bad internal data fail fast when full validation isn't warranted; assertions are themselves a form of test.
- **Kent Beck's TDD and the xUnit lineage (JUnit → Mocha/Chai)** — the tooling and discipline this chapter's workflow descends from.
