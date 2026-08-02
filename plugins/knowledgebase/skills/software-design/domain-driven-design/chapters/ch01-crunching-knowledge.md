# Chapter 1: Crunching Knowledge

## Core Idea
Effective domain models are not gathered from experts and transcribed — they are *crunched* out of a torrent of raw domain information through intense collaboration between developers and domain experts, with early implementation closing the feedback loop. The model, the shared language, and the code must co-evolve from day one.

## Frameworks Introduced
- **KNOWLEDGE CRUNCHING**: The disciplined distillation of a torrent of domain information into a rigorous, useful set of abstract concepts — analogous to financial analysts crunching numbers to find the meaning under the figures.
  - When to use: Any time you must build software for a domain you don't master (which is nearly always). Start on day one and never stop.
  - How: (1) Draw in raw material — domain experts' minds, users of existing systems, legacy-system experience, business documents, "lots and lots of talk." (2) Try one organizing idea after another; reject or transform many candidate models. (3) Walk concrete scenarios with experts against the current model; let awkwardness of expression flag bad models. (4) Feed prototypes and early versions back to experts to change interpretations. (5) Keep it a team activity led by developers — never solitary.
  - Why it works / failure mode: Works because feedback accumulates knowledge in both directions — developers learn business principles, experts learn conceptual rigor. Fails when knowledge trickles one way (waterfall: analysts model in isolation, programmers never learn) or when iteration happens without abstraction (feature-by-feature building that never yields principles, so new features never "unfold as corollaries" of old ones).

- **Ingredients of Effective Modeling** (Evans's five-point list from the PCB project):
  - When to use: As a checklist for whether your modeling process can actually succeed.
  - How: (1) *Bind the model and the implementation* — a crude early prototype forges the link; maintain it through every iteration. (2) *Cultivate a language based on the model* — until anyone can take terms straight out of the model, form sentences consistent with its structure, and be understood without translation. (3) *Develop a knowledge-rich model* — objects with behavior and enforced rules, not a data schema. (4) *Distill the model* — drop concepts that prove non-central; when an unneeded concept is entangled with a needed one, find a new model that separates them. (5) *Brainstorm and experiment* — treat discussions as laboratories of the model; run hundreds of quick spoken/sketched experiments and let the ear judge clarity versus awkwardness.
  - Why it works / failure mode: Creativity of brainstorming, leveraged through a model-based language, disciplined by the implementation feedback loop. Remove any leg — no prototype, no shared language, anemic data-only model — and knowledge stops accumulating.

- **Continuous Learning**: Deliberately growing team knowledge — technical skill, general modeling skill, and serious study of the specific domain — because all projects leak knowledge.
  - When to use: Always; especially when the domain "seems" simple (that's when hidden ignorance breeds false assumptions).
  - How: Acknowledge you never know enough at the start; treat every model discussion as a learning event; build a stable self-educated core team focused on the most critical areas; capture hard-earned knowledge in code and model, not just oral tradition.

- **Knowledge-Rich Design**: Push the model beyond "find the nouns" — capture business activities, rules, and policies as first-class model elements, and refactor the implementation in parallel so the running application actually uses that knowledge.
  - When to use: Whenever an important business rule is buried as an anonymous guard clause or calculation that no expert could read or verify.
  - How: Name the rule as a domain concept (e.g., a *policy*), give it an explicit class/method, make the code intelligible (with guidance) to domain experts, and reconcile inconsistent rules with experts — clarify, flesh out, or place out of scope what software cannot fudge with common sense.

## Key Concepts
- **Domain model**: A selectively simplified, consciously structured form of knowledge about the domain, developed jointly by developers and experts — not a mirror of reality.
- **Knowledge crunching**: Probing a torrent of information for the relevant trickle and distilling it into rigorous abstractions.
- **Feedback loop**: The cycle model → code → expert evaluation → revised model; the mechanism that makes knowledge accumulate rather than trickle away.
- **Distillation**: Dropping concepts that aren't useful or central, and re-modeling to separate essential concepts from entangled non-essential ones.
- **Knowledge-rich model**: A model whose objects have behavior and enforce rules — integral to solving the problem, not just a data schema.
- **Policy**: A domain-side name for the STRATEGY pattern (Gamma et al.), used here to make a business rule an explicit, named concept rather than for rule substitution.
- **Deep model**: The non-obvious model that emerges after months of crunching, discarding or re-perspectiving superficial elements to pierce to the heart of the domain.
- **Knowledge leakage**: Loss of project knowledge through departures, reorganizations, and outsourcing that delivers code without understanding.
- **Shared language (early form)**: Terms taken straight from the model, organized into sentences consistent with its structure, understood without translation (fully developed as UBIQUITOUS LANGUAGE in Chapter 2).

## Mental Models
- **Think of domain modeling as number-crunching for knowledge**: sift reams of detail, combine and recombine, and search for the simple presentation that exposes what actually matters.
- **Use spoken scenarios as a model test-bench**: when you narrate a scenario in model terms, the ear detects a bad model as awkwardness of expression faster than any diagram review.
- **Think of the model as a learning accelerator**: a newcomer who reads it gets a framework to organize new information, guess better about what matters, and talk to experts — minutes instead of months.
- **Treat early models as scaffolding, not investment**: the PCB probe simulation was eventually dropped entirely, yet the knowledge crunching it set in motion — shared language, trained team, feedback loop — was what made all later work effective. A voyage of discovery has to start somewhere.

## Anti-patterns
- **Waterfall knowledge flow**: Experts talk to analysts, analysts abstract and hand off to programmers — no feedback, so knowledge trickles one way and never accumulates; analysts never learn from implementation, programmers never learn the domain.
- **Iteration without abstraction**: Build the described feature, demo it, ask "what next?" — produces working software but never principles, so powerful features never fall out as corollaries of the model.
- **Technical-only modeling**: Good programmers abstracting without expert collaboration produce naive concepts — software that does a basic job but lacks deep connection to how experts think.
- **Letting experts spec the software**: The PCB designers' own software ideas (read a file, sort, annotate, report) would never have produced the leap in productivity they wanted; experts supply domain knowledge, not design.
- **Rules hidden as guard clauses**: An important business rule buried in an application method (the `* 1.1` overbooking check) is unverifiable by experts and unconnectable to the requirement text.
- **"Find the nouns" modeling**: Entities alone miss activities, rules, and policies — the categories of knowledge where real business complexity (and rule inconsistency) lives.

## Code Examples
```java
public int makeBooking(Cargo cargo, Voyage voyage) {
    if (!overbookingPolicy.isAllowed(cargo, voyage)) return -1;
    int confirmation = orderConfirmationSequence.next();
    voyage.addCargo(cargo, confirmation);
    return confirmation;
}

// The new Overbooking Policy class contains this method:
public boolean isAllowed(Cargo cargo, Voyage voyage) {
    return (cargo.size() + voyage.bookedCargoSize()) <=
           (voyage.capacity() * 1.1);
}
```
- **What it demonstrates**: Extracting the hidden overbooking rule from an inline guard clause (`voyage.capacity() * 1.1` inside `makeBooking`) into an explicit, named Overbooking Policy — making a business rule visible, verifiable by experts, and separately evolvable.

## Worked Example
**PCB probe simulation** — Evans, knowing nothing about circuit boards, must build a design tool for PCB engineers.

*Failed start*: asking the experts what the software should do yields file-sort-annotate-report ideas — no productivity leap there.

*Foothold*: their requested reports keep mentioning **nets** — a wire connecting any number of components, carrying a signal to everything attached. First model element.

*Crunching sessions*: using informal object interaction diagrams, developer and experts walk scenarios and correct each other. Terminology collisions get ironed out: "chips" become **component instances** ("ref-des" in one tool is the same thing); a signal arrives not at an instance but at a **pin**; a pin belongs to one instance and one net; every net has a **topology**. Scope narrows to one feature: a *probe simulation* tracing signal propagation to find long paths.

*Key modeling moves*: How does a signal get past the pins? The component "pushes" it through — and rather than model chip internals ("way too complicated"), an expert offers the simplification: a list of pushes from certain pins to others. What matters is signal paths over ~2–3 **hops** (one hop = crossing one net), so a hop count is passed along and incremented by each Net. Pushes turn out to be the same for all instances of a component — so the *component type* owns them. Topology? Not used by probe simulation — dropped from the model for now.

*Binding to implementation*: after a few part-time days, a simple prototype driven by automated tests — no persistence, no UI, dummy data, raw console text — but computing real path lengths with Java objects mirroring the shared model. The concreteness makes the model's meaning clear to experts and turns discussions interactive.

*Epilogue*: months later the engineers have a rich tool exceeding expectations — and the probe simulation itself is eventually dropped as low priority, taking the push/hop model elements with it. The lasting value was the knowledge crunching it ignited: trained crunchers, a shared language, and a closed feedback loop.

## Key Takeaways
1. Never let experts design the software and never model without them: experts supply raw domain knowledge; developers lead the crunching that turns it into abstractions.
2. Prototype early with no infrastructure (no persistence, no UI, automated tests only) so the model-implementation bond forms before the model can drift into fantasy.
3. Walk concrete scenarios aloud in model terms — awkward sentences are failing tests for the model.
4. Distill aggressively: a model is defined as much by the hundreds of facts it excludes (chip internals, topology-for-now) as by what it includes.
5. Make business rules explicit named concepts (e.g., an Overbooking Policy), not anonymous guard clauses — so experts can verify them and the feedback loop stays closed.
6. Expect the deep model to contradict your first model: the shipping project's view shifted from "moving containers place to place" to "transferring responsibility between parties" after months of crunching.
7. Fight knowledge leakage by encoding hard-earned knowledge in the model and code, and by growing a stable, continuously learning core team.

## Connects To
- **Ch 2 (Communication and the Use of Language)**: The model-based language cultivated here becomes the formal UBIQUITOUS LANGUAGE.
- **Ch 3 (Binding Model and Implementation)**: Ingredient #1 — the model/prototype bond — is developed into MODEL-DRIVEN DESIGN.
- **Ch 4 (Isolating the Domain)**: LAYERED ARCHITECTURE would move the overbooking rule out of the application method into a domain object.
- **Ch 8 & 13 (Breakthrough; Refactoring Toward Deeper Insight)**: The shipping project's shift to "transfer of responsibility" previews deep-model breakthroughs via continued crunching.
- **Ch 15 (Distillation)**: Dropping the probe simulation and focusing the core team on critical areas foreshadows CORE DOMAIN distillation.
- **GoF STRATEGY pattern**: Reused as *Policy* — motivated by making a domain concept explicit, not by rule substitution (elaborated in Ch 12).
- **XP / refactoring / continuous learning (Kerievsky 2003)**: Iteration and refactoring keep code extendable, but only abstraction plus expert collaboration accumulates domain knowledge.
