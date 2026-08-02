# Glossary — Domain-Driven Design (Evans)

Pattern names in CAPITALS, as the book prints them. Chapter references point to the chapter files.

**ABSTRACT CORE** — the most fundamental concepts of the CORE DOMAIN factored into their own package of abstract classes/interfaces, which most of the model depends on (Ch 15)

**AGGREGATE** — a cluster of associated objects treated as a unit for data changes; external references go only to the root, and consistency rules apply within the boundary (Ch 6)

**Analysis pattern** — a group of concepts representing a common construction in business modeling, reusable across domains (Fowler) (Ch 11)

**ANTICORRUPTION LAYER** — an isolating translation layer that lets a client system use another system's functionality in terms of its own model (Ch 14)

**ASSERTION** — a statement of correct program state at some point (postcondition or invariant), independent of how it is achieved (Ch 10)

**BOUNDED CONTEXT** — the delimited applicability of a particular model, making explicit what must be consistent and what can develop independently (Ch 14)

**Command (modifier)** — an operation that intentionally causes a side effect (e.g. sets a variable) (Ch 10)

**CONCEPTUAL CONTOUR** — an underlying consistency of the domain which, reflected in the model, helps the design accommodate change naturally (Ch 10)

**CONFORMIST** — slavishly adhere to an upstream team's model to eliminate translation complexity when the upstream has no motivation to support you (Ch 14)

**CONTEXT MAP** — a representation of the BOUNDED CONTEXTS in a project and the actual relationships between them and their models (Ch 14)

**CONTINUOUS INTEGRATION** — frequent merging and testing of all code and model artifacts within one context to keep the model unified (Ch 14)

**CORE DOMAIN** — the distinctive part of the model, central to the user's goals, that differentiates the application and makes it valuable (Ch 15)

**COHESIVE MECHANISM** — a computationally sophisticated algorithm factored into a separate lightweight framework, leaving the domain model to state *what*, not *how* (Ch 15)

**CUSTOMER/SUPPLIER DEVELOPMENT TEAMS** — an upstream/downstream relationship where the downstream team's needs are planned like a customer's requirements, backed by automated acceptance tests (Ch 14)

**Declarative design** — programming where a precise description of properties actually controls the software; an executable specification (Ch 10)

**Deep model** — an incisive expression of the domain experts' primary concerns, sloughing off superficial aspects and naive interpretations (Ch 8, Ch 9)

**Distillation** — separating components to extract the essence: abstracting key aspects of a model, or partitioning a system to bring the CORE DOMAIN to the fore (Ch 15)

**Domain** — a sphere of knowledge, influence, or activity (Ch 1)

**Domain expert** — a project member whose field is the application's domain, with deep subject knowledge — not just any user (Ch 1)

**Domain layer** — the portion of a LAYERED ARCHITECTURE responsible for domain logic; where the software expression of the model lives (Ch 4)

**DOMAIN VISION STATEMENT** — a short (~1 page) description of the CORE DOMAIN and its value proposition, written early and revised as insight grows (Ch 15)

**ENTITY** — an object defined not by attributes but by a thread of continuity and identity (Ch 5)

**EVOLVING ORDER** — let large-scale structure emerge and change with the application, rather than imposing it up front (Ch 16)

**FACTORY** — a mechanism encapsulating complex creation logic, abstracting the created type from the client (Ch 6)

**Function** — an operation that computes a result without observable side effects; see SIDE-EFFECT-FREE FUNCTION (Ch 10)

**GENERIC SUBDOMAIN** — a cohesive part of the model that is not your project's motivation; candidate for off-the-shelf, outsourced, or minimal in-house solutions (Ch 15)

**HANDS-ON MODELER** — anyone who contributes to the model must also touch the code; modeling and implementation must not be separated roles (Ch 3)

**HIGHLIGHTED CORE** — a lightweight distillation document or flags in the code that mark which elements constitute the CORE DOMAIN (Ch 15)

**Implicit concept** — a concept necessary to understand a model or design but never explicitly mentioned in it (Ch 9)

**INTENTION-REVEALING INTERFACE** — names of classes/methods convey purpose and value to a client developer without requiring them to read the implementation (Ch 10)

**Invariant** — an ASSERTION that must hold true at all times except mid-operation or mid-transaction (Ch 6, Ch 10)

**KNOWLEDGE LEVEL** — a distinct group of objects that describes and constrains how another group of objects (the operational level) may behave (Ch 16)

**Large-scale structure** — high-level concepts or rules that establish a design pattern for a whole system, enabling broad-stroke discussion (Ch 16)

**LAYERED ARCHITECTURE** — isolate the domain layer from UI, application, and infrastructure concerns (Ch 4)

**Life cycle** — the sequence of states an object takes between creation and deletion, possibly migrating across systems and BOUNDED CONTEXTS (Ch 6)

**Model** — a system of abstractions describing selected aspects of a domain, usable to solve problems in that domain (Ch 1)

**MODEL-DRIVEN DESIGN** — software elements correspond closely to model elements; model and implementation are co-developed and stay aligned (Ch 3)

**MODULE (PACKAGE)** — a cohesive named grouping of model elements that tells the story of the system at a larger grain; part of the UBIQUITOUS LANGUAGE (Ch 5)

**OPEN HOST SERVICE** — a public protocol giving all integrators access to a subsystem, extended for new needs rather than per-client translators (Ch 14)

**PLUGGABLE COMPONENT FRAMEWORK** — an ABSTRACT CORE interface through which diverse implementations interoperate; only for mature, deep domains (Ch 16)

**PUBLISHED LANGUAGE** — a well-documented shared language for domain information interchange between systems (Ch 14)

**REPOSITORY** — a mechanism emulating a collection of objects that encapsulates storage, retrieval, and search (Ch 6)

**RESPONSIBILITY LAYERS** — layer the model so each layer has a coherent responsibility and lower layers don't depend on upper ones (e.g. Potential, Operations, Policy) (Ch 16)

**SEGREGATED CORE** — refactor the CORE DOMAIN into its own package, decoupled from supporting elements, even at some cost to cohesion of those elements (Ch 15)

**SEPARATE WAYS** — declare no connection between two contexts when integration costs more than it's worth (Ch 14)

**SERVICE** — an operation offered as a standalone interface in the model, with no encapsulated state (Ch 5)

**SHARED KERNEL** — an explicitly agreed subset of the model shared by two teams, changed only in consultation, with both test suites run (Ch 14)

**Side effect** — any observable state change resulting from an operation, even a deliberate update (Ch 10)

**SIDE-EFFECT-FREE FUNCTION** — put as much logic as possible in functions that return results without observable side effects (Ch 10)

**SMART UI** — the anti-pattern of putting business logic in the user interface; viable for simple projects, fatal for complex ones (Ch 4)

**SPECIFICATION** — a predicate-like VALUE OBJECT that tests whether another object satisfies criteria; serves validation, selection, and building-to-order (Ch 9, Ch 10)

**STANDALONE CLASS** — a class understandable and testable without reference to any others except primitives and basic libraries (Ch 10)

**Stateless** — a design element clients can use without regard to its history; it holds no private state affecting behavior (Ch 5)

**Strategic design** — modeling and design decisions that apply to large parts of the system and must be decided at team level (Ch 14–17)

**Supple design** — a design that puts a deep model's power in the hands of client developers and stays easy to reshape as insight grows (Ch 10)

**UBIQUITOUS LANGUAGE** — a language structured around the domain model, used by all team members in speech, diagrams, and code (Ch 2)

**Unification** — the internal consistency of a model: every term unambiguous, no contradictory rules (Ch 14)

**VALUE OBJECT** — an object describing a characteristic or attribute, with no concept of identity; prefer immutable (Ch 5)

**WHOLE VALUE** — an object modeling a single, complete concept (Ch 9)
