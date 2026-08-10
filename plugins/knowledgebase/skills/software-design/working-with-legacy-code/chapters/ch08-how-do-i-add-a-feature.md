# Chapter 8: How Do I Add a Feature?

## Core Idea
Once code is under test, add features with test-driven development — which keeps writing new code strictly separate from refactoring old code — or with programming by difference, using inheritance to introduce a variation quickly and the tests to migrate to a cleaner structure afterward.

## Frameworks Introduced
- **Test-Driven Development (TDD)**: The most powerful feature-addition technique Feathers knows.
  - When to use: Any feature addition where the code you're changing is (or can be put) under test.
  - How: 1) Write a failing test case. 2) Get it to compile. 3) Make it pass. 4) Remove duplication. 5) Repeat.
- **TDD for Legacy Code (extended algorithm)**: TDD with a step 0 and a constraint.
  - When to use: Adding features to legacy classes.
  - How: 0) Get the class you want to change under test. 1) Write a failing test case. 2) Get it to compile. 3) Make it pass — *try not to change existing code as you do this*. 4) Remove duplication. 5) Repeat.
- **Programming by Difference**: Introduce a feature by subclassing and overriding, without modifying the class directly; then use the passing tests to refactor toward the structure you actually want.
  - When to use: OO code under test where you need a variation quickly (e.g., an anonymous-forwarding variant of a message forwarder).
  - How: 1) Write a failing test for the new behavior. 2) Subclass, override the method that must differ (widening private→protected if needed), make the test pass. 3) Watch for feature-combination pressure and LSP violations. 4) Refactor away from inheritance (e.g., to a configuration option or a delegate object) with the tests pinning behavior.
- **The Liskov Substitution Principle (LSP)**: Objects of subclasses should be substitutable for objects of their superclasses throughout the code; otherwise you get silent errors.
  - When to use: Every time programming by difference tempts you to override a concrete method.
  - How (rules of thumb): 1) Whenever possible, avoid overriding concrete methods. 2) If you do, see if you can call the overridden method from the overriding method.
- **Normalized Hierarchy**: A hierarchy in which no class has more than one implementation of a method — no class overrides a concrete method inherited from a superclass.
  - When to use: As a periodic health check, and when preparing to separate responsibilities.
  - How: Make the superclass method abstract and give each subclass its own concrete body; "How does this class do X?" is then answered by looking in exactly one place.

## Key Concepts
- **Sprouting/wrapping hazards**: Falling back on Ch 6 techniques means the old code doesn't improve, duplication festers, and fear and resignation set in — "it's better to confront the beast than hide from it."
- **Copy-and-modify as legacy technique**: Brutally copying a method and editing the copy is legitimate *because* the tests let you remove the duplication immediately after.
- **Remove duplication (the critical step)**: Skipping it after quick-and-dirty addition creates a maintenance burden; with tests it's easy and folds new code in cleanly.
- **One thing at a time**: TDD's core value — you are either writing code or refactoring, never both at once; especially valuable in legacy code.
- **Feature-combination bind**: With features in distinct subclasses, you can have only one feature at a time (AnonymousMessageForwarder can't also be an off-list-recipient forwarder).
- **Rename Class**: "The most powerful refactoring" — changes how people see code and reveals possibilities (MailingConfiguration → MailingList).
- **Construction test deferral**: When generalizing mid-step tempts you ("should this be nthMoment now?"), finish the step — your only job is to make it compile; generalize later if you still want to.

## Mental Models
- Use TDD's phases as a context-switch guard: when you notice yourself designing (generalizing, restructuring) in the middle of "make it pass," stop — park the idea and finish the step.
- Think of a subclass created by programming by difference as scaffolding, not architecture: it exists to get a passing test fast; the test then finances the move to configuration, delegation, or an abstract hierarchy.
- Use the normalized-hierarchy question — "does any class here override a concrete method?" — as your LSP smoke detector; a few concrete overrides are fine until substitutability breaks.
- When conditionals on properties proliferate, promote the property bag to a class, then move behavior *to* it (getFromAddress, buildRecipientList) until its name changes on its own.

## Anti-patterns
- **Habitual sprouting/wrapping instead of testing**: Code never improves, duplication lies festering in untested areas, and fear starts driving decisions.
- **Adding features by subclassing repeatedly without refactoring**: The design degrades rapidly and features become mutually exclusive.
- **Overriding concrete methods casually**: Readers see `MessageForwarder` and assume its `getFromAddress` runs, not the subclass's — meaning quietly changes across the codebase (LSP violation, e.g., Square extends Rectangle making setWidth(3)/setHeight(4) yield area 16).
- **Skipping the remove-duplication step**: Quick brutal addition without the cleanup is just trouble deferred.

## Code Examples
```java
public double secondMomentAbout(double point)
        throws InvalidBasisException {
    return nthMomentAbout(point, 2.0);
}

private double nthMomentAbout(double point, double n)
        throws InvalidBasisException {
    if (elements.size() == 0)
        throw new InvalidBasisException("no elements");
    double numerator = 0.0;
    for (Iterator it = elements.iterator(); it.hasNext(); ) {
        double element = ((Double)(it.next())).doubleValue();
        numerator += Math.pow(element - point, n);
    }
    return numerator / elements.size();
}
```
- **What it demonstrates**: TDD's remove-duplication step — copy/paste got secondMomentAbout passing; extraction into nthMomentAbout folds both moments into one algorithm.

```java
Rectangle r = new Square();
r.setWidth(3);
r.setHeight(4);
// area == 16, not the 12 every Rectangle client expects
```
- **What it demonstrates**: The classic LSP violation — a subclass that isn't substitutable produces silent surprises.

## Worked Example
Anonymous mailing lists via Programming by Difference. Requirement: forwarded messages' "from" address must become `anon-members@<domain>`. 1) Write the failing test `testAnonymous`, expecting the anonymous from-address on the forwarded message. 2) Instead of modifying `MessageForwarder`, subclass: `AnonymousMessageForwarder` overrides `getFromAddress` (made protected). Test passes — feature added without touching the class. 3) Pressure arrives: an off-list-recipients (bcc) feature would need another subclass, and a list can't be both anonymous *and* off-list — the single-feature-per-subclass bind. 4) With the test as a safety net, refactor: give `MessageForwarder` a constructor taking a `Properties` collection, fold the anonymous branch into `getFromAddress`, comment out the override, confirm the test still passes, delete `AnonymousMessageForwarder`. 5) As properties and conditionals accumulate, introduce `MailingConfiguration` to hold them, then migrate behavior onto it (`getFromAddress`, `buildRecipientList`) — and when "configuration" no longer describes an active collaborator, Rename Class to `MailingList`: "it is the responsibility of a mailing list to determine how messages are altered."

## Key Takeaways
1. Prefer confronting the beast: get code under test and use this chapter's techniques rather than sprouting/wrapping around it forever.
2. TDD's loop — failing test, compile, pass, remove duplication — lets you write code or refactor, never both at once; for legacy code add step 0 (get the class under test) and avoid changing existing code while making tests pass.
3. Copying whole methods to get a test passing is fine in legacy work — provided remove-duplication happens immediately after.
4. Programming by difference buys speed: subclass, override, pass the test — then use the test to migrate to configuration or delegation before subclass proliferation locks features apart.
5. Follow the LSP rules of thumb: avoid overriding concrete methods; if you must, call the inherited method from the override.
6. Keep hierarchies near normalized form — one implementation per method — especially when preparing to separate responsibilities.
7. Don't underestimate Rename Class; a truthful name reorganizes everyone's thinking about the design.

## Connects To
- **Ch 6**: The fallback techniques (sprout/wrap) whose hazards — duplication, fear, resignation — motivate this chapter's "get it under test instead."
- **Ch 9 / Ch 10 / Ch 13**: How to achieve step 0 when dependencies or unknown behavior block the harness.
- **Kent Beck, *Test-Driven Development by Example***: The source treatment of the TDD algorithm used here.
- **SOLID (Single Responsibility, Liskov Substitution)**: This chapter is Feathers's practical staging of LSP and SRP trade-offs during feature growth.
