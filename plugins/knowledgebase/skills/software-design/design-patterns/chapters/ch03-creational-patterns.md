# Chapter 3: Creational Patterns

## Core Idea
Creational patterns "abstract the instantiation process," making a system independent of how its objects are created, composed, and represented. Two recurring themes: they *encapsulate knowledge about which concrete classes the system uses*, and they *hide how instances are created and put together* — all the system knows are the interfaces. Class creational patterns defer instantiation to subclasses (Factory Method); object creational patterns defer it to another object (the rest). The chapter's running example: a `MazeGame` whose `CreateMaze` hard-codes `new Room(1)`, `new Door(...)` — and each pattern is a different way to remove those hard-coded classes so an enchanted-maze variant needs no rewrite.

---

## ABSTRACT FACTORY (Object Creational) — *Kit*
**Intent**: "Provide an interface for creating families of related or dependent objects without specifying their concrete classes."
**Use when**: a system should be independent of how its products are created/composed/represented; it must be configured with one of multiple *families* of products; a family of related products is designed to be used together and you must *enforce* that constraint; you want to reveal a product library's interfaces, not implementations.
**How**: abstract `WidgetFactory` declares `CreateScrollBar()`, `CreateWindow()`, …; concrete factories (`MotifWidgetFactory`, `PMWidgetFactory`) each return their family's products. Clients touch only the abstract factory and abstract product interfaces.
**Consequences**: (+) isolates concrete classes — product class names never appear in client code; (+) exchanging entire product families is one object swap (the concrete factory appears once, where instantiated); (+) enforces product consistency within a family; (−) **supporting new kinds of products is hard** — the factory interface fixes the product set, so adding one means changing AbstractFactory and every subclass.
**Implementation notes**: factories are often Singletons; products can be created via factory methods (one subclass per family) or via Prototype (one factory parameterized by prototypes); an extensible variant passes a "kind" parameter to a single `Make()` at the cost of type safety.
**Related**: implemented with Factory Method or Prototype; concrete factory often a Singleton.

## BUILDER (Object Creational)
**Intent**: "Separate the construction of a complex object from its representation so that the same construction process can create different representations."
**Use when**: the creation algorithm should be independent of the parts and their assembly; the construction process must allow different representations of what's built.
**How**: a `Director` runs the construction protocol step by step (`BuildPart` calls) against an abstract `Builder`; concrete builders (RTF→ASCII, RTF→TeX, RTF→widget converters) accumulate and return different products. The product is retrieved only at the end.
**Consequences**: (+) lets you vary a product's internal representation by supplying a new builder; (+) isolates construction code from representation code — one director reused across builders; (+) finer control: construction is stepwise under director control, unlike one-shot creational patterns.
**Related**: Abstract Factory also builds complex objects, but Builder's emphasis is *stepwise construction* with the product returned at the end; Abstract Factory's is *families* with products returned immediately. What a builder builds is often a Composite.

## FACTORY METHOD (Class Creational) — *Virtual Constructor*
**Intent**: "Define an interface for creating an object, but let subclasses decide which class to instantiate. Factory Method lets a class defer instantiation to subclasses."
**Use when**: a class can't anticipate the class of objects it must create; a class wants subclasses to specify what it creates; you want to localize the knowledge of which helper subclass is the delegate.
**How**: `Application` declares `CreateDocument()`; `DrawApplication` overrides it to return `DrawDocument`. The template-method-like `NewDocument()` calls the factory method, so the parent orchestrates while the subclass chooses the product.
**Consequences**: (+) eliminates binding application-specific classes into your code — code deals only with the Product interface; (−) clients may have to subclass Creator *just* to choose a product; (+) provides hooks for subclasses (a non-abstract factory method supplies a sensible default); (+) connects parallel class hierarchies (Figure↔Manipulator: `CreateManipulator()` localizes the knowledge of which classes belong together).
**Implementation notes**: two variants (abstract Creator vs. default implementation); parameterized factory methods (`Create(kind)`) let one method make several products; C++ templates can avoid subclassing.
**Related**: Abstract Factory is often *implemented with* factory methods; factory methods are usually *called within* Template Methods; Prototype avoids the Creator subclass but needs an `Initialize`.

## PROTOTYPE (Object Creational)
**Intent**: "Specify the kinds of objects to create using a prototypical instance, and create new objects by copying this prototype."
**Use when**: the system should be independent of product creation *and* the classes to instantiate are specified at run-time (dynamic loading); or to avoid a factory hierarchy paralleling the product hierarchy; or when instances differ only in a few state combinations — install a prototype per configuration and clone.
**How**: `GraphicTool` is parameterized with a prototype Graphic; the tool clones it to create. A whole note and half note become *instances* of `MusicalNote` with different state, not subclasses.
**Consequences**: (+) add/remove products at run-time by registering prototypes; (+) specify new objects by varying values ("users define new 'classes' without programming") or by varying structure (clone a composite subcircuit as a deep copy); (+) reduced subclassing — no Creator hierarchy at all; (+) key to dynamically-loaded classes in C++; (−) **every prototype must implement Clone**, which is hard for existing classes and for internals with circular references or non-copyable objects.
**Implementation notes**: use a *prototype manager* (registry) when the set of prototypes varies; deep vs. shallow copy is the central Clone decision; cloned objects may need a separate `Initialize`.
**Related**: competes with Abstract Factory, but an Abstract Factory can *store* prototypes to clone; Composite/Decorator-heavy designs benefit from Prototype.

## SINGLETON (Object Creational)
**Intent**: "Ensure a class only has one instance, and provide a global point of access to it."
**Use when**: there must be exactly one instance accessible from a well-known access point; the sole instance should be extensible by subclassing, with clients using the extended instance unmodified.
**How**: the class hides its constructor and exposes a static `Instance()` that lazily creates and returns the sole instance.
**Consequences**: (+) controlled access to the sole instance; (+) reduced name space vs. global variables; (+) the instance can be a *subclass* — configure the application at run-time; (+) easy to change your mind and permit N instances (only `Instance()` changes); (+) more flexible than static class operations, which can't be overridden polymorphically.
**Implementation notes**: subclass selection can live in `Instance()` (env-var lookup) or in a registry of singletons; C++ static-initialization order makes eager file-scope instances unreliable — lazy creation in `Instance()` avoids it.
**Related**: many patterns are implemented with Singleton — concrete Abstract Factories, Builders, Prototype managers.

---

## Discussion of Creational Patterns (the chapter's comparison)
Two ways to parameterize a system by the classes it creates:
- **Subclass the creator** (Factory Method). Cheapest to start — "only requires a new operation" — but product-changing subclasses proliferate and changes can cascade (if the creator is itself made by a factory method, you must override its creator too).
- **Compose with a factory object** (Abstract Factory, Builder, Prototype). All three create a "factory object"; they differ in what it does — several product classes (Abstract Factory), incremental complex construction (Builder), copying itself (Prototype, where factory and prototype are the same object).

For the drawing-editor example the verdict is: Factory Method easiest first but breeds do-nothing `GraphicTool` subclasses; Abstract Factory just relocates the explosion into a `GraphicsFactory` hierarchy; **Prototype wins** — one `Clone` per Graphics class, no new hierarchies, and Clone earns its keep elsewhere (Duplicate menu command). General law: "designs start out using Factory Method and evolve toward the other creational patterns as the designer discovers where more flexibility is needed."

## Mental Models
- Creational patterns are how you obey "program to an interface" at the one place you can't: the `new` expression.
- They're near-interchangeable competitors — the maze gets built five ways; choose by *which* flexibility you need (family consistency → Abstract Factory; stepwise assembly → Builder; per-subclass choice → Factory Method; run-time registration → Prototype; oneness → Singleton).
- Factory Method is the gateway drug: use it as the standard way to create objects *only where the instantiated class actually varies*.

## Key Takeaways
1. Hard-coded class names at creation sites are the #1 cause of redesign; every creational pattern is a different indirection around `new`.
2. Abstract Factory trades easy family-swapping for a frozen product set — know which direction your system grows (new families: great; new product kinds: painful).
3. Builder is the only stepwise creational pattern — reach for it when assembly protocol, not product family, is the complexity.
4. Prototype minimizes class count and enables run-time product installation, but Clone (deep copy, circular refs) is its tax.
5. Singleton is "a global done right" — controlled, subclassable, relaxable to N instances — but it is still global state; the book's justification is access control, not convenience.

## Connects To
- **Ch 1**: causes of redesign #1 (explicit class specification) and the "program to an interface" principle.
- **Ch 2**: Abstract Factory for look-and-feel (§2.5); the maze parallels Lexi's factory discussion.
- **Ch 4 Composite**: Builders often build Composites; **Ch 5 Command**: commands copied to a history act as Prototypes.
