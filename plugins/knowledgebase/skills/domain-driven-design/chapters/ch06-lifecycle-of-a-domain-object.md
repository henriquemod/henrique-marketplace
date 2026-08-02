# Chapter 6: The Life Cycle of a Domain Object

## Core Idea
Objects with long lives — persisted, shared, invariant-bound — need explicit management of their life cycle: AGGREGATES define ownership boundaries that keep invariants enforceable, FACTORIES encapsulate the complexity of creation and reconstitution, and REPOSITORIES encapsulate storage and retrieval. Without these three, life-cycle mechanics swamp the model and derail MODEL-DRIVEN DESIGN.

## Frameworks Introduced

- **AGGREGATES**: Cluster the ENTITIES and VALUE OBJECTS into AGGREGATES and define boundaries around each. Choose one ENTITY to be the root, and control all access to objects inside the boundary through the root. External objects may hold references to the root only; transient references to internals may be passed out for use within a single operation.
  - When to use: whenever a model has complex associations and you must guarantee consistency of changes — especially with concurrent access, persistence, and delete operations where the "where does this object end?" question has no obvious answer.
  - How, the transaction rules:
    1. The root ENTITY has global identity and is ultimately responsible for checking invariants.
    2. ENTITIES inside the boundary have local identity, unique only within the AGGREGATE.
    3. Nothing outside the boundary can hold a reference to anything inside except the root. The root may hand out transient references to internals (never held) and copies of VALUE OBJECTS (safe — a VALUE has no ongoing association with the AGGREGATE).
    4. Only AGGREGATE roots can be obtained directly by database query; everything else is reached by traversal.
    5. Objects within the AGGREGATE can hold references to other AGGREGATE roots.
    6. Delete removes everything inside the boundary at once.
    7. When any change inside the boundary is committed, all invariants of the whole AGGREGATE must be satisfied.
  - Why it works / failure mode: it works because invariants get a defined enforcement scope — tight inside the boundary (checked every transaction), loose across boundaries (eventual, via batch/event processing) — which matches business reality and relieves lock contention. Failure mode: drawing boundaries by data structure instead of by invariants and change frequency, producing giant AGGREGATES that serialize all users or tiny ones that can't protect their rules.

- **FACTORIES**: Shift the responsibility for creating instances of complex objects and AGGREGATES to a separate object, which may itself have no responsibility in the domain model but is still part of the domain design. Provide an interface that encapsulates all complex assembly and does not require the client to reference concrete classes. Create entire AGGREGATES as a piece, enforcing their invariants.
  - When to use: when construction is complicated or exposes internal structure — self-assembly bloats the product; client-side assembly breaches encapsulation and couples the application layer to concrete classes.
  - How:
    - Make each creation method atomic: pass in everything needed in one interaction; the product comes out with all invariants satisfied or not at all (raise an exception or adopt a consistent failure convention).
    - Abstract to the type desired, not the concrete class created (FACTORY METHOD, ABSTRACT FACTORY, BUILDER from Gamma et al. help here).
    - Site the FACTORY where control belongs: a FACTORY METHOD on the AGGREGATE root to add internal elements; a FACTORY METHOD on a closely related spawner (Brokerage Account creating Trade Orders); a standalone FACTORY when no natural host exists — it builds the whole AGGREGATE and hands out the root.
    - Prefer abstract-typed parameters from lower design strata or objects already associated with the product, to avoid a rat's nest of dependencies.
  - Why it works / failure mode: assembly is a different job from the product's runtime job (a car is never assembled and driven at the same time), so separating them keeps both simple. Failure mode: reflexively wrapping everything — when the class is the type, construction is simple, all attributes are client-visible, and no polymorphism is involved, a plain public constructor is better (it must still be atomic and invariant-satisfying).

- **REPOSITORIES**: For each type of object that needs global access, create an object that provides the illusion of an in-memory collection of all objects of that type, accessed through a well-known global interface. Provide add/remove methods that encapsulate the actual data-store insertion/deletion, and query methods that return fully instantiated objects matching criteria. Provide REPOSITORIES only for AGGREGATE roots that actually need direct access.
  - When to use: the middle and end of the life cycle — whenever clients need a starting point for traversal to preexisting persistent objects and raw database access would drag technology into the domain and let developers bypass AGGREGATE boundaries.
  - How:
    - Start with hard-coded queries (find-by-identity, by attribute, by value range, summary counts/sums); graduate to SPECIFICATION-based queries on query-heavy projects (Chapter 9), but still allow specialized hard-coded convenience queries.
    - Abstract the contained type where useful (abstract superclass, interface, or concrete class).
    - Leave transaction control to the client — the REPOSITORY inserts and deletes but does not commit; the client has the unit-of-work context.
    - Delegate reconstitution to a FACTORY where assembly from raw data is complex.
    - Exploit the decoupling: swap persistence strategies, cache, and substitute an in-memory dummy for testing.

## Key Concepts

- **AGGREGATE root**: The single ENTITY in an AGGREGATE that outside objects may reference and that is ultimately responsible for the AGGREGATE's invariants.
- **AGGREGATE boundary**: The line defining what is inside the AGGREGATE — the unit of change, deletion, and invariant enforcement.
- **Local identity**: Identity of a non-root ENTITY that need only be distinguishable within its AGGREGATE (a tire on a specific car), versus the root's global identity (the car's VIN).
- **Invariant**: A consistency rule that must be maintained whenever data changes; enforced at every transaction commit within an AGGREGATE, but only eventually across AGGREGATES.
- **Reconstitution**: Creating an instance from stored data — technically creation, but conceptually the middle of an ENTITY's life cycle: no new identity is assigned, and invariant violations need a repair strategy rather than a simple refusal.
- **Transient reference**: A reference to an AGGREGATE internal handed out by the root for use within a single operation only, never held.
- **SPECIFICATION**: A declarative description of search criteria a client hands to a REPOSITORY, decoupling what is wanted from how it is retrieved (detailed in Chapter 9).
- **ENTITY FACTORY vs. VALUE OBJECT FACTORY**: A VALUE OBJECT FACTORY must receive a full description (product is immutable and final); an ENTITY FACTORY takes just the essentials for a valid AGGREGATE and must handle identity assignment.

## Mental Models

- Think of an AGGREGATE as a contract scope: inside the boundary, invariants hold at every commit; across boundaries, consistency is a promise kept later by events or batches. Draw the boundary where strict rules end and high contention begins.
- Think of a FACTORY as the industrial robot, not the engine: assemblers exist only during creation and are more complex than the product, but the product never carries assembly machinery into its working life.
- Think of a REPOSITORY as an in-memory collection that happens to be backed by a database: clients add, remove, and query in model terms; the SQL, mapping, and caching are the machinery behind the illusion.
- Use "the FACTORY makes new objects; the REPOSITORY finds old objects" to assign responsibility — retrieval is not conceptual creation, even when a new instance is technically built.

## Anti-patterns

- **Per-object locking on invariant-linked objects**: Locking single line items lets two users each satisfy the checks locally while jointly breaking the AGGREGATE invariant — and nobody knows.
- **Client-side assembly of complex objects**: The client must learn internal structure and invariant rules, couples to concrete classes, and (if in the application layer) leaks domain responsibility out of the domain layer.
- **All access by creation or traversal**: A team banned queries entirely and drowned in an endless tangle of associations; search access to AGGREGATE roots is what keeps the web of objects manageable.
- **Free-form database queries from client code**: Developers bypass AGGREGATE roots and encapsulation, domain rules migrate into query code, and ENTITIES decay into data containers.
- **"Find or create"**: A minor convenience that muddles the domain-significant distinction between new and existing objects; a client wanting a VALUE OBJECT should just ask a FACTORY for a new one.
- **Ignoring REPOSITORY implementation as a client developer**: An "all objects" summary query pulled the entire database into memory in production; encapsulation frees client code, not client developers, from understanding performance characteristics.
- **Letting object model and relational schema diverge**: When the database is the object store, multiple overlapping models cost more than a slightly poorer object model; keep mappings transparent and names meticulously aligned via the UBIQUITOUS LANGUAGE.
- **Fighting your framework**: Dressing up an EJB Home as a REPOSITORY breeds trouble — keep the fundamentals of the design, let go of pattern specifics the framework resists.

## Worked Example
Purchase order integrity. A PO has line items, with the invariant: sum of line items must not exceed the PO's approval limit. Initial scheme — lock only the object being edited. George edits line item 001 while Amanda edits another item on the same PO; each transaction looks fine in isolation, both commit, and the stored PO now violates the approval limit. An important business rule is broken and nobody knows. Locking the whole PO fixes that case but gets cumbersome when many people work one large PO. Worse, a price change to a part ("trombone") while Amanda adds items also breaks the invariant — so lock parts too? Now three users editing different POs contend for shared instruments and end in deadlock. The model-driven fix uses business knowledge: parts appear in many POs (high contention), change rarely, and price changes should not necessarily propagate (archived POs must show prices as of fulfillment). So: copy the price into the Line Item, and define the AGGREGATE as PO + line items with the PO as root. The PO–item invariant is now enforced on every commit within one lockable unit; part prices are decoupled, with staleness handled loosely (e.g., a daily queue of outdated-price items for users to update or exempt). Contention drops, and the boundary matches business practice: PO and items are created and deleted together, parts independently.

## Key Takeaways
1. Give every long-lived object cluster an AGGREGATE boundary and one root ENTITY; enforce all internal invariants at every transaction commit, and let cross-AGGREGATE rules be eventually consistent.
2. Query the database only for AGGREGATE roots; reach everything else by traversal from a root, and delete the whole AGGREGATE as a unit.
3. Set boundaries by invariant tightness and change/contention frequency, not by data shape — keep high-contention points loose and strict invariants tight.
4. Use a FACTORY whenever construction is complex or exposes internals; make every creation atomic and invariant-complete, abstracted to the desired type. Use a bare constructor when the class is the type and construction is simple.
5. Reconstitution differs from creation: never assign a new identity, and repair rather than reject invariant violations found in stored data.
6. Give each AGGREGATE root that needs global access a REPOSITORY that acts like an in-memory collection; keep transaction control in the client and delegate complex reassembly to a FACTORY.
7. When a relational database exists to store your objects, keep schema and model closely aligned — sacrifice some object richness and some normalization for transparent mappings, and keep names in the UBIQUITOUS LANGUAGE.

## Connects To
- **Ch 5**: AGGREGATES are built from the ENTITIES and VALUE OBJECTS defined there; identity assignment in FACTORIES continues Chapter 5's ENTITY identity discussion.
- **Ch 9**: SPECIFICATION-based REPOSITORY queries are developed in depth there.
- **Ch 10**: "Well-designed components can be characterized" — understanding a REPOSITORY without reading its guts is a Supple Design theme; layering also guides safe FACTORY parameters.
- **Ch 14**: A database designed for another system means two coexisting models — the BOUNDED CONTEXT and integration patterns handle that.
- **GoF patterns**: FACTORY METHOD, ABSTRACT FACTORY, and BUILDER (Gamma et al. 1995) supply the construction mechanics; Evans supplies their place in the domain design.
- **Fowler, P of EAA (2002)**: QUERY OBJECT and METADATA MAPPING LAYERS are the infrastructure REPOSITORIES encapsulate.
