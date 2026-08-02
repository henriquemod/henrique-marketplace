# Chapter 4: Isolating the Domain

## Core Idea
The domain-related code is a small fraction of the total system but carries disproportionate importance; concentrate it in one isolated layer, free of UI, persistence, and application plumbing, or MODEL-DRIVEN DESIGN becomes impossible.

## Frameworks Introduced
- **LAYERED ARCHITECTURE**: Partition a complex program into layers. Develop a design within each layer that is cohesive and depends only on the layers below. Follow standard architectural patterns to provide loose coupling to the layers above. Concentrate all the code related to the domain model in one layer, isolated from user interface, application, and infrastructure code.
  - When to use: Any system complex enough to justify domain modeling — it is the prerequisite architecture for domain-driven design. Ambitious projects with rich business rules and a skilled team.
  - How: (1) Adopt the four conventional layers: User Interface, Application, Domain, Infrastructure. (2) Enforce the dependency rule — an element depends only on its own layer or layers beneath it. (3) Route upward communication through indirect mechanisms (callbacks, OBSERVERS, MVC-style separation), never direct downward-to-upward references. (4) Strip domain objects of display, storage, and task-management responsibilities so they express only the model. (5) Keep fundamental business rules in the domain layer, not the application layer.
  - Why it works / failure mode: Each layer specializes in one aspect, so each design stays cohesive, interpretable, and cheap to maintain since layers evolve at different rates. Fails when done half-heartedly — the separation is "so often attempted and so seldom accomplished"; business logic leaking into UI widgets or database scripts silently destroys the isolation.
- **SMART UI**: Put all the business logic into the user interface. Chop the application into small functions implemented as separate user interfaces, embedding the business rules in them. Use a relational database as a shared data repository and the most automated 4GL/visual tools available.
  - When to use: Simple, data-entry-and-display projects with few business rules and a team without advanced object-modeling skill. It is a legitimate pattern there — and a mutually exclusive fork away from DDD.
  - How: (1) Decide consciously and commit — no hedging with a flexible general-purpose language you won't exploit. (2) Build each function as its own small UI-plus-logic unit. (3) Integrate applications only at the data level through the shared relational database. (4) Accept the ceiling: growth is limited to more simple applications; migrating out means replacing entire applications.
  - Why it works / failure mode: Immediate productivity, little training required, localized changes, accurate small-module scheduling. Fails catastrophically when complexity grows — no reuse, no abstraction, business rules duplicated per operation, no graceful path to richer behavior.

## Key Concepts
- **User Interface (Presentation) Layer**: Shows information to the user and interprets the user's commands; the external actor may be another system.
- **Application Layer**: Defines the jobs the software is supposed to do and directs expressive domain objects to work out problems — thin coordination, no business rules.
- **Domain Layer (Model Layer)**: Represents business concepts, business situation state, and business rules; the heart of business software and the manifestation of the model.
- **Infrastructure Layer**: Provides generic technical capabilities (messaging, persistence, widget drawing) supporting the higher layers, often exposed as SERVICES.
- **Architectural framework**: Intrusive infrastructure that dictates how other layers are implemented (base classes, structured signatures) rather than being called through interfaces.
- **SERVICES (infrastructure form)**: Technical capabilities offered through well-scoped interfaces so callers stay loosely coupled and uncomplicated by the encapsulated behavior.
- **MODEL-VIEW-CONTROLLER (MVC)**: The grandfather pattern for connecting UI to application and domain layers, pioneered in 1970s Smalltalk.
- **TRANSACTION SCRIPT**: Fowler's middle-ground style that separates UI from application but provides no object model — supports some complexity, not a deep domain design.
- **Dependency rule**: Any element of a layer depends only on elements in the same layer or layers beneath it; upward communication uses indirect mechanisms.

## Mental Models
- Think of finding domain objects scattered through a codebase as identifying constellations in the night sky — the model is invisible until you separate it from the mass of technical stars around it.
- Use the "replace the UI with an XML wire request" test: if swapping the presentation for a machine interface would disturb the application or domain layers, your separation has failed. The value isn't the swap itself — it's that clean separation keeps each layer understandable.
- Think of the application layer as knowing *when* to send the message and infrastructure as knowing *how* — the moment the application layer knows "how," coupling has crept in.
- Treat SMART UI vs. LAYERED ARCHITECTURE as a fork in the road, not a spectrum: you cannot incrementally migrate from embedded-UI logic to a domain layer except by rewriting whole applications, so choose deliberately at the outset.
- When a framework superclass sits "below" your domain subclass, remember which class knows more about the other — knowledge, not inheritance direction, determines the layer.

## Anti-patterns
- **Diffusing domain logic through UI and database code**: Superficial UI changes silently alter business rules, changing one rule requires tracing through unrelated code, testing becomes awkward, and coherent model-driven objects become impractical.
- **Putting business rules in the application layer**: Fundamental rules like "every credit has a matching debit" belong in the domain layer; an application layer that enforces them has swallowed the model.
- **Hedging the SMART UI bet with a flexible language**: Using Java "just in case" on a simple project buys none of the flexibility and all of the cost — a flexible language doesn't create a flexible system, but it may produce an expensive one.
- **Attempting MODEL-DRIVEN DESIGN with an unsophisticated team on a simple project**: The learning curve and layer-management overhead outlast the project's short timeline; it gets canceled before the payoff, and rich capabilities were never requested anyway.
- **Framework maximalism**: Using every framework feature (e.g., early J2EE's all-entity-beans practice) bogs down performance and development; apply frameworks selectively to hard problems and keep business objects in plain, expressive objects.
- **Building industrial-strength infrastructure for a project that doesn't need it**: A common, costly mistake twinned with adopting a sophisticated approach the team won't carry through.

## Reference Tables

| Layer | Responsibility |
|---|---|
| User Interface (Presentation) | Showing information to the user and interpreting the user's commands; external actor may be another computer system |
| Application | Defines the jobs the software does; directs expressive domain objects to work out problems; tasks meaningful to the business or needed for interaction with other systems' application layers |
| Domain (Model) | Business concepts, business situation state, and business rules; the heart of business software; storage details delegated downward |
| Infrastructure | Generic technical capabilities for higher layers — messaging, persistence, widget drawing — and possibly an architectural framework tying the layers together |

| | SMART UI | LAYERED ARCHITECTURE |
|---|---|---|
| Fit | Simple data entry/display, few rules, modest team | Ambitious projects, complex rules, strong skills |
| Productivity | High and immediate | Slower start, compounds with complexity |
| Reuse/abstraction | None; rules duplicated per operation | Cohesive, reusable domain model |
| Integration | Database only | Through designed interfaces and models |
| Growth path | More simple applications only; no route to rich behavior | Iterative deepening of the model |
| Migration | Only by replacing whole applications | Evolves in place |

## Worked Example
**Funds transfer in an online banking application.** The user picks two account numbers and an amount, then initiates a transfer. Evans layers the responsibilities: the UI presents entry fields and buttons and interprets the user's gesture; the application layer's funds-transfer service coordinates the use case — receiving the request, directing the domain objects, and handling transaction control; the domain layer holds accounts and the transfer logic, including the fundamental rule "every credit has a matching debit"; infrastructure persists the result and sends messages. Two lessons fall out. First, the rule lives in the *domain* layer, not the application layer — the application only orchestrates. Second, nothing below the UI assumes where the request came from: the screen could be replaced by an XML wire request without touching the application or domain layers. Evans then turns the example on itself: because his one diagram had to show everything from request handling to transaction control, the domain layer had to be dumbed down to fit. Had the domain been isolated, there would have been room — on the page and in our heads — for a richer model with ledgers, credit and debit objects, or monetary transaction objects. The cramped diagram is itself the argument for isolation.

## Key Takeaways
1. Isolating the domain implementation is a *prerequisite* for domain-driven design — DDD requires only one particular layer to exist, but it requires it absolutely.
2. Enforce one-directional dependencies: layers depend downward; upward communication goes through callbacks, OBSERVERS, or MVC-style indirection.
3. Keep the application layer thin — it knows *when* and *what* to coordinate; the domain layer owns the rules; infrastructure owns *how*.
4. Apply architectural frameworks selectively — use only the features that solve hard problems, keeping business objects plain, readable, and expressive.
5. Choose SMART UI or MODEL-DRIVEN DESIGN consciously at the outset; there is no graceful migration between them, so don't hedge.
6. The decisive test of an architecture: if it isolates domain-related code so a cohesive domain design stays loosely coupled to the rest of the system, it can probably support domain-driven design.
7. For a complex application committed to MODEL-DRIVEN DESIGN: bite the bullet, get the necessary experts, and avoid the SMART UI.

## Connects To
- **Ch 3**: MODEL-DRIVEN DESIGN demands tight model-implementation correspondence; that correspondence is impractical unless the domain layer is isolated as this chapter prescribes.
- **Ch 5**: With the domain layer carved out, the next step is expressing the model inside it with ENTITIES, VALUE OBJECTS, and SERVICES.
- **Ch 14**: Infrastructure and UI aren't the only corrupting influences — other teams' models require BOUNDED CONTEXT and ANTICORRUPTION LAYER.
- **Ch 15**: When the domain layer itself grows unwieldy, Distillation separates essential concepts from peripheral detail within it.
- **Fowler's *Patterns of Enterprise Application Architecture***: Source of TRANSACTION SCRIPT and MVC variations for relating layers.
- **GoF patterns**: OBSERVER supplies the indirect upward-communication mechanism the dependency rule requires.
- **Buschmann et al. (POSA)**: The canonical pattern-form treatment of layering Evans builds on.
