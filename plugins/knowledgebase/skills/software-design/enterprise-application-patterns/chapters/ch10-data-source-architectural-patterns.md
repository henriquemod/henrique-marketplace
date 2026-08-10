# Chapter 10: Data Source Architectural Patterns

## Core Idea
Four patterns for moving data between memory and a relational database, arranged on a spectrum of increasing separation between domain logic and SQL: Table Data Gateway, Row Data Gateway, Active Record, Data Mapper. Which one you pick is driven almost entirely by your Chapter 9 domain logic choice.

## Frameworks Introduced

- **Table Data Gateway**: An object that acts as a Gateway to a database table; one instance handles all the rows in the table.
  - When to use: With Table Module (the natural fit — it hands back a record set the module works on) and with Transaction Script when the result-set representation is convenient. Also as the SQL layer beneath hand-coded Data Mappers, and as the shape to organize stored procedures around.
  - How: One class per table (or view, or interesting query). Stateless. Give it find methods plus insert/update/delete; each method maps parameters to a SQL call. For query returns, prefer a Record Set (great in .NET), a Data Transfer Object, or — reluctantly — domain objects (creates bidirectional coupling). Avoid maps: they defeat compile-time checking.
  - Why it works / failure mode: All SQL for a table lives in one findable place, so DBAs can tune it and the interface works identically over raw SQL or stored procedures; the failure mode is returning domain objects from the gateway, which tangles gateway and domain in a two-way dependency.

- **Row Data Gateway**: An object that acts as a Gateway to a single record in a data source; there is one instance per row.
  - When to use: Mostly with Transaction Script — it factors out database access for reuse across scripts. Also under a Data Mapper *iff* the gateways are code-generated from Metadata Mapping while the mappers are hand-written.
  - How: One field per database column, only trivial type conversion, zero domain logic. Put finds in a separate finder class per table (static finders block polymorphism across data sources); the finder uses a Registry of Identity Maps so the same row yields the same object. Tedious to write by hand — a prime candidate for code generation.

- **Active Record**: An object that wraps a row in a database table or view, encapsulates the database access, and adds domain logic on that data.
  - When to use: Domain logic that isn't too complex — CRUD plus derivations and validations on a single record — where the object model is isomorphic to the schema. Also as the refactoring destination when Transaction Scripts start duplicating logic: wrap tables as gateways first, then migrate behavior in.
  - How: Class structure exactly matches the table, one field per column, typed as SQL gives them. Methods: construct from a result-set row, construct fresh for insert, static finders wrapping common queries, insert/update, getters/setters (which may convert types or look up related Active Records), plus the business logic itself.
  - Why it works / failure mode: Dead simple to build and understand — no mapping layer to maintain. Fails when business logic wants relationships, collections, and inheritance that don't map onto rows, and adding them piecemeal gets messy; it also welds object design to database design, making both hard to refactor.

- **Data Mapper**: A layer of Mappers that moves data between objects and a database while keeping them independent of each other and the mapper itself.
  - When to use: Domain Model with non-trivial logic, whenever you want the object schema and relational schema to evolve independently — especially against existing databases with complicated mappings.
  - How: One mapper per domain class or hierarchy root (or one metadata-driven mapper). Domain objects contain no SQL and no schema knowledge; the mapper isn't even known to the domain layer. Finders use an Identity Map; Unit of Work organizes which objects changed for insert/update; Lazy Load stops one find from dragging in the whole database; Separated Interface lets domain code call finders without depending on the mapper. Buy one rather than build one.

## Key Concepts
- **Gateway**: An object that encapsulates access to an external system or resource — the parent concept behind both table and row variants.
- **Isomorphic schema**: Object classes matching database tables one-to-one; the precondition Active Record depends on.
- **Identity Map**: Per-session map from ID to loaded object, ensuring each row loads exactly once; checked in both find and load because criteria queries can return already-loaded rows.
- **Finder class**: A separate object holding find methods so gateways/mappers stay row-focused and finds stay polymorphic.
- **Record Set**: The tabular result structure from SQL; returning it directly couples callers to the SQL interface but is idiomatic in .NET.
- **Data Transfer Object**: A plain data carrier used as a typed alternative to maps for returning query results.
- **Layer Supertype**: Abstract mapper superclass holding the generic find/load/insert skeleton; subclasses supply SQL strings and doLoad/doInsert.
- **Metadata Mapping**: Storing field-to-column mapping as data, enabling code generation or reflection instead of hand-written mappers/gateways.
- **Rich constructor vs. empty object**: Load either via a constructor taking all mandatory data (well-formed from birth, but cyclic references recurse) or via a no-arg constructor registered in the Identity Map before population (breaks cycles, but needs guarded setters for "immutable" fields).
- **Separated Interface**: Finder interface declared in the domain package, implemented by the mapper, so domain code can find without knowing the mapper exists.

## Mental Models
- **Match the data source pattern to the ch9 domain logic pattern**: Transaction Script → either gateway; Table Module → Table Data Gateway (Fowler can't imagine another fit); Domain Model → Active Record if simple and isomorphic, Data Mapper if complex.
- **The dividing line between Row Data Gateway and Active Record is domain logic**: any domain logic in the row object makes it an Active Record. Use this test when a "gateway" starts accumulating behavior.
- **Think of Data Mapper as an independence purchase**: you pay an extra layer to let schema and object model change without rippling into each other. Don't pay if the logic is simple.
- **Beware three representations**: shielding a Domain Model behind Row Data Gateways whose shape differs from the tables gives you business objects + gateways + tables — one representation too many. Keep gateways mirroring the schema.

## Anti-patterns
- **SQL scattered through application logic**: nobody can find it to tune it, and non-SQL-fluent developers write it badly — the problem all four patterns exist to fix.
- **Passing maps as query results**: defeats compile-time checking; misspelled keys become runtime bugs.
- **Growing Active Record past an isomorphic schema**: bolting collections and inheritance onto row-shaped objects piecemeal "gets very messy" — switch to Data Mapper instead.
- **Two virtual Row Data Gateways over the same underlying tables**: the second update can silently undo the first; no general prevention exists.
- **Domain objects depending on the Data Mapper directly**: breaks the independence that justified the layer; route finds through a Separated Interface or avoid them with Lazy Load.
- **Hand-building a full mapping layer**: it's a complicated beast; buy an O/R mapping product for most cases.

## Code Examples
```java
class AbstractMapper...
    protected Map loadedMap = new HashMap();
    abstract protected String findStatement();

    protected DomainObject abstractFind(Long id) {
        DomainObject result = (DomainObject) loadedMap.get(id);
        if (result != null) return result;
        PreparedStatement findStatement = null;
        try {
            findStatement = DB.prepare(findStatement());
            findStatement.setLong(1, id.longValue());
            ResultSet rs = findStatement.executeQuery();
            rs.next();
            result = load(rs);
            return result;
        } catch (SQLException e) { throw new ApplicationException(e);
        } finally { DB.cleanUp(findStatement); }
    }

    protected DomainObject load(ResultSet rs) throws SQLException {
        Long id = new Long(rs.getLong(1));
        if (loadedMap.containsKey(id)) return (DomainObject) loadedMap.get(id);
        DomainObject result = doLoad(id, rs);
        loadedMap.put(id, result);
        return result;
    }
    abstract protected DomainObject doLoad(Long id, ResultSet rs) throws SQLException;
```
- **What it demonstrates**: Data Mapper's Layer Supertype — generic find/load skeleton with the deliberate double Identity Map check (find saves a database trip; load deduplicates rows returned by criteria queries).

## Reference Tables

| Pattern | Instance granularity | Contains domain logic? | Pairs with (ch9) | Best when |
|---|---|---|---|---|
| Table Data Gateway | One per table | No | Table Module, Transaction Script | Record-set-friendly environments (.NET); stored-procedure fronts |
| Row Data Gateway | One per row | No | Transaction Script | Reusable per-row DB access across scripts; code-gen from metadata |
| Active Record | One per row | Yes | Simple Domain Model | Isomorphic schema, CRUD-plus logic, simplicity valued |
| Data Mapper | Layer of mappers | No (domain objects hold it) | Complex Domain Model | Schema and objects must evolve independently |

## Worked Example
Fowler runs the same `people` table (id, lastname, firstname, number_of_dependents) through three patterns. As a Row Data Gateway: `PersonGateway` holds fields and insert/update SQL; a separate `PersonFinder` runs finds through a Registry-held Identity Map; a Transaction Script iterates `findResponsibles()` to format output — and a `Person` domain object can even wrap the gateway as its data holder, delegating `getNumberOfDependents()` to it. As an Active Record: the same fields, finders, and SQL move into `Person` itself, which now also computes `getExemption()` ($1,500 base + $750 per dependent) directly. As a Data Mapper: `Person` keeps only fields and logic; `PersonMapper` extends an `AbstractMapper` that owns the Identity Map and find/load/insert skeleton, with the subclass supplying SQL strings and `doLoad`/`doInsert`. Same table, three homes for the SQL — the difference is purely where behavior and coupling live.

## Key Takeaways
1. Choose the data source pattern from your domain logic pattern, not independently: gateways for Transaction Script, Table Data Gateway for Table Module, Active Record or Data Mapper for Domain Model.
2. Active Record vs. Data Mapper hinges on schema isomorphism and logic complexity — simple and table-shaped, take Active Record; anything with collections/inheritance/independent evolution, take Data Mapper.
3. Keep gateways logic-free; the moment domain logic creeps into a Row Data Gateway you have an Active Record, which is fine — but do it deliberately to kill duplication across scripts.
4. Always run finds through an Identity Map, and check it on both find and load paths.
5. Never return maps from queries; prefer Record Sets, DTOs, or domain objects depending on the layer above.
6. Repetitive gateways are code-generation targets (Metadata Mapping); repetitive mappers factor into a Layer Supertype.
7. Buy, don't build, a full-featured mapping layer.

## Connects To
- **Ch 3 (Mapping to Relational Databases)**: the narrative companion that frames this gateway-vs-mapper decision and the buy-vs-build advice.
- **Ch 9 (Domain Logic Patterns)**: Transaction Script, Table Module, and Domain Model are the other half of every selection rule in this chapter.
- **Ch 11 (Object-Relational Behavioral Patterns)**: Unit of Work, Identity Map, and Lazy Load are the machinery a real Data Mapper runs on.
- **Ch 12–13 (O-R Structural/Metadata Patterns)**: Identity Field, Foreign Key Mapping, and Metadata Mapping fill in the field-level details these patterns assume.
- **Ch 15 (Distribution)**: Data Transfer Object is the typed return vehicle recommended for gateway query results.
- **Ch 18 (Base Patterns)**: Gateway, Mapper, Layer Supertype, Registry, Separated Interface, and Record Set are the primitives all four patterns compose.
