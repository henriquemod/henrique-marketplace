# knowledgebase

Book skills for design and software craft. Each skill is one book: core frameworks in `SKILL.md`, plus chapter files, glossary, patterns, and a cheatsheet. Skills live under `skills/<category>/<book>/`; each category folder is declared in the `skills` array of `.claude-plugin/plugin.json`.

Invoke a skill by name (e.g. `/design-of-everyday-things`), or let the agent call one when the description matches. Oracle and every book skill are model-invocable: the agent can run `/oracle` when you ask for a reading path, then load a book skill after you say go (Rule 0). Descriptions stay specific so they do not fire on unrelated work. These skills teach and diagnose; they do not replace project-specific tools, tests, or domain docs.

Don't know which book applies? Ask for `/oracle <what you're trying to do>` (slash or natural language). It routes a goal to at most three books with the exact chapters, names the tensions between them, and says when the library has a gap. It reads the Quick chooser below as its index, so keeping that table honest keeps the routing honest.

## Quick chooser

| Category | Skill | Reach for it when… | Skip it when… |
| --- | --- | --- | --- |
| product-design | [atomic-design](#atomic-design) | Design systems, pattern libraries, component hierarchy (atoms→pages), style guides, design-system workflow and governance | Usability/interaction diagnosis (use Norman), code-level design (use Ousterhout/Fowler), delivery metrics (use Accelerate) |
| product-design | [building-design-systems](#building-design-systems) | Design-system buy-in, ROI, design language, implementation, measurement, maintenance, and UX debt | Component taxonomy (use Frost), interaction usability (use Norman), or screen-level visual polish (use Refactoring UI) |
| product-design | [design-of-everyday-things](#design-of-everyday-things) | Usability, interaction design, human error, discoverability | Pure code structure with no user-facing behavior |
| product-design | [design-systems](#design-systems) | Design language foundations: functional/perceptual patterns, design principles, naming and shared language, pattern-library governance, strict/loose/modular/centralized trade-offs | Component hierarchy mechanics (use Frost's atomic-design), usability diagnosis (use Norman), code-level design (use Ousterhout/Fowler) |
| product-design | [refactoring-ui](#refactoring-ui) | Hands-on visual hierarchy, spacing, typography, color, depth, imagery, and UI polish | Interaction behavior (use Norman), design-system governance (use Kholmatova/Vesselov), or non-visual product decisions |
| software-design | [design-patterns](#design-patterns) | Choosing/naming GoF patterns: object creation, composition, wrapping, undo, notification, interchangeable algorithms, look-alike disambiguation | Refactoring mechanics toward a pattern (use Fowler), module-depth strategy (use Ousterhout), domain modeling (use Evans) |
| software-design | [domain-driven-design](#domain-driven-design) | Domain modeling, ubiquitous language, aggregates/entities/value objects, bounded contexts, strategic design | Data infrastructure (use Kleppmann), refactoring mechanics (use Fowler), UX (use Norman) |
| software-design | [enterprise-application-patterns](#enterprise-application-patterns) | Enterprise layering, domain-logic organization, ORM mapping, web presentation, distribution, concurrency, and session state | Domain discovery (use Evans), safe structural change (use Fowler/Feathers), or distributed data-system internals (use Kleppmann) |
| software-design | [fowler-refactoring](#fowler-refactoring) | Code smells, safe structural edits, smell→fix mechanics | Greenfield architecture, UX critique, or a rewrite you already chose |
| software-design | [philosophy-of-software-design](#philosophy-of-software-design) | Module boundaries, complexity, interfaces, comments/naming strategy | Step-by-step refactoring moves (use Fowler) or product UX (use Norman) |
| software-design | [pragmatic-programmer](#pragmatic-programmer) | Day-to-day craft judgment: DRY, decoupling, debugging, testing, estimating, team practice | Deep module/complexity theory (use Ousterhout) or named refactoring mechanics (use Fowler) |
| software-design | [working-with-legacy-code](#working-with-legacy-code) | Changing untested code safely: seams, characterization tests, dependency breaking, sprout/wrap techniques, and monster methods | Code already protected by tests (use Fowler), greenfield design, or a rewrite you have already justified |
| systems-architecture | [designing-data-intensive-applications](#designing-data-intensive-applications) | Databases, replication, partitioning, transactions, consistency, batch/stream pipelines | Code-level design (use Ousterhout/Fowler), UX (use Norman), or project management (use Brooks) |
| systems-architecture | [release-it](#release-it) | Production stability/capacity: circuit breakers, bulkheads, timeouts, outage diagnosis, SLAs, monitoring, zero-downtime releases | Code-level design (use Ousterhout/Fowler), data-store internals (use Kleppmann), delivery metrics/culture (use Accelerate) |
| people-process | [accelerate](#accelerate) | DevOps metrics, delivery performance, CI/CD adoption, DORA capabilities, transformation strategy | Code-level design (use Ousterhout/Fowler), team sociology without delivery focus (use DeMarco/Lister) |
| people-process | [mythical-man-month](#mythical-man-month) | Scheduling, estimating, team organization, project management, conceptual integrity | Code-level design or refactoring (use Ousterhout/Fowler), UX (use Norman) |
| people-process | [peopleware](#peopleware) | Team jell, hiring, turnover, workspace/flow, schedule pressure, meetings, org change | Scheduling laws and architecture (use Brooks), code-level design (use Ousterhout/Fowler), UX (use Norman) |
| people-process | [shape-up](#shape-up) | Shaping work, appetites, pitches, betting tables, six-week cycles, scopes, hill charts, and scope hammering | Delivery-performance measurement (use Accelerate), conventional backlog planning, or code-level design |
| people-process | [software-engineering-at-google](#software-engineering-at-google) | Long-lived software practices at scale: culture, leadership, code review, testing, deprecation, monorepos, CI/CD, and large changes | Small-project tactics with no scaling pressure, product discovery, or implementation-specific API guidance |
| mental-models | [thinking-in-systems](#thinking-in-systems) | Feedback loops, incentives, system archetypes/traps, leverage points, org and policy dynamics | Code-level design (use Ousterhout/Fowler), data infrastructure (use Kleppmann), UX (use Norman) |
| technical-writing | [simplified-technical-english](#simplified-technical-english) | Writing or reviewing procedures, manuals, runbooks, UI text, or safety instructions in controlled English: approved words, technical nouns/verbs, 20/25-word limits, imperative steps, warnings vs cautions, word count | Prose style or AI-tell cleanup (use writing-clearly-and-concisely / unslop), code comments (use comment-guardrails), PR or issue text (use gh-communication) |

---

## product-design

### atomic-design

**Book:** *Atomic Design* (2016) — Brad Frost  
**Skill:** [skills/product-design/atomic-design](./skills/product-design/atomic-design/SKILL.md)

**About.** Create design systems, not pages. The five-stage methodology (atoms, molecules, organisms, templates, pages) as a non-linear mental model; the style guide ecosystem and pattern library qualities (nested includes, dynamic data, pseudo-patterns, lineage, via Pattern Lab); the atomic workflow (time-and-money pitch, interface inventory, front-end prep chef, lo-fi→browser pipeline); and maintenance (makers/users, governance, the holy grail of library↔production sync, context-agnostic naming).

**Consult when**
- Building or structuring a design system, pattern library, or component hierarchy
- Naming and classifying UI components, or drawing atom/molecule/organism boundaries
- Selling a design system to stakeholders, or running an interface inventory
- Setting up design↔development workflow for UI work, or in-browser iteration
- Governing a live design system: pattern changes, deprecation, evangelism, documentation

**Skip when**
- The problem is usability or interaction behavior, not system structure (use Norman)
- You need code-level design or refactoring mechanics (use Ousterhout/Fowler)
- You need current tooling specifics (2016-era; Pattern Lab examples date, container queries have since shipped — principles transfer)

---

### building-design-systems

**Book:** *Building Design Systems: Unify User Experiences through a Shared Design Language* — Sarrah Vesselov & Taurie Davis

**Skill:** [skills/product-design/building-design-systems](./skills/product-design/building-design-systems/SKILL.md)

**About.** Treat a design system as a product spanning layout, styles, components, regions, content, and usability. Covers stakeholder buy-in and ROI, design language as lexicon plus grammar, interface inventories, incremental implementation, measurement, maintenance, and UX debt.

**Consult when**
- Making the business case for a design system or measuring its return
- Defining a shared design language, principles, guidelines, and contextual rules
- Planning an interface inventory, initial component library, or incremental rollout
- Establishing ownership, maintenance, adoption, and UX-debt practices

**Skip when**
- You need component hierarchy and pattern-library workflow mechanics (use Frost)
- The problem is interaction usability rather than system consistency (use Norman)
- You need screen-level visual hierarchy and polish (use Refactoring UI)

---

### design-of-everyday-things

**Book:** *The Design of Everyday Things* (Revised & Expanded) — Don Norman  
**Skill:** [skills/product-design/design-of-everyday-things](./skills/product-design/design-of-everyday-things/SKILL.md)

**About.** Why people fail with doors, stoves, and software — and why the fault is usually the design. Covers affordances, signifiers, mappings, feedback, conceptual models, gulfs of execution/evaluation, constraints, and human error as a design problem.

**Consult when**
- A UI, flow, or product behavior confuses users (or you)
- You need language for discoverability, feedback, modes, or error recovery
- You are diagnosing slips vs mistakes, or designing forcing functions
- You want a human-centered lens before implementing a feature

**Skip when**
- The question is about code structure, APIs, or refactoring mechanics
- You need visual brand polish without interaction problems
- The topic is outside Norman's interaction model (infra, algorithms, org process)

---

### design-systems

**Book:** *Design Systems: A practical guide to creating design languages for digital products* (2017) — Alla Kholmatova  
**Skill:** [skills/product-design/design-systems](./skills/product-design/design-systems/SKILL.md)

**About.** A design system is patterns *plus* practices. Foundations: purpose → principles → functional/perceptual patterns → shared language (naming, collaborative vocabulary, immersion rituals). Process: the three system parameters (strict↔loose, modular↔integrated, centralized↔distributed, with Airbnb/TED/Atlassian case studies), the business case, purpose-directed inventories for functional and perceptual patterns (specificity scale, content structure, variants, base+increments), and pattern-library practice (organization, documentation, admission criteria, curator vs producer governance).

**Consult when**
- Establishing or diagnosing a design system's foundations: principles, pattern language, shared vocabulary
- Deciding whether to merge, split, or make a variant of similar components (specificity scale, content structure)
- Naming components, or fighting duplicate/fragmented patterns across teams
- Choosing system strictness, modularity, or governance model — and managing the trade-offs
- Making the stakeholder case, planning rollout, or setting pattern-library admission rules

**Skip when**
- You want the atoms→molecules→organisms hierarchy and workflow mechanics (use Frost's atomic-design)
- The problem is usability or interaction behavior, not system language (use Norman)
- You need current tooling specifics (2017-era; Sketch/Craft/Abstract examples date — the frameworks transfer)

---

### refactoring-ui

**Book:** *Refactoring UI* — Adam Wathan & Steve Schoger

**Skill:** [skills/product-design/refactoring-ui](./skills/product-design/refactoring-ui/SKILL.md)

**About.** Practical visual-design decisions for developers: feature-first design, constrained scales, hierarchy, spacing, typography, color, depth, imagery, and finishing details. Turns vague polish work into concrete choices.

**Consult when**
- A UI looks weak, cramped, flat, inconsistent, or visually unclear
- Building reusable scales for spacing, type, color, shadows, and radius
- Improving hierarchy, action emphasis, text alignment, or responsive widths
- Polishing empty states, images, borders, depth, and finishing details

**Skip when**
- The issue is interaction behavior or conceptual models (use Norman)
- You need design-system governance and adoption (use Kholmatova or Vesselov)
- You need product discovery or code architecture

---

## software-design

### design-patterns

**Book:** *Design Patterns: Elements of Reusable Object-Oriented Software* (1994) — Erich Gamma, Richard Helm, Ralph Johnson, John Vlissides  
**Skill:** [skills/software-design/design-patterns](./skills/software-design/design-patterns/SKILL.md)

**About.** The Gang of Four catalog: 23 patterns across creational (Abstract Factory, Builder, Factory Method, Prototype, Singleton), structural (Adapter, Bridge, Composite, Decorator, Facade, Flyweight, Proxy), and behavioral (Chain of Responsibility, Command, Interpreter, Iterator, Mediator, Memento, Observer, State, Strategy, Template Method, Visitor) — plus the two principles (program to an interface; favor composition over inheritance), the causes-of-redesign diagnostic, the Lexi document-editor case study, and the comparisons that separate look-alike patterns.

**Consult when**
- Choosing or naming a pattern for a design problem — or judging whether one is needed at all
- Distinguishing look-alikes: Adapter vs Bridge, Decorator vs Proxy vs Facade, Strategy vs State vs Template Method, Observer vs Mediator
- Building undo/redo, product families, cross-platform layers, tree structures, notification, or interchangeable algorithms
- Reading pattern-heavy code, or documenting a design by the patterns it uses

**Skip when**
- You need the behavior-preserving mechanics to get there (use Fowler) or module-depth strategy (use Ousterhout)
- The domain model, not the object machinery, is the problem (use Evans)
- Language features make the machinery moot — first-class functions, multimethods, and generics change many trade-offs (the book is C++/Smalltalk-era, 1994)

---

### domain-driven-design

**Book:** *Domain-Driven Design: Tackling Complexity in the Heart of Software* — Eric Evans  
**Skill:** [skills/software-design/domain-driven-design](./skills/software-design/domain-driven-design/SKILL.md)

**About.** How to tackle complexity by putting a model of the domain at the heart of the software. Tactical building blocks (ENTITIES, VALUE OBJECTS, SERVICES, AGGREGATES, FACTORIES, REPOSITORIES), the UBIQUITOUS LANGUAGE and MODEL-DRIVEN DESIGN, refactoring toward deeper insight and supple design, and strategic patterns: BOUNDED CONTEXT, CONTEXT MAP, ANTICORRUPTION LAYER, CORE DOMAIN distillation, and large-scale structure.

**Consult when**
- Modeling a complex business domain, or the code no longer matches how experts talk
- Drawing aggregate boundaries, choosing entity vs value object, or placing domain logic
- Multiple teams/models must integrate: context mapping, shared kernels, anticorruption layers
- Deciding where your best design effort goes (core domain vs generic subdomains)

**Skip when**
- The domain is trivial CRUD — Evans himself says the machinery isn't worth it there
- You need data-infrastructure trade-offs (use Kleppmann) or step-by-step refactoring mechanics (use Fowler)
- The problem is user-facing interaction design (use Norman)

---

### enterprise-application-patterns

**Book:** *Patterns of Enterprise Application Architecture* — Martin Fowler

**Skill:** [skills/software-design/enterprise-application-patterns](./skills/software-design/enterprise-application-patterns/SKILL.md)

**About.** A catalog and decision framework for enterprise applications: presentation, domain, and data-source layers; domain-logic organization; object-relational mapping; web presentation; distribution; offline concurrency; session state; and supporting base patterns.

**Consult when**
- Choosing Transaction Script, Domain Model, Table Module, or Service Layer
- Designing persistence with gateways, Active Record, Data Mapper, Unit of Work, or repositories
- Selecting web-controller, view, session-state, or offline-locking patterns
- Crossing process boundaries with Remote Facades and Data Transfer Objects

**Skip when**
- You need to discover domain boundaries and language (use Evans)
- You need behavior-preserving refactoring or seams around untested code (use Fowler or Feathers)
- You need distributed database internals and consistency models (use Kleppmann)

---

### fowler-refactoring

**Book:** *Refactoring: Improving the Design of Existing Code* (2nd ed.) — Martin Fowler (with Kent Beck)  
**Skill:** [skills/software-design/fowler-refactoring](./skills/software-design/fowler-refactoring/SKILL.md)

**About.** How to change internal structure without changing observable behavior. Smells, the two hats, small-step rhythm, and a catalog of 61 refactorings (extract/inline, move, encapsulate, simplify conditionals, reshape APIs, inheritance).

**Consult when**
- You smell duplication, long functions, feature envy, shotgun surgery, etc.
- You need the named move (e.g. Extract Function, Replace Conditional with Polymorphism)
- You are preparing code for a feature and want the change to be cheap
- You need rules for when to refactor vs leave it alone

**Skip when**
- There are no tests and you are not ready to add seams first
- The right answer is a rewrite, not behavior-preserving edits
- You want module-depth / complexity strategy (use Ousterhout) rather than a mechanic
- The problem is UX or product interaction (use Norman)

---

### philosophy-of-software-design

**Book:** *A Philosophy of Software Design* — John Ousterhout  
**Skill:** [skills/software-design/philosophy-of-software-design](./skills/software-design/philosophy-of-software-design/SKILL.md)

**About.** Complexity as the main enemy of software: change amplification, cognitive load, unknown unknowns. Deep vs shallow modules, information hiding, pulling complexity downward, defining errors out of existence, comments that capture design intent, strategic vs tactical programming.

**Consult when**
- APIs or module boundaries feel shallow, leaky, or hard to explain
- You are choosing where complexity should live (interface vs implementation)
- Comments, naming, or "is this obvious?" debates need a sharper rule
- You want a strategic design critique, not a catalog of micro-moves

**Skip when**
- You need a specific refactoring recipe (use Fowler)
- You are judging user-facing interaction design (use Norman)
- The issue is performance tuning without a design question (measure first; this book is secondary)

---

### pragmatic-programmer

**Book:** *The Pragmatic Programmer — Your Journey to Mastery* (20th Anniversary Edition) — David Thomas & Andrew Hunt  
**Skill:** [skills/software-design/pragmatic-programmer](./skills/software-design/pragmatic-programmer/SKILL.md)

**About.** The craft of programming as 100 tips across 53 topics: broken windows, DRY, orthogonality, tracer bullets, design by contract, crash early, decoupling, transformation pipelines, deliberate programming, ruthless testing, requirements as a feedback loop, and pragmatic teams — ending on the moral compass.

**Consult when**
- You want the pragmatic default for an everyday judgment call (duplicate or DRY? prototype or tracer bullet? assert or validate?)
- Debugging, estimating, or naming needs a discipline, not just effort
- You're setting up a project's foundations (version control, testing, automation) or team practices
- You want the tip (by name or number) that captures a principle precisely

**Skip when**
- You need deep module/interface design theory (use Ousterhout)
- You need a specific behavior-preserving refactoring recipe (use Fowler)
- The problem is user-facing interaction design (use Norman)

---

### working-with-legacy-code

**Book:** *Working Effectively with Legacy Code* — Michael C. Feathers

**Skill:** [skills/software-design/working-with-legacy-code](./skills/software-design/working-with-legacy-code/SKILL.md)

**About.** Change code without tests by first creating feedback. Covers seams, dependency breaking, characterization tests, sensing and separation, sprout and wrap techniques, effect sketches, and conservative strategies for large classes and monster methods.

**Consult when**
- You must change untested code safely
- Dependencies prevent a class or method from entering a test harness
- You need characterization tests, seams, or an interception point
- A large class, monster method, or slow build makes every change risky

**Skip when**
- Tests already protect the behavior and you need a named structural move (use Fowler)
- You are designing a greenfield system
- You have already justified and funded a full rewrite

---

## systems-architecture

### designing-data-intensive-applications

**Book:** *Designing Data-Intensive Applications* — Martin Kleppmann  
**Skill:** [skills/systems-architecture/designing-data-intensive-applications](./skills/systems-architecture/designing-data-intensive-applications/SKILL.md)

**About.** The ideas behind reliable, scalable, maintainable data systems: storage engines (LSM vs B-tree), encoding and schema evolution, replication and quorums, partitioning, transaction isolation and write skew, the trouble with distributed systems (clocks, pauses, partial failure), linearizability and consensus, batch and stream processing, and the log-centric dataflow architecture.

**Consult when**
- Choosing or debating databases, brokers, caches, or search infrastructure
- Designing replication, partitioning/sharding, or multi-datacenter topologies
- Diagnosing concurrency anomalies (lost updates, write skew) or picking isolation levels
- Building pipelines: CDC, event sourcing, exactly-once, batch/stream jobs
- Reasoning about distributed-systems failure modes, consistency models, or consensus

**Skip when**
- The question is single-process code structure or refactoring (use Ousterhout/Fowler)
- You need user-facing interaction design (use Norman)
- You need vendor-specific operational detail newer than 2017 (verify against current docs)

---

### release-it

**Book:** *Release It! Design and Deploy Production-Ready Software* (2007) — Michael T. Nygard  
**Skill:** [skills/systems-architecture/release-it](./skills/systems-architecture/release-it/SKILL.md)

**About.** Surviving production, not just passing QA: eleven stability antipatterns (integration points, cascading failures, blocked threads, unbalanced capacities, SLA inversion…) and eight stability patterns (Timeouts, Circuit Breaker, Bulkheads, Steady State, Fail Fast, Handshaking, Test Harness, Decoupling Middleware); capacity as constraint-plus-multiplier math; availability priced by the nine; transparency's four perspectives with an operations database; and zero-downtime releases via expansion → rollout → cleanup. Three anonymized outage post-mortems anchor the patterns.

**Consult when**
- Designing or reviewing anything that calls another system: timeouts, retries, breakers, backpressure
- Diagnosing an outage, hang, or slowdown — thread dumps, blocked threads, connection pools, cascading failure chains
- Capacity planning, load-test design, session/caching strategy, or "hardware is cheap" pushback
- Negotiating SLAs/availability, choosing load balancing or clustering, or defining monitoring/dashboards
- Planning deployments that can't take downtime, or resisting an integration-database proposal

**Skip when**
- The question is code-level structure or refactoring mechanics (use Ousterhout or Fowler)
- You need storage-engine/replication internals (use Kleppmann) or delivery-performance metrics (use Accelerate)
- You need current tooling specifics (2007 examples are JVM-era; principles transfer, tools have moved on)

---

## people-process

### accelerate

**Book:** *Accelerate: The Science of Lean Software and DevOps* — Nicole Forsgren, Jez Humble, Gene Kim  
**Skill:** [skills/people-process/accelerate](./skills/people-process/accelerate/SKILL.md)

**About.** Four years of research on what drives software delivery performance: the four key metrics (lead time, deploy frequency, MTTR, change fail rate), 24 capabilities across continuous delivery, architecture, product/process, Lean management, and culture; Westrum's culture typology; the evidence against CABs and maturity models; burnout and deployment pain; transformational leadership; and the psychometric methods behind it all.

**Consult when**
- Measuring or benchmarking delivery performance, or choosing engineering KPIs
- Making the evidence-based case for CI/CD, trunk-based development, or loose coupling
- Someone proposes a CAB, a maturity model, or "we can't because mainframe/regulated"
- Diagnosing deployment pain, burnout, or culture problems in a delivery organization
- Planning or defending a DevOps/technology transformation to leadership

**Skip when**
- The question is code-level structure or refactoring mechanics (use Ousterhout or Fowler)
- You need team sociology without a delivery-performance angle (use DeMarco/Lister)
- You need post-2017 DORA report specifics (verify against current State of DevOps research)

---

### mythical-man-month

**Book:** *The Mythical Man-Month: Essays on Software Engineering* (1975) — Frederick P. Brooks, Jr.  
**Skill:** [skills/people-process/mythical-man-month](./skills/people-process/mythical-man-month/SKILL.md)

**About.** Why large software projects run late and how to manage them anyway. Brooks's Law, the man-month myth, the 1/3–1/6–1/4–1/4 schedule, conceptual integrity and the architecture/implementation split, the surgical team, the second-system effect, plan-to-throw-one-away, knife-edge milestones, and system-test discipline.

**Consult when**
- Estimating, scheduling, or rescheduling a project — especially a late one
- Someone proposes adding people to recover a slipped schedule
- Organizing teams, splitting architecture from implementation, or defending conceptual integrity
- Setting milestones, status reporting, integration/system-test process, or documentation policy

**Skip when**
- The question is code-level structure or refactoring mechanics (use Ousterhout or Fowler)
- You need user-facing interaction design (use Norman)
- You need era-specific technical detail (PL/I, batch machines) rather than the management laws

---

### peopleware

**Book:** *Peopleware: Productive Projects and Teams* (3rd ed.) — Tom DeMarco & Timothy Lister  
**Skill:** [skills/people-process/peopleware](./skills/people-process/peopleware/SKILL.md)

**About.** The major problems of software work are sociological, not technological. The Coding War Games evidence on workspace and the 10:1 spread, flow and the E-Factor, overtime as fraud (Spanish Theory, undertime), quality as a productivity lever, hiring by portfolio and audition, turnover and human-capital math, jelled teams and the teamicide catalog, big-M Methodology vs self-healing systems, meetings as ceremony, the Satir change model, and constructive disorder.

**Consult when**
- Teams aren't jelling, or a proposal risks teamicide (fragmentation, phony deadlines, differential rewards)
- Debating overtime, schedule pressure, estimates, or a "productivity" tool's claims
- Making the case about office space, noise, interruptions, or remote/focus time
- Hiring, retention, turnover cost, layoffs, or reorganizations
- Running change programs, meeting hygiene, or e-mail/coordination norms

**Skip when**
- You need scheduling laws, conceptual integrity, or architecture/team structure mechanics (use Brooks)
- The question is code-level design or refactoring (use Ousterhout/Fowler)
- You want systems-dynamics modeling of the org rather than management practice (use Meadows)

---

### shape-up

**Book:** *Shape Up: Stop Running in Circles and Ship Work that Matters* — Ryan Singer

**Skill:** [skills/people-process/shape-up](./skills/people-process/shape-up/SKILL.md)

**About.** A fixed-time, variable-scope product-development method. Shape rough, solved, and bounded pitches; bet instead of maintaining a backlog; give small teams whole projects; track unknowns with hill charts; and hammer scope to ship within six-week cycles.

**Consult when**
- Turning a raw idea into a bounded pitch with an explicit appetite
- Replacing estimates and backlogs with bets and fixed cycles
- Helping autonomous teams discover scopes and vertical slices
- Diagnosing stalled work with hill charts or cutting scope without moving the deadline

**Skip when**
- You need delivery-performance metrics and organizational research (use Accelerate)
- Your organization requires a conventional backlog and fixed scope
- The problem is code architecture or implementation detail

---

### software-engineering-at-google

**Book:** *Software Engineering at Google* — Titus Winters, Tom Manshreck & Hyrum Wright

**Skill:** [skills/people-process/software-engineering-at-google](./skills/people-process/software-engineering-at-google/SKILL.md)

**About.** Software engineering as programming integrated over time and scale. Covers team culture, knowledge sharing, leadership, productivity measurement, code review, documentation, testing, deprecation, version control, build systems, static analysis, dependency management, large-scale changes, CI, and delivery.

**Consult when**
- Designing practices for long-lived code or a growing engineering organization
- Improving code review, documentation, testing strategy, or knowledge sharing
- Managing deprecation, dependency upgrades, monorepos, or large-scale changes
- Reasoning about CI/CD, build reproducibility, leadership, or engineering metrics

**Skip when**
- The project is short-lived and has no scaling pressure
- You need product discovery or interaction design
- You need current tool-specific setup instructions rather than durable principles

---

## mental-models

### thinking-in-systems

**Book:** *Thinking in Systems: A Primer* (2008) — Donella H. Meadows  
**Skill:** [skills/mental-models/thinking-in-systems](./skills/mental-models/thinking-in-systems/SKILL.md)

**About.** How structure produces behavior: stocks and flows, balancing and reinforcing feedback loops, delays and oscillation, resilience, self-organization, and hierarchy. The eight system traps (policy resistance, tragedy of the commons, eroding goals, escalation, success to the successful, addiction, rule beating, wrong goals) with their ways out, the twelve leverage points ranked by power, and fifteen guidelines for dancing with systems.

**Consult when**
- A problem keeps coming back despite energetic fixes, or a metric improves while the mission doesn't
- Designing incentives, KPIs, rules, or feedback loops for a team, product, or organization
- Diagnosing oscillations (inventory, hiring, capacity), runaway growth, or quiet decline
- Choosing where to intervene — you want the leverage-point ladder instead of another parameter tweak

**Skip when**
- The question is code-level structure or refactoring mechanics (use Ousterhout or Fowler)
- You need data-infrastructure specifics (use Kleppmann) or user-facing interaction design (use Norman)
- You need quantitative system-dynamics modeling tooling; the book is conceptual (its model equations are indexed, not a modeling course)

---

## technical-writing

### simplified-technical-english

**Book:** *ASD-STE100 Simplified Technical English, Issue 9* (2025) — ASD Simplified Technical English Maintenance Group (STEMG)

**Skill:** [skills/technical-writing/simplified-technical-english](./skills/technical-writing/simplified-technical-english/SKILL.md)

**About.** The controlled-language standard for technical documentation: 53 writing rules in 9 sections plus a controlled dictionary. Three legal word sources (approved words, technical nouns, technical verbs), six verb forms and active voice, 20-word procedural and 25-word descriptive sentences, condition-first imperative steps, notes that only inform, warning/caution anatomy, hyphen and parenthesis rules, a testable word count, and the practices for rebuilding a sentence when a word swap fails. Includes a guide to reading the dictionary and a curated substitution table for software and engineering documents.

**Consult when**
- Writing or reviewing procedures, runbooks, manuals, UI text, or safety instructions that non-native readers or translation pipelines will consume
- Deciding whether a word is allowed, which approved alternative fits, or whether a term qualifies as a technical noun or verb
- Enforcing sentence-length, one-instruction-per-step, active-voice, or vertical-list rules in documentation
- Classifying a sentence as step, note, warning, or caution

**Skip when**
- The text is marketing, narrative, or conversational prose (use writing-clearly-and-concisely or unslop)
- You need code-comment or pull-request conventions (use comment-guardrails or gh-communication)
- You need the full dictionary entry for a specific word; the skill explains how to read it but does not reproduce the 2,149 entries

---

## Adding a book later

Put the new skill in the closest `skills/<category>/` folder. Create a new category only when at least three books would live in it — and add its path to the `skills` array in `.claude-plugin/plugin.json`. Then add one row to **Quick chooser** (under its category, alphabetical within it) and one `###` section under the category heading with the same four fields: book/author, about, consult when, skip when. Keep the chooser scannable; put nuance in the book section. A book that fits two categories goes in the primary one — the chooser rows are the real index.

`/oracle` needs no update: it lists the library from disk and reads the chooser at runtime, so a new book becomes routable the moment its row exists. That row is the only place the routing knowledge lives — don't copy a catalog into the oracle skill.
