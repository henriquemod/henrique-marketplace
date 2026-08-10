# Chapter 3: Mapping to Relational Databases

## Core Idea
Separate SQL from domain logic and pick the data source architecture to match your domain-logic pattern — Gateways for scripts and table modules, Active Record for simple models, Data Mapper for rich ones — then solve the behavioral problem (tracking changes, identity, lazy loading) and the structural problem (relationships, inheritance) with dedicated mapping patterns.

## Frameworks Introduced
- **Gateway (466) family — Row Data Gateway (152) / Table Data Gateway (144)**: classes based on the table structure (one class per table) that hold all SQL so the rest of the application knows nothing about it.
  - When to use: Transaction Script or Table Module domain logic; even simple scripts benefit from the SQL/domain separation. Row Data Gateway = one instance per returned row (fits OO thinking); Table Data Gateway = one instance per table, returning Record Sets (508) — the obvious mate for Table Module and for wrapping stored-procedure collections.
  - How: one gateway class per table; finders wrap select statements; DBAs get one clear place to find and tune all SQL.
- **Active Record (160)**: the domain object itself loads and saves — effectively a Row Data Gateway with domain logic added.
  - When to use: simple domain logic with a close one-to-one correspondence between domain classes and tables.
  - How: start from a Row Data Gateway; move duplicated Transaction Script code onto it as domain methods.
- **Data Mapper (165)**: an indirection layer entirely responsible for moving data between domain objects and tables, isolating each from the other completely.
  - When to use: a rich Domain Model — when factoring logic into small classes breaks the class-per-table match, inheritance and strategies appear, and you want to test domain logic without the database.
  - How: the mapper handles all loading and storing; domain model and schema vary independently; buy an O/R tool rather than hand-build if you can — vendors' tools beat hand-rolled mappers, and the patterns still teach you how to configure them.
  - Why it works / failure mode: complete isolation of the two layers — at the cost of being the most complicated mapping architecture; don't use a Gateway as the primary persistence for a Domain Model (too much indirection *and* not enough — it still couples the model to the schema).
- **Unit of Work (184)**: an object that tracks every object read or modified and, on commit, sequences all database updates in one place — the controller of the database mapping.
  - When to use: whenever behavioral interactions get awkward — many objects modified per session, inserts whose generated keys other updates need, consistency across reads.
  - How: register reads and changes with the unit of work instead of calling save explicitly; call commit once; it orders the writes (and naturally owns the transaction and connection too).
  - Why it works / failure mode: factors "when to write" out of the domain layer into one controller; without it the domain layer itself must decide when to read and write, and change-tracking spreads everywhere.
- **Identity Map (195)**: a per-session lookup of every row already read, keyed by relational identity.
  - When to use: always, when loading a Domain Model — prevents two in-memory objects for one row (whose dual updates end in confusion).
  - How: check the map before any read; return the existing reference if present. It doubles as a cache, but its *primary* purpose is correct identity, not performance.
- **Lazy Load (200)**: a placeholder in an object reference that fetches the real object from the database only when followed.
  - When to use: linked object graphs where eager loading would drag enormous graphs into memory.
  - How: mark references with placeholders at suitable points so each call brings back just enough, keeping the door open for more.
- **Metadata Mapping (306) → Query Object (316) → Repository (322)**: the escalation path out of repetitive handwritten mapping code.
  - When to use: simple and repetitive mappings at scale — repetitive code is a design smell.
  - How: describe column-to-field mappings in a metadata file; generate code or use reflection from it (one metadata line can drive reads, writes, ad hoc joins, multiplicity enforcement, even write ordering under referential integrity — why commercial O/R tools are metadata-based). On that foundation, Query Object builds queries from in-memory objects with no SQL knowledge; taken far enough, Repository hides the database entirely — callers can't tell memory from database. Repository fits rich Domain Model systems.

## Key Concepts
- **Record Set (508)**: generic tabular structure of tables and rows; connected variants need an open connection, disconnected ones don't.
- **Finder method**: a method-structured wrapper over a select (`find(id)`, `findForCustomer(customer)`); with row-based classes put finders in separate finder objects (static finders kill substitutability for Service Stub (504) testing). Finders query *database* state, not in-memory state — so query early.
- **Identity Field (216)**: keep each object's relational key as a field, the basis for mapping references to foreign keys.
- **Foreign Key Mapping (236)**: wires foreign keys to inter-object references — single-valued directly, collections via an extra query (or Lazy Load).
- **Association Table Mapping (248)**: a new relational table just to represent a many-to-many association.
- **Dependent Mapping (262)**: simplifies mapping when collection objects are never used outside their owner.
- **Embedded Value (268)**: fields of a small Value Object (486) (money, date range) embedded in the owner's table — no own table, no Identity Map needed thanks to value semantics.
- **Serialized LOB (272)**: a whole object cluster saved as one column (BLOB/CLOB, often XML) — great for hierarchies (org charts, bills of materials), unqueryable by portable SQL.
- **Impedance mismatch**: the fundamental object/relational gap that OO databases dissolve (~one third of programming effort saved anecdotally) but that risk keeps most projects on relational + mapping.
- **Double mapping**: same data from multiple sources (DB + XML messages + CICS) → either one mapping layer per source, or two-step mapping through a logical data store schema when sources are similar-but-annoyingly-different.

## Mental Models
- Match the mapping architecture to domain complexity: Gateway under scripts/table modules; Active Record when classes ≈ tables; Data Mapper when the model outgrows the schema. Pick ONE primary persistence mechanism — mixing them for the same job gets messy (a Gateway wrapping an external interface alongside a Data Mapper is fine).
- Think of Unit of Work as the database-mapping controller: without it, the domain layer is the controller by default.
- Treat "table" as any tabular thing — view, stored-procedure-wrapped query, dynamic query; encapsulating a view's update logic in one place is what makes views safe to update.
- Build the Domain Model first *within each short iteration* (≤6 weeks, preferably fewer), integrating the database as you go — a six-month database-free model then persisted at the end risks crippling, unrefactorable performance problems.
- Tie connections to transactions: open on begin, close on commit/rollback, and let a Unit of Work manage both; a transaction's completion is visible, so it's harder to forget than an explicit close.

## Anti-patterns
- **SQL scattered through domain logic**: developers write poor queries, DBAs can't find or tune anything.
- **Gateway as primary persistence for a rich Domain Model**: leaves the model coupled to the schema, with field-to-field transformations polluting domain objects.
- **Repeated single-row queries**: never query the same table repeatedly for multiple rows — one query returning 200 rows to keep 50 usually beats 50 queries (watch pessimistic lock scope).
- **Join pile-ups**: databases are optimized for three to four joins per query; beyond that performance drops (cached views claw some back).
- **Relying on collection order**: arbitrarily ordered collections are very hard to persist relationally — prefer unordered sets, or pay for an explicit sort order on query.
- **Relying on garbage collection to close connections**: close happens whenever the collector runs, so connections linger; acceptable only as a backup for a failed regular scheme.
- **`select *` with positional column indices**: column reorder breaks the code; use column-name indices (mandatory with Table Data Gateway, whose result sets feed every finder's callers).
- **String-concatenated dynamic SQL**: prefer precompilable static SQL; also batch multiple statements per call in production.
- **Overusing Serialized LOB**: turns the database into little more than a transactional file system.
- **Trusting an O/R tool to make the effort vanish**: it makes a big dent, but using and tuning it is still a small-but-significant chunk of work — know the patterns to choose among its options.

## Code Examples
```xml
<field name = "customer" targetClass = "Customer"
       dbColumn = "custID" targetTable = "customers"
       lowerBound = "1" upperBound = "1" setter = "loadCustomer"/>
```
- **What it demonstrates**: one line of Metadata Mapping (306) from which read/write code, ad hoc joins, SQL, multiplicity enforcement, and referential-integrity-aware write ordering can all be generated.

## Reference Tables

Architectural pattern selection:

| Domain logic | Data source pattern | Rationale |
|---|---|---|
| Transaction Script (110) | Row Data Gateway (152) or Table Data Gateway (144) | Pull SQL out of scripts; gateways mirror tables |
| Table Module (125) | Table Data Gateway (144) | Both are built around Record Set (508) |
| Simple Domain Model (classes ≈ tables) | Active Record (160) | Gateway indirection adds no value; object saves itself |
| Rich Domain Model | Data Mapper (165) | Complete isolation; model and schema vary independently |

Inheritance mapping trade-offs (from the chapter's discussion of Figures 3.8–3.10):

| Pattern | Tables | Strength | Weakness |
|---|---|---|---|
| Single Table Inheritance (278) | One for the whole hierarchy | Everything in one place; no joins; resilient to refactoring (Fowler's first choice) | Wasted space from empty subtype columns; one big table can bottleneck |
| Class Table Inheritance (285) | One per class | Simplest class↔table relationship | Multiple joins to load one object hurt performance |
| Concrete Table Inheritance (293) | One per concrete class | Load an object from a single table, no joins | Brittle: superclass changes ripple to every table; awkward keys and referential integrity |

(The three mix within one hierarchy — at the cost of complexity. Multiple inheritance/interfaces map via the same trio.)

Three mapping situations:

| Situation | Approach |
|---|---|
| You choose the schema, simple logic | Classic database design; Row/Table Data Gateway over it |
| You choose the schema, Domain Model | Design the model without regard to the DB (in short iterations!); Data Mapper — or Active Record if isomorphism makes sense |
| Existing unchangeable schema | Simple logic: gateways mimicking the DB. Complex logic: grow a Domain Model with Data Mappers to the existing schema |

## Worked Example
Mapping an order with line items end to end: objects hold references and collections (order → list of line items, no back-pointer); tables reverse the structure (line item carries the order's foreign key, since a column can't be multivalued). Reading: keep each object's key as an Identity Field (216); on each foreign key encountered, use Foreign Key Mapping (236) to wire the object reference, consulting the Identity Map (195) first, going to the database or a Lazy Load (200) placeholder otherwise. For the collection, issue one query for all rows whose foreign key is the order's ID (or lazy-load it), creating and adding each item. Saving: write each object's row with its key, replace object references with ID fields, save every collection member ensuring its foreign key points at the order — the messy part is detecting adds and removes, which is exactly the repetition that pushes larger systems to Metadata Mapping (306).

## Key Takeaways
1. Always separate SQL from domain logic into table-based classes — even in throwaway scripts.
2. Choose the primary persistence architecture once and early: it's far-reaching and hard to refactor (Gateway → Active Record → Data Mapper as complexity rises).
3. Unit of Work + Identity Map + Lazy Load are the behavioral backbone of any nontrivial mapping layer.
4. Pull back too much data rather than too little; batch, join (up to 3–4), and profile against your actual database — every rule of thumb has surprising exceptions.
5. Not every relationship needs a foreign key: embed Value Objects (Embedded Value), serialize isolated clusters (Serialized LOB).
6. For inheritance start with Single Table Inheritance; deviate per-case, and ask the DBAs.
7. Buy an O/R mapping tool for a Domain Model rather than hand-building a Data Mapper — but learn these patterns to use the tool well.
8. Manage connections by tying them to transactions (Unit of Work fits naturally); use fresh pooled connections for non-transactional reads.

## Connects To
- **Ch 2**: the domain-logic pattern chosen there dictates the mapping architecture here.
- **Ch 5**: concurrency — read isolation, disconnected Record Set conflicts, and pessimistic locking deferred to that chapter.
- **Ch 10**: catalog write-ups of Table Data Gateway (144), Row Data Gateway (152), Active Record (160), Data Mapper (165).
- **Ch 11**: object-relational behavioral patterns — Unit of Work (184), Identity Map (195), Lazy Load (200).
- **Ch 12–13**: structural (Identity Field, Foreign Key/Association Table Mapping, Embedded Value, Serialized LOB, the inheritance trio) and metadata patterns (Metadata Mapping 306, Query Object 316, Repository 322).
- **Ch 18**: base patterns referenced throughout — Gateway (466), Value Object (486), Record Set (508), Service Stub (504), Registry (480).
