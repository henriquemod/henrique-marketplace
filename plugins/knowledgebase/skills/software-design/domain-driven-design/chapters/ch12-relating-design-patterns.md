# Chapter 12: Relating Design Patterns to the Model

## Core Idea
Some classic technical design patterns (Gamma et al.) double as domain patterns — but only when the pattern expresses a real concept in the domain, not just a code mechanism. To use one this way, read it on two levels at once: as a technical pattern in the code and as a conceptual pattern in the model.

## Frameworks Introduced
- **STRATEGY (A.K.A. POLICY)**: Factor the varying part of a process into a separate "strategy" object in the model. Factor apart a rule and the behavior it governs. Implement the rule or substitutable process following the STRATEGY design pattern; multiple versions of the strategy object represent different ways the process can be done.
  - When to use: A domain process has more than one legitimate way of being done, and describing the options is making the process definition clumsy — behavioral alternatives are obscured because they're mixed into the rest of the behavior.
  - How: (1) Identify the highly variable part of the process and separate it from the stable part. (2) Represent each variant as an explicit strategy object named for the domain policy it embodies. (3) Pass the strategy into the process (often a SERVICE) as a parameter, so the process itself runs the same unconditional way regardless of which policy is installed. (4) Keep the design-pattern implementation wisdom in play — e.g., make STRATEGIES stateless shared objects if object count becomes a problem.
  - Why it works / failure mode: It works because a business policy becomes an explicit, named, testable model element instead of conditionals smeared through every computation — extensible by installing a new policy rather than rewiring internals. It fails when used purely for algorithm substitution with no corresponding business policy or rule: then it's just a technical trick living in the domain layer, adding indirection without adding meaning.

- **COMPOSITE**: Define an abstract type that encompasses all members of the COMPOSITE. Methods that return information are implemented on containers to return aggregated information about their contents; "leaf" nodes implement those methods based on their own values. Clients deal with the abstract type and have no need to distinguish leaves from containers.
  - When to use: An important domain object is composed of parts, made of parts, made of parts — potentially nested to arbitrary depth — AND there is a genuine sense in which the parts are the same kind of thing as the whole, only smaller.
  - How: (1) First verify the fit: is there a true whole–part hierarchy, and an abstraction under which all parts truly are the same conceptual type? If levels are conceptually distinct, don't force it. (2) Define the abstract type covering the whole hierarchy. (3) Implement aggregate-returning operations on containers, value-based ones on leaves. (4) Push past the structural level to the operational level: make every meaningful question answerable at any structural level, transparently reflecting composition. That rigorous symmetry is the key to the pattern's power.
  - Why it works / failure mode: Uniform treatment restores simple, level-independent traversal and behavior where a differentiated hierarchy would duplicate behavior at each level. It fails when the "parts" are only associated objects that are convenient to recurse through — without true conceptual sameness, COMPOSITE muddies the model.

## Key Concepts
- **Domain pattern**: A pattern that says something about the conceptual domain, applying to both the model and the implementation — not just a technical solution to a technical problem.
- **Technical design pattern**: A description of communicating objects and classes solving a general design problem, motivated in purely technical terms (the Design Patterns catalog).
- **Two-level reading**: Viewing a pattern simultaneously as a technical design pattern in the code and a conceptual pattern in the model — the prerequisite for using published patterns in domain-driven design.
- **POLICY**: The domain-side name for STRATEGY, signaling that the substitutable object represents an actual business strategy or rule.
- **Whole–part hierarchy**: A structure where nested parts genuinely are the same conceptual type as the whole — the fitness test for COMPOSITE.
- **Operational symmetry**: The COMPOSITE trait of offering the same behavior at every structural level, so questions asked of small or large parts transparently reflect their makeup.
- **FLYWEIGHT**: A sharing-based implementation option for a limited set of VALUE OBJECTS used many times — purely technical, with no correspondence to the domain model (and unavailable for ENTITIES).

## Mental Models
- Think of a published design pattern as a candidate with a fitness test: before applying it in the domain layer, ask "does this pattern's idea correspond to an actual concept in this domain?" If it only solves a code problem, keep it out of the model.
- Use STRATEGY when a business rule keeps showing up as conditionals inside a process — the conditionals are a disguised policy waiting to be named as an object.
- Think of COMPOSITE's test as "are the parts the same kind of thing as the whole, only smaller?" A route is a movement from one point to another all the way down to a single leg — that sameness is what licenses the pattern.
- Use FLYWEIGHT vs. COMPOSITE as the litmus contrast: FLYWEIGHT changes only how objects are stored/shared (implementation only); COMPOSITE changes what the objects mean (model and implementation) — the essential trait of a domain pattern.

## Anti-patterns
- **Applying a design pattern purely as a code mechanism in the domain layer**: Without a corresponding domain concept, the pattern adds a layer of indirection but no layer of meaning; the model doesn't get clearer, just busier.
- **Conditionals for process variation smeared through a SERVICE**: Fastest-vs-cheapest style decisions appearing in every computation bloat the interface, obscure the governing rule, and make each new criterion a cross-cutting change.
- **Forcing COMPOSITE onto merely associated objects**: Convenient recursion is not a whole–part hierarchy; without an abstraction under which all parts are truly the same type, uniformity is a lie the code tells.
- **Applying a pattern before it's needed**: The route model worked fine without COMPOSITE until segments and door legs appeared. A design pattern should be applied only when it is needed.
- **Assuming every GoF pattern has a domain reading**: FLYWEIGHT demonstrably doesn't; treat "can this be a domain pattern?" as a question to answer per pattern per domain, not a given.

## Worked Example
**Shipment routes made of routes (COMPOSITE).** A cargo route strings together legs: truck to railhead, rail to port, ship (possibly transshipped), ground delivery at the far end. The team's first model — a Route holding an undifferentiated list of Legs — worked: they built Routes from booking requests and processed Legs into operational plans. Then domain experts revealed that a route is really a sequence of five logical segments, planned at different times by different people, and that "door legs" (locally hired trucks, even customer haulage) differ sharply from the elaborately scheduled rail and ship legs. Modeling all those distinctions produced a structurally tolerable but operationally painful design: uniform processing of the operational plan was lost, and any traversal crossed multiple collections of different object types.

The COMPOSITE move: notice that every level — full route, segment, individual leg — is conceptually the same thing, a movement of a container from one point to another. Define Route as an abstract type; a route is made of routes, pieced end to end. The static class diagram now says less about how door legs and segments fit together (assembly is conveyed via instance diagrams and much simpler code), but generating the operational plan is simple again, as is every route-traversing operation. Bonus flexibility — splicing new endings onto routes, arbitrary nesting of detail — comes free, though Evans is careful to note they didn't apply the pattern until the domain actually demanded it.

**Route-finding policies (STRATEGY).** A Routing Service takes a Route Specification and constructs an Itinerary satisfying it, tunable for fastest or cheapest. The naive version scatters fastest-vs-cheapest conditionals through every computation. Extracting the tuning into a Leg Magnitude Policy — a STRATEGY passed as a parameter — lets the service handle all requests one unconditional way: find a sequence of Legs with low total magnitude as computed by the installed policy. The governing rule becomes explicit and statable in domain language: "The Routing Service chooses an Itinerary with a minimum total magnitude of the Legs based on the chosen STRATEGY." New policies (speed/cost balances, bias toward the company's own transports) become installable options rather than internal surgery.

## Key Takeaways
1. Before using any published pattern in the domain layer, run the fitness test: does the pattern correspond to a real concept in the domain, or is it only a technical fix? Only the former belongs in the model.
2. When a process has legitimate alternatives showing up as conditionals, extract each alternative into a named STRATEGY/POLICY object and pass it in — you get an explicit, testable business rule and an unconditional core process.
3. Reserve COMPOSITE for true whole–part hierarchies where parts are the same conceptual type as the whole; its payoff is operational symmetry — the same behavior and the same meaningful questions at every level.
4. When a pattern qualifies as a domain pattern, the full body of implementation experience from Design Patterns still applies (e.g., stateless shared STRATEGIES to cut object count) — you inherit the technical wisdom while adding the layer of domain meaning.
5. Use FLYWEIGHT as your mental counter-example: an implementation option for repeated VALUE OBJECTS with zero model correspondence — proof that not every design pattern can be a domain pattern.
6. Don't apply a pattern speculatively; the route team was "doing just fine without COMPOSITE" until segments and door legs made it necessary.

## Connects To
- **Ch 3 (Binding Model and Implementation)**: The domain-pattern requirement — applying to model and code simultaneously — is MODEL-DRIVEN DESIGN's bind-model-to-implementation principle at the pattern level.
- **Ch 5 (A Model Expressed in Software)**: FLYWEIGHT was introduced there as an implementation option for VALUE OBJECTS; this chapter explains why it stays implementation-only. The Routing Service example builds on SERVICES and SPECIFICATION.
- **Ch 10 (Supple Design)**: STRATEGY here is a direct tool for making POLICY explicit and decoupled, echoing supple design's drive toward explicit, side-effect-free, well-factored operations.
- **Ch 11 (Applying Analysis Patterns)**: The companion move — Ch 11 imports conceptual patterns and gives them implementations; Ch 12 imports implementation patterns and gives them conceptual weight.
- **Ch 14 (Maintaining Model Integrity)**: The Routing Service's leg-evaluating implementation is flagged as a prototype; the same interface returns there with a completely different implementation.
- **GoF Design Patterns (Gamma et al. 1995)**: Source catalog; Evans quotes their own caveat that one person's pattern is another's primitive, and that patterns sit at a specific level of abstraction.
