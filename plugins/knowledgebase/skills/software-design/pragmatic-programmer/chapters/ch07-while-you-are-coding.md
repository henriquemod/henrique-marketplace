# Chapter 7: While You Are Coding

## Core Idea
Coding is never mechanical transcription of a design — every minute holds decisions requiring judgment, and treating it as routine is the single biggest reason projects fail. Stay deliberately engaged: listen to instinct, know why your code works, estimate its cost, refactor as you learn, let tests drive design, assume attackers exist, and name things for the role they play.

## Frameworks Introduced

- **Listen to Your Lizard Brain (Tip 61: Listen to Your Inner Lizard)**: instincts are pattern-matches from accumulated tacit experience, and they have no words — they surface as nervousness, queasiness, or "this feels like too much work," not as articulate warnings.
  - When to use: fear of the blank page when starting new work; "fighting yourself" — when coding feels like walking uphill in mud; reading strange code by others; a design or requirement that just feels wrong.
  - How:
    1. Stop. Step away from the keyboard and do something mindless (walk, lunch, chat, sleep on it); let the doubt percolate up and crystallize on its own — you can't force it.
    2. Externalize: doodle the problem, explain it to a coworker (ideally a non-programmer) or a rubber duck; different parts of your brain may have a better handle on it.
    3. Still stuck? Tell your brain the work doesn't matter — prototype. Write "I'm prototyping" on a sticky note on your screen; remind yourself prototypes are meant to fail and get thrown away regardless; put a one-sentence comment stating what you want to learn; start coding.
    4. If the doubt crystallizes mid-prototype, address it. If unease survives the prototype, restart the walk-and-talk cycle. Usually, partway through, nervousness turns to urgency — then delete the prototype and write the real code.
  - Why it works: it lowers the stakes your fear is reacting to (mistakes in throwaway code don't reflect on your competence) while giving the nonconscious pattern-matcher time to surface what it noticed. Failure mode: "soldiering on" professionally through mud — the exact opposite of what you should do, because struggle is feedback that the structure, the design, or the problem framing is wrong.

- **Program Deliberately (Tip 62: Don't Program by Coincidence)**: don't rely on luck and accidental success — like the war-movie soldier who probes a minefield, finds nothing by luck, then confidently marches on and is blown up.
  - When to use: any time code "seems to work" and you can't say why — especially before building on top of it.
  - How (the deliberate-programming checklist):
    1. Always be aware of what you're doing; don't drift into trouble like a boiled frog.
    2. Litmus test: can you explain the code, in detail, to a more junior programmer? If not, you may be riding coincidences.
    3. Don't code in the dark — if you're not sure why it works, you won't know why it fails.
    4. Proceed from a plan (head, napkin, or whiteboard — the medium doesn't matter).
    5. Rely only on reliable things; if you can't tell whether something is reliable, assume the worst.
    6. Document your assumptions (Design by Contract) and test them with assertions — don't guess, actually try it.
    7. Prioritize effort on the hard, fundamental parts.
    8. Don't be a slave to history: existing code doesn't get to dictate future code — refactor when it no longer fits.
  - Why it works: it converts implicit assumptions into checked facts early, when errors are cheap. Failure modes to recognize: **accidents of implementation** (relying on undocumented behavior — Fred's `paint(); invalidate(); validate(); revalidate(); repaint(); paintImmediately();` pile that "works" so he leaves it alone), **accidents of context** (assuming a GUI, English speakers, a writable directory, accurate clocks, network availability — or pasting a net answer into a different context: cargo-cult code), and **phantom patterns** (seeing causality in statistically independent events).

- **Big-O Estimation (Tip 63: Estimate the Order of Your Algorithms; Tip 64: Test Your Estimates)**: O() notation puts an upper bound on how time/memory grows with input size — never actual numbers, only the shape of the curve.
  - When to use: reflexively, whenever you write a loop or recursive call; formally, when input size depends on external factors (batch record counts, list lengths).
  - How: estimate by code shape (see table below); ask how big n can get; if it's unbounded and you're at O(n²), hunt for a divide-and-conquer that gets you to O(n log n). Then verify: run the code with varying input sizes, plot the curve — three or four points reveal the shape. If timing is tricky, profile step-execution counts against input size. The only timing that finally counts is production, with real data.

- **Refactoring as gardening (Tip 65: Refactor Early, Refactor Often)**: software is gardening, not building construction — organic, constantly weeded and pruned — and refactoring (per Fowler) is a *disciplined* technique for restructuring code *without changing external behavior*.
  - When to use: the moment you've learned something — triggers are duplication (DRY violation), nonorthogonal design, outdated knowledge, usage revealing real priorities, performance moves, and simply "the tests pass" (small green moments are tidy-up opportunities).
  - How (Fowler's three rules, quoted by the authors): (1) don't refactor and add functionality at the same time; (2) have good tests before you begin and run them often; (3) take short, deliberate steps — move a field, split a method, rename a variable — testing after each to avoid prolonged debugging.
  - Why it works: pain management — code that needs rework is "a growth"; excise it while it's small or pay more, riskier surgery later. If you need "a week to refactor," that's a rewrite: schedule it and warn affected users. Never live with broken windows.

- **Test to Code (Tip 66: Testing Is Not About Finding Bugs; Tip 67: A Test Is the First User of Your Code; Tip 69: Design to Test; Tip 70: Test Your Software, or Your Users Will)**: the major benefits of testing happen when you *think about and write* the tests, not when you run them.
  - When to use: before writing any function — imagine testing it and let that reshape the API.
  - How: thinking "how would I test this?" forces an outside-in client's view — it exposed a global DB dependency (pass `db` in) and an ambiguous requirement (parameterize the field name) before a line of the avid-viewers query was written. Unit-test **against contract**: e.g., for `sqrt` — reject negatives, accept the zero boundary, check `|result² − arg| ≤ ε·arg` across the range. For composed modules, test subcomponents' contracts in full first, then the parent's — a parent-only failure then localizes the bug. Formalize every ad hoc debugging poke into a permanent test. Build "test windows" into deployed code: parseable log traces, hotkey/magic-URL diagnostics, feature-switched extra diagnostics. Culture: your choices are Test First, Test During, or Test Never — "Test Later" means Test Never; all tests pass all the time; test code gets production-code care.
  - TDD cycle (fine, with a caveat): decide on small functionality → write a failing test → verify only it fails → write minimal code to pass → refactor. But don't be a slave to it (Tip 68: Build End-to-End, Not Top-Down or Bottom Up): Ron Jeffries test-drove a Sudoku solver through five posts of board-representation polish and abandoned it; Norvig started from how such problems are solved (constraint propagation) and finished. Tests drive development, but you need a destination.

- **Property-Based Testing (Tip 71: Use Property-Based Tests to Validate Your Assumptions)**: your unit tests share your preconceptions — let the computer, which has none, generate wide-ranging inputs against your contracts and invariants ("properties").
  - When to use: alongside (not instead of) unit tests, whenever you can state what must remain true (invariants) or what's promised (contracts).
  - How: identify properties (e.g., sorting preserves length; each element ≤ its successor; stock taken + stock remaining = original stock), express them with a generator mini-language (`some.integers(min_value=5, max_value=10)`, `some.lists(...)`, `.map(...)`, `sampled_from`), and let the framework run each test ~100 times with varied data. **When one fails**: capture the falsifying parameters and freeze them into a separate ordinary unit test — it isolates the problem from the framework's call storm and acts as a regression test, since random generation won't necessarily replay those values.
  - Why it works: failures often reveal bugs you weren't looking for, and thinking in invariants removes edge cases and exposes functions that leave data inconsistent. Frustration mode: pinning down *what* failed can be tricky — hence the freeze-into-unit-test rule.

- **Security Basic Principles (Tip 72: Keep It Simple and Minimize Attack Surfaces; Tip 73: Apply Security Patches Quickly)**: breaches mostly come from careless developers, not clever attackers; unpatched systems on the open net survive minutes. Stay healthily paranoid — see the table below for the five principles. For crypto: **never do it yourself** — rely on vetted, maintained, preferably open-source libraries, and prefer third-party authentication providers over hand-rolled login (hashes, salts, rainbow tables, MD5/SHA1 pitfalls, plus ongoing legal liability are their full-time job, not yours).

- **Naming Things (Tip 74: Name Well; Rename When Needed)**: name things for the role they play, which forces you to ask "what is my motivation to create this?" — a bigger-picture question that regularly reveals that what you were about to do makes no sense.
  - How: prefer role over habit (`customer`/`buyer` over reflexive `user`); name for *why*, not *what* (`applyDiscount(Percentage discount)` over `deductPercent(double amount)` — and the custom `Percentage` type documents the 0–100 vs 0.0–1.0 question); read names in call context (`Fib.of(20)` beats `Fib.fib(20)`). Honor the local culture (`i`,`j`,`k` are right in C, wrong in Clojure; camelCase vs snake_case per community). Keep a consistent project vocabulary — pair rotation spreads it osmotically, or keep an informal project glossary; mature jargon becomes a pattern language.
  - Failure mode: **semantic drift** — usage shifts and names rot from meaningless into *misleading* (`getData` that writes data). When you spot one, fix it now; regression tests catch missed call sites. If a name is too hard to change, that's an ETC violation — fix that first. Exception: project/team branding names are traditionally obscure and that's fine.

## Key Concepts

- **Lizard brain**: the nonconscious pattern-matcher holding tacit experience; it communicates through feelings, never words.
- **Programming by coincidence**: relying on luck and accidental success — code works but you can't say why.
- **Cargo-cult code**: copying a form (e.g., an answer from the net) without its content or context.
- **Big-O notation**: an upper bound on how a resource (time, memory) grows with input size; constants and low-order terms are dropped, so it gives shape, not numbers.
- **Refactoring**: disciplined restructuring of code without changing its external behavior — day-to-day weeding, not high-ceremony replanting; requires good automated tests.
- **Testing against contract**: unit tests that verify a module honors its stated pre/postconditions across ranges and boundaries — checking both the code and your understanding of the contract.
- **Property (contract + invariant)**: something guaranteed about outputs or preserved across a transformation (sort keeps length); the raw material of property-based testing.
- **Attack surface area**: the sum of all points where an attacker can enter data, extract data, or invoke execution — grown by code complexity, unsanitized input, unauthenticated *and* authenticated services, chatty output, and exposed debugging info.
- **Principle of least privilege**: operate with the least privilege necessary for the shortest time (Saltzer, 1974) — like Unix `login` dropping root the moment authentication finishes.
- **Semantic drift**: names gradually stop meaning what the code now does, decaying from unclear to actively misleading.

## Mental Models

- **Think of coding as driving, not riding**: routine on autopilot, but good drivers constantly scan for trouble and position for the unexpected — keeping your wits about you prevents disasters.
- **Think of untested assumptions as a minefield probed by luck**: a few safe pokes prove nothing; don't straighten up and march.
- **Think of software as a garden, not a skyscraper**: plant per plan, then continuously weed, prune, split, and move things as conditions reveal themselves.
- **Use "the other 90%" when you feel done**: after "it works!", the remaining work — how it fails, how it's attacked — is as large as what you just finished.

## Anti-patterns

- **"It works now, better leave well enough alone"**: spurious calls kept out of fear may not really work, ride accidental boundary conditions, break on the next library release, slow the code, and breed new bugs.
- **Patching symptoms of a missing model ("close enough")**: the timezone system whose devs sprinkled +1/−1 corrections instead of modeling time properly devolved into an untenable, wrong mass and was scrapped. Off-by-one "sometimes" is a coincidence masking a fundamental flaw.
- **TDD slavery**: chasing 100% coverage, keeping redundant tests (the failing-class-name test that the next test obsoletes), and letting bottom-up test-driven steps replace having a destination.
- **"Test Later"**: it means Test Never; and tolerating a spew of always-failing tests teaches everyone to ignore all tests (entropy spiral).
- **Fragile tests on unreliable things**: asserting widget positions, exact timestamps, or exact error-message wording couples tests to coincidences.
- **Security through obscurity**: "no one knows about this server" fails in minutes on the open net.
- **Rolling your own crypto or auth**: the tiniest error compromises everything; experts break homemade algorithms in minutes.
- **Strict password rules**: short max lengths, banned special characters, forbidden paste, composition rules, and arbitrary expiry all *reduce* entropy and security (NIST: allow ≥64 chars — 256 recommended max — all printable ASCII, space, and Unicode; no hints; only force changes after a breach).
- **Checking in secrets**: API keys, SSH keys, and credentials never belong in version control — manage them via config/environment at build and deploy.

## Code Examples

```python
from hypothesis import given
import hypothesis.strategies as some

@given(some.lists(some.integers()))
def test_list_size_is_invariant_across_sorting(a_list):
    original_length = len(a_list)
    a_list.sort()
    assert len(a_list) == original_length
```
What it demonstrates: state one invariant, and Hypothesis runs the test ~100 times with generated lists of varying lengths and contents — 100 tests you never had to write, free of your preconceptions.

## Reference Tables

**Big-O by code shape** (scaling column: routine takes 1s on 100 records — time for 1,000):

| Order | Name / shape | Typical examples | 100→1,000 records |
|---|---|---|---|
| O(1) | Constant | Array element access, simple statements | 1 s |
| O(log n) | Halve the candidates each pass | Binary search, binary-tree traversal | ~3 s |
| O(n) | Simple loop | Sequential search, max of array, checksums | 10 s |
| O(n log n) | Divide and conquer | Quicksort/heapsort average case | ~33 s |
| O(n²) | Nested loops | Bubble/selection/insertion sorts | 100 s |
| O(n³) | Triple-nested | Multiplying two n×n matrices | — |
| O(2ⁿ) | Combinatoric (factorials) | Traveling salesman, packing, set partitioning | longer than the universe's remaining lifetime |

Caveats: an O(n²) with cheap operations can beat an O(n log n) with an expensive inner loop or high setup cost for small n; quicksort degrades to O(n²) on sorted input; thrashing wrecks theoretical curves at scale; and make sure it's a bottleneck before optimizing (premature optimization).

**Security basic principles**:

| # | Principle | Practice |
|---|---|---|
| 1 | Minimize Attack Surface Area | Simpler, smaller code; sanitize all external input (remember Bobby Tables); no unauthenticated services exposed; cull stale accounts; don't leak info in output ("Password is used by another user"); protect debug/test windows |
| 2 | Principle of Least Privilege | Least privilege, shortest time; take root, do the minimum, drop it; fine-grained app roles over admin/user |
| 3 | Secure Defaults | Default settings are the most secure ones (mask passwords by default; let users opt out) |
| 4 | Encrypt Sensitive Data | No PII, financial data, or credentials in plain text; secrets out of version control, into config/env at deploy |
| 5 | Maintain Security Updates | Patch quickly — history's largest breaches hit systems behind on updates; applies to every net-connected device |

## Worked Example

**Property-based testing finds the bad assumption (warehouse/order).** A `Warehouse` holds stock counts (shoes: 10, hats: 2, umbrellas: 0); `in_stock(item)` checks the count is > 0; `take_from_stock` subtracts or raises "Oversold"; `order(warehouse, item, quantity)` returns `("ok", ...)` after taking stock, or `("not available", ...)`. Hand-written unit tests for in-stock, out-of-stock, and unknown-item orders all pass — everything looks fine.

Before shipping, the authors add a property: stock can't appear or disappear across a transaction, so *taken + remaining = original*. The test draws `item` from {shoes, hats} and `quantity` from 1–4. Hypothesis promptly finds the falsifying example `item='hats', quantity=3`: the code blows up with "Oversold hats" — `in_stock` only checks that *at least one* item exists, not that there's *enough to fill the order*. The fix threads `quantity` through: `in_stock(item, quantity)` requires `stock[item] >= quantity`, and `order` calls it accordingly. Two lessons: the failure wasn't in the code path the property was "about" (stock adjustment) — property tests surprise you; and every falsifying example should be frozen into a plain unit test as a regression guard, because random generation may never produce it again.

## Key Takeaways

1. When code feels harder than it should, stop — that's your accumulated experience talking. Walk, externalize, then prototype with a sticky note to lower the stakes.
2. If you can't explain your code in detail to a junior programmer, you're probably programming by coincidence. Rely only on documented behavior; document and assert every assumption you're forced to make.
3. Estimate the order of every loop and recursion as you write it, ask how big n can get, and then measure — plots and profilers over intuition; production timing is the only one that counts.
4. Refactor early and often, in small tested steps, never simultaneously with adding features; rework is cheapest while the growth is small.
5. Think about the test before the function: the test is your code's first user, and designing for testability yields decoupled design for free. Test First or Test During — "Test Later" is Test Never.
6. Complement unit tests with property-based tests over your invariants and contracts; freeze every falsifying example into a regular unit test.
7. Minimize attack surface, run with least privilege, default to secure, encrypt sensitive data, patch fast — and never write your own crypto or auth.

## Connects To

- **Ch1 (Topic 3 Software Entropy)**: broken windows drive both refactor-now urgency and the all-tests-pass culture; fix bad names on sight for the same reason.
- **Ch1 (Topic 4 Stone Soup and Boiled Frogs)**: Fred's gradual slide into coincidence-driven code is the boiled frog.
- **Ch2 (Topic 9 DRY)**: discovered duplication is the first trigger on the refactoring list.
- **Ch2 (Topic 12 Tracer Bullets / Topic 13 Prototypes and Post-it Notes)**: the lizard-brain hack reuses prototyping's throwaway framing; tracer development pairs with continuous refactoring.
- **Ch2 (Topic 15 Estimating)**: algorithm-speed estimation is the daily, resource-flavored twin of project estimating.
- **Ch3 (Topic 22 Engineering Daybooks)**: jotting oddities while reading others' code surfaces their tacit patterns.
- **Ch4 (Topic 23 Design by Contract)**: contracts underpin deliberate programming, testing against contract, and the "properties" of property-based testing.
- **Ch4 (Topic 24 Dead Programs Tell No Lies / Topic 25 Assertive Programming)**: assertions are how you test assumptions instead of guessing; crash early rather than ride coincidences.
- **Ch4 (Topic 27 Don't Outrun Your Headlights)**: small refactoring steps and short test-feedback loops are headlight discipline.
- **Ch6 (Topic 34 Shared State Is Incorrect State)**: shared-state bugs are a classic coincidence trap.
- **Ch8 (Topic 45 The Requirements Pit)**: naming from the domain, property discovery, and security needs all start in requirements.
- **Ch8 (Topic 46 Solving Impossible Puzzles)**: the step-away-and-let-it-percolate technique generalizes to impossible puzzles.
- **Ch8 (Topic 48 The Essence of Agility)**: continuous refactoring is agility in the small.
- **Ch9 (Topic 51 Pragmatic Starter Kit)**: ruthless and continuous testing scales this chapter's unit-level practice to the whole project.
