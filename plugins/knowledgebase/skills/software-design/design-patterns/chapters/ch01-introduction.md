# Chapter 1: Introduction

## Core Idea
Expert designers don't solve every problem from first principles — they reuse solutions that have worked before. A design pattern "systematically names, explains, and evaluates an important and recurring design in object-oriented systems," capturing that expertise as a catalog of 23 reusable solutions. Two principles run through all of them: **program to an interface, not an implementation** and **favor object composition over class inheritance**.

## Frameworks Introduced
- **The four essential elements of a pattern** (after Christopher Alexander: "a solution to a problem in a context"):
  1. *Pattern name* — a handle that raises design vocabulary to a higher level of abstraction; "finding good names has been one of the hardest parts."
  2. *Problem* — when to apply the pattern: the context, and sometimes preconditions.
  3. *Solution* — the elements of the design, their relationships, responsibilities, and collaborations; a template, not a concrete implementation.
  4. *Consequences* — results and trade-offs: space/time, flexibility, extensibility, portability. "Often unvoiced" but critical for evaluating alternatives.
- **The pattern template** — every catalog entry has the same 13 sections: Name & Classification, Intent, Also Known As, Motivation, Applicability, Structure, Participants, Collaborations, Consequences, Implementation, Sample Code, Known Uses, Related Patterns.
- **The classification scheme (Table 1.1)** — two axes:
  - *Purpose*: creational (object creation), structural (composition of classes/objects), behavioral (interaction and responsibility distribution).
  - *Scope*: class patterns fix relationships via inheritance at compile time (only Factory Method, class Adapter, Interpreter, Template Method); object patterns use run-time relationships (everything else).
- **The two principles of reusable OO design**:
  - *Program to an interface, not an implementation.* Don't declare variables as instances of concrete classes; commit only to an abstract interface. Clients stay unaware of both the concrete types and the classes that implement them. Creational patterns exist to make this possible — something must instantiate concrete classes, and they hide where.
  - *Favor object composition over class inheritance.* Inheritance is white-box reuse ("inheritance breaks encapsulation" — the subclass is bound to its parent's implementation, fixed at compile time). Composition is black-box reuse: defined at run-time, keeps classes small and encapsulated, at the cost of more objects and behavior spread across their interconnections.
- **Delegation** — makes composition as powerful as inheritance: a receiving object forwards requests to a delegate, passing itself so the delegate can refer back (the composition analog of `this`). Powers State, Strategy, Visitor. Warning: "Delegation is a good design choice only when it simplifies more than it complicates" — it works best in stylized, patterned forms.
- **The eight causes of redesign → the patterns that prevent them**:
  1. Creating an object by specifying a class explicitly → Abstract Factory, Factory Method, Prototype.
  2. Dependence on specific operations → Chain of Responsibility, Command.
  3. Dependence on hardware/software platform → Abstract Factory, Bridge.
  4. Dependence on object representations or implementations → Abstract Factory, Bridge, Memento, Proxy.
  5. Algorithmic dependencies → Builder, Iterator, Strategy, Template Method, Visitor.
  6. Tight coupling → Abstract Factory, Bridge, Chain of Responsibility, Command, Facade, Mediator, Observer.
  7. Extending functionality by subclassing → Bridge, Chain of Responsibility, Composite, Decorator, Observer, Strategy.
  8. Inability to alter classes conveniently (no source, or too many subclasses affected) → Adapter, Decorator, Visitor.
- **How to select a pattern** — six approaches: consider how patterns solve design problems; scan the Intent listings; study pattern interrelationships (Figure 1.1); study patterns of like purpose; examine causes of redesign; consider what should be variable in your design (Table 1.2 maps each pattern to the aspect it lets you vary — see cheatsheet).
- **How to use a pattern** — 7 steps: (1) read it once for an overview, especially Applicability and Consequences; (2) study Structure, Participants, Collaborations; (3) look at Sample Code; (4) choose participant names meaningful in your context (e.g. `TeXLayoutStrategy` makes the pattern visible in code); (5) define the classes; (6) define application-specific operation names; (7) implement using the Implementation hints.

## Key Concepts
- **Interface / type**: the set of all signatures an object's operations define; a type names an interface. Objects are known *only* through their interfaces.
- **Class vs. type**: class defines implementation; type defines interface. Class inheritance shares code; interface inheritance (subtyping) defines substitutability — many languages conflate the two.
- **Dynamic binding / polymorphism**: run-time association of a request to an implementation; substitutability of identical-interface objects.
- **Abstract class / abstract operation / mixin**: interface-defining class that can't be instantiated; a mixin adds optional functionality via multiple inheritance.
- **Aggregation vs. acquaintance**: ownership with identical lifetimes vs. merely knowing about another object — implemented identically (pointers), distinguished by intent.
- **Toolkit vs. framework**: toolkit = related reusable classes you call (code reuse); framework = a reusable design that calls you — *inversion of control* ("you reuse the main body and write the code it calls"). Patterns are smaller, more abstract, less specialized than frameworks.

## Mental Models
- Use MVC as the Rosetta stone: Model/View is Observer, CompositeView is Composite, View/Controller is Strategy — plus Factory Method and Decorator. Familiar architecture, decomposed into named patterns.
- A program's run-time structure bears little resemblance to its compile-time code structure — "like trying to understand the dynamism of living ecosystems from the static taxonomy of plants and animals." Patterns (Composite, Decorator, Observer, Chain of Responsibility) capture the run-time structure the code won't reveal.
- Think of the catalog by design-aspect-that-varies: each pattern lets exactly one thing change without redesign (Strategy: an algorithm; State: states of an object; Abstract Factory: families of products).
- Composition vs. inheritance vs. parameterized types: three ways to compose behavior. Only composition changes at run-time; the sort-comparison example can be Template Method (subclass), Strategy (passed object), or a template parameter.

## Anti-patterns
- **Applying patterns indiscriminately** — patterns buy flexibility with indirection, complicating the design and costing performance. "A design pattern should only be applied when the flexibility it affords is actually needed."
- **Declaring variables of concrete classes** — commits you to an implementation instead of an interface; complicates future change (cause of redesign #1).
- **Overusing inheritance for reuse** — designs get simpler and more reusable by "depending more on object composition"; subclass explosions and parent-implementation coupling are the symptoms.
- **Strict modeling of the real world** — "leads to a system that reflects today's realities but not necessarily tomorrow's." The abstractions that emerge in design (Strategy objects, State objects) have no analysis-model counterparts and are precisely what makes a design flexible.

## Key Takeaways
1. A pattern = name + problem + solution + consequences; the vocabulary alone changes how teams design and talk ("Let's make a Strategy out of these classes").
2. Program to an interface, not an implementation; favor object composition over class inheritance — the entire catalog elaborates these two principles.
3. Classify by purpose (creational/structural/behavioral) × scope (class/object); nearly everything worth varying at run-time lives in the object row.
4. Choose patterns by asking "what do I want to change without redesign?" — then check the pattern's Consequences before committing.
5. The 8 causes of redesign are a diagnostic checklist: match your pain to its row and you have a shortlist of patterns.
6. Frameworks reuse design (inversion of control) and are the hardest artifacts to design; mature frameworks are dense with patterns, and documenting them by their patterns flattens the learning curve.

## Connects To
- **Ch 2**: the Lexi case study applies eight of these patterns to one real design.
- **Ch 3–5**: the catalog itself, organized by the purpose axis introduced here.
- **Ch 6**: what to expect from patterns — vocabulary, documentation, refactoring targets.
- **Ousterhout / Fowler**: causes of redesign anticipate "design for change"; the refactoring connection is made explicit in Ch 6.
