# Chapter 2: Working with Feedback

## Core Idea
There are two ways to change a system — Edit and Pray or Cover and Modify — and the difference is whether you have fast, localized test feedback that detects change; unit tests around your change points turn risky edits into controlled work.

## Frameworks Introduced
- **Edit and Pray vs. Cover and Modify**: Edit and Pray = plan carefully, understand the code, make changes, run the system, and poke around hoping nothing broke — "the industry standard." Cover and Modify = put a safety net of tests over the code first, then make changes and get feedback immediately.
  - When to use: Cover and Modify whenever possible; recognize Edit and Pray as care without tools, like a surgeon operating carefully with a butter knife.
  - How: cover the code you'll change with tests, make small changes, run tests after each one.
- **Testing to Detect Change (Software Vise)**: Use tests not to "attempt to show correctness" but as regression tests that pin behavior in place like a vise, so you know you're changing only one piece of behavior at a time.
  - When to use: before modifying any code whose behavior must be preserved.
  - How: write tests that record known good behavior around change points; run them after every small edit.
- **The Legacy Code Dilemma**: "When we change code, we should have tests in place. To put tests in place, we often have to change code."
  - When to use: whenever dependencies block you from getting a class into a test harness.
  - How: break the minimal set of dependencies using conservative, low-risk refactorings (e.g., Primitivize Parameter, Extract Interface), accepting temporary aesthetic damage.
- **The Legacy Code Change Algorithm**: 1. Identify change points. 2. Find test points. 3. Break dependencies. 4. Write tests. 5. Make changes and refactor.
  - When to use: for every change in a legacy code base.
  - How: locate where the change must go, find where tests can sense it, conservatively break whatever dependencies prevent testing, pin behavior with tests, then change using TDD and refactor under cover.
- **Qualities of Good Unit Tests**: 1. They run fast. 2. They help us localize problems.
  - When to use: to decide whether a test is really a unit test.
  - How: a test is NOT a unit test if it (1) talks to a database, (2) communicates across a network, (3) touches the file system, or (4) requires special environment setup (e.g., editing config files). Such tests may be worth writing, but keep them separate from the fast set.

## Key Concepts
- **Safety net**: The covering of tests over code that keeps bad changes from leaking out and infecting the rest of the software.
- **Regression testing**: Periodically running tests that check known good behavior — traditionally done at the application interface, but far more valuable at a finer grain.
- **Unit test**: A test of the most atomic behavioral unit in isolation — functions in procedural code, classes in OO code.
- **Test harness**: Generic term for the testing code written to exercise software plus the code needed to run it (xUnit, FIT).
- **Error localization**: The ability to pinpoint a failure's source; degrades as tests get further from what they test.
- **Change point**: The place in the code where you need to make your change.
- **Test point**: The place where you can write tests to sense the effects of your change.
- **Dependency**: The most critical problem in software development; most legacy work is breaking dependencies so change is easier.

## Mental Models
- Think of tests around code as a vise clamping behavior in place — you can then file away at one spot knowing the rest can't move.
- Use the feedback-latency question as your compass: "Do you want your feedback in a minute or overnight?" Minutes-long loops let you recover from a mistake in one minute instead of one debugging morning.
- Think of a unit test taking 1/10th of a second as slow: 3,000 classes × 10 tests × 0.1s ≈ an hour per run; at 1/100th of a second it's 5–10 minutes.
- Think of dependency-breaking scars as surgical incisions: the code may look worse at the incision point, but everything beneath it can get better — and once tests cover the area, you can heal the scar too.
- Picture progress as islands of tested code rising out of the ocean, merging into landmasses, eventually continents you can work in calmly.

## Anti-patterns
- **Application-level-only regression testing**: Overnight suite runs, shared QA timeslots, next-morning "tests AE1021 and AE1029 failed, not sure whose change" — no error localization, feedback loop of days.
- **Large tests as a substitute for unit tests**: They suffer on error localization, execution time, and coverage of new code; slow suites stop being run.
- **Letting "little integration tests" masquerade as unit tests**: A test exercising a class with several collaborators grows slower over time; making the class separately instantiable never gets easier by waiting.
- **Refusing conservative dependency-breaking because it's ugly**: Suspend aesthetics temporarily; when errors are a big deal (usually), conservative beats pretty.

## Code Examples
_This chapter is design-diagram driven (Figures 2.1/2.2); its key artifact is the algorithm and the InvoiceUpdateResponder rework below rather than a code listing._

## Worked Example
Change points: `InvoiceUpdateResponder.getResponseText` and `Invoice.getValue`. `Invoice` has a no-arg constructor — easy to instantiate. But `InvoiceUpdateResponder`'s constructor demands a `DBConnection` (a live database link) and an `InvoiceUpdateServlet` (hard to create and configure). All of these are dependency problems. The fix, done conservatively without tests: (1) `InvoiceUpdateResponder` only really needs the collection of invoice IDs the servlet holds, so pass that instead of the whole servlet — **Primitivize Parameter**; (2) introduce an `IDBConnection` interface and make `InvoiceUpdateResponder` depend on it instead of the concrete `DBConnection` — **Extract Interface**. Now both classes can be instantiated in a harness, tests go in, and the actual changes proceed under cover.

## Key Takeaways
1. Follow the algorithm: identify change points → find test points → break dependencies → write tests → make changes and refactor.
2. Unit tests must run fast (well under 1/10th second) and localize errors; anything touching DB/network/filesystem/config is not a unit test — keep it in a separate suite.
3. Testing to detect change (regression at unit grain) is a different and more useful goal than testing to show correctness.
4. Breaking dependencies before you have tests is sometimes unavoidable — do those first refactorings very conservatively.
5. Each programming episode should deliver both the functional change and its tests; tested territory compounds over time.
6. Prefer higher-level tests to pin down behavior for a set of classes when individual classes are too hard to cover first.

## Connects To
- **Ch 1**: Answers its question "how will we know we haven't broken anything?"
- **Ch 3**: Sensing and separation — the two reasons the dependency-breaking step exists.
- **Ch 5**: xUnit and FIT, the harnesses this chapter assumes.
- **Ch 23 (How Do I Know That I'm Not Breaking Anything?)**: Practices for making the first incisions safer.
- **Test-Driven Development (Beck)**: The recommended way to make changes once cover is in place.
