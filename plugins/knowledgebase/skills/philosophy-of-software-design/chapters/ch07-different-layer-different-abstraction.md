# Chapter 7: Different Layer, Different Abstraction

## Core Idea
In a well-designed system each layer provides a different abstraction from the layers above and below it; adjacent layers with similar abstractions (pass-through methods, shallow decorators, pass-through variables, interfaces mirroring implementations) are a red flag that an element isn't paying for the complexity it adds.

## Frameworks Introduced
- **Different layer, different abstraction**: as an operation moves up or down through layers via method calls, the abstraction should change with each call.
  - When to use: reviewing class decomposition, wrapper/facade designs, and call chains; whenever two adjacent classes expose similar method signatures.
  - How: follow a single operation through the layers; at each boundary ask what new abstraction this layer contributes. If a layer merely relays (same signature, no new functionality), refactor: (b) expose the lower class directly to callers, (c) redistribute functionality between the classes, or (d) merge the classes.
  - Why it works: every design element (interface, argument, class) adds complexity developers must learn; it's a net gain only if it eliminates more complexity than it adds — same-abstraction layers add infrastructure without benefit. Failure mode: same signatures are fine when each method contributes distinct functionality (dispatchers, multiple implementations of one interface).
- **Context object**: a single object storing all of the application's global state (anything that would otherwise be a pass-through variable or global variable).
  - When to use: eliminating pass-through variables threaded through long call chains (config options, shared subsystems, performance counters).
  - How: one context per system instance; store a reference to the context as an instance variable in most major objects; a creating method passes its own context reference to new objects' constructors — the context then appears as an explicit argument only in constructors. New global variables go into the context without touching intermediate code; tests tweak fields directly; multiple system instances can coexist in one process.
  - Why it works / failure mode: unifies global state in one place, but context variables retain most global-variable disadvantages — without discipline it becomes a grab-bag creating nonobvious dependencies, plus thread-safety risk (prefer immutable context variables). Ousterhout: not ideal, but he's found no better solution.
- **Decorator alternatives checklist**: before creating a decorator, consider: (1) add the functionality directly to the underlying class (if it's general-purpose, logically related, or used by most users — e.g., buffering in I/O); (2) merge it with the specific use case if specialized; (3) merge it into an existing decorator to make one deeper decorator; (4) implement it as a stand-alone class that doesn't wrap the base (e.g., scrollbars separate from Window).

## Key Concepts
- **Pass-through method**: a method that does little except invoke another method with a similar or identical signature.
- **Dispatcher**: a method that uses its arguments to select one of several methods to invoke, passing its arguments along — same signature but genuine functionality (the choosing).
- **Decorator (wrapper)**: an object that extends an existing object, offering a similar/identical API whose methods invoke the underlying object's methods; separates special-purpose extensions from a generic core.
- **Pass-through variable**: a variable passed down through a long chain of methods that don't use it, appearing in every intermediate signature.
- **Context object**: per-instance holder of all system-global state, replacing pass-through and global variables.
- **Interface vs. implementation rule**: a class's interface abstractions should normally differ from its internal representation; similar abstractions mean the class isn't deep.
- **Net-gain principle**: every added design element (interface, argument, function, class) must eliminate more complexity than the complexity of learning it.

## Mental Models
- Trace one operation down the stack: the abstraction should change at every method call; a repeated signature is a repeated abstraction — investigate.
- When you see pass-through methods, ask "Exactly which features and abstractions is each of these classes responsible for?" — you'll usually find overlap.
- Same-signature methods are healthy when they sit in the same layer, don't call each other, and each provides distinct functionality (dispatch targets, multiple driver implementations) — shared interfaces there *reduce* cognitive load.
- Think of the interface as valuable precisely where it differs from the implementation: the difference is the functionality the class provides.

## Anti-patterns
- **Red Flag: Pass-Through Method** — "A pass-through method is one that does nothing except pass its arguments to another method, usually with the same API as the pass-through method. This typically indicates that there is not a clean division of responsibility between the classes." Pass-through methods make classes shallower and create signature-change dependencies between classes.
- **Decorator overuse**: decorators tend to be shallow — much boilerplate and many pass-through methods for little new functionality; a new class per small feature explodes into shallow classes (Java I/O). BufferedInputStream should not exist separately: nearly everyone wants buffering, so it belonged in InputStream.
- **Interface mirroring implementation**: line-oriented text APIs (getLine/putLine) mirroring line-based storage made the text class shallow and pushed line split/join logic — duplicated and scattered — into every UI caller.
- **Pass-through variables**: force every intermediate method to know about a variable it never uses; adding a new one (e.g., retrofitting certificate support) means editing many signatures along every path.
- **Global variables as the fix**: avoid — they prevent two independent instances of the system in one process, which matters especially in testing.

## Worked Example
A student GUI text editor had a `TextDocument` class where 13 of 15 public methods were pass-throughs to a `TextArea` field — e.g., `getCursorOffset()` and `insertString(text, offset)` simply forwarded identical calls; only a listener-notification method had any (trivial) logic. The interface complexity of `TextDocument` grew with zero added system functionality, and any `TextArea` signature change forced a matching `TextDocument` change. Responsibility was confused: `TextDocument` offered `insertString` while `TextArea` implemented insertion — but the interface to functionality should live in the class that implements it. The fix followed Figure 7.1's options: the student moved methods between the three intertwined classes (`TextDocument`, `TextArea`, `TextDocumentListener`) and collapsed them into two classes with clearly differentiated responsibilities.

Companion example (interface vs. implementation): teams that stored text as lines AND exposed line-oriented APIs produced shallow, awkward classes; a character-oriented interface (insert arbitrary string at arbitrary position, delete between two positions) over the same line-based storage encapsulated split/join complexity inside the class — the interface/representation difference is where the class earns its keep.

## Key Takeaways
1. Each layer must offer a different abstraction; audit call chains for repeated signatures.
2. Eliminate pass-through methods by exposing the lower class directly, redistributing functionality, or merging classes — put the interface in the class that implements the functionality.
3. Duplicate signatures are fine only when each method adds distinct functionality: dispatchers and multiple implementations of one interface qualify.
4. Before writing a decorator, run the alternatives checklist; usually one of the four alternatives beats a new wrapper class.
5. Design class interfaces to differ from internal representations; if they match, the class is shallow.
6. Replace pass-through variables with a context object holding all per-instance global state, passed only through constructors; keep context variables immutable and resist grab-bag growth.
7. Apply the net-gain test to every design element: if it doesn't eliminate more complexity than it introduces, build without it.

## Connects To
- **Ch 4**: pass-throughs and shallow decorators are shallow classes; the Java I/O buffering critique returns here as decorator overuse.
- **Ch 5**: pass-through methods and mirrored interfaces are information-leakage channels between layers.
- **Ch 6**: the character-oriented vs. line-oriented text API — generality makes the interface differ from the implementation.
- **Ch 8**: character-oriented interface over line storage = pulling complexity downward.
- External: GoF Decorator pattern (with skepticism); layered architecture; dependency injection vs. context objects; "law of Demeter" style wrapper debates.
