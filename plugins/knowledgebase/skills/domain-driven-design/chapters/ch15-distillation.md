# Chapter 15: Distillation

## Core Idea
Not all parts of a large model are equally valuable: distill the model to find the CORE DOMAIN — the part that differentiates the business — make it small and visible, and direct your best people and refactoring effort there while keeping everything else as generic and low-investment as practical.

## Frameworks Introduced

- **CORE DOMAIN**: Boil the model down. Find the CORE DOMAIN and provide a means of easily distinguishing it from the mass of supporting model and code. Bring the most valuable and specialized concepts into sharp relief. Make the CORE small. Apply top talent to it, and justify investment in any other part by how it supports the distilled CORE.
  - When to use: Any large system where the essence of the domain model — the real business asset — risks being obscured by the mass of necessary supporting components.
  - How: (1) Identify the parts distinctive and central to the application's purpose — point-of-view dependent: a currency trading app's elaborate money model is CORE; another app's money model is generic support. (2) Staff it with strong, long-term-committed developers paired with domain experts — don't buy it, don't hand it to short-term contractors. (3) Between two candidate refactorings, pick the one that most affects the CORE. (4) If anything is a trade secret, it's the CORE. (5) Let the identification evolve through iterations.
  - Why it works / failure mode: Value concentrates where the software is distinctive, so effort there compounds into competitive advantage. Fails when talent drains to "interesting" technical problems (resume-driven work) and the mission-critical module rots in inexperienced hands.

- **GENERIC SUBDOMAINS**: Identify cohesive subdomains that are not the motivation for your project. Factor out generic models of these subdomains and place them in separate MODULES. Leave no trace of your specialties in them. Give their continuing development lower priority than the CORE DOMAIN, and avoid assigning your core developers to the tasks.
  - When to use: Parts of the model that are undeniably needed (org charts, accounting, time zones) but would be needed by many businesses and don't distinguish yours.
  - How: Choose among four sourcing options (see table): off-the-shelf, published design or model (Fowler's Analysis Patterns; formalized fields like accounting or physics), outsourced, or in-house — "published model" combines well with either implementation route. Implement only the subset you need, but stay strictly within the generic concept: never let industry-specific elements leak in.
  - Why it works / failure mode: Contrast clarifies — separating the generic makes the CORE's meaning sharper, and generic modules carry a lower training burden and less confidentiality risk. Fails when teams chase full generality or "reusability" a priori, burning top talent on peripheral problems (the classic weeks-on-time-zones trap).

- **DOMAIN VISION STATEMENT**: Write a short description (about one page) of the CORE DOMAIN and the value it will bring — the "value proposition." Ignore those aspects that do not distinguish this domain model from others. Show how the domain model serves and balances diverse interests. Keep it narrow. Write it early and revise it as you gain insight.
  - When to use: At project start before a model exists, when the CORE spans multiple BOUNDED CONTEXTS, or whenever the system's value must be explained without an in-depth study of the model.
  - How: Focus strictly on the domain model's business value (e.g. "represent passenger priorities and airline booking strategies and balance them by flexible policies"); exclude UI, technology stack, performance targets, and security frameworks — important, but not vision-statement material. Use it through all phases to guide resource allocation, modeling choices, and onboarding.

- **HIGHLIGHTED CORE**: Make the CORE DOMAIN effortless to see, with minimal investment and without modifying model or code, via either of two forms: (a) the **distillation document** — write a very brief document (three to seven sparse pages) describing the CORE DOMAIN and the primary interactions among CORE elements; (b) the **flagged CORE** — flag the elements of the CORE DOMAIN within the primary repository of the model, without particularly trying to elucidate its role.
  - When to use: When a VISION STATEMENT is too broad for people to pick out the same CORE elements consistently, and structural code changes aren't practical yet.
  - How: Keep the distillation document absolutely minimalist — central abstractions and interactions only, readable by nontechnical members — so it ages slowly. Flag with whatever the model's primary repository supports: highlighter and page tabs on paper, UML stereotypes, structured code comments/Javadoc. As process tool: any change that would desync the distillation document signals a CORE change — require team consultation and redistribute the document; everything else proceeds with full XP-style autonomy.

- **COHESIVE MECHANISMS**: Partition a conceptually COHESIVE MECHANISM into a separate lightweight framework. Particularly watch for formalisms or well-documented categories of algorithms. Expose the capabilities of the framework with an INTENTION-REVEALING INTERFACE. The domain elements then focus on expressing the problem ("what"), delegating the intricacies of the solution ("how") to the framework.
  - When to use: When computational complexity bloats the model — algorithm-methods swamp the methods that express the problem — and part of the mechanism is itself conceptually coherent (not a catch-all "calculator").
  - How: Prefer recognized formalisms (graph theory, a SPECIFICATION-combinator framework) so the solution rests on studied concepts; keep the mechanism narrowly computational, never mixing in expressive domain model. Versus GENERIC SUBDOMAIN: a subdomain has an expressive model of some aspect of the domain; a MECHANISM represents nothing — "a model proposes; a COHESIVE MECHANISM disposes." Exception: a proprietary algorithm that is itself key value (e.g. a bank's risk-rating algorithms) stays in the CORE.

- **SEGREGATED CORE**: Refactor the model to separate the CORE concepts from supporting players (including ill-defined ones) and strengthen the cohesion of the CORE while reducing its coupling to other code. Factor all generic or supporting elements into other objects and place them into other packages, even if this means refactoring the model in ways that separate highly coupled elements.
  - When to use: A large BOUNDED CONTEXT critical to the system, where the essential model is obscured by a great deal of supporting capability and factoring out every GENERIC SUBDOMAIN isn't worth the trouble.
  - How: (1) Identify a CORE subdomain (the distillation document helps). (2) Move related classes to a new MODULE named for the concept relating them. (3) Sever data and functionality not directly expressing the concept; push it to other packages without perfectionism. (4) Refactor the new CORE MODULE for simpler, more communicative relationships and minimal coupling outward. (5) Repeat until complete. Accept costs: non-CORE relationships may get uglier, other cohesive MODULES may be broken, and the work touches code system-wide — a whole-team decision needing an agile process for repeated course corrections.

- **ABSTRACT CORE**: Identify the most fundamental concepts in the model and factor them into distinct classes, abstract classes, or interfaces. Design this abstract model so that it expresses most of the interaction between significant components. Place this abstract overall model in its own MODULE, while the specialized, detailed implementation classes are left in their own MODULES defined by subdomain.
  - When to use: When heavy interaction between subdomains in separate MODULES forces either many cross-MODULE references (defeating the partitioning) or obscure indirection — slice horizontally rather than vertically.
  - How: Only when polymorphic interfaces correspond to fundamental domain concepts — mechanically moving frequently referenced classes yields a meaningless mess. Specialized classes then reference the ABSTRACT CORE MODULE but not each other. The result should resemble a code-level, rigorous version of the distillation document. This is refactoring to deeper insight and usually requires considerable redesign.

## Key Concepts

- **Distillation**: The process of separating the components of a model to extract the essence — the CORE — and put the rest in supporting roles.
- **Value proposition**: The specific, distinguishing business value the domain model brings, the substance of a DOMAIN VISION STATEMENT.
- **Distillation document**: A minimalist (3–7 page) entry-point document delineating the CORE and its primary interactions — not a complete design document.
- **Flagged CORE**: Marking CORE elements in the model's primary repository (highlighter, UML stereotype, code annotation) so in/out status is effortless to see.
- **Generic doesn't mean reusable**: You must keep a GENERIC SUBDOMAIN strictly generic in concept, yet should not invest in code reusability — build only the part you need.
- **Model reuse**: Reusing a published design or model (often better than code reuse) — "plagiarize... only call it research."
- **Declarative style in the CORE**: When supple design gives the CORE an economical language, client code makes meaningful statements instead of calling obscure functions.
- **Deep model distillation**: Distillation is not only carving parts away; it is also refining the CORE itself through continuous refactoring toward deeper insight.

## Mental Models

- Think of distillation as a gardener pruning a tree: hew away distractions so the main branches — the part that matters most — get the growth; each finer grind of the blade costs more but cuts sharper.
- Think of the CORE/MECHANISM split as "a model proposes; a COHESIVE MECHANISM disposes" — the model states the fact or rule; the mechanism resolves the computation.
- Use "who accumulates domain knowledge?" as the staffing test: long-term developers belong on the CORE where knowledge compounds; contractors belong on GENERIC work where nothing domain-specific is learned.
- Use the CORE as your risk compass: unless the team is proven and the domain familiar, base the first end-to-end system on some part of the CORE DOMAIN, however simple — domain risk is as real as technical risk.

## Anti-patterns

- **Talent drain to the periphery**: The best developers gravitate to infrastructure and neatly definable generic problems (resume material), leaving the mission-critical model to the least experienced — the syndicated loan project shipped an elegant peripheral comment feature while the 'loan' module became a near-fatal tangle.
- **Building generic components a priori, in full generality**: "Flexible enough for anything" before any application iteration exists produces complex, unvalidated code and starves the CORE (the insurance time zone fiasco).
- **Buying the CORE**: Industry model frameworks (SEMATECH CIM, IBM San Francisco) haven't been compelling; the greatest value of custom software comes from total control of the CORE DOMAIN — back off restrictive frameworks there.
- **Industry-specific leakage into generic modules**: Specialties in a GENERIC SUBDOMAIN impede future extension and misplace concepts that belong in the CORE or in specialized subdomains.
- **Pain-driven-only refactoring**: "Wherever it hurts" picks around the edges, treating symptoms while the worst tangles calcify; check whether the root involves the CORE and fix that first.
- **Vision statement as shelf-ware**: A funding-only vision document never read by technical staff guides nothing; the DOMAIN VISION STATEMENT must be used through all phases and revised with insight.

## Reference Tables

Sourcing options for GENERIC SUBDOMAINS:

| Option | Key advantages | Key disadvantages |
|---|---|---|
| Off-the-shelf solution | Less code; maintenance externalized; more mature/battle-tested | Evaluation time; quality uncertain; may be overengineered; awkward integration (possible separate BOUNDED CONTEXT); platform dependencies |
| Published design or model | Mature, many people's insights; instant high-quality documentation | May not fit or may be overengineered for your needs |
| Outsourced implementation | Core team stays on CORE; forces interface-oriented, generic design | Communication cost; ownership-transfer overhead; variable quality (require unit tests; write acceptance tests) |
| In-house implementation | Easy integration; exactly what you need; contractors assignable | Ongoing maintenance/training burden; effort easily underestimated |

Two time zone projects compared:

| | Shipping project | Insurance project |
|---|---|---|
| CORE state when work began | Mature — resources divertible | Undeveloped — neglect compounded |
| Requirements | Known exactly; critical to scheduling | Unknown; chased full generality when tagging local times might have sufficed |
| Staffing | Short-term contractor (adapted BSD Unix tz code) | Long-term developers who should have been absorbing insurance knowledge |
| Cost | Diverted a top programmer | CORE neglected; code never used |

(Both did one thing right: the GENERIC time zone model stayed decoupled from the CORE.)

## Worked Example

Segregating the CORE of a cargo shipping model. A shipping-coordination model mixes Customer, Customer Agreement, Cargo, Handling Step, Location, Transport Schedule, Routing Service, Leg, and Billing. The "bottom line" instinct says pricing and invoices are the essence — but the DOMAIN VISION STATEMENT says "increase visibility of operations and provide tools to fulfill customer requirements faster and more reliably." The users are frontline operators, not sales, so money matters take supporting roles (the existing Billing package stays, recognized as support).

The CORE is cargo handling: delivery per customer requirements. Delivery-centric classes move to a new SEGREGATED CORE package, Delivery. Two model changes emerge during segregation. First, an insight: Customer Agreement now explicitly constrains Handling Step — focusing on correct delivery revealed that agreement constraints are fundamental. Second, a pragmatic cut: Customer Agreement attaches directly to Cargo (bound at booking) instead of navigating through Customer; at delivery time the agreement matters, the Customer barely does — which then lets generic Customer leave the CORE entirely. Leg is arguable: it coheres tightly with Transport Schedule, Routing Service, and Location (all non-CORE), so a minimalist CORE leaves it out — unless most stories you tell involve Legs. Follow-up refactorings repackage the leftovers into one GENERIC SUBDOMAIN and two domain-specific supporting packages. Net result: the most important scenarios read simply and directly, and the CORE is visible in the package structure itself.

## Key Takeaways

1. Identify the CORE DOMAIN explicitly, make it small, and staff it with strong long-term developers paired with domain experts — knowledge must accumulate in the team.
2. Escalate distillation by commitment: DOMAIN VISION STATEMENT and HIGHLIGHTED CORE (documents only), then factor out GENERIC SUBDOMAINS and COHESIVE MECHANISMS, then repackage a SEGREGATED CORE, and at full ambition extract an ABSTRACT CORE.
3. For generic parts, prefer published models and minimal implementations; never chase generality or reusability beyond current need, but never let industry specifics leak in.
4. Separate expressive models (what) from computational mechanisms (how); keep a mechanism in the CORE only when the algorithm itself is proprietary value.
5. Use the distillation document as a change-significance detector: edits that desync it demand team consultation; everything else flows with full developer autonomy.
6. Base the first end-to-end system on part of the CORE — domain modeling risk is as easily underestimated as technical risk.
7. Aim the refactoring budget at the CORE: fix roots involving the CORE first; when free, improve CORE segregation and purify supporting subdomains to be GENERIC.

## Connects To

- **Ch 14**: The CORE typically lives within one BOUNDED CONTEXT; PUBLISHED LANGUAGE is where bought industry models have actually helped; off-the-shelf subdomains may arrive as their own CONTEXT.
- **Ch 16**: Distillation says which parts matter most; large-scale structure says how all parts relate; Ch 17 combines them.
- **Ch 10**: COHESIVE MECHANISMS pay off through INTENTION-REVEALING INTERFACES, ASSERTIONS, and SIDE-EFFECT-FREE FUNCTIONS; supple design lets the CORE reach declarative style.
- **Ch 11**: Published analysis patterns are the prime "published design or model" source for GENERIC SUBDOMAINS.
- **Ch 8 / Ch 13**: The ABSTRACT CORE and deep-model distillation are refactoring toward deeper insight; a breakthrough in the CORE changes a project's trajectory.
- **Ch 5**: Recognizing meaningful MODULES (as in the shipping repackaging) is a modeling activity, not just code organization.
- **XP risk management**: Tackle-riskiest-first only works if the first-cut system exercises the CORE, not an easy peripheral subdomain.
