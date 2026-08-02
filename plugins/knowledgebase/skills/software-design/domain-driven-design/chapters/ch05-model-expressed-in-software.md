# Chapter 5: A Model Expressed in Software

## Core Idea
The model becomes software through a small set of building blocks — constrained associations, ENTITIES, VALUE OBJECTS, SERVICES, and MODULES — and classifying every model element into the right category is what makes the implementation unambiguous, robust, and faithful to the model.

## Frameworks Introduced

- **Constrained Associations**: For every traversable association in the model, there is a mechanism in the software with the same properties — so constrain associations as much as possible.
  - When to use: Whenever a model has many-to-many or bidirectional associations (as early brainstormed models almost always do).
  - How: (1) Impose a traversal direction that reflects the natural bias of the domain (country → president, not president → country); (2) add a qualifier to cut multiplicity (country + date → exactly one president; account + stock symbol → one investment); (3) eliminate associations that are nonessential to the job at hand. Constraining a many-to-many to one direction reduces it to one-to-many — a far easier implementation.
  - Why it works / failure mode: Each constraint embeds a domain rule into the model and makes remaining bidirectional links meaningful. Left unconstrained, general associations become an implementation quagmire and communicate nothing about the relationship.

- **ENTITIES (a.k.a. Reference Objects)**: An object defined primarily by a thread of continuity and identity, not by its attributes.
  - When to use: The user cares *which one* it is — the object must be tracked through state changes, different representations, storage, and distribution, and matched even when attributes differ (or distinguished when attributes match).
  - How: Make identity primary in the class definition. Strip the ENTITY down to intrinsic characteristics — those that identify it or are used to find/match it — and push everything else into associated objects (other ENTITIES or VALUE OBJECTS). Define an identity operation guaranteed to produce a unique result per object: either a naturally unique attribute combination, or an attached ID symbol that is immutable for the object's lifetime and unique within the system (which may span databases, networks, and archives).
  - Why it works / failure mode: Continuity makes behavior predictable across the life cycle; mistaken identity in software means data corruption. Language-level identity (`==` on memory location) is too fragile — it is lost on every database retrieval and network transmission — so identity must be defined by the model.

- **VALUE OBJECTS**: An object that represents a descriptive aspect of the domain with no conceptual identity — cared about only for *what* it is, not *who* or *which*.
  - When to use: The element describes a characteristic of something else (an amount, a color, an address, a name) and interchangeable instances would not matter to the user.
  - How: Give it the meaning of the attributes it conveys plus related functionality. Make the attributes a conceptual whole (street + city + zip = one Address, not three Person fields). Treat it as immutable; change happens by full replacement. Give it no identity. Immutability then lets you copy or share instances freely as a purely technical performance decision.
  - Why it works / failure mode: Skipping identity tracking simplifies design and unlocks optimizations (sharing, copying, denormalization) impossible for ENTITIES. Assigning identity to everything muddles the model, adds tracking cost, and rules those optimizations out.

- **SERVICES**: An operation offered as a standalone interface in the model, without encapsulating state.
  - When to use: An important domain operation is not a natural responsibility of any ENTITY or VALUE OBJECT — typically an activity that coordinates several objects (e.g., funds transfer across two accounts).
  - How: Verify the three characteristics: (1) the operation relates to a domain concept that isn't a natural part of an ENTITY or VALUE OBJECT; (2) the interface is defined in terms of other domain model elements; (3) the operation is stateless. Name it for an activity (verb) from the UBIQUITOUS LANGUAGE; parameters and results are domain objects. Distinguish domain SERVICES (embed business rules — funds transfer) from application SERVICES (no business meaning — export to spreadsheet) and infrastructure SERVICES (purely technical — send e-mail).

- **MODULES (a.k.a. Packages)**: A part of the model that tells the story of the domain at a larger scale; cognitive overload is the primary motivation for modularity.
  - When to use: Always — but treat MODULE choice as a modeling decision, not a filing decision.
  - How: Choose MODULES that contain a cohesive set of concepts and tell the system's story; if that doesn't yield low coupling, change the model to disentangle the concepts or find an overlooked concept that would unite them. Give MODULES names that enter the UBIQUITOUS LANGUAGE ("let's talk about the customer module"). Refactor MODULES along with the model — accept that it's disruptive, or inertia locks in early mistakes.

## Key Concepts

- **Traversal direction**: A one-way constraint on an association reflecting which direction of the relationship the domain actually cares about.
- **Qualifier**: An attribute added to an association that reduces multiplicity (many-to-many → one-to-many or one-to-one) and encodes a domain rule.
- **Identity operation**: A model-defined means of establishing that two objects represent the same conceptual ENTITY, immune to storage and network round-trips.
- **Conceptual whole (WHOLE VALUE)**: The attributes of a VALUE OBJECT should form one complete concept, not loose fields on the owner (Ward Cunningham's pattern).
- **Immutability**: A VALUE OBJECT cannot change except by full replacement; the precondition for safe sharing and reference passing.
- **Statelessness**: A SERVICE holds no state of its own affecting its behavior — any client can use any instance (side effects on global state are allowed).
- **High cohesion / low coupling**: Applied to *concepts*, not just code — a mind can only hold so much (coupling) and incoherent fragments are as hard as undifferentiated soup (cohesion).
- **Modeling paradigm**: The style of thinking a model conforms to (objects, logical rules, workflows); the implementation technology must express it.
- **Mixed paradigms**: Combining, e.g., a rules engine with objects — viable only if one coherent model spans both, held together by the UBIQUITOUS LANGUAGE.

## Mental Models

- **Use the "who's asking?" test for ENTITY vs. VALUE**: the same real-world thing can be either. Address is a VALUE for a mail-order company, an ENTITY for the postal service or electric utility. Identity is not intrinsic — it is a meaning superimposed because it is useful to *this* application's user.
- **Think of a child's markers**: he cares about color and tip sharpness, not which physical marker he holds — markers are VALUES. His drawings on the refrigerator, and he and his sister, have identities — ENTITIES. Forcing him to track which marker made which line is what over-assigning identity does to a system.
- **Use the phone-book test for identity**: Evans was sued over an apartment he'd never seen because name + address matched; an old phone book proved the mistaken identity. Computers aren't that resourceful — mistaken identity means data corruption, so the model must define what "the same thing" means.
- **Think of MODULES as chapters of the story the model tells**: placing classes together tells the next developer to think about them together; MODULE names set the context for conversations with domain experts.

## Anti-patterns

- **Unconstrained many-to-many bidirectional associations**: Simple to draw, a quagmire to implement; both objects become understandable only together, and the association communicates nothing about the relationship's nature.
- **Assigning identity to everything**: Frameworks that give every object a unique ID force tracking overhead, block performance optimizations like FLYWEIGHT sharing, and muddle the model by making all objects look alike.
- **Sharing a mutable VALUE**: Change one person's shared Name object and the other person's name silently changes too. If a VALUE's implementation is mutable, it must not be shared.
- **"Manager" doer objects**: Operations forced into phony objects with no state and no domain meaning — better than corrupting a real model object, but honest SERVICE declarations beat masquerading.
- **Swamping an ENTITY with misfit operations**: Forcing a coordinating operation into an object where it doesn't belong destroys the object's conceptual clarity and tangles it with dependencies on everything it coordinates.
- **Infrastructure-driven packaging**: Tiered frameworks (e.g., J2EE entity bean + session bean in separate packages) shred one conceptual object across tiers, use up all the mind's partitioning capacity, make MODULE refactoring prohibitive, and yield an anemic domain model.
- **Distribution flexibility "just in case"**: Splitting tiers into separate packages for deployment on different servers that never materializes — too great a sacrifice unless it solves an immediate, pressing problem.
- **Bidirectional associations between VALUE OBJECTS**: Meaningless without identity; if your model seems to need one, the object probably has an unrecognized identity — reconsider making it an ENTITY.

## Code Examples

```java
public class BrokerageAccount {
    String accountNumber;
    Customer customer;
    Map investments;
    // Omitting constructors, etc.

    public Customer getCustomer() {
        return customer;
    }
    public Investment getInvestment(String stockSymbol) {
        return (Investment)investments.get(stockSymbol);
    }
}
```
- **What it demonstrates**: A qualified association (account + stock symbol → one investment) implemented as a Map — the constraint discovered in the domain becomes a simpler, rule-enforcing implementation.

## Reference Tables

Partitioning SERVICES into layers (funds-transfer example):

| Layer | Service | Responsibilities |
|---|---|---|
| Application | Funds Transfer App Service | Digests input (e.g., XML request); sends message to domain service for fulfillment; listens for confirmation; decides to send notification via infrastructure service |
| Domain | Funds Transfer Domain Service | Interacts with necessary Account and Ledger objects, making appropriate debits and credits; supplies confirmation of result (transfer allowed or not) |
| Infrastructure | Send Notification Service | Sends e-mails, letters, and other communications as directed by the application |

## Worked Example

**Brokerage account associations.** Start: Brokerage Account has an association to Customer and a one-to-many association to Investments. A straightforward Java implementation holds a `Customer` reference and a `Set` of investments; an equally model-consistent SQL implementation holds only `customerSocialSecurityNumber` and runs queries in `getCustomer()` / `getInvestments()` — both designs reflect the *same model*, because what matters is a traversal mechanism consistent with the association.

Refinement: domain insight reveals that in this business an account holds only one investment per stock. Qualify the account→investment association by stock symbol, reducing multiplicity to one. The object implementation swaps `Set` + `getInvestments()` for `Map` + `getInvestment(stockSymbol)`; the SQL implementation adds `AND STOCK_SYMBOL = ?` to fetch a single row. The qualifier embeds a business rule directly in the model and code, makes the model more precise, and makes both implementations easier to maintain. (Wouldn't hold if lots must be tracked — whatever the actual rules are, discovered constraints belong in model *and* implementation.)

## Key Takeaways

1. Constrain every association: impose traversal direction, qualify to cut multiplicity, or eliminate it — each constraint captures domain knowledge and simplifies implementation.
2. Classify every domain object explicitly as ENTITY or VALUE OBJECT; the test is whether the application's user cares *which one* it is, not what the thing is in the real world.
3. Define ENTITY identity from the model — an immutable, system-wide unique identifier — never rely on language/memory identity, which dies at every persistence or network boundary.
4. Make VALUE OBJECTS immutable and conceptually whole; then copying, sharing, and denormalization become free technical tuning choices.
5. When an important domain operation belongs to no object, declare it a SERVICE — stateless, verb-named from the UBIQUITOUS LANGUAGE, interface in terms of domain objects — instead of distorting an ENTITY or minting a fake "Manager."
6. Choose MODULES that tell the domain's story and name them in the UBIQUITOUS LANGUAGE; keep all code implementing one conceptual object in one MODULE, and resist frameworks that shred objects across technical tiers.
7. Object orientation dominates because teams and tools have mastered it — but MODEL-DRIVEN DESIGN can span paradigms (rules engines, workflows) if one coherent model and a consistent UBIQUITOUS LANGUAGE hold the parts together; be skeptical of adding a paradigm before exhausting the dominant one.

## Connects To

- **Ch 3**: These building blocks are how MODEL-DRIVEN DESIGN's model–implementation bond is achieved at the detail level.
- **Ch 4**: Domain SERVICES vs. application vs. infrastructure SERVICES presupposes the LAYERED ARCHITECTURE; packaging should physically separate the domain layer.
- **Ch 6**: AGGREGATES, FACTORIES, and REPOSITORIES manage the life cycle (creation, persistence, retrieval) of the ENTITIES and VALUES defined here; relational storage of objects is taken up there.
- **Ch 9**: Modeling unconventional concepts (like rules) within the object paradigm before reaching for mixed paradigms.
- **Ch 10**: Declarative design and generated code as the packaging exception; supple design builds on immutable VALUES and side-effect-aware operations.
- **Part IV (Ch 14–16)**: MODULES are the small-scale end of the packaging/decomposition spectrum that BOUNDED CONTEXTS and large-scale structure extend.
- **GoF patterns**: FLYWEIGHT as the sharing optimization for immutable VALUE OBJECTS; SINGLETON as a simple SERVICE access mechanism; FACADE to wrap external services in model terms.
- **Ward Cunningham's WHOLE VALUE**: the conceptual-whole rule for VALUE OBJECT attributes.
