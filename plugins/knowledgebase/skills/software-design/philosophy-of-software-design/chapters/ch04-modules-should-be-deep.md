# Chapter 4: Modules Should Be Deep

## Core Idea
The best modules are deep: they provide powerful functionality behind simple interfaces, hiding most of their complexity. Module depth — functionality delivered per unit of interface complexity — is the central cost/benefit measure of modular design.

## Frameworks Introduced
- **Deep Modules (the depth rectangle)**: picture each module as a rectangle — area = functionality, top edge = interface; the best modules are deep (much functionality, small top edge).
  - When to use: evaluating any class, method, subsystem, or service; comparing decompositions.
  - How: treat the interface as the module's cost to the rest of the system and its functionality as the benefit; maximize benefit per cost. A deep module hides most of its internal complexity; changes that don't touch the interface can't affect other modules.
  - Why it works / failure mode: works because a small interface minimizes the complexity imposed on everyone else and maximizes what can change freely inside. Failure mode: "interfaces are good, so more interfaces are better" — more or larger interfaces are not necessarily better; they are pure cost.
- **Interface = formal + informal parts**: everything a developer of another module must know in order to use this module.
  - When to use: designing or documenting any module; hunting unknown unknowns.
  - How: formal parts are in code and language-checkable (signatures: parameter names/types, return type, exceptions; a class's public methods and variables). Informal parts — high-level behavior, usage constraints like call ordering, side effects like "deletes the named file" — can only be conveyed by comments, and are usually larger and more complex than the formal parts. If a developer must know it to use the module, it's part of the interface.
  - Why it works: a clearly specified interface tells developers exactly what they need to know — eliminating unknown unknowns (Ch 2).
- **Abstraction**: "a simplified view of an entity, which omits unimportant details."
  - When to use: shaping any interface — the interface is the module's abstraction.
  - How: omit as many unimportant details as possible, but only unimportant ones. Two failure modes: (1) including unimportant details → extra cognitive load; (2) omitting important details → obscurity, a **false abstraction** that looks simple but isn't. Design work = figuring out what's important and minimizing how much is important.
- **Make the common case simple**: if an interface has many features but most developers need only a few, the effective complexity is just the complexity of the commonly used features.
  - When to use: any interface with options or rarely-needed capabilities.
  - How: make the common case the default (Unix: sequential I/O default, lseek only for random access); put rare mechanisms in cleanly separated corners of the interface so most developers never see them.

## Key Concepts
- **Module**: any unit of code with an interface and an implementation — classes, methods, functions, subsystems, services.
- **Interface**: what a developer in another module must know to use this one — what it does, not how.
- **Implementation**: the code that carries out the promises made by the interface.
- **Deep module**: powerful functionality behind a simple interface; only a small fraction of internal complexity is visible.
- **Shallow module**: interface relatively complex compared to the functionality provided; hides little.
- **Abstraction**: simplified view omitting unimportant details.
- **False abstraction**: one that omits important details — appears simple but breeds obscurity.
- **Classitis**: the syndrome from "classes are good, so more classes are better" — minimizing functionality per class multiplies interfaces and boilerplate, raising system-level complexity.
- **Module depth as cost/benefit**: benefit = functionality; cost = interface complexity imposed on the rest of the system.

## Mental Models
- Think of a module as a rectangle: functionality is area, interface is the top edge — deepen the rectangle, don't widen it.
- Think of a developer's required knowledge as: own module's interface + implementation, plus only the interfaces of modules it invokes — never other implementations.
- Judge an interface by its common case: default behavior should serve almost everyone; rare needs get separated escape hatches.
- The best interface can be no interface: a garbage collector works invisibly and actually shrinks the system's overall interface by eliminating manual freeing.

## Anti-patterns
- **Red Flag: Shallow Module** — "A shallow module is one whose interface is complicated relative to the functionality it provides. Shallow modules don't help much in the battle against complexity, because the benefit they provide (not having to learn about how they work internally) is negated by the cost of learning and using their interfaces. Small modules tend to be shallow."
- **Classitis**: breaking classes/methods small for smallness's sake ("any method longer than N lines must be split") — individually simple classes whose accumulated interfaces create tremendous system complexity plus verbose boilerplate.
- **Pass-through-style trivial methods**: e.g. `addNullValueForAttribute(attribute)` that just does `data.put(attribute, null)` — no abstraction (callers must know about `data` anyway), documentation longer than the code, more keystrokes than doing it directly; adds an interface to learn with zero compensating benefit.
- **Making rare cases pollute the common path**: Java requiring explicit BufferedInputStream — forgetting it silently gives slow unbuffered I/O.

## Worked Example
Unix file I/O vs. Java stream classitis. Unix exposes five system calls with simple signatures — `open, read, write, lseek, close` — behind which hundreds of thousands of lines handle on-disk layout, path lookup, permissions, interrupt/background coordination, scheduling of concurrent accesses, caching, and heterogeneous storage devices. Implementations evolved radically for decades; the five calls never changed. That's depth. Java's serialized-object file reading needs three stacked objects: `FileInputStream` (rudimentary I/O), wrapped in `BufferedInputStream` (adds buffering), wrapped in `ObjectInputStream` (adds serialization) — the first two never used again after setup. Buffering, which almost everyone wants, must be explicitly requested; forget it and I/O silently crawls. Ousterhout's verdict: choice is fine, but buffering should be the default with a cleanly separated way to disable it — make the common case simple, as Unix did by defaulting to sequential access with `lseek` available for the rare random-access case.

## Key Takeaways
1. Make modules deep: maximize functionality per unit of interface; the interface is the cost, the functionality is the benefit.
2. An interface is everything users must know — the informal parts (behavior, constraints) usually dwarf the signatures; specify them to kill unknown unknowns.
3. Omit only unimportant details from abstractions; omitting important ones creates false abstractions and obscurity.
4. More/larger interfaces are not better; the best interface may be none at all (garbage collection).
5. Reject "smaller is always better" for classes and methods — small modules tend to be shallow, and classitis moves complexity to the system level.
6. Make the common case simple and the default; cleanly separate rare mechanisms so most developers never learn them.
7. A simple interface also buys evolvability: whatever the interface doesn't expose can change without touching any other module.

## Connects To
- **Ch 2**: small interfaces minimize dependencies (change amplification, cognitive load); clear interfaces and true abstractions eliminate obscurity and unknown unknowns; depth applies the weighted-complexity idea — hide complexity where developers never look.
- **Ch 1**: this is the "encapsulate complexity" strategy made concrete.
- **Ch 3**: finding deep designs is where the 10–20% strategic investment goes (try alternatives, pick the deepest).
- External: information hiding (Parnas); direct counterpoint to Clean Code-style "many tiny classes/methods" dogma; API design principle "make the easy path the right path".
