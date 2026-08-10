# Chapter 11: I Need to Make a Change. What Methods Should I Test?

## Core Idea
Testing only the method you change isn't enough in tangled legacy code — a change ripples outward through a chain of effects. Reason forward from your change points, sketch what can be affected, and write characterization tests at the places where those effects can be detected.

## Frameworks Introduced
- **Effect Sketch**: an informal diagram with "a separate bubble for each variable that can be affected and each method whose return value can change," with arrows from each thing that changes to everything whose runtime value can change because of it.
  - When to use: before writing characterization tests for a change in code too tangled to reason about in your head; also for discovering hidden classes inside large ones.
  - How: draw a bubble per affected variable/method (same object or different — doesn't matter); draw arrows along effect flow; extend the sketch until you reach the methods where callers can actually sense the change — those are your candidate test points.
- **Reasoning About Effects (backward)**: given a point in code, deduce the set of things that could change its results — e.g., "list everything that can change after a `CppClass` is created that would affect any of its methods' results."
  - When to use: debugging, and understanding what a class's results depend on.
  - How: examine every mutable input (constructor parameters held by reference, contained objects, statics); use language guarantees (immutability, `private`, `final`) to prune the list.
- **Reasoning Forward**: given a change point, deduce everything downstream that could behave differently.
  - When to use: choosing where to write characterization tests before a change.
  - How (Feathers's heuristic, verbatim in structure):
    1. Identify a method that will change.
    2. If the method has a return value, look at its callers.
    3. See if the method modifies any values. If it does, look at the methods that use those values, and the methods that use those methods.
    4. Make sure you look for superclasses and subclasses that might be users of these instance variables and methods.
    5. Look at parameters to the methods; see if they, or objects their methods return, are used by the code you want to change.
    6. Look for global variables and static data modified in any of the methods you've identified.
- **The Three Effect-Propagation Channels**: effects propagate in code in three basic ways:
  1. Return values that are used by a caller
  2. Modification of objects passed as parameters that are used later
  3. Modification of static or global data that is used later
  (Some languages add more — e.g., aspects in aspect-oriented languages.)

## Key Concepts
- **Effect sketch**: a bubble-and-arrow drawing of what affects what; the endpoints are the methods where tests can sense a change.
- **Change point**: the place in code where you will make your modification; effect reasoning starts here.
- **Firewalls**: language features that stop effect propagation (`private`, immutability, `final`, C++ `const`) — knowing them tells you where you can stop looking.
- **"But that would be stupid" rules**: implicit contextual conventions in a good code base (e.g., "nobody mutates a list after passing it to this constructor") that let you prune effect analysis; bad code has no such rules or riddles them with exceptions.
- **Effect fan-out**: multiple endpoints sensing the same data; removing tiny duplication (having one accessor call another) shrinks the set of endpoints and simplifies testing decisions.
- **Encapsulation as a reasoning tool**: fewer paths to follow when understanding code — valuable for the reasoning it enables, not as an end in itself.

## Mental Models
- Think of every functional change as the head of a chain of effects running out to some system boundary; your tests must sit somewhere on that chain where the effect is detectable.
- Use "know your language" as an effect-analysis tool: Java `String` immutability means `getName()` can never change; but C++ `mutable` fields can change inside `const` methods — never trust a keyword without checking how it can be circumvented.
- Use the "But, no, that would be stupid" test to find a code base's implicit rules: imagine an effect path you've never seen there; if you can confidently dismiss it, you've found basic goodness that simplifies all future reasoning.
- When encapsulation and test coverage conflict, bias toward test coverage — tests let you reason about the code directly and often buy back more encapsulation later.
- A measure of good software: complicated external effects are the sum of a much simpler set of internal effects. Anything that simplifies the effect sketch makes code more understandable.

## Anti-patterns
- **Testing only the method you changed**: in legacy code a change in one place can silently alter behavior elsewhere; without tests at the effect endpoints you'll never know.
- **Package-scoped / protected mutable fields**: any client in the package or any subclass can mutate them, exploding the set of places you must examine (the two-`Coordinate`-versions example: one keyword difference, very different analysis burden).
- **Trusting signatures over statics**: `Element.addText` that also calls `View.getCurrentDisplay().addText(...)` shows an effect no signature reveals — "Information hiding is great, unless it is information that we need to know."
- **Taking `const` to mean const**: C++ `mutable` (and similar circumventions in other languages) can invalidate the guarantee; verify before pruning.

## Code Examples
```java
public class CppClass {
    private String name;
    private List declarations;

    public CppClass(String name, List declarations) {
        this.name = name;
        this.declarations = declarations;
    }
    ...
}
```
- **What it demonstrates**: the list is held by reference, so callers mutating `declarations` after construction affect `getInterface`, `getDeclaration`, and `getDeclarationCount` — while immutable `String name` means `getName` is safe. Classic backward effect reasoning.

```java
public void addText(String newText) {
    text += newText;
    View.getCurrentDisplay().addText(newText);
}
```
- **What it demonstrates**: the sneakiest propagation channel — static/global data — invisible in the method's signature.

## Worked Example
`InMemoryDirectory` (in-memory file system): clients `addElement`, call `generateIndex` once (it creates an "index" `Element` listing all element names), then read via `getElement`/`getElementCount`. Required change: allow adding elements at any time, with index maintenance becoming a side effect of `addElement` — removing functionality from `generateIndex`, adding it to `addElement`.

Forward reasoning from the two change points:
1. `generateIndex`: called by no other method in the class (clients only); it creates an `Element` and adds it, so it affects the `elements` collection.
2. `elements` is used by `getElementCount` and `getElement` — it's also used by `addElement`, but no caller of `addElement` can sense anything through it, so that edge doesn't count.
3. `addElement` (second change point) also affects `elements` — already traced.
4. Don't forget the collaborator: `generateIndex` builds an `Element` via `addText`; checking `Element` shows it's simple (name immutable, text append-only), and the new element flows into `elements`. To verify text, call `getText` on an element returned by `getElement`.
5. Subclass check: all instance variables are private, so no subclass can create effects behind your back.

Conclusion: the complete effect sketch funnels through `getElementCount` and `getElement` (plus `getText` on returned elements). Tests written against those methods cover all effects of the change.

## Key Takeaways
1. Before changing tangled code, trace effects forward from every change point; test where effects are detectable, not merely where you edit.
2. Effects travel exactly three ways — return values, mutation of parameter objects, and static/global data. Check all three, plus superclasses/subclasses.
3. Make effect sketches: one bubble per affected variable or method, arrows along effect flow. The endpoints are your candidate test locations.
4. Know your language's firewalls (immutability, `private`, `const`) — and their escape hatches (`mutable`, package scope) — to prune analysis safely.
5. Removing small duplication (routing methods through shared accessors) narrows effect-sketch endpoints and makes test placement easier.
6. Practice effect analysis constantly; discovering a code base's "but that would be stupid" rules is what makes it cheap to reason about.
7. Encapsulation serves understanding; when it fights test coverage, choose coverage.

## Connects To
- **Ch 12 (Many Changes in One Area)**: effect sketches feed directly into finding interception points and pinch points.
- **Ch 13 (What Tests to Write)**: the tests you place at effect endpoints are characterization tests (186).
- **Ch 16/17 (understanding, architecture)**: effect reasoning is a core comprehension skill for legacy systems.
- **Parameterize Constructor (379)**: example of a dependency-breaking refactoring that adds an effect path — the encapsulation/testability trade-off.
- **Functional programming**: the extreme of narrowed effects — the less can change, the less you must know to understand code.
