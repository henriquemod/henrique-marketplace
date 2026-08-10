# Cheatsheet — PoEAA Decision Guide

## The Ch 8 cascade — decide in this order
1. **Domain logic pattern** (the trunk; everything else branches from it).
2. **Data source pattern** — paired to the domain choice, never picked independently.
3. **Presentation** — HTML + MVC by default; controller/view by navigation and tooling.
4. **Distribution** — one process unless forced; then Remote Facade + DTO at the boundary.

## Domain logic choice
| Signal | Pick | Because |
|---|---|---|
| Simple logic, self-contained requests | Transaction Script | Zero conceptual overhead; wraps in one transaction |
| Record Set tooling (.NET/COM) + moderate logic | Table Module | Tooling subsidizes it; without Record Sets, skip it |
| Complex, changing rules; recurring relationships | Domain Model | Effort stays flat; conditionals become polymorphism |
No metric exists ("complexity > 7.42" is the joke) — judged by experienced people. Script→Model refactor is harder than it looks, so when in doubt about coming complexity, take Domain Model early. Model→Script rarely pays.

## Data source pairing (fixed, from ch 8)
| Domain logic | Data source | Concurrency |
|---|---|---|
| Transaction Script | Row or Table Data Gateway | One transaction per script; UoW rarely needed |
| Table Module | Table Data Gateway ("match made in heaven") | Record Set acts as the Unit of Work |
| Domain Model, simple (classes ≈ tables) | Active Record | Either way fine |
| Domain Model, rich | Data Mapper (buy an O/R tool) | Unit of Work heartily recommended |
Gateway as primary persistence for a rich Domain Model = wrong twice (too much indirection, still schema-coupled).

## Inheritance mapping
| | Single Table | Class Table | Concrete Table |
|---|---|---|---|
| Pays in | Null columns, hot table | Joins per load | Duplication, hierarchy-wide keys |
| Wins at | No joins, refactor-proof | Clean model↔schema | Self-contained tables, spread load |
**Default: Single Table Inheritance**; deviate per case, mix within one hierarchy, ask the DBAs.

## Offline concurrency
| | Optimistic (default) | Pessimistic (targeted complement) |
|---|---|---|
| Conflict is | Rare | Likely, or lost work unacceptable |
| Surfaces | At commit (work already done) | At start (no wasted work) |
| Cost | Version column + WHERE clause | Lock manager, protocol, timeouts |
Rules: keep the business transaction inside one system transaction whenever possible. Version count, never timestamps. Acquire the optimistic lock in the same system transaction that commits. Version-check data you *used* (fed a calculation), not what you merely displayed — inconsistent reads are the silent killer, and which reads matter is a business question. Pessimistic: fail fast on unavailable locks (no waiting → no deadlock). Group-edited aggregates → Coarse-Grained Lock. Mandatory lock steps → Implicit Lock (framework), but write-lock acquisition stays explicit.

## Session state
| | Client | Server (default) | Database |
|---|---|---|---|
| When | Session ID always; full state only if tiny | Simplicity; platform clusters for you | Failover/clustering; many idle users; tabular data |
| Pays | Transfer + tampering (encrypt, revalidate) | Server affinity; crash loss unless passivated | DB trip per request + pending/record isolation |
Statelessness pays with idle users (100 users ≈ 10 stateless objects). Best session state is none — commit as record data each request if you can. Timeout-reap abandoned sessions; random session IDs.

## Web presentation
- Controller: **Page Controller** for simple, URL-per-page sites → **Front Controller** when navigation is complex or cross-cutting per-request behavior grows. A Page Controller superclass gets most of the duplication win first.
- View: **Template View** for designer-edited pages (logic in helpers, never scriptlets) | **Transform View** for XML-shaped data and server-free testing.
- **Two Step View** only when screens share a logical structure: 10 screens × 3 looks = 30 views single-stage, 10 + 3 two-step.
- **Application Controller** test: machine drives screen flow → yes; user navigates freely → no. Tell: the same flow change edited in many controllers.

## Fowler's committed defaults
- **Don't distribute your objects** — cluster whole apps; fight every process boundary "like a cornered rat"; at survivors, Remote Facade + DTO; never make remote calls transparent.
- Start colocated; add remoting/DTOs only when forced. Facade has **no domain logic**; app must run locally without it. DTOs: over-fetch rather than re-call.
- Databases optimize for **3–4 joins per query** — beyond that, performance drops.
- Pull back too much data rather than too little: one query for 200 rows to keep 50 beats 50 queries.
- Keys: meaningless, simple, long integer.
- HTML over rich client if you can get away with it; POJOs over container-coupled objects.
- Buy, don't build, the O/R mapping layer — but learn the patterns to configure it.
- Service Layer: thinnest you can, only if needed (2nd client kind or 2nd transactional resource).
- Integrate the database within each short iteration (≤6 weeks) — never persist a 6-month model at the end.
- Transactions: begin at request start, commit at request end; never span user think-time.
- Money: never floating point; `allocate()` to split, never repeated multiplication.
- Stored procedures and web services: optimization and integration surface — never internal structure.
- CI + TDD + refactoring are what make any of these decisions reversible.

## Tells & smells → moves
| Smell | Move |
|---|---|
| Duplicated logic across transaction scripts | Wrap tables as Gateways, migrate toward Active Record / Domain Model |
| New variant = another conditional branch | Domain Model with Strategy objects |
| Domain logic appearing in a Row Data Gateway | It's now an Active Record — make it deliberate |
| Would duplicate code to add a CLI or swap the DB | Domain logic leaked into presentation/data source — move it down |
| Ripple loading (query per collection element) | Make the collection itself the Lazy Load, one query |
| Same null check + fallback everywhere | Special Case object |
| Repetitive hand-written mapper code | Layer Supertype, then Metadata Mapping |
| Metadata sprouting special cases | Override a hook method in a subclass, don't enrich metadata |
| Flow change edited in many input controllers | Application Controller |
| Scriptlets accumulating in server pages | Helper objects; focused tags conditioned on one boolean |
| Flaky external service breaking tests | Gateway + Separated Interface + Plugin + Service Stub |
| Forgotten lock/registration bugs | Implicit Lock / object registration via supertype or decorator |
