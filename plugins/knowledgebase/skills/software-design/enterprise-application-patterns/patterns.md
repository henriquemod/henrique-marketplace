# Pattern Catalog — PoEAA

## Transaction Script (Ch 9)
**When to use**: Simple logic; self-contained requests; delivery speed matters.
**How**: One procedure per request; group by subject area or as Commands.
**Trade-offs**: Zero overhead, but duplication grows; Script→Model refactor is hard.

## Domain Model (Ch 9)
**When to use**: Complicated, ever-changing rules; OO-fluent team.
**How**: Objects with behavior next to data; simple (≈table-per-class) or rich (inheritance, Strategy).
**Trade-offs**: Conditionals become polymorphism; costs a paradigm shift plus O/R mapping.

## Table Module (Ch 9)
**When to use**: Record Set-centric platforms (.NET/COM); middle complexity.
**How**: One instance per table working on a Record Set; methods take row IDs.
**Trade-offs**: Frictionless with data-aware tooling; no polymorphism; pointless without Record Sets.

## Service Layer (Ch 9)
**When to use**: Multiple client kinds or multiple transactional resources; else skip.
**How**: Coarse use-case operations; owns transactions, security, workflow.
**Trade-offs**: Clean app/domain logic split; keep thin — thick layers breed duplication.

## Table Data Gateway (Ch 10)
**When to use**: With Table Module (natural fit) or Transaction Script; fronting stored procedures.
**How**: One stateless class per table; finders + insert/update/delete returning Record Sets.
**Trade-offs**: All SQL in one tunable place; returning domain objects couples both ways.

## Row Data Gateway (Ch 10)
**When to use**: Transaction Script needing reusable per-row DB access.
**How**: One instance per row, field per column, zero domain logic; separate finders.
**Trade-offs**: Clean separation; tedious by hand (code-generate); add logic and it's an Active Record.

## Active Record (Ch 10)
**When to use**: Simple logic on a schema isomorphic to the object model.
**How**: Class mirrors table; carries finders, insert/update, and its own logic.
**Trade-offs**: Dead simple; welds objects to schema — collections/inheritance get messy.

## Data Mapper (Ch 10)
**When to use**: Rich Domain Model; schema and objects evolving independently.
**How**: Mapper layer moves data both ways; domain knows no SQL, not even the mapper.
**Trade-offs**: Full independence, most complexity; buy an O/R tool, don't build.

## Unit of Work (Ch 11)
**When to use**: Many objects modified per business transaction (Domain Model).
**How**: Track new/dirty/removed; commit once, writes in dependency order.
**Trade-offs**: One ordered, checked commit; missed registration drops a write; never share across threads.

## Identity Map (Ch 11)
**When to use**: Whenever loading modifiable objects — one row, one object.
**How**: Per-session map by primary key, inside the UoW; check on find and load.
**Trade-offs**: Correct identity plus free caching; cross-session sharing needs its own protection.

## Lazy Load (Ch 11)
**When to use**: Only data costing an extra DB call and often unused; never same-row fields.
**How**: Lazy init, virtual proxy, value holder, or ghost; lazy-load collections whole.
**Trade-offs**: Skips unneeded work; risks ripple loading and proxy-identity bugs.

## Identity Field (Ch 12)
**When to use**: Any object↔row mapping.
**How**: Meaningless, simple, long-integer key; sequence, GUID, or batched key table.
**Trade-offs**: Foundation of mapping; meaningful keys break; auto-increment hides keys pre-commit.

## Foreign Key Mapping (Ch 12)
**When to use**: Nearly all associations except many-to-many.
**How**: Reference → FK column; collections invert — FK on the child; back pointer or diff to update.
**Trade-offs**: Native joins; N+1 queries without multitable joins; cycles need Lazy Load.

## Association Table Mapping (Ch 12)
**When to use**: Many-to-many; linking unalterable tables.
**How**: Link table of two FKs, no in-memory counterpart; delete-all-and-reinsert.
**Trade-offs**: Only many-to-many option; extra join or query per load.

## Dependent Mapping (Ch 12)
**When to use**: Child owned by exactly one owner, no independent identity.
**How**: Owner's mapper does the child's SQL; no ID, map entry, or finder.
**Trade-offs**: Skips identity machinery and diffing; conflicts with Unit of Work (orphan rows).

## Embedded Value (Ch 12)
**When to use**: Small Value Objects (money, date range) — the default for them.
**How**: Value's fields stored as columns of the owner's row.
**Trade-offs**: No extra table; use only when SQL should still see the fields.

## Serialized LOB (Ch 12)
**When to use**: Object subgraph never queried via SQL (hierarchies).
**How**: BLOB (compact) or XML CLOB (readable); single owner.
**Trade-offs**: Whole graph, one column; unqueryable, version-fragile; overuse makes the DB a file system.

## Single Table Inheritance (Ch 12)
**When to use**: Default inheritance mapping; modest subclass data.
**How**: One table, all fields, type-code column; irrelevant columns null.
**Trade-offs**: No joins, refactor-proof; wasted columns, one hot table.

## Class Table Inheritance (Ch 12)
**When to use**: Clean class↔table correspondence, normalization.
**How**: One table per class, rows linked by shared key.
**Trade-offs**: No waste; joins per load; supertype-table bottleneck.

## Concrete Table Inheritance (Ch 12)
**When to use**: Self-contained tables for non-object apps; spread load.
**How**: Table per concrete class, inherited fields duplicated; hierarchy-unique keys.
**Trade-offs**: Single-table loads; superclass changes ripple everywhere; key headaches.

## Inheritance Mappers (Ch 12)
**When to use**: Any inheritance mapping — no alternative.
**How**: Mapper per class; load/save hooks chain up; delegating mapper dispatches by type code.
**Trade-offs**: Each mapper owns only its fields; more classes.

## Metadata Mapping (Ch 13)
**When to use**: Many similar mappings turned boilerplate.
**How**: Field↔column maps as data; code generation (debuggable) or reflection (redeploy-free).
**Trade-offs**: One loop replaces N methods; special cases go in hook overrides; hides names from refactoring tools.

## Query Object (Ch 13)
**When to use**: Domain Model + Data Mapper needing schema encapsulation or multi-DB.
**How**: Interpreter of criteria in class/field terms, translated via Metadata Mapping.
**Trade-offs**: Schema changes localize; sophisticated — grow minimally or buy.

## Repository (Ch 13)
**When to use**: Many domain classes, heavy querying; in-memory tests.
**How**: Collection-like interface taking Specification criteria; pluggable backend strategies.
**Trade-offs**: One-way dependency, database-free tests; only *looks* like a collection.

## Model View Controller (Ch 14)
**When to use**: Always split presentation/model; view/controller only where it pays (the web).
**How**: Model holds logic, UI-free; controller takes input; view displays; dependencies point at model.
**Trade-offs**: Testable, multi-UI; "controller" is chronically misread.

## Page Controller (Ch 14)
**When to use**: Simple logic, URL-per-page sites; the starting point.
**How**: One module per page/action decodes, invokes model, picks view; logic in helpers.
**Trade-offs**: Simple, familiar; a controller superclass covers most duplication.

## Front Controller (Ch 14)
**When to use**: Complex navigation plus cross-cutting per-request behavior.
**How**: One handler dispatches to per-request Commands; Intercepting Filters decorate.
**Trade-offs**: Single registration point, runtime decoration; overkill just to factor duplication.

## Template View (Ch 14)
**When to use**: Designer-edited, page-structured HTML; the mainstream.
**How**: Markers resolve to helper calls; focused tags, never scriptlets or general `<IF>`.
**Trade-offs**: Designer-friendly; test-hostile; logic leaks without discipline.

## Transform View (Ch 14)
**When to use**: XML-shaped data; XSLT team; server-free view tests.
**How**: Transform per domain element, dispatched by recognition.
**Trade-offs**: Testable, cross-platform; tool-poor, designer-hostile.

## Two Step View (Ch 14)
**When to use**: Cheap global restyling; multiple looks/devices over one app.
**How**: Stage one per screen → logical page; stage two per appearance → HTML.
**Trade-offs**: One place controls formatting; needs a shared logical screen — fails on design-heavy sites.

## Application Controller (Ch 14)
**When to use**: Machine-driven flow (wizards, state-gated screens).
**How**: Input controllers ask it for domain command and view, from state-keyed maps.
**Trade-offs**: Flow changes = table edits; keep UI-free; useless with free navigation.

## Remote Facade (Ch 15)
**When to use**: Remote access to fine-grained objects at any process boundary.
**How**: Few coarse facades of one-line delegating methods; seam for security and per-call transactions.
**Trade-offs**: Wire cost paid once; **no domain logic** — app must run locally without it.

## Data Transfer Object (Ch 15)
**When to use**: Multiple data items per remote call; pairs with Remote Facade.
**How**: Serializable field bundle shaped by client screens; built by an assembler; over-fetch.
**Trade-offs**: One fat call beats many thin; binary serialization breaks on drift — prefer XML/maps.

## Optimistic Offline Lock (Ch 16)
**When to use**: Conflicts rare — the default.
**How**: Version column; `UPDATE … WHERE version=?`; row count 0 = conflict, roll back. Never timestamps.
**Trade-offs**: Cheap, concurrent; conflicts surface after the work; misses inconsistent reads unless reads are version-checked.

## Pessimistic Offline Lock (Ch 16)
**When to use**: Conflicts likely or lost work unacceptable; targeted, never blanket.
**How**: Lock-manager table (ID → session); lock before load; fail fast, no waiting; timeouts.
**Trade-offs**: Conflicts surface up front; serial bottleneck; bad strategy = single-user system.

## Coarse-Grained Lock (Ch 16)
**When to use**: Objects edited as a group (aggregates).
**How**: Shared version object for the group, or lock the root only.
**Trade-offs**: One lock, less contention; shared version costs joins, root lock costs navigation.

## Implicit Lock (Ch 16)
**When to use**: All but the simplest apps — forgotten locks corrupt invisibly.
**How**: Supertype/decorator/codegen acquires locks; framework verifies write locks at commit.
**Trade-offs**: Discipline-proof; write-lock acquisition stays explicit — a domain decision.

## Client Session State (Ch 17)
**When to use**: Session ID always; full state only when tiny.
**How**: URL params, hidden fields, cookies; encrypt; revalidate everything returned.
**Trade-offs**: Perfect failover, zero cleanup; cost grows with size; client is hostile storage.

## Server Session State (Ch 17)
**When to use**: Default for simplicity; data that won't tabularize.
**How**: In-memory objects by session ID; passivate as serialized mementos; timeout reaping.
**Trade-offs**: Lowest effort, fastest; server affinity and crash loss unless backed off-box.

## Database Session State (Ch 17)
**When to use**: Clustering/failover needs; many idle users.
**How**: Session rows per request; isolate pending data (session-ID field or pending tables).
**Trade-offs**: Survives everything, stateless servers; DB trip per request plus isolation work.

## Gateway (Ch 18)
**When to use**: Any awkward external interface — hardly any downside.
**How**: API for only what the app needs; translate calls and error codes; keep dumb.
**Trade-offs**: One-class swaps plus a stubbing point; logic inside kills both.

## Mapper (Ch 18)
**When to use**: Neither subsystem may know of the interaction — mostly DB mapping.
**How**: Insulating layer driven by a third party or as observer.
**Trade-offs**: Full mutual ignorance; more machinery — prefer Gateway elsewhere.

## Layer Supertype (Ch 18)
**When to use**: Common features duplicated across a layer's objects.
**How**: One superclass per kind of object in the layer.
**Trade-offs**: Free duplication removal; watch table-level lock escalation.

## Separated Interface (Ch 18)
**When to use**: Breaking a real dependency (domain → mapper, framework → app).
**How**: Interface in client's (or third) package; implementation depends on it, never reverse.
**Trade-offs**: One-way arrows; interface-per-class dogma doubles classes for nothing.

## Registry (Ch 18)
**When to use**: Last resort — no object to navigate from.
**How**: Static-method interface; process- (immutable), thread-, or session-scoped implementation.
**Trade-offs**: Reachable anywhere; global state on parole — guilty until proven innocent.

## Value Object (Ch 18)
**When to use**: Small object with field-based equality (money, date range).
**How**: Override equals/hash on fields, make immutable, persist via Embedded Value.
**Trade-offs**: No identity machinery; mutability breeds aliasing bugs; ≠ J2EE "value object" (DTO).

## Money (Ch 18)
**When to use**: All monetary calculation.
**How**: Integral amount + currency; explicit rounding on multiply; `allocate()` for splits.
**Trade-offs**: No lost pennies or currency mixups; floating point never acceptable.

## Special Case (Ch 18)
**When to use**: Same null/conditional check repeated everywhere.
**How**: Subclass with harmless-default overrides, returned instead of null; often flyweight.
**Trade-offs**: Conditionals vanish; keep "missing" and "unknown" as separate cases.

## Plugin (Ch 18)
**When to use**: Implementations vary by deployment environment.
**How**: Separated Interface + one factory reading config, instantiating by reflection.
**Trade-offs**: Reconfigure without rebuild; replaces scattered environment conditionals.

## Service Stub (Ch 18)
**When to use**: Flaky/slow/undelivered service blocks tests.
**How**: Gateway as Separated Interface; Plugin loads the stub; keep it brutally simple.
**Trade-offs**: Fast reliable tests; a clever stub becomes a second system.

## Record Set (Ch 18)
**When to use**: Platform data-aware tooling revolves around it; pair with Table Module.
**How**: Vendor tabular structure; disconnect to pass around (doubles as DTO/UoW).
**Trade-offs**: Free tooling leverage; prefer typed interfaces over string keys.
