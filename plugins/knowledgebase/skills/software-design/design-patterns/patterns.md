# The 23 Patterns — Quick Catalog

Format per pattern: when to use / how / trade-offs. Full treatment in ch03–ch05.

## Creational (ch03)

### Abstract Factory *(Kit)*
**When**: system must be configured with one of multiple *families* of products used consistently together.
**How**: abstract factory interface with one Create per product; concrete factory per family; clients see only abstract interfaces.
**Trade-offs**: swapping families is one object; adding a new product *kind* changes every factory.

### Builder
**When**: complex object construction should be independent of the parts, and the same process must yield different representations.
**How**: Director drives step-by-step protocol against abstract Builder; product retrieved at the end.
**Trade-offs**: fine construction control and swappable representations; more classes for one-shot simple objects.

### Factory Method *(Virtual Constructor)*
**When**: a class can't anticipate what it must create; subclasses should decide.
**How**: abstract/overridable creation operation; parent orchestrates, subclass chooses the product.
**Trade-offs**: no hard-coded product classes; may force subclassing the Creator just to pick a product.

### Prototype
**When**: products specified at run-time; or instances differ only in state; or to avoid parallel factory hierarchies.
**How**: parameterize with a prototypical instance; create by Clone; optionally a prototype registry.
**Trade-offs**: run-time product installation, fewest classes; every product must implement Clone (deep-copy pain).

### Singleton
**When**: exactly one instance, globally accessible, possibly subclass-extensible.
**How**: hidden constructor + static lazy `Instance()`.
**Trade-offs**: better than a global (controlled, subclassable, relaxable to N); still global state.

## Structural (ch04)

### Adapter *(Wrapper)*
**When**: an existing class's interface doesn't match what clients expect.
**How**: class form — inherit target interface + adaptee implementation; object form — hold and forward.
**Trade-offs**: class form can override adaptee but binds one class; object form serves all adaptee subclasses.

### Bridge *(Handle/Body)*
**When**: abstraction and implementation must vary independently; class hierarchy multiplying (thing × platform).
**How**: two hierarchies; abstraction holds an implementor and delegates.
**Trade-offs**: independent extension, run-time implementation swap; indirection designed in up-front.

### Composite
**When**: part-whole hierarchies where clients should treat one object and many uniformly.
**How**: Component interface for both Leaf and Composite; composites hold children and recurse.
**Trade-offs**: uniform clients, easy new components; type system can't restrict children (run-time checks).

### Decorator *(Wrapper)*
**When**: add/remove responsibilities on individual objects dynamically; subclass explosion looms.
**How**: conforming wrapper forwards to component, adding behavior; stacks recursively.
**Trade-offs**: pay-as-you-go extension; decorated ≠ identical (no identity tests), many little objects.

### Facade
**When**: a subsystem needs a simple default interface; layering needs entry points.
**How**: one class fronting the subsystem's classes; internals stay public for power users.
**Trade-offs**: fewer client dependencies, less recompilation; adds no functionality of its own.

### Flyweight
**When** (ALL): huge object counts, high storage cost, most state extrinsic, few shared objects replace many, identity irrelevant.
**How**: split intrinsic (shared, stored) from extrinsic (passed/computed) state; factory-managed pool.
**Trade-offs**: massive space savings; run-time cost of extrinsic state, no parent pointers, no identity.

### Proxy *(Surrogate)*
**When**: remote representative, on-demand creation (virtual), access control (protection), or smart reference.
**How**: same interface as subject; holds a (possibly indirect) reference; forwards with extra work.
**Trade-offs**: indirection buys location/creation/access control; copy-on-write possible with ref counting.

## Behavioral (ch05)

### Chain of Responsibility
**When**: several objects might handle a request; handler unknown a priori or set dynamically.
**How**: handlers hold successors; handle or forward.
**Trade-offs**: sender/receiver decoupled, chain changeable at run-time; receipt not guaranteed.

### Command *(Action, Transaction)*
**When**: parameterize by action (callbacks), queue/log requests, undo, transactions.
**How**: request as object with Execute (+ Unexecute, history list for undo/redo).
**Trade-offs**: first-class, composable (macro), extensible requests; a class per command unless parameterized.

### Interpreter
**When**: a *simple* grammar to interpret, efficiency non-critical.
**How**: class per rule; sentences as Composite ASTs; recursive Interpret(context).
**Trade-offs**: grammar easy to extend/implement; complex grammars unmaintainable — use parser generators.

### Iterator *(Cursor)*
**When**: sequential access without exposing representation; multiple/polymorphic traversals.
**How**: traversal state in a separate object (First/Next/IsDone/CurrentItem); CreateIterator as factory method.
**Trade-offs**: swappable traversals, simpler aggregates, concurrent traversals; robustness under mutation is hard.

### Mediator
**When**: many-to-many object interactions are complex and unstructured; reuse blocked by mutual references.
**How**: colleagues talk only to a mediator, which encapsulates the interaction.
**Trade-offs**: simpler protocols, decoupled colleagues; the mediator can become a monolith.

### Memento *(Token)*
**When**: snapshot state for later restore without breaking encapsulation.
**How**: originator writes/reads the memento (wide interface); caretaker stores it blindly (narrow).
**Trade-offs**: encapsulation preserved; copying may be costly, caretakers carry unknown storage weight.

### Observer *(Publish-Subscribe)*
**When**: one change must update an unknown, varying set of dependents without coupling.
**How**: subject Attach/Detach/Notify; observers Update (push or pull model).
**Trade-offs**: minimal abstract coupling, broadcast; unexpected cascades, "what changed?" needs extra protocol.

### State *(Objects for States)*
**When**: behavior depends on run-time state; state conditionals duplicated across operations.
**How**: state-specific behavior in State subclasses; context delegates; transitions rebind one variable.
**Trade-offs**: new states without touching existing code, explicit transitions; more classes, sharable if stateless.

### Strategy *(Policy)*
**When**: family of interchangeable algorithms; behavior conditionals; algorithm data clients shouldn't see.
**How**: context delegates to a Strategy object implementing the algorithm interface.
**Trade-offs**: swap/extend algorithms independently; clients must know the options, interface may overserve simple strategies.

### Template Method
**When**: invariant algorithm skeleton with subclass-varying steps; controlled extension points.
**How**: parent operation fixes the sequence, calling abstract primitives and hooks subclasses override.
**Trade-offs**: fundamental library reuse (Hollywood principle); compile-time variation only — Strategy for run-time.

### Visitor
**When**: stable element classes, frequently added operations over the structure.
**How**: elements Accept(visitor); visitor has VisitX per element class (double dispatch); state accumulates in visitor.
**Trade-offs**: new operations cheap, related behavior gathered; new element classes touch every visitor, elements must expose state.
