# Chapter 4: Structural Patterns

## Core Idea
Structural patterns concern "how classes and objects are composed to form larger structures." Class patterns compose via inheritance; object patterns compose objects at run-time — which is where nearly all the power is. The seven patterns share small mechanics (a wrapped pointer, a forwarded request) and differ almost entirely in *intent*; the chapter's closing discussion exists because their structure diagrams look deceptively alike.

---

## ADAPTER (Class & Object Structural) — *Wrapper*
**Intent**: "Convert the interface of a class into another interface clients expect. Adapter lets classes work together that couldn't otherwise because of incompatible interfaces."
**Use when**: you want to use an existing class whose interface doesn't match; you're building a reusable class that must cooperate with unforeseen classes; (object adapter) you need to adapt several existing subclasses without subclassing each one.
**How**: class adapter inherits Target's interface and Adaptee's implementation (multiple inheritance); object adapter holds an Adaptee reference and forwards. Example: `TextShape` adapts an off-the-shelf `TextView` to the drawing editor's `Shape` interface.
**Consequences**: class adapter — commits to one concrete Adaptee (can't adapt its subclasses), *can override* Adaptee behavior, no extra indirection. Object adapter — one adapter serves Adaptee *and all its subclasses*, but overriding Adaptee behavior requires subclassing it. Also: adapters range from renaming operations to supporting whole different operation sets; *pluggable adapters* build interface adaptation into a reusable class (TreeDisplay working with any hierarchy); *two-way adapters* preserve transparency when two clients need different views of one object.
**Related**: Bridge has similar structure, different intent (separating interface from implementation up-front vs. retrofitting compatibility); Decorator changes responsibilities, not interface; Proxy keeps the same interface.

## BRIDGE (Object Structural) — *Handle/Body*
**Intent**: "Decouple an abstraction from its implementation so that the two can vary independently."
**Use when**: you must avoid a permanent binding between abstraction and implementation (switch at run-time); *both* abstractions and implementations should be extensible by subclassing; implementation changes must not recompile clients; you see "nested generalizations" — a class hierarchy multiplying (window type × platform); you want to share an implementation among objects and hide the fact.
**How**: `Window` hierarchy (Application/Icon/Dialog windows) holds a `WindowImp`; `XWindowImp`/`PMWindowImp` hide platforms. Windows delegate; the two hierarchies evolve independently.
**Consequences**: (+) decouples interface and implementation — implementation configurable, even switchable, at run-time; eliminates compile-time dependencies and encourages layering; (+) both hierarchies independently extensible; (+) hides implementation details (e.g. reference-counted shared implementations) from clients.
**Implementation notes**: how does the abstraction get the right imp? — decide in the constructor by parameter, use a default imp and swap, or delegate to an Abstract Factory.
**Related**: an Abstract Factory can create and configure a Bridge; Adapter is applied *after* systems are designed, Bridge *before*.

## COMPOSITE (Object Structural)
**Intent**: "Compose objects into tree structures to represent part-whole hierarchies. Composite lets clients treat individual objects and compositions of objects uniformly."
**Use when**: you want part-whole hierarchies of objects; you want clients to ignore the difference between compositions and individual objects.
**How**: abstract `Component` (Graphic) declares both the object interface (`Draw`) and child management (`Add`, `Remove`, `GetChild`); `Leaf` (Line, Text) implements primitives; `Composite` (Picture) stores children and implements child operations, forwarding `Draw` recursively.
**Consequences**: (+) primitive and composite objects compose recursively — wherever a client expects a primitive, a composite works; (+) simple clients — no tag-and-case-statement functions over element kinds; (+) new Leaf/Composite subclasses work with existing code automatically; (−) **can make the design overly general** — you can't rely on the type system to restrict which components a composite contains; run-time checks only.
**Implementation notes**: the safety-vs-transparency trade-off is the classic issue — declaring `Add`/`Remove` on Component is transparent but lets clients try to add to a Leaf; declaring them only on Composite is safe but forces type tests. The book leans transparent. Also: explicit parent references (kept consistent in Add/Remove), child ordering, caching traversal info.
**Related**: the component-parent link serves Chain of Responsibility; Decorator often pairs with it (sharing Component); Flyweight shares components (no parent pointers); Iterator traverses it; Visitor localizes operations over it.

## DECORATOR (Object Structural) — *Wrapper*
**Intent**: "Attach additional responsibilities to an object dynamically. Decorators provide a flexible alternative to subclassing for extending functionality."
**Use when**: adding responsibilities to *individual objects* dynamically and transparently; responsibilities that can be withdrawn; when subclassing is impractical — combinatorial extension explosion, or a class definition hidden/unavailable.
**How**: `Decorator` conforms to Component's interface and holds a component; it forwards everything, adding behavior before/after. Stack them: `BorderDecorator(ScrollDecorator(TextView))`.
**Consequences**: (+) more flexible than static inheritance — add/remove at run-time, mix and match, add a property twice (double border); (+) avoids feature-laden classes high in the hierarchy — pay-as-you-go functionality; (−) **a decorator and its component aren't identical** — never rely on object identity around decorated objects; (−) lots of little look-alike objects — easy to customize, hard to learn and debug.
**Implementation notes**: keep Component *lightweight* — an interface, not stored state — or decorators get too heavy to use casually; if only one responsibility is being added, skip the abstract Decorator class; when the component class is heavyweight, Strategy (changing the guts) beats Decorator (changing the skin).
**Related**: Adapter changes interface, Decorator only responsibilities; a decorator is a degenerate one-child Composite with a different purpose (embellishment, not aggregation); Strategy is the alternative from the inside.

## FACADE (Object Structural)
**Intent**: "Provide a unified interface to a set of interfaces in a subsystem. Facade defines a higher-level interface that makes the subsystem easier to use."
**Use when**: you want a simple default view of a complex subsystem for the majority of clients (customizers can still go beneath); you want to decouple clients from subsystem internals; you want to layer subsystems — one facade per layer as entry point, subsystems talking through facades only.
**How**: a `Compiler` class offers `Compile()`, internally orchestrating Scanner, Parser, ProgramNodeBuilder, CodeGenerator; the subsystem classes remain public for the few who need them.
**Consequences**: (+) shields clients from subsystem components — fewer objects to deal with; (+) weak coupling lets subsystem components vary without affecting clients, eliminates complex/circular dependencies, and cuts recompilation cascades in large systems; (+) doesn't *prevent* direct access — you choose between ease and generality per client.
**Related**: Abstract Factory can complement (subsystem-independent creation) or substitute (hiding platform classes); Mediator centralizes *multidirectional* peer communication and adds behavior, a facade is a *unidirectional* convenience interface that adds none and subsystem classes don't know it exists; facades are often Singletons.

## FLYWEIGHT (Object Structural)
**Intent**: "Use sharing to support large numbers of fine-grained objects efficiently."
**Use when — ALL of**: the app uses a large number of objects; storage costs are high because of sheer quantity; most object state can be made extrinsic; many groups of objects are replaceable by few shared ones once extrinsic state is removed; the app doesn't depend on object identity.
**How**: split state into *intrinsic* (context-independent, stored in the shared flyweight — the character code) and *extrinsic* (context-dependent, computed or passed in by clients — position, style). A `FlyweightFactory` keeps the pool; clients never instantiate flyweights directly. A document holds one shared Glyph per character *class* 'a', not one object per occurrence.
**Consequences**: run-time cost of transferring/finding/computing extrinsic state, repaid in storage — savings grow with how much state is shareable and whether extrinsic state can be computed rather than stored; sharing means flyweight leaf nodes *can't store parent pointers* — the parent is passed in as extrinsic state, changing how the hierarchy communicates.
**Related**: often combined with Composite (a DAG with shared leaves); State and Strategy objects are often best implemented as flyweights.

## PROXY (Object Structural) — *Surrogate*
**Intent**: "Provide a surrogate or placeholder for another object to control access to it."
**Use when — the four kinds**: *remote proxy* — local representative for an object in another address space; *virtual proxy* — create expensive objects on demand (ImageProxy defers loading until Draw); *protection proxy* — control access rights to the original; *smart reference* — a pointer-replacement that does housekeeping on access (reference counting, lazy loading of persistent objects, locking).
**How**: Proxy conforms to Subject's interface, holds a reference to the RealSubject, and forwards — creating, checking, locating, or refusing as its kind requires.
**Consequences**: a level of indirection with kind-specific payoffs — hiding address-space differences, creation-on-demand optimizations, access housekeeping; enables *copy-on-write* (with reference counting, copy the subject only when actually modified) — a big win for heavyweight subjects.
**Implementation notes**: C++ `operator->`/`operator*` overloading makes proxies syntactically transparent; proxies don't always need to know the real subject's concrete class in advance.
**Related**: Adapter gives a *different* interface, Proxy the *same* one (a protection proxy's may be an effective subset); Decorator adds responsibilities, Proxy controls access — a protection proxy may be implemented exactly like a decorator, but a remote proxy holds only an indirect reference (host + address), and a virtual proxy starts with one (a file name).

---

## Discussion of Structural Patterns (the chapter's comparison)
- **Adapter vs. Bridge**: both forward through a level of indirection; the difference is timing and intent. Adapter *resolves incompatibilities between two existing interfaces* — the coupling is unforeseen, applied after the fact to avoid reimplementation. Bridge is designed *up-front* so an abstraction can have several implementations that evolve independently. "Adapter makes things work after they're designed; Bridge makes them work before they are." A facade is not "an adapter to a set of objects": a facade defines a *new* interface; an adapter reuses an *old* one.
- **Composite vs. Decorator vs. Proxy**: Composite and Decorator share recursive composition but not purpose — Decorator adds responsibilities without subclassing; Composite structures classes so many objects can be treated as one ("its focus is not on embellishment but on representation"). Used together, a composite is a ConcreteComponent to the decorator, and a decorator is a Leaf to the composite. Proxy also composes-and-forwards with an identical interface, but the subject defines the key functionality and the proxy provides (or refuses) access; there's no recursive composition because a proxy addresses exactly one static relationship — proxy-to-subject — while Decorator's open-ended functionality makes recursion essential.

## Key Takeaways
1. Structural object patterns are all "a pointer plus forwarding" — identify them by *intent*: convert interface (Adapter), split hierarchies (Bridge), treat many-as-one (Composite), add responsibilities (Decorator), simplify a subsystem (Facade), share instances (Flyweight), control access (Proxy).
2. Composite's transparency-vs-safety choice (child ops on Component or on Composite) is the archetypal interface trade-off — the book prefers transparency.
3. A multiplying class hierarchy (thing × platform) is the Bridge signal; retrofit pain between existing interfaces is the Adapter signal.
4. Flyweight is a checklist pattern — all five applicability conditions must hold, and losing object identity plus parent pointers is the price of sharing.
5. Facade reduces the *number of objects clients see*; Mediator changes *how objects talk* — don't confuse convenience with orchestration.

## Connects To
- **Ch 2**: Decorator (§2.4), Abstract Factory (§2.5), Bridge (§2.6) all born in Lexi; Flyweight completes glyph-per-character.
- **Ch 3**: Abstract Factory creates Bridges and product families for facades to hide.
- **Ch 5**: Composite's parent links carry Chain of Responsibility; Visitor and Iterator operate over Composites; State/Strategy as flyweights.
