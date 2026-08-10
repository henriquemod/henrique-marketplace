# Chapter 6: I Don't Have Much Time and I Have to Change It

## Core Idea
When you're under deadline pressure and can't afford to get existing code under test, you can still add new, tested code by sprouting or wrapping — writing the change as fresh code with a clean boundary to the old code, instead of hacking it inline.

## Frameworks Introduced
- **Sprout Method**: Write the new feature as a distinct new method, developed test-first, and call it from the point of change in the untested code.
  - When to use: The change can be formulated as a distinct piece of work (a single sequence of statements in one place), and you can't get tests around the source method yet.
  - How: 1) Identify where the change goes. 2) Write the call to the new method at that spot and comment it out (to see the call in context). 3) Determine which local variables you need and make them arguments. 4) If the sprout must return values, assign its return to a variable. 5) Develop the sprout method with test-driven development. 6) Uncomment the call.
- **Sprout Class**: When you can't even instantiate the source class in a harness in reasonable time, put the new behavior in a brand-new class developed test-first, and use it from the source class.
  - When to use: Either (a) the change adds an entirely new responsibility to a class, or (b) creational/hidden dependencies make the class impossible to get into a harness right now.
  - How: 1) Identify the change point. 2) Think of a good class name, write the object creation + method call at that spot, comment them out. 3) Pass needed locals as constructor arguments. 4) If values must come back, add a method that supplies them. 5) Develop the sprout class test-first. 6) Uncomment.
- **Wrap Method**: Rename the existing method, make it private, and create a new method with the old name that calls the new behavior plus the old code.
  - When to use: You need behavior to happen every time an existing method is called (before or after it — never intertwined with it), and you can't test the caller.
  - How (same-name form): 1) Identify the method to change. 2) Rename it, then create a new method with the original name and signature (Preserve Signatures). 3) Call the old method from the new one. 4) Develop the new-feature method test-first and call it from the new method. (Alternate form: develop the new method test-first, then add a differently-named method that calls both — a method no one calls yet.)
- **Wrap Class**: Add behavior in another class that holds the original and delegates to it — either decorator-style (same interface, transparent to all callers) or a plain wrapper used only where needed.
  - When to use: (1) the new behavior is completely independent and you don't want to pollute the existing class, or (2) the class is so large you refuse to make it worse — wrap it "to put a stake in the ground."
  - How: 1) Identify the method to change. 2) Create a class accepting the wrapped class in its constructor (use Extract Implementer or Extract Interface on the wrapped class if you can't instantiate the wrapper in a harness). 3) Test-drive a method for the new work; write another method calling the new work plus the old method. 4) Instantiate the wrapper where the new behavior is needed.

## Key Concepts
- **The pay-now-or-pay-later dilemma**: Write tests as you change code, or accept that changes get tougher over time — but changes cluster, so investment near today's change usually pays back soon.
- **Temporal coupling**: Grouping operations only because they must execute at the same time; the relationship is weak and separating them later is hard without a seam.
- **Decorator pattern**: An abstract class mirrors the wrapped class's interface, holds an instance, and delegates every method; subclasses override to layer behavior, and decorators can nest — but always around at least one "basic" non-decorator class.
- **Statics as staging area**: When dependencies block sprouting an instance method, a public static sprout (passing instance variables as arguments) is a legitimate parking spot; statics sharing variables later become a new class.
- **Pass Null**: Fallback when constructor arguments are too hard to fake for a sprout's tests.
- **Preserve Signatures**: Keep the exact old signature when creating the wrap method so callers never notice.

## Mental Models
- Think of "wasted" test-writing hours as insurance you can't price after one change: you never know what debugging they averted, and changes cluster, so you'll likely be back soon.
- Use the one-iteration experiment as the hump-crossing tool: no change without a covering test for a full iteration; teams start slow, then feel changes getting easier and never want to go back.
- Remember: code is your house, and you have to live in it — "we'll fix it tomorrow" after an emergency hack rarely happens before people get over the hump.
- Choose Sprout Method when the existing method reads as a clear algorithm; move to Wrap Method when the new feature is as important as the existing work — the wrap becomes the new high-level algorithm (`logPayment(); amount = calculatePay(); dispatchPayment(amount);`).

## Anti-patterns
- **Adding code inline in untested methods**: Mingles operations (e.g., date posting + duplicate detection), introduces temporaries that attract yet more code, and gives you no way to know you got it right.
- **Hacking the feature in "because it's an emergency"**: The going-back-to-refactor step gets skipped until the team is over the hump; the debt compounds.
- **Deep decorator nesting**: Navigating decorators wrapping decorators is peeling an onion — necessary work that makes your eyes water; use decorator sparingly.
- **Dismissing tiny sprouted classes as clutter**: A class like a one-method header producer looks ridiculous today; renamed and folded into existing concepts (or grown into a new one), it often looks right in retrospect.

## Code Examples
```java
public class TransactionGate {
    List uniqueEntries(List entries) {
        List result = new ArrayList();
        for (Iterator it = entries.iterator(); it.hasNext(); ) {
            Entry entry = (Entry)it.next();
            if (!transactionBundle.getListManager().hasEntry(entry))
                result.add(entry);
        }
        return result;
    }

    public void postEntries(List entries) {
        List entriesToAdd = uniqueEntries(entries);
        for (Iterator it = entriesToAdd.iterator(); it.hasNext(); ) {
            Entry entry = (Entry)it.next();
            entry.postDate();
        }
        transactionBundle.getListManager().add(entriesToAdd);
    }
}
```
- **What it demonstrates**: Sprout Method — duplicate-entry filtering test-driven in a new method instead of woven into the untested loop.

```java
public class Employee {
    public void pay() {
        logPayment();
        dispatchPayment();   // the renamed original pay()
    }
}
```
- **What it demonstrates**: Wrap Method — old behavior renamed and made private; new method with the original name adds logging, so callers never change.

## Worked Example
Sprout Class on `QuarterlyReportGenerator::generate()` (C++): the change is adding an HTML header row (`<tr><td>Department</td><td>Manager</td>...`), but the class would take a day to get into a harness. Instead: test-drive a tiny new class `QuarterlyReportTableHeaderProducer` with one method `makeHeader()` returning the row, then add two lines in `generate()` — create the producer, `pageText += producer.makeHeader();`. It looks absurdly small, but renaming it `QuarterlyReportTableHeaderGenerator` with a `generate()` method reveals it belongs to an existing concept ("generators that return strings"); both classes can then inherit an `HTMLGenerator` interface, and over time `QuarterlyReportGenerator` can be rebuilt around generator classes. The sprout that looked like clutter becomes the seed of the design.

## Key Takeaways
1. Under pressure, don't hack inline — formulate the change as fresh code you can test-drive: Sprout Method/Class for new work called from old code, Wrap Method/Class for behavior around old code.
2. Sprout separates new from old with a clean interface; its cost is leaving the source method "in limbo," untested and unimproved for now.
3. Wrap Method never grows the existing method and keeps the new feature independent; its cost is making up names (like `dispatchPayment`) for old code.
4. Wrap Class transparently (decorator) when many call sites need the behavior; use a plain non-decorator wrapper when only a couple do.
5. Tiny sprouted classes and awkward wrappers are stakes in the ground — consistent little improvements change how a codebase feels within months, and teams eventually get tired of side-stepping the carcasses and put them under test.
6. These techniques add tested code, but the calling code stays untested — use caution; you're testing the new code, not its use.

## Connects To
- **Ch 8**: Warns that habitual sprouting/wrapping breeds duplication, fear, and resignation — confront the beast and get code under test when you can.
- **Ch 9 / Ch 10**: Try instantiating the class in a harness first; only fall back to sprouting when those chapters' techniques are too expensive right now.
- **Ch 20**: Wrapped god-classes point at the responsibility-splitting work done there.
- **Decorator pattern (GoF)**: Wrap Class's transparent form is decorator applied as a dependency-avoidance tool.
