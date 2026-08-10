# Patterns & Techniques — Working Effectively with Legacy Code

## Core Working Patterns (Part II)

## Sprout Method
**When to use**: You must add a feature to a method you can't get under test now.
**How**: Write the new logic as a fresh, test-driven method; call it from the legacy method at the insertion point.
**Trade-offs**: Host method stays untested; new code can look bolted-on, but it's tested.

## Sprout Class
**When to use**: Sprout Method won't work — the host class can't be instantiated in a harness at all.
**How**: Build the new behavior in a brand-new, test-driven class; instantiate and call it from the legacy code.
**Trade-offs**: Adds conceptual overhead/small classes; abstractions may not fit the old design yet.

## Wrap Method
**When to use**: New behavior must happen before/after existing behavior (same trigger, different concern).
**How**: Rename the old method, create a new method with the original name that calls the old one plus a new tested method.
**Trade-offs**: Poor names accumulate; the old code stays untested.

## Wrap Class (Decorator-ish)
**When to use**: Adding behavior around a class's operations without touching the class.
**How**: Create a class that holds the original (same interface or not) and adds behavior around delegated calls.
**Trade-offs**: Over-use breeds wrapper mazes; best when behavior must apply in several places.

## Characterization Tests
**When to use**: Before changing untested code — pin down what it *actually does*, not what it should do.
**How**: Write a test with a dummy expectation, run it, copy the actual result into the assertion; repeat until the change area's behavior is documented.
**Trade-offs**: Locks in existing bugs as behavior; that's intentional — distinguish "fix" from "preserve" deliberately.

## Scratch Refactoring
**When to use**: You need to understand gnarly code before committing to anything.
**How**: Refactor freely without tests to learn the structure — then **throw the changes away**.
**Trade-offs**: Zero risk only if you truly discard it; keeping scratch work is how bugs ship.

## Effect Sketches
**When to use**: Deciding where a change can be sensed / what a change can break.
**How**: Draw a graph: variables/methods as nodes, arrows from each thing to what its change affects; trace forward to find sensing points.
**Trade-offs**: Informal; must account for sneaky effects (globals, aliasing).

## Feature Sketches
**When to use**: Deciding how to split a large class.
**How**: Graph methods → the instance variables/methods they use; clusters suggest responsibility groupings and extractable seams.
**Trade-offs**: Clusters are hints, not proofs — validate against domain responsibilities.

## Skin and Wrap the API
**When to use**: Code is tangled with a third-party library you can't test through.
**How**: Extract thin interfaces mirroring just the API pieces you use; wrap the library in production implementers; fake them in tests.
**Trade-offs**: Mirror-layer maintenance; near-mechanical but adds indirection. (Alternative: Responsibility-Based Extraction.)

## Responsibility-Based Extraction
**When to use**: The API is complex; you'd rather carve out *your* logic than mirror the library.
**How**: Identify responsibilities in the code, extract them into new classes with interfaces named for the domain, leaving API calls behind the seam.
**Trade-offs**: Better abstractions than skin-and-wrap, but more judgment and more risk without tests.

## Break Out Method Object
**When to use**: A long method on a hard-to-instantiate class.
**How**: Move the method to a new class; constructor takes the original object + the method's args; locals become fields; old method delegates. (Full steps: ch25.)
**Trade-offs**: Exposes private members of the original class temporarily.

## Interception Points / Pinch Points
**When to use**: Choosing where to write tests that cover a change (or a whole change cluster).
**How**: An interception point is any place you can detect a change's effects; a **pinch point** is a narrowing in the effect graph where a few methods cover effects of many changes — write unit tests there.
**Trade-offs**: Pinch-point tests are temporary scaffolding; delete/replace them once tighter unit tests exist. A natural pinch point often reveals a hidden class interface.

## Extract Method (Appendix)
**When to use**: Breaking up large methods, removing duplication, separating responsibilities — once tests exist.
**How**: Comment out the target code; create an empty named method; call it from the old spot; copy the code in; Lean on the Compiler for params/returns; run tests; delete the commented code.
**Trade-offs**: Safe and central with tests or a refactoring tool; risky freehand without either.

## Dependency-Breaking Techniques (Ch 25 catalog)

| Technique | Breaks | When |
|---|---|---|
| Adapt Parameter | Dependency on a hard-to-fake parameter type | Can't Extract Interface on the parameter's class (wide/API interface) |
| Break Out Method Object | Long method tied to uninstantiable class | Method too big for Expose Static Method; uses instance state |
| Definition Completion | Method definitions at link level (C/C++) | Worst-case dependencies; alternate bodies in the test file |
| Encapsulate Global References | Globals / free functions | Related globals used across many methods; build a seam class |
| Expose Static Method | Class instantiation requirement | Method uses no instance data; class won't go in a harness |
| Extract and Override Call | A single problematic call | One call to a static/global blocks testing |
| Extract and Override Factory Method | Object creation in constructors | Java/C#; hard-coded `new` in constructor |
| Extract and Override Getter | Object creation in constructors (C++) | Factory-method override impossible; many bad methods on one object |
| Extract Implementer | Concrete class dependency | Interface should keep the class's name; no rename tooling |
| Extract Interface | Concrete class dependency | Safest option; compiler catches every mistake |
| Introduce Instance Delegator | Static methods ("static cling") | Utility-class statics need an object seam |
| Introduce Static Setter | Singletons / global state | Must swap the singleton instance under test |
| Link Substitution | Whole functions/libraries at link time | Procedural C; faking data-sink libraries |
| Parameterize Constructor | Object creation in constructors | Easiest replacement; delegate old constructor to new |
| Parameterize Method | Object creation inside a method | Pass the object in; keep a forwarding overload |
| Primitivize Parameter | Class too costly to harness | Last resort: free function on primitive representation |
| Pull Up Feature | Unrelated bad dependencies in same class | Wanted methods don't touch the bad dependencies |
| Push Down Dependency | Pervasive bad dependencies (e.g., UI) | Isolate offenders into a production subclass; test the abstract core |
| Replace Function with Function Pointer | Function-level dependency in C | Per-function seam without build changes |
| Replace Global Reference with Getter | Globals/singleton access in a class | Many references; override getter in testing subclass |
| Subclass and Override Method | Any overridable method behavior | The core OO technique; nullify or sense via testing subclass |
| Supersede Instance Variable | Constructor-created object (C++) | Virtual-in-constructor ban blocks overrides; swap via `supersedeXXX` |
| Template Redefinition | Member's concrete type | C++ generics + typedef; code already templatized |
| Text Redefinition | Method definitions at runtime | Interpreted languages (Ruby): reopen class in test file |
