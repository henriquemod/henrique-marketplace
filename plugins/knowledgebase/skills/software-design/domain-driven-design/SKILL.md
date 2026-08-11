---
name: domain-driven-design
description: "Knowledge base from \"Domain-Driven Design: Tackling Complexity in the Heart of Software\" by Eric Evans. Use when applying Evans's patterns for ubiquitous language, bounded contexts, aggregates, entities, value objects, repositories, context mapping, or strategic design/distillation; studying the book; or referencing its concepts."
disable-model-invocation: true
---

<!-- argument-hint: [topic, pattern name, or chapter number] -->

# Domain-Driven Design — Tackling Complexity in the Heart of Software
**Author**: Eric Evans | **Pages**: ~324 | **Chapters**: 17 + Conclusion | **Generated**: 2026-08-02

## How to Use This Skill

- **Without arguments** — load core frameworks for reference
- **With a topic** — ask about `aggregates`, `bounded context`, or another indexed topic; I find and read the relevant chapter
- **With chapter** — ask for `ch14`; I load that specific chapter
- **Browse** — ask "what chapters do you have?" to see the full index

When you ask about a topic not covered in Core Frameworks below, I will read the relevant chapter file before answering.

---

## Core Frameworks & Mental Models

Evans prints pattern names in CAPITALS; they are terms of art — use them exactly.

### The premise
The heart of software is its ability to solve domain-related problems for its user. Complexity in the heart of software is tackled by **modeling**: a model is not a diagram, it is a system of abstractions — a distilled form of the domain experts' knowledge — and the code must literally express it. When model and code diverge, the model is dead weight and the code degenerates into ad hoc structure.

### UBIQUITOUS LANGUAGE (the load-bearing practice)
Build one language around the model and use it everywhere: conversations with domain experts, diagrams, documents, and the code's class/method names. Speech is the test bench — model out loud, and treat awkward phrasing as a model defect. If developers say "pass the routing service an origin and destination" while experts say "an itinerary satisfies a route specification," you have two languages and therefore a translation tax and a weak model. Change the language ⇒ change the model ⇒ change the code.

### MODEL-DRIVEN DESIGN + HANDS-ON MODELERS
Tie implementation to model: each significant code element corresponds to a model concept. Corollary: no division between modelers and coders — anyone who models writes code ("HANDS-ON MODELERS"); an analysis model thrown over a wall dies in translation. When implementation is awkward, the model — not just the code — is wrong; feedback flows both ways.

### The building blocks (tactical design)
- **LAYERED ARCHITECTURE**: isolate the domain layer from UI, application, and infrastructure, or the model gets smeared into oblivion. (SMART UI — logic in the interface — is a legitimate cheap path only for simple apps that will stay simple; there is no gradual exit from it.)
- **ENTITIES**: defined by identity and continuity (a Customer), not attributes. Keep them lean; identity is expensive.
- **VALUE OBJECTS**: defined by attributes only (Money, Itinerary); immutable, freely shared, no identity bookkeeping. Default to VALUE OBJECT unless identity is truly needed.
- **SERVICES**: significant stateless domain operations that belong to no object (funds transfer). Use sparingly or the model bleeds back into procedures.
- **MODULES**: part of the model — group by domain concept, named in the UBIQUITOUS LANGUAGE, not by technical tier.
- **AGGREGATES**: the consistency tool. One root ENTITY per cluster; outsiders reference only the root; invariants inside the boundary hold at every commit; across boundaries, consistency is eventual. Draw boundaries by invariants and contention, not data shape.
- **FACTORIES**: atomic creation of complex objects/AGGREGATES with invariants enforced; reconstitution from storage assigns no new identity.
- **REPOSITORIES**: an in-memory-collection illusion per AGGREGATE root — the only sanctioned query path; everything else is traversal.

### Refactoring toward deeper insight (the engine of quality)
Design improves by iteration between modeling and code, not up-front analysis. Make **implicit concepts explicit**: listen for missing terms in the language, scrutinize awkward code, contemplate expert contradictions, read the domain literature. Powerful upgrades: **EXPLICIT CONSTRAINTS**, **PROCESSES AS DOMAIN OBJECTS**, and **SPECIFICATION** (a business rule as a predicate object — validation, selection, building-to-order). Periods of steady refinement position you for a **BREAKTHROUGH** — a deep-model insight that reorganizes everything; don't schedule it, and don't refuse it when it arrives.

### Supple design (making the deep model livable)
INTENTION-REVEALING INTERFACES (understandable without reading the implementation) · SIDE-EFFECT-FREE FUNCTIONS (queries compute, commands mutate — never both) · ASSERTIONS (state post-conditions and invariants) · CONCEPTUAL CONTOURS (decompose along the domain's own joints, found by refactoring) · STANDALONE CLASSES (drive incidental dependencies to zero) · CLOSURE OF OPERATIONS (return type = argument type, so operations compose). Declarative style grows out of these.

### Strategic design (multiple teams, big systems)
- **BOUNDED CONTEXT**: every model applies within a boundary — team, codebase, schema. Name the boundary explicitly; inside it, keep the model unified with CONTINUOUS INTEGRATION.
- **CONTEXT MAP**: chart the contexts that actually exist (including legacy) and their real relationships before changing anything.
- **Relationship spectrum** (most → least commitment): SHARED KERNEL → CUSTOMER/SUPPLIER TEAMS → CONFORMIST → ANTICORRUPTION LAYER → SEPARATE WAYS; publish via OPEN HOST SERVICE + PUBLISHED LANGUAGE when many integrate.
- **Distillation**: identify the **CORE DOMAIN** — the model's distinctive, value-carrying heart — and put your best people there. Factor out GENERIC SUBDOMAINS (buy, don't build). Escalate: DOMAIN VISION STATEMENT → HIGHLIGHTED CORE → COHESIVE MECHANISMS → SEGREGATED CORE → ABSTRACT CORE.
- **Large-scale structure**: only when it pays, and only as EVOLVING ORDER — SYSTEM METAPHOR, RESPONSIBILITY LAYERS, KNOWLEDGE LEVEL, PLUGGABLE COMPONENT FRAMEWORK. A premature structure straitjackets the model.

### The three-way trade-off
Strategic design decisions must serve the whole team, be minimal, and be understood by everyone. Decision-making feeds back from implementation; a structure the developers can't apply is worse than none.

---

## Chapter Index

| # | Title | Key Frameworks |
|---|-------|----------------|
| [ch01](chapters/ch01-crunching-knowledge.md) | Crunching Knowledge | knowledge crunching, continuous learning, knowledge-rich design |
| [ch02](chapters/ch02-communication-and-language.md) | Communication and the Use of Language | UBIQUITOUS LANGUAGE, modeling out loud |
| [ch03](chapters/ch03-binding-model-and-implementation.md) | Binding Model and Implementation | MODEL-DRIVEN DESIGN, HANDS-ON MODELERS |
| [ch04](chapters/ch04-isolating-the-domain.md) | Isolating the Domain | LAYERED ARCHITECTURE, SMART UI |
| [ch05](chapters/ch05-model-expressed-in-software.md) | A Model Expressed in Software | ENTITIES, VALUE OBJECTS, SERVICES, MODULES |
| [ch06](chapters/ch06-lifecycle-of-a-domain-object.md) | The Life Cycle of a Domain Object | AGGREGATES, FACTORIES, REPOSITORIES |
| [ch07](chapters/ch07-extended-example.md) | Using the Language: An Extended Example | cargo shipping worked model, ENTERPRISE SEGMENT |
| [ch08](chapters/ch08-breakthrough.md) | Breakthrough | BREAKTHROUGH, deep model |
| [ch09](chapters/ch09-making-implicit-concepts-explicit.md) | Making Implicit Concepts Explicit | EXPLICIT CONSTRAINTS, PROCESSES AS DOMAIN OBJECTS, SPECIFICATION |
| [ch10](chapters/ch10-supple-design.md) | Supple Design | INTENTION-REVEALING INTERFACES, SIDE-EFFECT-FREE FUNCTIONS, ASSERTIONS, CONCEPTUAL CONTOURS, STANDALONE CLASSES, CLOSURE OF OPERATIONS |
| [ch11](chapters/ch11-applying-analysis-patterns.md) | Applying Analysis Patterns | analysis patterns, Account/Entry, Posting Rules |
| [ch12](chapters/ch12-relating-design-patterns.md) | Relating Design Patterns to the Model | STRATEGY, COMPOSITE as domain patterns |
| [ch13](chapters/ch13-refactoring-toward-deeper-insight.md) | Refactoring Toward Deeper Insight | initiation, exploration teams, timing |
| [ch14](chapters/ch14-maintaining-model-integrity.md) | Maintaining Model Integrity | BOUNDED CONTEXT, CONTEXT MAP, SHARED KERNEL, CUSTOMER/SUPPLIER, CONFORMIST, ANTICORRUPTION LAYER, SEPARATE WAYS, OPEN HOST SERVICE, PUBLISHED LANGUAGE |
| [ch15](chapters/ch15-distillation.md) | Distillation | CORE DOMAIN, GENERIC SUBDOMAINS, DOMAIN VISION STATEMENT, HIGHLIGHTED CORE, COHESIVE MECHANISMS, SEGREGATED CORE, ABSTRACT CORE |
| [ch16](chapters/ch16-large-scale-structure.md) | Large-Scale Structure | EVOLVING ORDER, SYSTEM METAPHOR, RESPONSIBILITY LAYERS, KNOWLEDGE LEVEL, PLUGGABLE COMPONENT FRAMEWORK |
| [ch17](chapters/ch17-bringing-the-strategy-together.md) | Bringing the Strategy Together | combining structures & contexts, assessment first, six essentials |

## Topic Index

- **AGGREGATE / aggregate root / invariants** → ch06, ch07
- **Analysis patterns (Account, Entry, Posting Rule)** → ch11
- **ANTICORRUPTION LAYER** → ch14, ch07
- **ASSERTIONS** → ch10
- **BOUNDED CONTEXT** → ch14, ch17
- **BREAKTHROUGH / deep model** → ch08, ch13
- **Cargo shipping example** → ch07, ch08
- **CLOSURE OF OPERATIONS** → ch10
- **CONCEPTUAL CONTOURS** → ch10
- **CONFORMIST** → ch14
- **CONTEXT MAP** → ch14, ch17
- **CONTINUOUS INTEGRATION** → ch14
- **CORE DOMAIN / distillation** → ch15, ch17
- **CUSTOMER/SUPPLIER TEAMS** → ch14
- **Declarative design** → ch10
- **Domain experts / knowledge crunching** → ch01, ch02
- **Domain layer / LAYERED ARCHITECTURE** → ch04
- **ENTITIES (identity)** → ch05, ch07
- **EXPLICIT CONSTRAINTS** → ch09
- **FACTORIES** → ch06
- **GENERIC SUBDOMAINS** → ch15
- **GoF design patterns in the domain (STRATEGY, COMPOSITE)** → ch12
- **Implicit concepts (finding them)** → ch09
- **INTENTION-REVEALING INTERFACES** → ch10
- **KNOWLEDGE LEVEL** → ch16
- **Large-scale structure** → ch16, ch17
- **MODEL-DRIVEN DESIGN / HANDS-ON MODELERS** → ch03
- **MODULES / packages** → ch05
- **OPEN HOST SERVICE / PUBLISHED LANGUAGE** → ch14
- **PROCESSES AS DOMAIN OBJECTS** → ch09
- **Refactoring toward deeper insight** → ch08, ch09, ch10, ch13
- **REPOSITORIES** → ch06, ch07
- **RESPONSIBILITY LAYERS** → ch16
- **SEPARATE WAYS** → ch14
- **SERVICES** → ch05, ch07
- **SHARED KERNEL** → ch14
- **SIDE-EFFECT-FREE FUNCTIONS** → ch10
- **SMART UI (anti-pattern)** → ch04
- **SPECIFICATION** → ch09, ch10
- **Strategic design (overview & combining)** → ch14, ch15, ch16, ch17
- **Supple design** → ch10, ch13
- **SYSTEM METAPHOR** → ch16
- **Teams / organization / decision making** → ch14, ch17
- **UBIQUITOUS LANGUAGE** → ch02, ch14
- **VALUE OBJECTS (immutability)** → ch05, ch07

## Supporting Files

- [glossary.md](glossary.md) — all key terms with definitions
- [patterns.md](patterns.md) — the full pattern language with when/how/trade-offs
- [cheatsheet.md](cheatsheet.md) — decision rules, context-relationship chooser, tells & smells

---

## Scope & Limits

This skill covers the book content only (2003; examples in Java/UML, but the patterns are paradigm-level). For hands-on implementation in your codebase, combine with project-specific tools. Later community vocabulary (domain events as first-class pattern, event sourcing, CQRS) is not in this book — check other skills or ask the agent directly.
