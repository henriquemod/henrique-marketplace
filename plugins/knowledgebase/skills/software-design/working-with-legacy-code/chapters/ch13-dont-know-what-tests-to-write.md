# Chapter 13: I Need to Make a Change, but I Don't Know What Tests to Write

## Core Idea
In legacy code the goal of tests is not bug finding but behavior preservation: write characterization tests that document what the code *actually does* — not what it's supposed to do — so that later changes that alter behavior show up as failures.

## Frameworks Introduced
- **Characterization Test**: "a test that characterizes the actual behavior of a piece of code." No "well, it should do this" — the tests document the actual current behavior of the system.
  - When to use: before changing legacy code that has no tests; before refactoring.
  - How (Feathers's algorithm, verbatim):
    1. Use a piece of code in a test harness.
    2. Write an assertion that you know will fail.
    3. Let the failure tell you what the behavior is.
    4. Change the test so that it expects the behavior that the code produces.
    5. Repeat.
- **The Method Use Rule**: "Before you use a method in a legacy system, check to see if there are tests for it. If there aren't, write them."
  - When to use: every time you're about to call a legacy method.
  - How: done consistently, tests become a medium of communication — people see what they can and cannot expect from the method, and making it testable raises code quality by itself.
- **Heuristics for Characterizing Classes**:
  1. Look for tangled pieces of logic; introduce a sensing variable (301) to characterize it and to make sure you execute particular areas of the code.
  2. As you discover responsibilities, stop and list the things that can go wrong; formulate tests that trigger them.
  3. Think about the inputs you supply — what happens at extreme values?
  4. Look for invariants (conditions that should be true at all times during the class's lifetime); attempt tests that verify them — refactoring to discover them often yields new insight.
- **A Heuristic for Writing Characterization Tests** (targeted testing, verbatim in structure):
  1. Write tests for the area where you will make your changes — as many cases as you need to understand the behavior.
  2. Then look at the specific things you are going to change and attempt to write tests for those.
  3. If extracting or moving functionality, write tests that verify the existence and connection of those behaviors case by case — verify you are exercising the code you'll move and that it is connected properly. Exercise conversions.

## Key Concepts
- **Tests that specify vs. tests that preserve**: automated tests should specify a goal or preserve existing behavior; in the natural flow of development, tests that specify become tests that preserve.
- **Characterization test**: a recording of actual behavior; it has no "moral authority" — it just documents what the pieces of the system really do.
- **Sensing variable (301)**: a variable added to verify that a particular path is executed and that conversions along it are exercised.
- **Sunny-day characterization**: most characterization tests just verify particular behaviors are present, letting you infer that a move/extract refactoring preserved behavior.
- **Refactoring's two checks**: after a refactoring, verify (1) the behavior still exists and (2) it is connected correctly.
- **Targeted testing**: after understanding-level tests, aiming tests precisely at the branches and conversions the planned change will touch.
- **Suspicious test**: a characterization of behavior you suspect is a bug — kept in the suite, marked suspicious, and escalated.

## Mental Models
- Treat the test harness as an oracle: assert something absurd (`assertEquals("fred", generator.generate())`), run, and let the failure message tell you the truth to paste into the assertion.
- Don't think of characterization tests as a gold standard the software must live up to; think of them as a mechanism to find bugs *later* — bugs that show up as differences from current behavior.
- You aren't writing black-box tests: read the code you're characterizing, get curious, and write tests until you're satisfied you understand it; then check whether those tests would catch the problems your planned change could cause. If you can't reach that confidence, change the software a different, smaller way.
- Order test methods as documentation: easy cases showing the class's main intent first, then cases highlighting its idiosyncrasies — write for a reader who has never seen the class.
- When testing a branch, ask: "Is there any other way this test could pass, aside from executing that branch?" If unsure, use a sensing variable or the debugger.

## Anti-patterns
- **Relying on manual testing for changes**: nobody actually repeats the manual work every change; every team Feathers saw depend on it ended up far behind, with low confidence.
- **Writing tests from what the system is *supposed* to do**: digging up old requirements and asserting them is bug-finding, not behavior preservation — in legacy systems, what the system *does* is more important than what it should do.
- **Making "find and fix all bugs" the goal**: in most legacy code you'd never finish; concentrate on not putting bugs in going forward.
- **Silently fixing suspicious behavior in a deployed system**: someone may depend on the behavior you consider a bug; analyze ripple effects first. (Never deployed → just fix it. Feathers's bias: fix bugs as soon as found; if merely suspicious, mark and escalate.)
- **Choosing test inputs with special values**: inputs that coincidentally survive type conversions (e.g., a value unchanged by double→long truncation) let an extraction mistake pass unnoticed.

## Code Examples
```java
void testGenerator() {
    PageGenerator generator = new PageGenerator();
    assertEquals("fred", generator.generate());
}
```
- **What it demonstrates**: step 2 of the algorithm — an assertion known to fail; the failure (`expected:<fred> but was:<>`) reveals the actual behavior, which becomes the expected value.

```java
public void testValueForGallonsMoreThanCorpMin() {
    StandardLease lease = new StandardLease(Lease.MONTHLY);
    FuelShare share = new FuelShare(lease);

    share.addReading(FuelShare.CORP_MIN + 1, new Date());
    assertEquals(12, share.getCost());
}
```
- **What it demonstrates**: targeted testing — choosing inputs (`CORP_MIN + 1`, monthly lease) specifically to force execution through the else-branch that the planned refactoring will change.

## Worked Example
`FuelShare.addReading` computes leased-tank fuel cost; the plan is to extract the top-level if-statement into `computeValue` and move it onto `ZonedHawthorneLease`. Targeted-testing walkthrough:

1. The `gallons < Lease.CORP_MIN` leg won't be modified — a test would be nice, not strictly necessary.
2. The else-leg changes: `cost += 1.2 * priceForGallons(gallons)` becomes `cost += 1.2 * totalPrice` (now a parameter). Small change, still a change — so write a test guaranteed to execute it: monthly lease, `CORP_MIN + 1` gallons.
3. The conversion trap: if `cost` were a `double` and the extracted method declares it `long`, Java silently truncates. A test using `gallons = 1` with `corpBase = 12.0` still passes (`12.0` truncates to `12`) — the conversion is executed but not *exercised*. The most valuable characterization tests exercise a specific path **and** each conversion along the path.
4. Strategies when conversions lurk: manually compute expected values checking each conversion for truncation; step through assignments in a debugger; use sensing variables; or characterize a smaller chunk — slice `computeValue` with a safe refactoring tool and test the pieces. (Beware tool quirks: at least one tool extracts `x + y` as `add(y)` because instance variable `x` is already in scope.)

## Key Takeaways
1. Automated tests in legacy work are for preserving behavior, not finding bugs; bugs surface later as differences from characterized behavior.
2. Write characterization tests by the failing-assertion loop: assert something wrong, let the failure tell you the truth, encode it, repeat.
3. Characterize the actual system, never the spec — then combine that record with knowledge of what it should do to make changes.
4. Found a bug while characterizing? Undeployed system: fix it. Deployed: check who depends on it; mark suspicious tests and escalate fast.
5. Before you use any legacy method, make sure tests exist for it (the Method Use Rule).
6. Aim tests at what will change: verify the branch actually executes and that every type conversion along the path is genuinely exercised — pick inputs that would expose truncation.
7. After a refactoring, check both existence and connection of the moved behavior.

## Connects To
- **Ch 11 (What Methods Should I Test?)**: effect reasoning tells you *where* to characterize; this chapter tells you *how*.
- **Ch 12 (Many Changes in One Area)**: pinch points are where these characterization tests get written for clusters of classes.
- **Sensing variable (301)**: the catalog technique used to confirm path coverage.
- **Ch 8 (Adding Features) / TDD**: tests that specify new behavior versus tests that preserve old behavior are the two halves of safe change.
