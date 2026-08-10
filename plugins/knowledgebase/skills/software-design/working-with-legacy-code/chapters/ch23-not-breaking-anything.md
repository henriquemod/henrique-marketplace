# Chapter 23: How Do I Know That I'm Not Breaking Anything?

## Core Idea
Code never wears out — developers editing it are the primary source of faults — so risk reduction while editing is a discipline: know what every keystroke does, do one thing at a time, and use mechanical practices (Preserve Signatures, Lean on the Compiler, pairing) that make mistakes hard to commit and easy to catch.

## Frameworks Introduced
- **Hyperaware Editing**: Every keystroke either changes software behavior or it doesn't — know which, as you type.
  - When to use: Always, but especially when editing code without full test coverage.
  - How: Classify edits (comment text: no behavior change; string literal in live code: behavior change; formatting: micro-refactoring). Close the feedback loop: get code into a test harness where tests run in under a second and run them constantly. Tests and pair programming both foster this state. It's a flow state, not a strain — working *without* feedback is what's exhausting.
- **Single-Goal Editing**: "Programming is the art of doing one thing at a time."
  - When to use: Whenever you feel the pull to fix/clean/change a second thing mid-edit.
  - How: When a side task appears, write its name on paper and finish the current edit first. Run tests, integrate, then take the next item. When pairing, have your partner ask "What are you doing?" — if the answer is more than one thing, pick one. It's simply faster than heroics: teams that bite off big chunks spend most of the episode fixing what they broke.
- **Preserve Signatures**: When breaking dependencies without tests, avoid changing method signatures at all, so entire signatures can be cut/copy/pasted verbatim.
  - When to use: The initial, test-less dependency-breaking refactorings (Ch 25 catalog) that make code testable enough to refactor more.
  - How (extracting a method): (1) copy the full argument list to the paste buffer; (2) type the new method declaration; (3) paste the buffer as its parameter list; (4) type the call; (5) paste the buffer as the arguments; (6) delete the types, leaving argument names. Repeated until automatic, it minimizes error and frees attention for subtler issues (e.g., is the new method hiding a base-class method?). Also used to create instance methods for a method's arguments in Break Out Method Object.
- **Lean on the Compiler**: In statically typed languages, deliberately break a declaration and let type-checking errors list every place you must change.
  - When to use: Structural changes (e.g., Encapsulate Global References) or type changes (class → interface, letting errors dictate the interface's methods).
  - How: (1) Alter a declaration to cause compile errors. (2) Navigate to each error and make the change. Know what the compiler will and won't find — don't be lulled into false confidence. Impractical with very slow builds (see Ch 7).
- **Pair Programming**: A second set of eyes while editing risky code.
  - When to use: Feathers *insists* on it for the dependency-breaking techniques in this book — "working in legacy code is surgery, and doctors never operate alone."
  - How: Pair especially during test-less refactoring; it raises quality and spreads knowledge across the team.

## Key Concepts
- **Code doesn't fatigue**: Unlike metal or wood, code only breaks when someone edits it — developers are the fault-introduction mechanism.
- **Behavior-changing vs non-behavior-changing keystrokes**: The fundamental classification underlying hyperaware editing; changing a numeric literal is a functional change, not refactoring.
- **Feedback loop speed**: Sub-second test runs make "really knowing" the effect of a change practical; Feathers predicts edit-triggered testing IDEs as the inevitable next step after per-keystroke syntax checking.
- **Judgment over recall**: Holding a whole system in your head is a kind of smart, but judgment is the key programming skill; acting like a "super-smart programmer" invites trouble.
- **Conservative first refactorings**: Dependency-breaking done without tests must be extra careful — resist doing design cleanup at the same time.
- **Inheritance as the compiler-leaning trap**: Comment out `getX()` and get no errors — a concrete superclass version may silently take over; same with variables.

## Mental Models
- Treat every keystroke as a classified move: behavior-changing or not. If you can't classify it, you don't understand the edit yet.
- When a second task surfaces mid-edit, externalize it (paper) instead of context-switching — the racehorse-with-a-gambler pairing episode is the failure mode.
- Think of the compiler as a change-site finder: break the declaration on purpose, then follow the errors — but remember what it can't see (inheritance fallbacks, dynamic paths).
- Use "signature-preserving cut/copy/paste" as your safety rail whenever tests can't catch you.

## Anti-patterns
- **Improving the design while breaking dependencies**: E.g., wrapping arguments in new helper classes (`OrderBatch`, `CompensationTarget`) during an Expose Static Method — good intentions, foolish mistakes found late because no tests existed. Preserve signatures instead; clean up later under test.
- **Multi-goal editing episodes**: Chasing every discovered issue at once — "heroic" sessions whose last three quarters fix what the first quarter broke.
- **Blind compiler-leaning**: Assuming zero errors means zero uses; inheritance can silently reroute calls to a superclass member.
- **Working without feedback**: Maintaining all changed/unchanged state in your head is the exhausting, error-prone mode hyperaware editing replaces.

## Code Examples
```java
// Preserve Signatures: extracted method keeps the exact argument list
public void process(List orders, int dailyTarget,
                    double interestRate, int compensationPercent) {
    processOrders(orders, dailyTarget, interestRate, compensationPercent);
}

private static void processOrders(List orders, int dailyTarget,
                                  double interestRate, int compensationPercent) {
    ...
}
```
- **What it demonstrates**: Signature-preserving extraction — pure copy/paste of the argument list, minimal chance of error with no tests in place.

```cpp
// Lean on the Compiler: wrap globals, then let compile errors find every use
class Exchange {
public:
    double domestic_exchange_rate;
    double foreign_exchange_rate;
};
Exchange exchange;
// each error site: total = domestic_exchange_rate * instrument_shares;
// becomes:         total = exchange.domestic_exchange_rate * instrument_shares;
```
- **What it demonstrates**: Altering a declaration to cause errors, then navigating the errors to make the change (Encapsulate Global References).

## Worked Example
Two pairing episodes, contrasted. Pair A chases everything at once — mid-edit refactor, hop to another method, reformat to "see what's going on," partner cheering "Fix that and then we'll do this" — hours later they're exhausted and likely to fail integration. Pair B hits the same fork: the partner asks "What are you doing?", writes the other method's name on paper, they finish the current edit, run tests (green), then address the noted method with a new test, and integrate cleanly. Same codebase, same discoveries — the difference is single-goal discipline plus fast tests, and it's simply faster.

## Key Takeaways
1. You are the fault-introduction mechanism; edit accordingly.
2. Know for every keystroke whether it changes behavior; get feedback loops under a second so you can verify constantly.
3. Do one thing at a time — write side-discoveries down, don't chase them.
4. When breaking dependencies without tests, Preserve Signatures: verbatim cut/copy/paste of argument lists, no simultaneous design improvement.
5. Lean on the Compiler to enumerate change sites, but know its blind spots — inheritance can swallow what you think you removed.
6. Pair when using dependency-breaking techniques; legacy work is surgery.
7. Judgment beats memorized system state; don't program like you're omniscient.

## Connects To
- **Ch 25 catalog**: Preserve Signatures and Lean on the Compiler are the backing practices for Expose Static Method (345), Encapsulate Global References (339), Break Out Method Object (330).
- **Ch 22 (Monster Method)**: These hand-tools bound the risk of the manual extractions described there.
- **Ch 7 (It Takes Forever to Make a Change)**: Slow builds undermine compiler-leaning; that chapter fixes the loop.
- **Ch 8 / TDD (88)**: TDD is the strongest hyperaware-editing enabler.
- **Pair Programming Illuminated (Williams & Kessler)**: Feathers's pointer for going deeper on pairing.
