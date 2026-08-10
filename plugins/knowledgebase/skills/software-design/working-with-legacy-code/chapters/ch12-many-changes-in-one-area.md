# Chapter 12: I Need to Make Many Changes in One Area

*Full title: "I Need to Make Many Changes in One Area. Do I Have to Break Dependencies for All the Classes Involved?"*

## Core Idea
When a feature forces changes across several closely related classes, you don't have to break dependencies for each one individually — test "one level back" at a single interception point (ideally a pinch point) that covers all the changes at once, giving you cover for invasive refactoring.

## Frameworks Introduced
- **Interception Point**: "a point in your program where you can detect the effects of a particular change."
  - When to use: whenever you need to decide where to write covering tests for a change or set of changes.
  - How: identify the change points; trace effects outward from them (effect sketches, Ch 11); every place where effects are detectable is an interception point; pick among them by judgment — accessibility, closeness to the change, and setup cost.
- **Pinch Point**: "a narrowing in an effect sketch, a place where tests against a couple of methods can detect changes in many methods."
  - When to use: when several changes in a cluster of classes would each need expensive dependency breaking; when you want one place to characterize a whole area.
  - How: sketch effects for all planned changes together; look for where the arrows funnel into one or two methods (e.g., `BillingStatement.makeStatement`); write characterization tests there; refactor freely underneath. Key rule: **pinch points are determined by change points** — a class with many clients can still have a narrow pinch point if the change doesn't affect the other clients.
  - If no pinch point exists: revisit your change points — you may be doing too much at once; find pinch points for one or two changes at a time, or fall back to testing individual changes as close as possible.
- **The proximity rule for interception points**: in general, pick interception points very close to your change points.
  - Why: (1) Safety — every step between change point and interception point is a step in a logical argument ("this affects this, which affects that..."); more steps, less certainty. (2) Setup cost — distant points often force you to "play computer" in your mind to know a test covers the functionality. Verify doubtful chains by writing the test, then deliberately altering the change point to see the test fail.
- **Using Effect Sketches to Find Hidden Classes**: effect sketches reveal natural encapsulation boundaries inside large classes.
  - When to use: a class is too big and you want a principled split.
  - How: sketch effects; find clusters where a few methods hide data others don't touch (e.g., `Parser.parseExpression` depends on `getToken`/`hasMoreTokens` but not directly on `stringToParse`/`currentPosition`); name the cluster (`Tokenizer`) and extract it. Do the naming exercise with teammates — the discussion builds a shared view of the system.

## Key Concepts
- **Closely scattered change**: one feature forcing modifications to three or four related classes, each individually expensive to get under test.
- **Testing "one level back"**: writing tests at a single public method for changes in several private methods, or at one object's interface for a collaboration of objects it holds.
- **Covering tests**: higher-level tests that pin down behavior over an area so the structure below can change radically while the tests hold.
- **Pinch point as encapsulation boundary**: a pinch point is a natural narrow funnel — when the output is wrong you know the problem is inside; callers need not know the internals. Noticing pinch points suggests how to reallocate responsibilities for better encapsulation.
- **Mini-integration test creep**: unit tests that gradually instantiate whole clusters of collaborators, growing big, bulky, and slow.

## Mental Models
- Think of pinch-point tests as walking several steps into a forest and drawing a line: "I own all of this area." Then develop the owned area with refactoring and finer tests; eventually delete the pinch-point tests and let per-class tests carry the load.
- Use higher-level tests as a first step toward unit tests, never as a substitute for them.
- When judging whether one of two pinch-point methods suffices, ask: "If I break this method, will I be able to sense it in this place?" If the method is used the same way on objects with comparable values, testing one place may be enough — work through the analysis with a coworker.
- Read your pinch points as design feedback: a natural funnel for effects is the definition of encapsulation showing itself in the code.

## Anti-patterns
- **Breaking dependencies class-by-class when a covering point exists**: hours of dependency breaking per class when one interception point could cover all changes.
- **Distant interception points by default**: each extra step in the effect chain weakens your confidence the test covers the change, and setup gets harder.
- **Letting unit tests become permanent mini-integration tests**: for new code, test classes as independently as possible; fake collaborators — a unit test checks one object's behavior, not a cluster's. (For existing code the tables are turned: carving off a tested area first is legitimate — temporarily.)
- **Keeping pinch-point tests forever**: they're scaffolding; once narrow unit tests exist for the classes underneath, the pinch-point tests can go away.

## Code Examples
```java
void testSimpleStatement() {
    Invoice invoice = new Invoice();
    invoice.addItem(new Item(0, new Money(10)));
    BillingStatement statement = new BillingStatement();
    statement.addInvoice(invoice);
    assertEquals("", statement.makeStatement());
}
```
- **What it demonstrates**: a starter characterization test at a pinch point (`makeStatement`) covering `BillingStatement`, `Invoice`, and `Item` together — run it, learn the real output, paste it into the assertion, then add cases for the areas where seams will be introduced.

## Worked Example
Billing system. Planned changes: (a) extract `Invoice.getValue`'s shipping-cost logic into a new `ShippingPricer` class (New York tax change), (b) add a `shippingCarrier` field to `Item`, (c) add a per-shipper breakdown to `BillingStatement`.

1. **Simple case first**: tracing from `getValue`, no method in `Invoice` uses it; only `BillingStatement.makeStatement` does. The constructor change only feeds `getValue`. Interception point candidates: the private `shippingPricer` field (inaccessible and too narrow — can't protect `getValue`), `makeStatement`, or `getValue` itself. Choose `getValue` — closest to the change, easiest to set up. `BillingStatement` doesn't need tests yet.
2. **Higher-level case**: with all three changes in play, the effect sketch shows every effect funneling into `BillingStatement.makeStatement` — a pinch point covering the whole cluster. Fewer dependencies to break, and a bigger chunk held "in the vise" for refactoring `Invoice` and `Item`.
3. **Pinch points are change-determined**: `Item.needsReorder` is called by `InventoryControl`, but adding `shippingCarrier` doesn't touch `needsReorder` — the sketch is unchanged, `makeStatement` is still the pinch point.
4. **When the funnel widens**: adding supplier get/set to `Item`, used by both `InventoryControl` and `BillingStatement`, splits detection across `makeStatement` and `InventoryControl.run`. No single interception point remains, but the two methods together still form a pinch point — two methods versus the eight methods/variables being changed.

## Key Takeaways
1. Before breaking dependencies on every class in an area, look one level back for a single interception point covering all the changes.
2. Prefer interception points close to change points; every extra step in the effect chain is a link in an argument you must trust.
3. A pinch point is the ideal interception point: a narrowing in the effect sketch where a couple of methods detect changes in many.
4. Pinch points are relative to your change points, not to the class diagram — extra clients don't matter if the change can't reach them.
5. Can't find a pinch point? Shrink the change set: find pinch points for one or two changes at a time.
6. Pinch points reveal natural encapsulation boundaries — use them (and effect-sketch clustering) to discover hidden classes worth extracting.
7. Pinch-point tests are temporary scaffolding: use them as cover to write real unit tests, then delete them.

## Connects To
- **Ch 11 (What Methods Should I Test?)**: effect sketches (155) are the tool for finding interception and pinch points.
- **Ch 13 (What Tests to Write)**: the tests written at pinch points are characterization tests (186).
- **Ch 20 (This Class Is Too Big)**: effect-sketch clustering (the `Parser`/`Tokenizer` example) is a class-extraction discovery technique.
- **Test pyramid / integration-vs-unit debate**: Feathers's "first step, not substitute" stance on higher-level tests.
