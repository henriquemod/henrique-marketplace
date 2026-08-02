# Chapter 5: Behavioral Patterns

## Core Idea
Behavioral patterns concern "algorithms and the assignment of responsibilities between objects" — not just structures but the communication patterns between them. The unifying theme (named in the closing discussion) is **encapsulating variation**: when an aspect of a program changes frequently, define an object that encapsulates that aspect — an algorithm (Strategy), a state (State), a protocol (Mediator), a traversal (Iterator) — and let the rest of the program collaborate with it.

---

## CHAIN OF RESPONSIBILITY (Object Behavioral)
**Intent**: "Avoid coupling the sender of a request to its receiver by giving more than one object a chance to handle the request. Chain the receiving objects and pass the request along the chain until an object handles it."
**Use when**: more than one object may handle a request and the handler isn't known a priori; you want to issue a request without specifying the receiver; the set of handlers should be specified dynamically.
**How**: each handler holds a successor; it handles the request or forwards it (context-sensitive help: button → dialog → application). The request has an *implicit receiver*.
**Consequences**: (+) reduced coupling — sender and receiver have no knowledge of each other; one successor reference instead of references to all candidates; (+) flexibility in assigning responsibilities — change the chain at run-time; (−) **receipt isn't guaranteed** — a request can fall off the end unhandled.
**Related**: often applied with Composite, where a component's parent acts as its successor.

## COMMAND (Object Behavioral) — *Action, Transaction*
**Intent**: "Encapsulate a request as an object, thereby letting you parameterize clients with different requests, queue or log requests, and support undoable operations."
**Use when**: parameterizing objects by an action (menu items) — "commands are an object-oriented replacement for callbacks"; specifying, queueing, and executing requests at different times; **undo** (`Unexecute` + history list, traversed backwards/forwards for unlimited undo/redo); **logging** changes for crash recovery (persist commands, reload and re-Execute); structuring a system around high-level transactions over primitive operations.
**Consequences**: (+) decouples the invoker from the performer; (+) commands are first-class objects — manipulable, extensible; (+) compose into MacroCommands (a Composite); (+) new commands without changing existing classes.
**Implementation notes**: how "smart" is a command? — from delegating everything to a receiver, to doing everything itself; undo needs stored state and may need copying before history placement (Prototype); avoiding error accumulation across undo/redo cycles may require Memento.
**Related**: Composite for macros; Memento holds undo state; copied commands act as Prototypes.

## INTERPRETER (Class Behavioral)
**Intent**: "Given a language, define a representation for its grammar along with an interpreter that uses the representation to interpret sentences in the language."
**Use when**: there's a language to interpret whose statements can be abstract syntax trees, **and** the grammar is simple (class-per-rule explodes on complex grammars — use parser generators instead) **and** efficiency is not critical (efficient interpreters translate to another form first — regexps become state machines).
**How**: a class per grammar rule (regexp example: `LiteralExpression`, `SequenceExpression`, `RepetitionExpression`…), each with `Interpret(context)`; sentences are Composite trees interpreted recursively.
**Consequences**: (+) easy to change/extend the grammar via inheritance; (+) implementing it is easy — node classes are similar and near-automatable; (−) complex grammars are hard to maintain (≥1 class per rule); (+) new ways to interpret can be added — and if you keep adding them, switch to Visitor.
**Related**: the AST is a Composite; Flyweight shares terminal symbols; Iterator traverses; Visitor centralizes per-node behavior.

## ITERATOR (Object Behavioral) — *Cursor*
**Intent**: "Provide a way to access the elements of an aggregate object sequentially without exposing its underlying representation."
**Use when**: accessing an aggregate without exposing its internals; supporting multiple simultaneous traversals; providing one uniform interface over different aggregate structures (polymorphic iteration).
**How**: iterator carries the traversal state (`First`, `Next`, `IsDone`, `CurrentItem`); the aggregate's `CreateIterator()` is a Factory Method for polymorphic iteration.
**Consequences**: (+) supports traversal variations (preorder/inorder over a parse tree) by swapping the iterator; (+) simplifies the Aggregate interface; (+) multiple pending traversals — each iterator tracks its own state.
**Implementation notes**: the chapter's richest — *who controls*: external (client advances — more flexible) vs. internal (iterator applies an operation — easier); *who defines*: cursor into the aggregate (aggregate exposes state) vs. friend iterator; robust iterators survive insertions/removals; null iterators for boundary handling; C++/Smalltalk differences are called out in Ch 1 as language-shaping-the-pattern.
**Related**: applied to Composites; polymorphic iterators rely on Factory Method; Memento can capture an iteration's state.

## MEDIATOR (Object Behavioral)
**Intent**: "Define an object that encapsulates how a set of objects interact. Mediator promotes loose coupling by keeping objects from referring to each other explicitly, and it lets you vary their interaction independently."
**Use when**: a set of objects communicate in well-defined but complex ways with unstructured interdependencies; reusing an object is hard because it talks to many others; behavior distributed among classes should be customizable without lots of subclassing.
**How**: dialog-box example — widgets don't know each other; a `FontDialogDirector` coordinates ("list box selection fills the entry field, which enables the buttons"). Colleagues notify the mediator; the mediator orchestrates.
**Consequences**: (+) limits subclassing (change interaction by subclassing only Mediator); (+) decouples colleagues; (+) simplifies protocols — many-to-many becomes one-to-many; (+) abstracts how objects cooperate — the interaction itself becomes a first-class concept; (−) **centralizes control** — "trades complexity of interaction for complexity in the mediator," which can become an unmaintainable monolith.
**Related**: Facade abstracts a subsystem unidirectionally and adds no new functionality; mediation is multidirectional and cooperative. Colleagues can reach the mediator via Observer.

## MEMENTO (Object Behavioral) — *Token*
**Intent**: "Without violating encapsulation, capture and externalize an object's internal state so that the object can be restored to this state later."
**Use when**: a snapshot of (part of) an object's state must be saved for later restore, and a direct state-access interface would expose implementation and break encapsulation.
**How**: the *originator* creates a memento of its state; a *caretaker* (undo mechanism) stores it but never inspects it. Two interfaces: *wide* for the originator, *narrow* for everyone else.
**Consequences**: (+) preserves encapsulation boundaries — complex originator internals stay hidden; (+) simplifies the originator (no version bookkeeping for clients); (−) can be expensive if copying state is costly or frequent — use incremental change-recording when the sequence of mementos is predictable; (−) narrow/wide interface discipline is hard in some languages; (−) hidden caretaker costs — a "lightweight" caretaker may store heavyweight mementos.
**Related**: Commands use mementos for undo state; iterators can use them for iteration state.

## OBSERVER (Object Behavioral) — *Dependents, Publish-Subscribe*
**Intent**: "Define a one-to-many dependency between objects so that when one object changes state, all its dependents are notified and updated automatically."
**Use when**: an abstraction has two interdependent aspects to vary independently; a change to one object requires changing an unknown number of others; an object must notify others without assumptions about who they are.
**How**: Subject: `Attach/Detach/Notify`; Observer: `Update`. On state change the subject broadcasts; observers pull what they need and update themselves (MVC's model-view protocol).
**Consequences**: (+) vary subjects and observers independently, add observers without modifying subject; (+) abstract, minimal coupling — subject knows only "a list conforming to Observer," so subject and observers can live in different layers; (+) broadcast — receivers subscribe, sender doesn't care how many; (−) **unexpected updates**: blind cascades, spurious updates from ill-maintained dependency criteria, hard to track down — aggravated because the simple protocol says *that* something changed, not *what*.
**Implementation notes**: subject-observer mapping tables; dangling references on subject deletion; *push model* (subject sends details) vs. *pull model* (observers ask); registering interest in specific aspects; a **ChangeManager** object for complex update semantics (many subjects, constraint dependencies); who triggers Notify — setters (convenient, many notifications) or clients (batched, forgettable).
**Related**: a ChangeManager is a Mediator between subjects and observers, often a Singleton.

## STATE (Object Behavioral) — *Objects for States*
**Intent**: "Allow an object to alter its behavior when its internal state changes. The object will appear to change its class."
**Use when**: an object's behavior depends on its state and must change at run-time; operations have large multipart conditionals on state — "the State pattern puts each branch of the conditional in a separate class."
**How**: `TCPConnection` delegates state-dependent requests to a `TCPState` object (`TCPEstablished`, `TCPListen`, `TCPClosed`); transitions rebind one variable.
**Consequences**: (+) localizes and partitions state-specific behavior — new states are new subclasses, not edits to scattered conditionals; (+) makes transitions explicit and atomic (one variable rebinds, not several); (+) stateless State objects can be shared as flyweights.
**Implementation notes**: who defines transitions — the Context, or the State subclasses themselves (more flexible, but states must know each other); creating states on demand vs. up-front; table-driven alternatives trade clarity for uniformity.
**Related**: Flyweight explains when/how to share State objects; states are often Singletons.

## STRATEGY (Object Behavioral) — *Policy*
**Intent**: "Define a family of algorithms, encapsulate each one, and make them interchangeable. Strategy lets the algorithm vary independently from clients that use it."
**Use when**: many related classes differ only in behavior; you need variants of an algorithm (space/time trade-offs); an algorithm uses data clients shouldn't know about; a class defines many behaviors appearing as multiple conditionals in its operations.
**How**: `Composition` delegates linebreaking to a `Compositor` strategy (Simple/TeX/Array); "code containing many conditional statements often indicates the need to apply the Strategy pattern."
**Consequences**: (+) families of related algorithms, factoring common behavior into the hierarchy; (+) an alternative to subclassing the Context (which hard-wires behavior and mixes it with the context's implementation); (+) eliminates conditional statements; (+) a choice of implementations with different trade-offs; (−) **clients must be aware of different strategies** — only use the pattern when the variation matters to clients; (−) communication overhead — the shared Strategy interface passes parameters some simple strategies never use; (−) increased object count — mitigate with stateless shared strategies (Flyweight).
**Related**: Flyweight for sharing; Template Method is the inheritance-based alternative (vary *part* of an algorithm vs. delegate *all* of it); Decorator changes the skin, Strategy the guts.

## TEMPLATE METHOD (Class Behavioral)
**Intent**: "Define the skeleton of an algorithm in an operation, deferring some steps to subclasses. Template Method lets subclasses redefine certain steps of an algorithm without changing the algorithm's structure."
**Use when**: implementing the invariant parts of an algorithm once, leaving varying behavior to subclasses; factoring and localizing common subclass behavior ("refactoring to generalize"); controlling extension points — subclasses may hook in only where you permit.
**How**: `OpenDocument` fixes the sequence: check, create (factory method `DoCreateDocument`), open, read — subclasses fill the `Do...` steps. Calls concrete ops, abstract primitive ops, factory methods, and *hook operations* (default, often empty, may be overridden).
**Consequences**: fundamental code-reuse technique, central to class libraries; leads to "the Hollywood principle: don't call us, we'll call you" — the parent calls the subclass. Discipline: clearly mark which operations are hooks (*may* override) vs. abstract (*must* override); to stop subclasses forgetting to call inherited behavior, convert the extension point into a hook called by the parent's template method.
**Related**: factory methods are often called by template methods; Template Method uses inheritance to vary part of an algorithm, Strategy uses delegation to vary all of it.

## VISITOR (Object Behavioral)
**Intent**: "Represent an operation to be performed on the elements of an object structure. Visitor lets you define a new operation without changing the classes of the elements on which it operates."
**Use when**: an object structure has many classes with differing interfaces and you need concrete-class-dependent operations; many distinct, unrelated operations would "pollute" the element classes; **the element classes rarely change but you often define new operations** — the decisive test.
**How**: elements implement `Accept(visitor)`; the visitor has a `Visit<ConcreteElement>` per element class (double dispatch: the operation executed depends on both the visitor and the element). Compiler example: TypeCheckingVisitor, CodeGeneratingVisitor, PrettyPrintingVisitor over one AST.
**Consequences**: (+) adding new operations is easy — one new visitor class; (+) gathers related operations, separates unrelated ones — algorithm-specific state hides in the visitor; (−) **adding new ConcreteElement classes is hard** — each one forces a new abstract operation on every visitor. "The key consideration: are you more likely to change the algorithm applied over the structure, or the classes of objects that make it up?"; (+) visits across class hierarchies (unlike an iterator, elements need no common parent); (+) accumulates state instead of threading arguments or globals; (−) **breaking encapsulation** — elements must expose enough public state for visitors to work.
**Related**: applies operations over Composites; can do Interpreter's interpretation.

---

## Discussion of Behavioral Patterns (the chapter's comparison)
- **Encapsulating variation**: Strategy encapsulates an algorithm, State a state-dependent behavior, Mediator a protocol, Iterator an access/traversal policy. The encapsulated aspect would otherwise be wired into the object that uses it.
- **Objects as arguments**: Visitor is passed to Accept; Command and Memento are "magic tokens" handed around and invoked later — Command's token is polymorphic (Execute), Memento's is so narrow it's passed only as a value.
- **Encapsulated vs. distributed communication**: Mediator and Observer are competitors. Observer *distributes* — reusable Subjects/Observers, finer-grained classes, but the run-time web of connections is hard to follow. Mediator *centralizes* — easier-to-understand flow, harder-to-reuse mediators, ad hoc dispatch can cost type safety. Smalltalk's parameterizable observers tilt Smalltalk toward Observer, C++ toward Mediator.
- **Decoupling senders from receivers**: four tools, four trade-offs — Command binds sender→receiver in an object (reusable binding); Observer decouples via a change-signaling interface (best for data dependencies, receiver count varies); Mediator routes through a hub (less subclassing, custom dispatch); Chain of Responsibility passes along a chain (great if the chain already exists in the structure).
- **Summary**: behavioral patterns compose — a chain uses Template Method and Command; Interpreter uses State; Composite structures host Visitors, Chains, Decorators, Observers, and are built by Builders and cloned as Prototypes. "The best designs use many design patterns that dovetail and intertwine."

## Key Takeaways
1. Ask "what varies?" — algorithm → Strategy; algorithm's steps → Template Method; state-dependent behavior → State; request → Command; traversal → Iterator; interaction protocol → Mediator; operations over a structure → Visitor.
2. Long conditionals are the smell with two cures: on *state* → State; selecting *behavior* → Strategy.
3. Visitor's decisive test is the axis of change: stable element classes + growing operations = Visitor; growing element classes = put operations in the elements.
4. Observer vs. Mediator is distribution vs. centralization of communication — choose by whether you need reusable pieces or comprehensible flow.
5. Command is the pattern with the richest payoff stack: callbacks, queues, logs, transactions, and undo all fall out of "request as object."
6. Chain of Responsibility's freedom (no explicit receiver) is also its risk: nothing guarantees a handler.

## Connects To
- **Ch 2**: Command (§2.7), Iterator and Visitor (§2.8), Strategy (§2.3) all motivated in Lexi.
- **Ch 4**: Composite hosts most behavioral patterns; Flyweight implements shared State/Strategy objects.
- **Ch 3**: Factory Method inside Template Methods and iterators; Prototype for copied commands.
- **Fowler's Refactoring**: Replace Conditional with Polymorphism / Replace Type Code with State-Strategy are the mechanics for arriving at these patterns from live code.
