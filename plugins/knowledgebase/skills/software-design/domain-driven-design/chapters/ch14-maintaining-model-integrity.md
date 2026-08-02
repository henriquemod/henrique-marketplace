# Chapter 14: Maintaining Model Integrity

## Core Idea
Total unification of the domain model for a large system is not feasible or cost-effective; instead, explicitly decide where each model applies (BOUNDED CONTEXT), map how contexts relate (CONTEXT MAP), and consciously choose a relationship strategy for each boundary rather than letting models bleed into each other.

## Frameworks Introduced

- **BOUNDED CONTEXT**: Explicitly define the context within which a model applies — in terms of team organization, usage within specific parts of the application, and physical manifestations such as code bases and database schemas. Keep the model strictly consistent within these bounds; don't be distracted by issues outside.
  - When to use: Any large project — multiple models are always in play (parallel teams, legacy code, external systems), and combining code based on distinct models produces buggy, unreliable software.
  - How: Identify which artifacts a single model drives (objects, schema, applications) and which teams work in it; declare that scope as the boundary; keep the model unified inside via CONTINUOUS INTEGRATION; treat everything crossing the boundary as requiring explicit translation. Note BOUNDED CONTEXTS are not MODULES: modules organize elements *within* one model; a context delimits the range of applicability of a whole model.
  - Why it works / failure mode: Purity inside the boundary keeps the model potent, and teams outside get freedom instead of a gray zone of "should we share?". Fails when boundaries are implicit — two teams believe they share a model, casually swap objects, and discover divergence only when the system misbehaves (duplicate concepts and false cognates).

- **CONTINUOUS INTEGRATION**: Merge all code and other implementation artifacts frequently, with automated tests to flag fragmentation quickly, while relentlessly exercising the UBIQUITOUS LANGUAGE to hammer out a shared view of the evolving model.
  - When to use: Within any single BOUNDED CONTEXT larger than a two-person task.
  - How: (1) step-by-step reproducible merge/build; (2) automated test suites; (3) a small upper limit on the lifetime of unintegrated changes; (4) constant exercise of the UBIQUITOUS LANGUAGE in model discussions. Operates at two levels: integration of concepts (communication) and integration of implementation (merge/build/test).
  - Why it works / failure mode: Concept integration smooths implementation integration; implementation integration proves the model and exposes splinters early. Fails when applied across context boundaries — it's essential only *within* a context; neighboring contexts don't need the same pace.

- **CONTEXT MAP**: Identify each model in play on the project, define its BOUNDED CONTEXT (including implicit models of non-OO subsystems), name every context, and describe the points of contact and translations between them.
  - When to use: As the mandatory first step of any strategy work — always map the terrain *as it is*, not as it ideally should be.
  - How: Name each context and put the names into the UBIQUITOUS LANGUAGE ("The Transport Network model is changing, so we change the translator for the Booking context"). Outline explicit translation at every contact point. Any form works (diagram, text, discussion) as long as everyone shares it and can place any piece of code in a context. Found a tangled, inconsistent splinter? Put a dragon on the map, finish mapping, fix only outright contradictions — don't reorganize until the map is unambiguous. Never update the map before the change in reality is done.

- **SHARED KERNEL**: Designate some subset of the domain model (plus associated code and database design) that two teams agree to share; it cannot change without consultation between the teams.
  - When to use: Closely related teams where full CONTINUOUS INTEGRATION is too much overhead, but uncoordinated development would duplicate effort and produce parts that don't fit.
  - How: Pick the shared subset (often CORE DOMAIN or GENERIC SUBDOMAINS); integrate the kernel less often than each team's internal CI (e.g., weekly kernel merge for teams integrating daily) and run both teams' test suites at every kernel integration.

- **CUSTOMER/SUPPLIER DEVELOPMENT TEAMS**: When one subsystem feeds another and all dependencies go one way, establish a formal customer/supplier relationship: the downstream team plays the customer role in the upstream team's planning sessions.
  - When to use: Upstream/downstream contexts (e.g., operations feeding analysis), where the teams answer to the same ultimate management or genuinely have those commercial roles.
  - How: (1) Downstream negotiates and budgets tasks in upstream planning so commitments and schedule are explicit; (2) jointly develop automated acceptance tests validating the expected interface, added to the upstream team's CI suite. Changing the tests means changing the interface — which requires talking. The tests free upstream to change without fear and free downstream from constantly monitoring upstream.

- **CONFORMIST**: Eliminate the complexity of translation by slavishly adhering to the model of the upstream team.
  - When to use: Upstream has no motivation to serve you (indifferent management, many small customers, or an off-the-shelf component with a large interface), but the dependency is indispensable and the upstream design quality is tolerable.
  - How: Adopt the upstream model wholesale; restrict yourself to purely additive extensions, no modification of the existing model. You share the supplier's UBIQUITOUS LANGUAGE. If the upstream design is too poor to live in, choose ANTICORRUPTION LAYER instead; if the dependency isn't worth it, go SEPARATE WAYS. Differs from SHARED KERNEL only in process: kernel = tight collaboration; conformist = one-sided following.

- **ANTICORRUPTION LAYER**: Create an isolating layer that provides clients with functionality in terms of their own domain model, talking to the other system through its existing interface and translating in both directions.
  - When to use: Integrating with a legacy or external system whose model would otherwise corrupt your own — especially when the interface is large and the other model is weak or simply different.
  - How: Build it from FACADES (simplified access written strictly in the *other* system's model, living in the other system's context), ADAPTERS (one per SERVICE you define, converting requests), and translators (stateless objects doing the actual conceptual conversion). Expose the layer to your side as SERVICES (occasionally ENTITIES) in *your* model's terms. Can be bidirectional; place communication links pragmatically. Not a messaging mechanism — it translates conceptual objects and actions between models.

- **SEPARATE WAYS**: Declare a BOUNDED CONTEXT to have no connection to the others at all, allowing developers to find simple, specialized solutions within a small scope.
  - When to use: Integration is always expensive and sometimes the benefit is small — when two functional parts don't call each other, share objects, or share data, don't integrate them just because they appear in the same use case.
  - How: Ruthlessly scope requirements; allow only middleware/UI-level composition (links on an intranet page, buttons on a desktop) with no shared logic and minimal-to-zero data transfer. Accept the cost: models developed in isolation are hard to merge later.

- **OPEN HOST SERVICE**: Define a protocol that gives access to your subsystem as a set of SERVICES; open it to all who need to integrate.
  - When to use: Your subsystem is in high demand and writing a custom translator per integration partner is bogging the team down.
  - How: Describe the subsystem's resources as a cohesive set of SERVICES; enhance the shared protocol for new common needs; handle one team's idiosyncratic needs with a one-off translator so the shared protocol stays simple and coherent.

- **PUBLISHED LANGUAGE**: Use a well-documented shared language that can express the necessary domain information as a common medium of communication, translating into and out of it as needed.
  - When to use: Multiparty interchange where adopting either party's internal model is unrealistic or would freeze that model; often layered on OPEN HOST SERVICE.
  - How: Prefer an existing industry standard (e.g., an XML dialect like CML for chemistry); otherwise distill your CORE DOMAIN into an interchange language and document it well enough that independent interpretations stay compatible. Never equate the interchange language with the host's internal model — the language must be stable while the model keeps refactoring.

## Key Concepts
- **Unification**: The internal consistency of a model, such that each term is unambiguous and no rules contradict.
- **Model context**: Whatever set of conditions must apply for the terms of a model to have their specific meaning.
- **Duplicate concepts**: Two model elements (and implementations) representing the same concept, forcing double updates and divergent rules.
- **False cognates**: Two parties use the same term or object believing they mean the same thing when they don't — the more insidious splinter (like Spanish *embarazada* ≠ "embarrassed").
- **Upstream/downstream**: A one-way dependency between subsystems; downstream needs things from upstream, upstream owes downstream nothing by default.
- **Translation layer**: The mechanism at a boundary converting between two models; part of the boundary, not of either context.
- **Dialects of the UBIQUITOUS LANGUAGE**: Each BOUNDED CONTEXT has its own coherent dialect; context names themselves enter the language.
- **System under design**: The software your team is actually building, typically carved into one or two contexts, as distinct from external systems you merely integrate with.

## Mental Models
- Think of a BOUNDED CONTEXT as a **cell membrane**: it defines what is in and out and determines what can pass — the model stays pure inside precisely because the boundary regulates traffic.
- Think of the pattern set as a **spectrum of commitment**: single context + CONTINUOUS INTEGRATION → SHARED KERNEL → CUSTOMER/SUPPLIER → CONFORMIST → ANTICORRUPTION LAYER → SEPARATE WAYS. Slide toward more integration only when you have more control, more cooperation, and a real need for shared features/data.
- Use the **Great Wall test** for isolation strategies: a wall enables regulated commerce while blocking corruption, but building it can bankrupt a dynasty — weigh the cost of defense against pragmatic, measured revisions to your model.
- Think of clashing models as the **blind men and the elephant**: each partial model is right in context; recognizing that you disagree is most of the value. Unifying almost always means creating a *new* model (the "legs" breakthrough), and successful unification hinges on minimalism — dropping the snake's fangs matters more than keeping its every feature.
- Use "**trust, but verify**": comfortable coexistence with a neighboring context comes from automated tests at the boundary interfaces, not from goodwill.

## Anti-patterns
- **Unifying everything under one enterprise model**: coordination overhead, too many legacy replacements at once, models that satisfy no one, and complex options that make the model unusable.
- **Unacknowledged sharing** (the Charge story): two teams reuse one class under different assumptions (billing customers vs. paying vendors); the code combines but the models contradict, producing mystery data and crashes.
- **Treating BOUNDED CONTEXTS as MODULES**: modules separate namespaces within one model and can actually mask accidental fragmentation.
- **Code reuse between BOUNDED CONTEXTS**: a hazard to avoid — integration must go through translation.
- **Naive CUSTOMER/SUPPLIER without shared management**: if upstream has no motivation, promises based on altruism go unfulfilled and downstream plans collapse; be a CONFORMIST, build an ANTICORRUPTION LAYER, or go SEPARATE WAYS instead.
- **Low-level "primitive data" interfaces**: assuming transported data is unambiguous strips away the other model's power to explain and constrain, and quietly imports foreign semantics.
- **Fragmenting a context because the model feels too complex**: model complexity alone is the wrong reason to split; use distillation and large-scale structure (Chapters 15–16) before sacrificing integration.
- **Redrawing the CONTEXT MAP ahead of reality**: the map must reflect true current practice; change the map only after the change is done.

## Code Examples
```java
public Itinerary route(RouteSpecification spec) {
   Booking_TransportNetwork_Translator translator =
      new Booking_TransportNetwork_Translator();
   List constraintLocations = translator.convertConstraints(spec);
   // Get access to the NetworkTraversalService
   List pathNodes = traversalService.findPath(constraintLocations);
   Itinerary result = translator.convert(pathNodes);
   return result;
}
```
- **What it demonstrates**: A Routing Service reduced to pure delegation — a two-way translator plus the other context's Network Traversal Service — keeping both BOUNDED CONTEXTS clean behind a small, testable interface.

## Reference Tables

| Favoring larger BOUNDED CONTEXTS | Favoring smaller BOUNDED CONTEXTS |
|---|---|
| Smoother flow between user tasks under one unified model | Reduced communication overhead between developers |
| One coherent model is easier to understand than two plus mappings | CONTINUOUS INTEGRATION is easier with smaller teams and code bases |
| Translation between models can be difficult, sometimes impossible | Larger contexts demand versatile abstract models and scarce skills |
| Shared language fosters clear team communication | Distinct models cater to special needs and specialized user jargon |

| Relationship | Cooperation needed | Control over other side | Translation cost |
|---|---|---|---|
| Single context (CONTINUOUS INTEGRATION) | Total | Full | None |
| SHARED KERNEL | High (joint ownership of subset) | Shared | Low |
| CUSTOMER/SUPPLIER | Formalized, one-directional | Negotiated | Moderate |
| CONFORMIST | None (you follow) | None | None (you adopt their model) |
| ANTICORRUPTION LAYER | None assumed | None | High (you pay for it) |
| SEPARATE WAYS | None | N/A | Zero (no integration) |

## Worked Example
**Two contexts in the shipping application.** The booking model's Routing Service must answer: given a Route Specification, return an Itinerary satisfying it. Evans initially wanted routing done inside the extended domain model, but the routing team correctly insisted that performant path-finding needed an optimized network representation — voyages as matrix elements. Rather than force one model to serve both purposes, they formed two BOUNDED CONTEXTS: Booking and Transport Network.

Integration then reduced to exactly two one-way translations: (1) Route Specification → list of location codes (origin first, customs clearance in the middle, destination last — the reverse translation would be ambiguous, which is fine because it's never needed); (2) list of Node IDs → Itinerary (use a REPOSITORY to look up Nodes, split them into departure/arrival pairs by operation type code, map each pair to a Leg). A single Booking–TransportNetwork Translator object embodies the map; it's the one object both teams jointly maintain, backed by a collaborative unit-test suite. The Routing Service becomes a thin delegate (code above), its SIDE-EFFECT-FREE interface easy to cover with automated tests feeding specifications in and checking itineraries out. Result: each model stayed clean, the teams worked largely independently, and the boundary was verified rather than trusted.

## Key Takeaways
1. Draw the CONTEXT MAP of the situation *as it is* before changing anything; fix only outright contradictions until every piece of work sits in a named context with explicit relationships.
2. Inside each BOUNDED CONTEXT, enforce CONTINUOUS INTEGRATION — frequent merges, automated tests, and relentless use of the UBIQUITOUS LANGUAGE — to catch splinters (duplicate concepts, false cognates) early.
3. Choose boundary relationships by control and cooperation: SHARED KERNEL or CUSTOMER/SUPPLIER when teams can cooperate; CONFORMIST or ANTICORRUPTION LAYER when they can't; SEPARATE WAYS when integration isn't worth it; OPEN HOST SERVICE + PUBLISHED LANGUAGE when many parties integrate with you.
4. Test the contact points between contexts hardest — boundary tests compensate for translation subtleties and weaker cross-team communication.
5. Roughly one team per BOUNDED CONTEXT: one team can own several contexts, but multiple teams sharing one model is hard.
6. Transformations are incremental game plans, not big bangs: merge SEPARATE WAYS into a SHARED KERNEL one small non-core subdomain at a time; grow a SHARED KERNEL into full CONTINUOUS INTEGRATION by circulating people and merging the CORE DOMAIN fast; phase out legacy iteration by iteration while the ANTICORRUPTION LAYER shrinks and swells.
7. Question splitting a context just because its model is big — distillation (Ch. 15) and large-scale structure (Ch. 16) manage complexity without sacrificing integration.

## Connects To
- **Ch 2 (Communication and the Use of Language)**: each context carries its own dialect of the UBIQUITOUS LANGUAGE, and context names enter the language.
- **Ch 5 (A Model Expressed in Software)**: SERVICES form the interfaces of ANTICORRUPTION LAYERS and OPEN HOST SERVICES; MODULES are contrasted with contexts.
- **Ch 10 (Supple Design)**: INTENTION-REVEALING INTERFACES, SIDE-EFFECT-FREE FUNCTIONS, and ASSERTIONS make context boundaries testable (the Routing Service).
- **Ch 15 (Distillation)**: the SHARED KERNEL is often the CORE DOMAIN or GENERIC SUBDOMAINS; a PUBLISHED LANGUAGE is built from a sharpened CORE DOMAIN.
- **Ch 16 (Large-Scale Structure)**: the alternative to fragmenting a large context into pieces.
- **GoF patterns**: FACADE and ADAPTER (Gamma et al. 1995) are the building blocks of an ANTICORRUPTION LAYER.
- **Extreme Programming**: XP's continuous integration and iteration planning are the machinery behind CONTINUOUS INTEGRATION and CUSTOMER/SUPPLIER TEAMS.
