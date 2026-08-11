---
name: enterprise-application-patterns
description: "Knowledge base from \"Patterns of Enterprise Application Architecture\" by Martin Fowler. Use when applying Fowler's patterns for layering, domain logic (Transaction Script, Domain Model, Service Layer), object-relational mapping and ORM design, web presentation (MVC, controllers, views), distribution, offline concurrency and locking, or session state; studying the book; or referencing its concepts."
disable-model-invocation: true
---

<!-- argument-hint: [topic, pattern name, or chapter number] -->

# Patterns of Enterprise Application Architecture
**Author**: Martin Fowler | **Pages**: ~389 | **Chapters**: 18 | **Generated**: 2026-08-09

## How to Use This Skill

- **Without arguments** — load core frameworks below for reference
- **With a topic** — ask about `lazy load`, `optimistic locking`, `data mapper`; I find and read the relevant chapter
- **With chapter** — ask for `ch12`; I load that chapter file
- **Browse** — ask "what chapters do you have?" for the index

When a topic isn't covered in Core Frameworks below, read the relevant chapter file (see Topic Index) before answering. All ~51 patterns are tabulated in [patterns.md](patterns.md); the decision tables live in [cheatsheet.md](cheatsheet.md). Chapters 1–8 are the narrative (how to choose); chapters 9–18 are the pattern catalog (how to build).

---

## Core Frameworks & Mental Models

**The three principal layers.** Every enterprise app splits into *presentation* (UI, request handling), *domain* (business logic), and *data source* (persistence, messaging). Dependencies point downward only — domain and data source never call presentation. Test for leaks: imagine adding a second UI or swapping the data store; any logic you'd have to duplicate is in the wrong layer. Layers are logical, not physical — keep them in one process unless distribution is truly forced.

**The domain logic choice drives everything (the ch8 cascade).** Pick how you organize domain logic FIRST; every other layer choice cascades from it:
- **Transaction Script** — one procedure per user action. Cheapest for simple logic; rots under duplication as rules grow.
- **Table Module** — one class per database table working over a Record Set. The middle road, strongest where tooling supports it (.NET/COM).
- **Domain Model** — objects merging data and behavior; conditionals dissolve into polymorphism and Strategy. Costs an upfront paradigm shift, then absorbs complexity gently.
- **Service Layer** — a coarse-grained application boundary over any of the three, coordinating transactions, workflow, and notifications. Keep it as thin as possible: application logic only, domain logic below.

Fowler's complexity-vs-effort curves: scripts start cheap and climb steeply; models start costly and stay flat. The crossover point can't be measured — it's judgment. When in doubt on rich logic, prefer Domain Model; refactoring script→model later is much harder than it looks.

**Data source pairing.** The domain logic pattern picks its persistence partner: Transaction Script → **Table/Row Data Gateway**; Table Module → **Table Data Gateway** (Record Set); simple Domain Model with schema-shaped classes → **Active Record**; rich Domain Model → **Data Mapper** (full ignorance of the database — buy an O/R tool rather than hand-build one).

**The O-R behavioral trio.** A Domain Model talking to a database needs: **Unit of Work** (track new/dirty/removed objects, commit once in dependency order), **Identity Map** (one in-memory object per row, checked on every find and load), and **Lazy Load** (defer expensive reads via lazy init, virtual proxy, value holder, or ghost — and make collections lazy to avoid ripple loading).

**Structural mapping.** Identity via **Identity Field** (meaningless keys, generated safely); associations via **Foreign Key Mapping** (collections invert — the FK lives on the child) and **Association Table Mapping** (many-to-many); fine-grained values via **Embedded Value** or **Serialized LOB** (not every object gets a table); inheritance via **Single Table** (null columns, one table), **Class Table** (joins), or **Concrete Table** (duplication) — trade-offs, mixable in one hierarchy.

**First Law of Distributed Object Design: don't distribute your objects.** A remote call is orders of magnitude slower than a local one. Cluster whole applications instead of slicing the object model. Where a process boundary is unavoidable (client/server, app/DB, vendor package), cross it with a coarse-grained, logic-free **Remote Facade** moving **Data Transfer Objects** assembled by a Mapper.

**Business vs system transactions.** ACID protects a single system transaction; a business transaction spanning several requests must manage its own concurrency. Default to **Optimistic Offline Lock** (version column, one atomic UPDATE detects conflicts at commit); go **Pessimistic Offline Lock** (application-level lock manager, fail fast, no waiting) only when late conflict discovery is too painful. Lock aggregates as one unit with **Coarse-Grained Lock**; make mandatory locking unforgettable with **Implicit Lock** in the framework layer.

**Session state lives in exactly one of three places.** **Client** (scales best, insecure and small), **Server** (easiest to program, blocks clustering without affinity/migration), **Database** (survives failover, costs I/O and cleanup). Fowler's default: Server Session State with a client-held session ID. Session state is uncommitted business-transaction data — distinct from record data and from droppable caches.

**Web presentation = two independent choices atop MVC.** Input controller: **Page Controller** (one handler per page — simple sites) vs **Front Controller** (one dispatching handler + Commands — complex navigation, cross-cutting filters). View: **Template View** (designer-editable markup with markers) vs **Transform View** (XSLT-style, testable without a server), plus **Two Step View** (logical screen → site-wide renderer; turns N×M view variants into N+M) for multi-brand/multi-device. Extract machine-driven flow into an **Application Controller**; never put domain logic in views or full languages in server pages.

**Base patterns — the everyday vocabulary.** **Gateway** (client-owned wrapper for any external API — the prime stubbing point), **Mapper** (keeps two subsystems mutually ignorant), **Layer Supertype**, **Separated Interface** (break dependencies by splitting interface and implementation packages), **Registry** (global finder — guilty until proven innocent), **Value Object** (immutable, field-based equality), **Money** (never floats for currency; penny-safe `allocate()`), **Special Case** (null-object subclass instead of scattered null checks), **Plugin**, **Service Stub**, **Record Set**.

---

## Chapter Index

| # | Title | Key Patterns |
|---|-------|--------------|
| [ch01](chapters/ch01-layering.md) | Layering | Three Principal Layers, dependency rule |
| [ch02](chapters/ch02-organizing-domain-logic.md) | Organizing Domain Logic | Transaction Script, Domain Model, Table Module, Service Layer |
| [ch03](chapters/ch03-mapping-to-relational-databases.md) | Mapping to Relational Databases | Gateway, Active Record, Data Mapper, Unit of Work |
| [ch04](chapters/ch04-web-presentation.md) | Web Presentation | MVC, Page/Front Controller, Two Step View |
| [ch05](chapters/ch05-concurrency.md) | Concurrency | isolation levels, business vs system transactions |
| [ch06](chapters/ch06-session-state.md) | Session State | statelessness, session state vs record data |
| [ch07](chapters/ch07-distribution-strategies.md) | Distribution Strategies | First Law, Remote Facade, DTO |
| [ch08](chapters/ch08-putting-it-all-together.md) | Putting It All Together | the decision cascade |
| [ch09](chapters/ch09-domain-logic-patterns.md) | Domain Logic Patterns | Transaction Script, Domain Model, Table Module, Service Layer |
| [ch10](chapters/ch10-data-source-architectural-patterns.md) | Data Source Architectural Patterns | Table/Row Data Gateway, Active Record, Data Mapper |
| [ch11](chapters/ch11-object-relational-behavioral-patterns.md) | O-R Behavioral Patterns | Unit of Work, Identity Map, Lazy Load |
| [ch12](chapters/ch12-object-relational-structural-patterns.md) | O-R Structural Patterns | Identity Field, Foreign Key Mapping, inheritance mappings |
| [ch13](chapters/ch13-object-relational-metadata-mapping-patterns.md) | O-R Metadata Mapping Patterns | Metadata Mapping, Query Object, Repository |
| [ch14](chapters/ch14-web-presentation-patterns.md) | Web Presentation Patterns | MVC, Page/Front Controller, Template/Transform/Two Step View |
| [ch15](chapters/ch15-distribution-patterns.md) | Distribution Patterns | Remote Facade, Data Transfer Object |
| [ch16](chapters/ch16-offline-concurrency-patterns.md) | Offline Concurrency Patterns | Optimistic/Pessimistic Offline Lock, Coarse-Grained Lock |
| [ch17](chapters/ch17-session-state-patterns.md) | Session State Patterns | Client/Server/Database Session State |
| [ch18](chapters/ch18-base-patterns.md) | Base Patterns | Gateway, Money, Special Case, Value Object, Plugin |

## Topic Index

- **ACID / isolation levels** → ch05
- **Active Record** → ch10, ch03
- **Application Controller** → ch14, ch04
- **Association Table Mapping** → ch12
- **business vs system transaction** → ch05, ch16
- **caching (Identity Map)** → ch11
- **clustering / server affinity** → ch06, ch07, ch17
- **Coarse-Grained Lock** → ch16
- **Data Mapper** → ch10, ch03
- **Data Transfer Object (DTO)** → ch15, ch07
- **decision cascade (which patterns to pick)** → ch08, cheatsheet.md
- **deadlocks** → ch05
- **Domain Model** → ch09, ch02
- **Embedded Value / Serialized LOB** → ch12
- **Front Controller / Page Controller** → ch14, ch04
- **Gateway (Table/Row Data)** → ch10, ch18
- **Identity Field / key generation** → ch12
- **Identity Map** → ch11
- **inheritance mapping (Single/Class/Concrete Table)** → ch12
- **layering / three layers** → ch01
- **Lazy Load (proxy, ghost, ripple loading)** → ch11
- **Metadata Mapping** → ch13
- **Money / Value Object** → ch18
- **MVC** → ch14, ch04
- **Optimistic / Pessimistic Offline Lock** → ch16, ch05
- **Plugin / Service Stub / Registry** → ch18
- **Query Object / Repository** → ch13
- **Remote Facade** → ch15, ch07
- **Service Layer** → ch09, ch02
- **session state (client/server/database)** → ch17, ch06
- **Special Case (null object)** → ch18
- **stored procedures** → ch08
- **Table Module** → ch09, ch02
- **Template View / Transform View / Two Step View** → ch14
- **Transaction Script** → ch09, ch02
- **Unit of Work** → ch11
- **web services / XML over HTTP** → ch07, ch08

## Supporting Files

- [glossary.md](glossary.md) — all key terms with definitions
- [patterns.md](patterns.md) — all ~51 patterns with when/how/trade-offs
- [cheatsheet.md](cheatsheet.md) — decision tables and Fowler's defaults

---

## Scope & Limits

This skill covers the book content only (2002 edition — pattern reasoning ages well; specific technology references like EJB/ASP.NET are dated). For modern ORM/framework specifics, combine with current docs. Companion skills: `domain-driven-design`, `fowler-refactoring`, `design-patterns`.
