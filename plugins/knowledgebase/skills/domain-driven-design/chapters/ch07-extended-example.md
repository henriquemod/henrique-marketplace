# Chapter 7: Using the Language: An Extended Example

## Core Idea
The building block patterns (ENTITIES, VALUE OBJECTS, AGGREGATES, FACTORIES, REPOSITORIES, SERVICES, MODULES) only pay off when combined on a real problem: this chapter walks a cargo shipping system end-to-end, showing how each pattern decision constrains the next and how a well-factored model absorbs design changes and system integrations without redesign.

## Frameworks Introduced
- **ENTITY/VALUE classification procedure**: Take each object in the model in turn and ask: does it have an identity that must be tracked across time and representations, or does it just describe something?
  - When to use: Immediately after a candidate model exists, before designing associations or persistence.
  - How: (1) Start with clear-cut cases (Customer, Cargo are ENTITIES — two identical crates must be distinguishable). (2) For each ENTITY, choose an identity scheme by consulting domain experts — reuse existing business IDs where they exist (customer ID from the sales database), generate tracking IDs where the industry already does (cargo), use attribute combinations when they're guaranteed unique (Handling Event = Cargo ID + completion time + type), fall back to arbitrary internal IDs when no natural key is practical (Location). (3) Objects with no history or continuity — Delivery Specification, Role, timestamps — are VALUE OBJECTS.
  - Why it works / failure mode: Identity decisions drive everything downstream (aggregate boundaries, copying rules, repositories). Failure mode: mechanically labeling everything an ENTITY, or missing "borrowed identity" cases like Delivery History, whose one-to-one bond with Cargo means its identity derives from its owner — a signal it belongs inside that AGGREGATE.
- **AGGREGATE boundary drawing**: Decide which objects live inside which root's boundary before touching persistence or transactions.
  - When to use: After ENTITY/VALUE classification, before selecting REPOSITORIES.
  - How: (1) Objects with independent identity shared by many others (Customer, Location, Carrier Movement) are roots of their own AGGREGATES. (2) For a candidate root like Cargo, ask of each associated object: would anyone need it without going through the root? Delivery History — never accessed except via its Cargo, identity borrowed from Cargo — goes inside. Delivery Specification is a VALUE, so inclusion is free. (3) If an object is queried in its own right apart from the root (Handling Events searched by Carrier Movement), it must be the root of its own AGGREGATE.
  - Why it works / failure mode: Boundaries localize change — later in the chapter every design alternative stays encapsulated inside Cargo's boundary. Failure mode: sweeping in everything that "belongs to" the root, which creates transaction contention (the Handling Event problem below).
- **Requirements-driven REPOSITORY selection**: Only AGGREGATE roots may have REPOSITORIES, and not every root needs one.
  - When to use: After aggregates are drawn.
  - How: Go back to the application-level functions and list what each must look up. Booking needs to select Customers and a destination → Customer Repository, Location Repository. Incident logging needs to find the Carrier Movement and the Cargo → those two Repositories. No requirement yet demands finding Handling Events globally → no Handling Event Repository (until a requirement or design change creates one).
- **Scenario walkthrough as cross-check**: Constantly step through concrete application scenarios to confirm the decisions actually solve the problems.
  - When to use: After every batch of modeling/design decisions.
  - How: Pick a real feature (change cargo destination; repeat business via PROTOTYPE copying), trace it object by object, and check that each pattern decision holds — e.g., copying a Cargo must duplicate everything inside its AGGREGATE boundary (fresh empty Delivery History, copied role Map, new Tracking ID) while merely referencing ENTITIES outside it (the same Customer objects).
- **ANTICORRUPTION LAYER via SERVICES** (preview of Ch 14): When integrating a foreign system built on a different model, insert a translating class rather than letting the other model leak in.
  - When to use: Any direct interaction with an external system (here, the Sales Management System) that was not built with your model.
  - How: (1) Don't name it for the other system ("Sales Management Interface"); name it for its responsibility in your model ("Allocation Checker"). (2) Define a SERVICE per function you need, reabstracted in your own domain terms. (3) Keep any low-level connector class hidden behind the translator, out of the domain design. (4) Pull domain rules that crept into the application layer (the overbooking acceptance rule) into the translator's explicit SERVICE interface.
- **ENTERPRISE SEGMENT** (analysis pattern, Fowler 1996): A set of dimensions that define a way of breaking down a business, modeled as a VALUE OBJECT.
  - When to use: When an integration or feature needs a notion of "type/category of business" that your model lacks — resist passing raw category strings from the other system.
  - How: Introduce Enterprise Segment as a VALUE OBJECT derived per Cargo; let the Allocation Checker translate between Segments and the external system's category names; have the Cargo Repository answer count queries by Segment.

## Key Concepts
- **Handling Event**: A discrete action taken with the Cargo (loading, unloading, customs clearance, claiming) — an ENTITY identified by Cargo ID + completion time + type.
- **Delivery Specification**: A VALUE OBJECT defining the delivery goal (destination, arrival date), following the SPECIFICATION pattern; shareable between Cargoes going to the same place.
- **Delivery History**: What actually happened to a Cargo — an ENTITY whose identity is borrowed from its owning Cargo, and which can ultimately be derived on demand from queries.
- **Carrier Movement**: One trip by one Carrier from one Location to another, identified by a shipping-schedule code.
- **Role**: A VALUE OBJECT qualifying the Customer–Cargo association (shipper, receiver, payer), turning many-to-many into qualified many-to-one.
- **Traversal direction**: A deliberate constraint on associations (Handling Event → Carrier Movement only) that encodes business insight and simplifies implementation.
- **Allocation Checker**: The class implementing translation SERVICES between the domain model and the Sales Management System — an ANTICORRUPTION LAYER conceived as a FACADE.
- **Degrees of freedom within the same model**: Implementation alternatives (collection vs. query, cached vs. remote derivation) that can be swapped without changing the model, because pattern boundaries contain the impact.
- **Application coordinator classes**: Tracking Query, Booking Application, Incident Logging — thin classes that ask questions but never work out domain answers.

## Mental Models
- Think of association direction as domain knowledge, not plumbing: disallowing Carrier Movement → Handling Event traversal states "our business tracks cargo, not ship inventory."
- Use "who would look this up without its owner?" as the aggregate-membership test — a "no" puts the object inside the boundary; a "yes" makes it its own root.
- Think of a bidirectional/circular reference in the model as one thing and its implementation as another: the model keeps the cycle (Cargo ↔ Delivery History ↔ Handling Event); the design chooses collection or query purely on access-frequency and contention trade-offs.
- Use "responsibility follows the rules, not the data" for derivations: the Allocation Checker derives Enterprise Segment because it knows the segmentation rules, even though Cargo holds the data — the same Cargo could be segmented differently for tax purposes.

## Anti-patterns
- **Partitioning MODULES by pattern** (all ENTITIES in one package, all VALUES in another): produces low cohesion and high coupling; the packages tell the story of what the developer was reading, not the story of shipping. Same flaw as any infrastructure-driven packaging scheme.
- **Letting the application layer enforce business rules**: the booking-acceptance rule ("accept if allocation > booked + new cargo size") initially landed in the Booking Application; enforcing rules is domain responsibility, so it moved into the Allocation Checker's interface.
- **Interfacing with a foreign system in its own terms**: naming the integration point after the other system and passing its raw category strings imports a foreign model and corrupts the UBIQUITOUS LANGUAGE.
- **Updating another AGGREGATE inside a high-frequency transaction**: inserting each new Handling Event into Delivery History's collection dragged the Cargo AGGREGATE into every logging transaction, causing contention on an operation that must be quick and simple.
- **Paying for unrequested options**: keeping the "what is on this Carrier Movement?" query capability cheap-by-default is fine, but don't invest in it — it hasn't been requested and may never be.

## Code Examples
```java
public Cargo(String id) {
    trackingID = id;
    deliveryHistory = new DeliveryHistory(this);
    customerRoles = new HashMap();
}
```
- **What it demonstrates**: The AGGREGATE root's constructor atomically creates its internal parts — Cargo and its back-pointing Delivery History are born together, and the Delivery History constructor is used exclusively by its root, keeping the composition encapsulated.

## Worked Example
The cargo shipping system, refined step by step:

1. **Starting model**: Customer (via Roles) — Cargo — Delivery Specification / Delivery History — Handling Events — Carrier Movements — Locations. Three requirements: track handling, book cargo, auto-invoice.
2. **Layering**: Three application coordinators (Tracking Query, Booking Application, Incident Logging) marked off from the domain layer.
3. **Classification**: ENTITIES: Customer (existing company ID), Cargo (generated tracking ID), Handling Event and Carrier Movement (real-world events), Location (arbitrary internal ID), Delivery History (borrowed identity). VALUES: Delivery Specification, Role, timestamps.
4. **Associations**: Customer gets no reference to its Cargoes (query instead); Handling Event → Carrier Movement one-way; the Cargo↔History↔Event cycle implemented first as a simple Java List.
5. **Aggregates**: Cargo's boundary encloses Delivery History and Delivery Specification; Handling Event becomes its own root because it's meaningful apart from the Cargo.
6. **Repositories**: Customer, Location, Carrier Movement, Cargo — driven by booking and logging needs. None for Handling Event, yet.
7. **Scenarios**: Destination change = throw away the VALUE Delivery Specification, set a new one. Repeat business = PROTOTYPE copy that clones everything inside the boundary (new empty History, copied role Map, new Tracking ID) and touches nothing outside it.
8. **The pain point**: Adding a Handling Event requires inserting it into Delivery History's collection, entangling the Cargo AGGREGATE in every logging transaction — contention on the operation that most needs to be fast.
9. **The refactoring**: Replace the collection with a query; add a Handling Event Repository (with targeted queries like "last load/unload"). Delivery History loses all persistent state and can be derived on demand; the Cargo FACTORY simplifies; insertion becomes contention-free. Crucially, every change stayed inside the Cargo AGGREGATE boundary — the model (with its cycle) never changed.
10. **Modules**: Reject pattern-based packaging; partition into domain-story MODULES — Customer, Shipping (operations), Billing — names that feed the UBIQUITOUS LANGUAGE.
11. **Integration**: The allocation-checking feature connects to a foreign Sales Management System through the Allocation Checker (ANTICORRUPTION LAYER exposing SERVICES), with Enterprise Segment introduced as a VALUE OBJECT so the domain, not the sales system's keyword list, defines cargo types. The acceptance rule and segment derivation both migrate from the Booking Application into the Allocation Checker; performance can later be tuned (caching segment derivation locally) entirely behind its interface.

## Key Takeaways
1. Apply the building blocks in sequence — classify ENTITIES/VALUES, constrain associations, draw AGGREGATES, then pick REPOSITORIES from actual application requirements — because each decision feeds the next.
2. Choose identity schemes with domain experts: reuse existing business IDs, natural key combinations, or generated IDs, per object.
3. Keep the model stable and let the design flex: collection vs. query, stored vs. derived Delivery History, cached vs. remote derivation are trade-offs inside pattern boundaries, not model changes.
4. Refactor when transactions fight: an AGGREGATE dragged into someone else's high-frequency transaction is a design smell — replace the coupling collection with a REPOSITORY query.
5. Name MODULES and integration classes for their responsibility in your domain story, never for the pattern used or the foreign system contacted.
6. Push business rules out of application coordinators into domain objects or SERVICES that own the relevant knowledge.
7. Put derivation logic with the object that knows the rules, not the object that holds the data.

## Connects To
- **Ch 4**: LAYERED ARCHITECTURE is applied first to isolate the domain layer from the three application coordinators.
- **Ch 5**: ENTITIES, VALUE OBJECTS, SERVICES, MODULES, and association constraints are exercised here in combination; the pattern-based packaging mistake mirrors Ch 5's infrastructure-driven packaging warning.
- **Ch 6**: AGGREGATES, FACTORIES, and REPOSITORIES supply the chapter's central life-cycle decisions, including the FACTORY METHOD per Handling Event type.
- **Ch 9**: Delivery Specification follows the SPECIFICATION pattern detailed there.
- **Ch 11**: ENTERPRISE SEGMENT shows an analysis pattern (Fowler 1996) being adopted into a model.
- **Ch 14**: The Allocation Checker previews the ANTICORRUPTION LAYER strategy for context boundaries.
- **GoF patterns**: PROTOTYPE (repeat business copying) and FACADE (Allocation Checker's conception) from Gamma et al. 1995.
