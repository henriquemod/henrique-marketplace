# Chapter 16: Large-Scale Structure

## Core Idea
When a system grows so large that even well-factored MODULES and BOUNDED CONTEXTS can't convey the big picture, devise a pattern of rules or roles and relationships spanning the entire system — a "large-scale structure" — so anyone can understand each part's place in the whole without knowing its details. Such a structure must be allowed to evolve with deepening insight, never frozen up front.

## Frameworks Introduced

- **EVOLVING ORDER**: Let the conceptual large-scale structure evolve with the application, possibly changing to a completely different type of structure along the way; don't overconstrain detailed design and model decisions that must be made with detailed knowledge.
  - When to use: Any time you consider imposing structure above the MODULE level — and continuously afterward, as the meta-rule governing all other structures in this chapter.
  - How: (1) Start with no structure or a minimal, loose one. (2) When comprehension problems emerge, look for a structure grounded in actual domain experience. (3) Impose it only when costs/benefits favor it and the fit is good — structure is optional, unlike the CONTEXT MAP. (4) Flag exceptions explicitly so developers can assume the structure holds otherwise. (5) When exceptions multiply or the structure forces awkward designs, change or discard it. (6) Keep it minimal: solve only the problems that have emerged. Less is more.
  - Why it works / failure mode: Rules that genuinely fit the domain accelerate design by eliminating options quickly; an up-front architecture imposed before anyone understands the domain becomes a straitjacket — developers dumb down the application to fit it or subvert it entirely.

- **SYSTEM METAPHOR**: When a concrete analogy to the system emerges that captures team imagination and leads thinking in a useful direction, adopt it as a large-scale structure; absorb it into the UBIQUITOUS LANGUAGE, and continually reexamine it for overextension or inaptness, dropping it if it gets in the way.
  - When to use: When a genuinely apt analogy presents itself (rare); loosest of the structures, good early in a project.
  - How: Organize the design around the metaphor so developers make decisions consistent with it; because it's only an analogy, different models can map to it approximately, letting it coordinate work across multiple BOUNDED CONTEXTS. Ward Cunningham's "firewall" example shows both the power (industry-wide shared understanding) and the baggage (barriers that block desirable exchanges, no protection from inside threats).
  - Why it works / failure mode: Gives developers and users a tangible, shared reference point more concrete than the model. Fails when a seductive analogy imports undesirable aspects or simply isn't apt — few projects find truly useful metaphors.

- **RESPONSIBILITY LAYERS**: Look at conceptual dependencies in your model and the varying rates and sources of change of different parts of the domain; if you identify natural strata, cast them as broad abstract responsibilities, then refactor so each domain object, AGGREGATE, and MODULE fits neatly within one layer's responsibility.
  - When to use: Domains with natural stratification — concepts that change at different rates for different reasons, against a stable background.
  - How: Unite layering with responsibility-driven design at large scale. Use the RELAXED LAYERED SYSTEM variant (a layer may access any lower layer). Preserve three characteristics when choosing or reshaping layers: *storytelling* (layers communicate business priorities — a business modeling decision, not a technical one), *conceptual dependency* (upper-layer concepts mean something against lower layers; lower layers stand alone), and *CONCEPTUAL CONTOURS* (layers absorb shearing between parts with different rates of change). Recurring layers across enterprise domains: **Potential** (what can be done — resources, assets, vendor contracts), **Operations** (what is being done — reflect reality, not intention), **Decision Support** (what action should be taken — analysis, planning, may be a separate BOUNDED CONTEXT on a data warehouse), **Policy** (what are the rules and goals — passive constraints, sometimes rules engines), **Commitment** (what have we promised — Policy-like goals that emerge from ongoing operations, prominent in financial services). Keep to four or five layers at most.

- **KNOWLEDGE LEVEL**: Create a distinct set of objects that describe and constrain the structure and behavior of the basic model; keep the two concerns separate as two "levels" — one very concrete, the other reflecting rules and knowledge that a user or superuser can customize.
  - When to use: When roles and relationships among ENTITIES must vary by installation or at runtime — configurable behavior — and neither a fully general model nor a hardcoded one serves users.
  - How: Apply the REFLECTION pattern (base level / meta level) to the domain layer, built of ordinary objects — never the language's reflection tools. Restrict edit access to knowledge-level objects (superuser only); day-to-day users edit operations-level objects constrained by them. Unlike layers, dependencies run in *both* directions between levels. Don't strive for full generality: a specialized set of constraints communicates intent better than a generalized framework, just as a SPECIFICATION beats a general predicate. Use sparingly — a complex KNOWLEDGE LEVEL turns configurators into meta-level programmers, and knowledge-level changes still force migration of existing operations-level objects.

- **PLUGGABLE COMPONENT FRAMEWORK**: Distill an ABSTRACT CORE of interfaces and interactions and create a framework that allows diverse implementations of those interfaces to be freely substituted; allow any application to use the components so long as it operates strictly through the ABSTRACT CORE's interfaces.
  - When to use: Only in a very mature, deep, distilled domain — after multiple specialized applications have already been built; never as a project's first or second large-scale structure.
  - How: Components plug into a central hub (the ABSTRACT CORE within a SHARED KERNEL); interface and hub design is coordinated, component interiors are independent. Multiple BOUNDED CONTEXTS can hide behind component interfaces — good for integrating components from many sources or wrapping legacy software. A PUBLISHED LANGUAGE can serve as the plug-in interface. A technical framework is secondary — needed only for genuine technical problems like distribution; the pattern is conceptual and works inside a single Java program. Downsides: demands great design precision; applications needing a different approach to the CORE DOMAIN are stuck, and refactoring toward deeper insight on the CORE is more or less frozen.

## Key Concepts
- **Large-scale structure**: A language of high-level concepts and/or rules that establishes a design pattern for an entire system, letting you understand each part's role in the whole without detailed knowledge of the part.
- **RELAXED LAYERED SYSTEM**: The layering variant (Buschmann et al.) in which a layer may access any lower layer, not only the one immediately below — the best fit for RESPONSIBILITY LAYERS.
- **REFLECTION**: The architectural pattern of splitting software into a base level carrying operational responsibility and a meta level representing knowledge of the software's structure and behavior; KNOWLEDGE LEVEL is its domain-layer application.
- **ABSTRACT CORE**: The shared high-level abstractions — interfaces and interactions — distilled across the breadth of a system, forming the hub of a PLUGGABLE COMPONENT FRAMEWORK.
- **Naive metaphor**: The XP community's term for using the domain model itself as the metaphor; Evans argues the term should be retired — a mature domain model is anything but naive, and UBIQUITOUS LANGUAGE can fill the METAPHOR practice's role.
- **Conceptual dependency**: The relationship where upper-layer concepts are meaningful only against the backdrop of lower layers, while lower-layer concepts stand alone.
- **Shearing point**: A boundary between parts of the domain that change at different rates or from different sources; good layers accommodate this shearing (an application of CONCEPTUAL CONTOURS).
- **Event mechanism between layers**: Lower-layer objects generate events on state change; higher layers (e.g., Policy) listen and react — communication upward without upward dependencies.
- **Structure vs. artifact**: A large-scale structure is usually not a code artifact and mostly can't be drawn in UML; it is a set of rules superimposed on the design that constrains every MODULE and object.

## Mental Models
- Think of a large-scale structure as the AIDS Memorial Quilt's panel rules: a few simple constraints (3ft × 6ft, durable fabric, one person per panel) let thousands of independent contributors produce 40,000+ panels that assemble into one coherent whole.
- Use the restrictiveness dial: structures range from the very loose SYSTEM METAPHOR to the tightly restrictive PLUGGABLE COMPONENT FRAMEWORK. More restriction buys uniformity and interpretability but costs flexibility — each structural rule must make development *easier*, or it doesn't belong.
- Think of a repeatedly restructured model as a leather jacket being broken in: each sound transformation makes the next one easier, because axes of change get identified and made flexible while stable aspects are simplified — restructuring yields supple design.
- Use the "story test" for layers: the layers should tell the story of the business's priorities (Potential → Operations → Decision Support → Policy). If your structure can't narrate the system, it's just packaging.

## Anti-patterns
- **Up-front imposed architecture**: Freezing structural decisions before anyone understands the domain becomes a straitjacket; developers dumb down the application to fit or subvert the structure entirely, and every change becomes a heroic battle with the architecture team.
- **Design free-for-all**: With no coordinating rules, idiosyncratic styles proliferate, knowledge doesn't transfer between MODULES, specialists silo, CONTINUOUS INTEGRATION breaks down, and the BOUNDED CONTEXT fragments.
- **Comprehensive structure**: Shooting for a structure that covers everything; an ill-fitting structure is worse than none — find the minimal set of rules that solves the problems that actually emerged.
- **Unflagged exceptions**: A structure survives a few exceptions, but only if they're marked so developers can trust the structure elsewhere; numerous silent exceptions mean the structure must change or go.
- **Too many layers**: Beyond four or five, layering stops telling a story and the complexity it was meant to solve returns in a new form.
- **Overgeneralized KNOWLEDGE LEVEL**: Striving for full configurability turns superusers into meta-level programmers and makes system behavior opaque to everyone.
- **Regimenting the structure with frameworks**: Building technical enforcement for the large-scale structure trades away needed flexibility; the structure's chief contribution is conceptual coherence, not mechanism.

## Reference Tables

| Fowler Terminology | POSA Terminology |
|---|---|
| Knowledge Level | Meta Level |
| Operations Level | Base Level |

Recurring RESPONSIBILITY LAYERS for enterprise systems:

| Layer | Question it answers | Notes |
|---|---|---|
| Decision Support | What action should be taken? | Analysis/planning; may be its own BOUNDED CONTEXT (data warehouse) |
| Policy | What are the rules and goals? | Passive constraints; sometimes rules engines; pairs with Decision Support |
| Commitment | What have we promised? | Policy-like goals emerging from operations; prominent in financial services |
| Operations | What is being done? | Reflect reality, not intention; may reference Potential |
| Potential | What can be done? | Resources, fixed assets, vendor contracts; stands alone |

## Worked Example
The cargo shipping team (from Ch 7) has a MODEL-DRIVEN DESIGN and a distilled CORE DOMAIN but can't coordinate how the parts fit together. Steeped in the domain, they notice natural stratification: you can discuss transport schedules without mentioning cargoes, but not tracking without transports. They cast two layers — **Operations** (Cargo, Route Specification, Itinerary: the active-delivery AGGREGATE) and **Capability** (Transit Leg: ships scheduled to run with capacity to sell). Placement decisions are business decisions, not technical ones: Customer goes in Capability because this company cultivates long-term repeat relationships — a parcel service with transient consumers would place it in Operations. The layering forces a change: the Cargo→Customer association can only be traversed downward, so the Cargo REPOSITORY must gain a find-all-Cargoes-for-Customer query to replace the upward association. Weeks later a third stratum emerges: the Router doesn't describe current reality or plans — it helps *change* plans — so a **Decision Support** layer is defined. One discordant element remains: the "is preferred" attribute on Transport Leg is really a policy biasing the Router toward the company's own ships. Refactoring it out as an explicit Route Bias Policy in Decision Support makes Transport Leg purely about capability — the structure pushed the model toward clarity. The payoff shows when hazardous-material routing rules arrive: the natural design (Cargo consulting a HazMat Route Policy Service) would make an Operations object depend on Decision Support, so the team instead has the Router collect applicable policies before searching. Not necessarily the better local design — but consistent, and consistency across the whole system is worth modest trade-offs in detail.

## Key Takeaways
1. Impose a large-scale structure only when one is found that greatly clarifies the system without forcing unnatural constraints — it is optional, unlike a CONTEXT MAP, and an ill-fitting structure is worse than none.
2. Let the structure evolve: start loose (a METAPHOR or a couple of RESPONSIBILITY LAYERS), fearlessly rethink it throughout the project, and be willing to change or discard it when it forces awkward designs.
3. Choose layers by business storytelling, conceptual dependency, and rates of change — it's a business modeling decision, not a technical one.
4. Make the structure part of the UBIQUITOUS LANGUAGE and enforce it by team self-discipline; it lives mostly outside the code, so conversation is its only maintenance mechanism.
5. Accept modest local design trade-offs for global comprehensibility — a consistent, slightly-suboptimal choice beats an optimal idiosyncratic one.
6. Use KNOWLEDGE LEVEL sparingly, exactly where user-configurable rules would otherwise distort the model; keep it specialized, not general.
7. Save PLUGGABLE COMPONENT FRAMEWORK for mature, deeply distilled domains with multiple existing applications — it freezes the ABSTRACT CORE against further refinement.
8. Distill relentlessly: keep the structure itself minimal, and fit GENERIC SUBDOMAINS into it simply (one layer, one component) so there's less to restructure when order evolves.

## Connects To
- **Ch 15 (Distillation)**: Structure complements distillation — CORE DOMAIN focuses attention; large-scale structure explains how supporting elements relate to it, and the ABSTRACT CORE of a component framework is itself a distillation product.
- **Ch 14 (Maintaining Model Integrity)**: Structure usually spans multiple BOUNDED CONTEXTS; PLUGGABLE COMPONENTS use SHARED KERNEL and PUBLISHED LANGUAGE; a Decision Support layer may become its own CONTEXT in a CUSTOMER/SUPPLIER relationship.
- **Ch 10 (Supple Design)**: CONCEPTUAL CONTOURS guide layer boundaries; repeated restructuring yields supple design at system scale.
- **Ch 13 (Refactoring Toward Deeper Insight)**: The only way to find a fitting structure is iterative deepening — the shipping team's Route Bias Policy insight came from refactoring under the structure's pressure.
- **Ch 17 (Bringing the Strategy Together)**: How large-scale structure, distillation, and context mapping combine into one strategic design.
- **Extreme Programming (Beck)**: SYSTEM METAPHOR is one of XP's 12 practices; Evans argues UBIQUITOUS LANGUAGE can fill its role when no apt metaphor exists.
- **Fowler's Analysis Patterns**: KNOWLEDGE LEVEL originates in Fowler's accountability and posting-rules models; it structures a model rather than modeling a domain.
- **POSA (Buschmann et al.)**: RELAXED LAYERED SYSTEM and REFLECTION are the architectural ancestors of RESPONSIBILITY LAYERS and KNOWLEDGE LEVEL.
