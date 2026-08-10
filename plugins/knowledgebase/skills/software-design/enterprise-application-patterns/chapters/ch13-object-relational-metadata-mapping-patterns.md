# Chapter 13: Object-Relational Metadata Mapping Patterns

## Core Idea
Hand-written mapping code is tedious and repetitive; drive it from data instead. Describe the object-to-table correspondence once as metadata, then layer generic query machinery (Query Object) and a collection-like facade (Repository) on top so clients think in objects, never in SQL.

## Frameworks Introduced

- **Metadata Mapping**: Holds details of object-relational mapping in metadata.
  - When to use: Many similar classes to map and the per-class mapper code has become boilerplate. Compare the cost of hand-coding each new mapping against the setup cost of the metadata framework — commercial O/R tools always use it; for in-house layers a good Layer Supertype may already shrink hand-coding enough.
  - How: Two routes for turning metadata into running code. (1) **Code generation** — a build-time program reads the metadata and emits mapper source classes; generated classes are never hand-edited and stay out of source control, but any mapping change requires regenerate + redeploy. (2) **Reflective programming** — generic code reads field/method names from the metadata file at runtime and uses reflection (`field.set`, invoking `setName`) to move data; mapping changes need only a data-file edit, even at runtime. Store metadata in an external file (XML is convenient), directly in source code, or in the database itself alongside the schema.
  - Why it works / failure mode: Works because parsing cost is paid once (at build or at startup) and reflection's slowness is dwarfed by the SQL round-trip it wraps. Fails when special cases pile up — a scheme that covers 90% of cases tangles badly on the rest. Don't enrich the metadata for rare cases; override a hook method in a handwritten subclass instead. Also beware refactoring: renaming a field silently breaks mappings hidden in XML that automated tools can't see.

- **Query Object**: An object that represents a database query.
  - When to use: Only with Domain Model + Data Mapper, and you really need Metadata Mapping to use it seriously. Justified by sophisticated needs — encapsulating the schema, supporting multiple databases/schemas, or optimizing away redundant queries. Most teams should buy an O/R tool rather than build one; a deliberately minimal Query Object is fine if you pare it to what you actually use.
  - How: It's an Interpreter (GoF) — a structure of criteria objects that assembles itself into a SQL string. Clients build queries in the language of classes and fields, not tables and columns; the Query Object consults Metadata Mapping to translate. Build minimally functional and evolve — extending later costs no more than building fully general up front. Variations: per-database SQL generation, query-by-example (a template domain object with only the matched fields set — convenient but breaks down for complex queries), and checking the Identity Map to skip a database trip when a query (or a superset of it) already ran this session.
  - Why it works / failure mode: Schema changes localize to the mapping layer instead of scattering through duplicated SQL. Fails as over-engineering — it's sophisticated to build, and specific finder methods hiding SQL are often enough.

- **Repository** (Hieatt & Mee): Mediates between the domain and data mapping layers using a collection-like interface for accessing domain objects.
  - When to use: Large systems with many domain classes and heavy querying, where duplicate query-construction logic needs a home; systems with multiple data sources; and unit testing, where an in-memory strategy replaces the database entirely.
  - How: Clients build a criteria object (Specification pattern) — `criteria.equal(Person.LAST_NAME, "Fowler")` — and call `repository.matching(criteria)`. Adding/removing objects works like a simple collection. Under the covers it combines Metadata Mapping with a Query Object to generate SQL; which component owns criteria-to-SQL translation is an implementation detail. Common conveniences: `soleMatch(criteria)` when one result is expected, `byObjectId(id)` built on it. Swap data sources via strategy objects (RelationalStrategy, InMemoryStrategy) behind the unchanged interface.

## Key Concepts
- **Code generation**: Build-time translation of metadata into mapper source classes — explicit, debuggable, but requires recompile on mapping changes.
- **Reflective programming**: Runtime interpretation of metadata via reflection — flexible, changeable without redeploy, slower and harder to debug.
- **Data map / column map**: The metadata structures — one DataMap per class↔table, containing ColumnMaps tying each column to a field.
- **Interpreter pattern**: The GoF structure Query Object applies — an object tree that renders itself into SQL.
- **Criteria / Specification**: A declarative object stating what to match (field, operator, value), interpreted by the query machinery — no notion of "executing" from the client's view, only "satisfaction."
- **Query by example**: A domain object with only the fields you care about set, treated as a query template.
- **RepositoryStrategy**: Pluggable query backend for a Repository — relational, in-memory, or even an XML-feed reader.
- **Hook-method override**: The escape hatch for metadata special cases — isolate one method in the generic code and override it in a handwritten subclass.

## Mental Models
- Think of the three patterns as a stack: Metadata Mapping is the dictionary, Query Object is the sentence built from it, Repository is the librarian who takes your request and hides the whole process.
- Think of a Repository as an in-memory collection of all your domain objects — then remember it might front a table with hundreds of thousands of rows before you call `all()`.
- Use "declarative selection, not query execution" as the litmus test for Repository: clients state what they want satisfied; they never run anything.
- When choosing generation vs. reflection, ask who debugs at 3am: generated code is explicit and steppable; reflection is what you decode through stack traces. Fowler prefers generation for exactly that reason.

## Anti-patterns
- **Encoding every special case in metadata**: A general scheme covers 90% cheaply; forcing the last 10% in makes the metadata far more complex than a handwritten subclass override would be.
- **Trusting refactoring tools with metadata**: Renaming a field breaks mappings buried in XML; reflection gives no warning at all, generation at best a stale-code warning.
- **Building a fully general Query Object up front**: It costs no more to grow a minimal one when needs arrive; most projects should buy, not build.
- **Treating a Repository literally as a collection**: `all()` on a ProductRepository can pull an entire product catalog.
- **Hand-editing generated mapper classes**: They get regenerated; edits are lost. Keep them out of source control, integrated into the build.

## Code Examples
```java
class Mapper...
   private void loadFields(ResultSet rs, DomainObject result) throws SQLException {
      for (Iterator it = dataMap.getColumns(); it.hasNext();) {
         ColumnMap columnMap = (ColumnMap)it.next();
         Object columnValue = rs.getObject(columnMap.getColumnName());
         columnMap.setField(result, columnValue);
      }
   }

class ColumnMap...
   public void setField(Object result, Object columnValue) {
      try {
         field.set(result, columnValue);
      } catch (Exception e) {
         throw new ApplicationException("Error in setting " + fieldName, e);
      }
   }
```
- **What it demonstrates**: The heart of reflective Metadata Mapping — one generic loop replaces every hand-written per-class load method, and `loadFields` is deliberately isolated as the override hook for wacky cases.

```java
QueryObject query = new QueryObject(Person.class);
query.addCriteria(Criteria.greaterThan("numberOfDependents", 0));
query.addCriteria(Criteria.matches("lastName", "f%"));
```
- **What it demonstrates**: Querying in the language of classes and fields; criteria subclasses (MatchCriteria) generate their own SQL fragment, ANDed together, with field-to-column translation delegated to the DataMap.

## Reference Tables

| Decision | Option A | Option B |
|---|---|---|
| Metadata execution | Code generation: explicit, debuggable, needs rebuild/redeploy per change | Reflection: change data file only (even at runtime), slower, opaque debugging |
| Metadata storage | External file (XML): easy structure, parse at build/startup | In source code (skip parsing) or in the database (lives next to the schema) |
| Query needs | Specific finder methods: simple, fine when devs know SQL | Query Object: schema encapsulation, multi-DB, query optimization |
| Query API style | Direct Query Object: client adds criteria and executes | Repository: client passes criteria, selection by satisfaction, no execution concept |
| Build vs. buy | Minimal home-grown Query Object pared to actual needs | Commercial O/R tool — Fowler's default recommendation for serious use |

| Pattern | Prerequisite patterns |
|---|---|
| Metadata Mapping | Layer Supertype helps; Unit of Work in the example |
| Query Object | Domain Model, Data Mapper, Metadata Mapping (for serious use) |
| Repository | Query Object + Metadata Mapping under the covers |

## Worked Example
Fowler maps `Person` (lastName, firstName, numberOfDependents) to a `people` table. A `PersonMapper.loadDataMap()` declares the metadata in three `addColumn` calls; `ColumnMap` resolves and caches the `java.lang.reflect.Field` at construction (an order-of-magnitude access speedup). The generic `Mapper` superclass then does everything: `findObject` builds `SELECT <columnList> FROM <table> WHERE ID = ?` from the DataMap, checks the Unit of Work first, and loads via the reflective `loadFields` loop; `update` and `insert` build their statements from the same column list. Multi-object finds come three ways: a generic `findObjectsWhere(whereClause)`, hand-written finders like `findLastNamesLike` on the subclass, or a Query Object. Adding a whole new persistent class now costs one `loadDataMap` method plus any fancy finders. The Repository example then goes further: `Person.dependents()` becomes `Registry.personRepository().dependentsOf(this)`, and swapping RelationalStrategy for InMemoryStrategy (criteria iterating a Set and asking `isSatisfiedBy(each)`) makes the whole test suite run without a database.

## Key Takeaways
1. Replace repetitive mapping code with a tabular metadata description processed by generic code — one loop instead of N load methods.
2. Prefer code generation over reflection when debuggability matters; prefer reflection when mappings must change without redeploy. Measure reflection's cost — next to a SQL round-trip it often doesn't matter.
3. Handle special cases by overriding an isolated hook method in a subclass, never by complicating the metadata.
4. Build Query Objects minimally and grow them; better yet, buy an O/R tool — the sophisticated features (multi-DB SQL, redundant-query elimination) are what tools sell.
5. Metadata cuts both ways on refactoring: it insulates code from database schema changes but hides field names from code-refactoring tools.
6. Repository's payoff is a one-way dependency: domain code phrases requests as criteria satisfaction against an apparent collection, and pluggable strategies swap the real store — including an in-memory one for fast tests.

## Connects To
- **Ch 3 (Mapping to Relational Databases)**: The narrative treatment of O/R mapping these three patterns industrialize.
- **Ch 10 (Data Source Architectural Patterns)**: Data Mapper is the layer Metadata Mapping generates and Repository abstracts over.
- **Ch 11 (Object-Relational Behavioral Patterns)**: Unit of Work manages sessions in the Mapper example; Identity Map enables Query Object's redundant-query elimination.
- **Ch 12 (Object-Relational Structural Patterns)**: The field/column structural mappings that the metadata actually records.
- **Ch 18 (Base Patterns)**: Layer Supertype hosts the generic mapper behavior; Registry locates repositories; Plugin-style strategies swap Repository backends.
