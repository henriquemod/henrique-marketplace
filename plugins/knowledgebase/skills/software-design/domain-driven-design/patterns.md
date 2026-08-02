# Patterns — Domain-Driven Design (Evans)

The book's pattern language, grouped as Evans grouped it. Chapter files carry the full mechanics.

## Foundation (Part I)

### UBIQUITOUS LANGUAGE (Ch 2)
**When to use**: always — it is the precondition for everything else.
**How**: structure a shared language around the domain model; use it in speech, diagrams, docs, and code; treat awkwardness in the language as a model problem and refactor both together.
**Trade-offs**: demands constant discipline; language change means code change.

### MODEL-DRIVEN DESIGN (Ch 3)
**When to use**: whenever the domain is complex enough to justify a model.
**How**: make code literally express the model (classes ↔ concepts); when implementation gets awkward, change the model, not just the code.
**Trade-offs**: requires a paradigm with good tool support (usually objects); rules out analysis models that are thrown over the wall.

### HANDS-ON MODELERS (Ch 3)
**When to use**: any project attempting MODEL-DRIVEN DESIGN.
**How**: everyone who models writes code; everyone who codes touches the model. No architect-throws-diagrams-over-the-wall division.
**Trade-offs**: constrains team structure and role definitions.

## Building blocks (Part II)

### LAYERED ARCHITECTURE (Ch 4)
**When to use**: any nontrivial system, to give domain logic a home.
**How**: partition into UI / Application / Domain / Infrastructure; dependencies point downward; concentrate all domain logic in the domain layer.
**Trade-offs**: indirection cost; SMART UI is legitimately cheaper for simple, short-lived apps — but you cannot migrate gradually out of it.

### ENTITIES (Ch 5)
**When to use**: the object is defined by identity and continuity, not attributes (Customer, Cargo).
**How**: strip to identity-defining attributes; give it an ID scheme; keep it lean, delegating behavior to VALUE OBJECTS it holds.
**Trade-offs**: identity tracking, equality semantics, and life-cycle cost.

### VALUE OBJECTS (Ch 5)
**When to use**: only the attributes matter (Money, Address, Color).
**How**: make immutable, no identity, equality by attributes; share freely; compose into WHOLE VALUES.
**Trade-offs**: copying vs sharing has performance implications; mutability breaks sharing safety.

### SERVICES (Ch 5)
**When to use**: a significant domain operation is not a natural responsibility of any ENTITY or VALUE OBJECT (e.g. funds transfer).
**How**: stateless operation named in the UBIQUITOUS LANGUAGE, arguments and results are domain objects.
**Trade-offs**: overuse drains behavior from objects back into procedural scripts.

### MODULES / PACKAGES (Ch 5)
**When to use**: always — modules are part of the model.
**How**: group by cohesive concept, not technical tier; module names belong to the UBIQUITOUS LANGUAGE; low coupling between, high cohesion within.
**Trade-offs**: refactoring module boundaries is expensive, so they lag insight.

### AGGREGATES (Ch 6)
**When to use**: enforcing invariants over clusters of objects amid concurrent change.
**How**: choose a root ENTITY; outsiders reference only the root; internal objects reachable only by traversal; invariants enforced on every change within the boundary; delete removes everything inside.
**Trade-offs**: too-large aggregates cause contention; too-small ones scatter invariants.

### FACTORIES (Ch 6)
**When to use**: creation of an object/AGGREGATE is complex or exposes internal structure.
**How**: atomic creation that enforces all invariants of the created thing; abstract type where variation exists; also used for reconstitution from storage (no new identity, tolerant of rule violations in stored data).
**Trade-offs**: skip it when construction is simple and public constructors suffice.

### REPOSITORIES (Ch 6)
**When to use**: retrieving pre-existing AGGREGATE roots mid–life cycle.
**How**: emulate an in-memory collection per root type; add/remove and query methods that hide the database; return fully instantiated objects; queries can accept SPECIFICATIONS.
**Trade-offs**: only roots get repositories; leaks of persistence concerns through it destroy the model's isolation.

## Supple design (Part III, Ch 10)

### INTENTION-REVEALING INTERFACES
**How**: name classes and operations for effect and purpose, in the UBIQUITOUS LANGUAGE, so clients never need to read the implementation.

### SIDE-EFFECT-FREE FUNCTIONS
**How**: put as much logic as possible into functions returning results without observable side effects; segregate commands into simple operations that return nothing; consider returning a new VALUE OBJECT instead of mutating.

### ASSERTIONS
**How**: state post-conditions and invariants explicitly (code assertions or tests/docs) so effects of commands are knowable without tracing execution.

### CONCEPTUAL CONTOURS
**How**: decompose along stable lines of the domain itself, found through successive refactoring; when repeated changes keep splitting the same spots, the contours are wrong.

### STANDALONE CLASSES
**How**: drive incidental dependencies to zero so a class can be understood alone; every dependency that remains must earn its conceptual keep.

### CLOSURE OF OPERATIONS
**How**: where fitting, define operations whose return type equals the argument type (like arithmetic: `1 + 1 = 2`), so operations compose without introducing foreign concepts.

### SPECIFICATION (Ch 9–10)
**When to use**: business rules that are predicates — validation, selection/querying, building to order.
**How**: model the rule as its own VALUE OBJECT with `isSatisfiedBy(candidate)`; combine with and/or/not.
**Trade-offs**: querying via SPECIFICATION may need translation to SQL for performance.

## Strategy (Part IV)

### BOUNDED CONTEXT (Ch 14)
**When to use**: always, explicitly — every model has one whether you admit it or not.
**How**: define where each model applies (team, codebase, database schema); keep the model strictly unified inside; don't let outside concerns creep in.

### CONTINUOUS INTEGRATION (Ch 14)
**How**: within one context, merge all code frequently with automated tests and relentless exercise of the UBIQUITOUS LANGUAGE to keep the model unified.

### CONTEXT MAP (Ch 14)
**How**: name each context in play (including other teams' and legacy), map the actual relationships and translation points between them; describe reality first, only then change it.

### Context relationship patterns (Ch 14) — ordered from most to least mutual commitment
- **SHARED KERNEL**: two teams share an agreed model subset; change only in consultation, run both test suites.
- **CUSTOMER/SUPPLIER DEVELOPMENT TEAMS**: downstream needs enter upstream planning like customer requirements, locked in with automated acceptance tests.
- **CONFORMIST**: adopt the upstream model wholesale when the upstream won't cooperate but its model is usable.
- **ANTICORRUPTION LAYER**: isolate your model with a translating facade/adapter layer when the other model would corrupt yours (esp. legacy integration).
- **SEPARATE WAYS**: integrate nothing; duplicate small overlaps when integration costs more than it's worth.
- **OPEN HOST SERVICE**: publish one protocol for all integrators instead of per-client translators.
- **PUBLISHED LANGUAGE**: use/define a documented interchange language (e.g. an industry standard XML) as the medium of translation.

### Distillation patterns (Ch 15)
- **CORE DOMAIN**: identify the model's distinctive, value-carrying heart; put the best people there; buy or generify everything else.
- **GENERIC SUBDOMAINS**: factor out cohesive non-core parts; buy, outsource, or implement minimally.
- **DOMAIN VISION STATEMENT**: ~1 page on why the core matters; write early, revise as you learn.
- **HIGHLIGHTED CORE**: a short distillation document (3–7 pages) or code flags marking core elements.
- **COHESIVE MECHANISMS**: factor "how" (algorithms, e.g. graph math) into a support framework so the domain states "what".
- **SEGREGATED CORE**: refactor the core into its own package, even at cost to supporting-element cohesion.
- **ABSTRACT CORE**: when subdomains interact heavily, distill the deepest abstractions into a separate, stable package most of the model depends on.

### Large-scale structure patterns (Ch 16)
- **EVOLVING ORDER**: impose structure only when it pays; let it evolve with insight rather than freezing an up-front architecture.
- **SYSTEM METAPHOR**: adopt a concrete analogy the whole team shares — only while it fits; discard when it distorts.
- **RESPONSIBILITY LAYERS**: layer the model by broad responsibilities (e.g. Potential → Operations → Decision Support → Policy), lower layers ignorant of upper.
- **KNOWLEDGE LEVEL**: a self-defining object level that configures/constrains the operational level, when users need to change the rules themselves.
- **PLUGGABLE COMPONENT FRAMEWORK**: interoperating implementations plug into an ABSTRACT CORE — only for mature, deeply understood domains.
