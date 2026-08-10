# Chapter 12: Object-Relational Structural Patterns

## Core Idea
Objects link by references and inheritance; tables link by keys and have neither collections nor hierarchies. These ten patterns are the structural vocabulary for bridging that mismatch: identity, associations, fine-grained values, object graphs, and the three ways to flatten an inheritance tree into tables.

## Frameworks Introduced

- **Identity Field**: Saves a database ID field in an object to maintain identity between an in-memory object and a database row.
  - When to use: whenever there's a mapping between in-memory objects and rows — i.e., with Domain Model or Row Data Gateway. Not needed for Transaction Script, Table Module, or Table Data Gateway.
  - How: pick the key (meaningless over meaningful, simple over compound, long integer, table-unique vs database-unique), store it in a field (or a Key class for compound keys, with equality and part accessors), and choose a generation strategy: database auto-increment, database counter/sequence, GUID, or a key table read in a separate transaction with keys grabbed in batches.
  - Why it works / failure mode: everything else in O-R mapping hangs off this correspondence. Fails when keys are meaningful (humans mistype them, breaking uniqueness and immutability) or when auto-increment hides the generated key until after commit, so you can't wire foreign keys of connected objects inside the transaction.

- **Foreign Key Mapping**: Maps an association between objects to a foreign key reference between tables.
  - When to use: almost all associations except many-to-many (foreign keys are single-valued; first normal form forbids multivalued fields).
  - How: single-valued reference — save the target's Identity Field as a foreign key column. Collection — reverse the direction: the foreign key lives on the "many" side's table. Updates to a collection: (1) delete and insert everything (only if the members are Dependent Mappings), (2) add a back pointer to make the association bidirectional and update from the single-valued side, or (3) diff the collection against the database or against what you first read. Break load cycles with Lazy Load or by registering empty objects in the Identity Map before filling them.
  - Why it works / failure mode: rides the relational model's native join mechanism. Fails on many-to-many; degrades to N+1 queries unless you write multitable joins.

- **Association Table Mapping**: Saves an association as a table with foreign keys to the tables that are linked by the association.
  - When to use: many-to-many associations (no real alternative); also when linking existing tables you can't alter.
  - How: create a link table holding only the two foreign keys, primary key the compound of both; no in-memory object corresponds to it. Load with two queries or a three-table join; update by treating the link table like a Dependent Mapping — delete all links and reinsert.

- **Dependent Mapping**: Has one class perform the database mapping for a child class.
  - When to use: an object referenced only by a single owner (typically a collection of children with no back pointer) whose members need no independent identity. Avoid with Unit of Work — untracked dependents produce orphan rows.
  - How: the owner's mapper does all SQL for the dependent; the dependent has no Identity Field, no Identity Map entry, no finder. Update by deleting all dependent rows and reinserting. Preconditions: exactly one owner, no outside references. Making dependents immutable simplifies change tracking.

- **Embedded Value**: Maps an object into several fields of another object's table.
  - When to use: small Value Objects — money, date range. All Value Objects should be persisted this way; also for one-to-one reference objects whose data has no meaning outside the owner. Prefer over Serialized LOB when you need SQL queries against the values.
  - How: the owner's load/save reads and writes the dependent's fields as columns of the owner's row; the value class has no persistence code. Think of it as Dependent Mapping for a single dependent.

- **Serialized LOB**: Saves a graph of objects by serializing them into a single large object (LOB), which it stores in a database field.
  - When to use: a complex subgraph (e.g., an organization hierarchy) that's never queried via SQL outside the application.
  - How: serialize as BLOB (compact, simple, opaque, versioning-fragile) or CLOB — XML being the sweet spot (human-readable, tool-supported, verbose; zip it if space matters). Put the LOB in its own table with an ID if multiple rows must share it; ensure the graph is reachable only through its single owner.

- **Single Table Inheritance**: Represents an inheritance hierarchy of classes as a single table that has columns for all the fields of the various classes.
  - When to use: default choice when subclass-specific data is modest and you want zero joins and refactoring-proof schemas.
  - How: one table with columns for every field in the hierarchy; irrelevant columns stay null. A type-code column tells the loader which subclass to instantiate.

- **Class Table Inheritance**: Represents an inheritance hierarchy of classes with one table for each class.
  - When to use: when a clean table-per-class model matters and normalized, waste-free tables outweigh join cost.
  - How: each class's fields map to its own table; link rows by shared primary key (or foreign keys to the supertype table). Loading joins the tables — or reads the root then follows a type code, at the cost of multiple queries.

- **Concrete Table Inheritance**: Represents an inheritance hierarchy of classes with one table per concrete class in the hierarchy.
  - When to use: when tables should be self-contained for other (non-object) applications and each class's access load should be spread.
  - How: each concrete class's table holds its own fields plus all inherited ones (superclass fields duplicated per table). Keys must be unique across the whole hierarchy, not just per table — you can't rely on database primary-key mechanisms.

- **Inheritance Mappers**: A structure to organize database mappers that handle inheritance hierarchies.
  - When to use: with any of the three inheritance mappings — there's no good alternative.
  - How: one mapper per domain class; load/save hook methods chain up the superclass so each mapper handles only its own fields. Concrete mappers declare typed find methods. For the abstract level, split two classes: an abstract mapper used by the concrete ones, plus a separate delegating mapper whose find/insert/update pick the right concrete mapper (via type code or instance test).

## Key Concepts
- **Meaningful vs meaningless key**: a human-significant key (SSN) vs a random number; meaningless wins because keys must be unique and immutable and humans mistype meaningful ones.
- **Simple vs compound key**: one column vs several (order ID + sequence); compound keys fit contextual tables but break uniform key-handling code.
- **Table-unique vs database-unique key**: unique per table vs across the whole database; database-unique enables a single Identity Map; inheritance hierarchies need hierarchy-unique keys.
- **Key table**: a name/nextID table read in a separate transaction, grabbing keys in batches to cut calls and contention.
- **Back pointer**: a reverse link making an association bidirectional so collection updates reduce to single-valued updates.
- **Type code**: a column identifying which subclass a row instantiates; interpreted by the mapper, cheaper than storing class names.
- **Link table**: the association table itself — no in-memory counterpart, no ID, compound primary key of the two foreign keys.
- **BLOB vs CLOB**: binary serialization (compact, opaque) vs textual/XML (readable, verbose) for Serialized LOB.
- **Method object**: a complicated method promoted to its own object so parameters become fields (used for multitable association loading).
- **Hook method**: a superclass-defined override point (loadFindStatement, createKey, insertKey) letting the default handle simple keys while subclasses handle compound ones.

## Mental Models
- Reverse the pointer for collections: objects point from one to many; databases point from many to one. You can't store a collection in a column, so the foreign key always lives on the child.
- Treat ownership as license to bulldoze: when nothing outside references a child (Dependent Mapping, link tables), delete-all-and-reinsert beats clever diffing — correct and simple wins.
- Think of the inheritance trio as one dial: fields-in-one-table ↔ table-per-class ↔ duplicated-per-concrete-class. You trade wasted columns against joins against duplication — and you can mix all three in a single hierarchy.
- Use Embedded Value vs Serialized LOB by queryability: if SQL ever needs to see inside the value, embed its fields; if it's an opaque application-only graph, serialize it.

## Anti-patterns
- **Meaningful keys**: human data leaks into identity; typos destroy uniqueness and immutability, and fixes ripple through every foreign key.
- **Dates/times in keys**: fractional-second precision drifts between systems, breaking equality and portability.
- **Key allocation inside the business transaction**: write-locking the key table row for the whole transaction serializes every insert; use a separate transaction and batch keys.
- **Dependent Mapping with Unit of Work**: the Unit of Work doesn't track dependents, so delete-and-reinsert produces orphan rows it never sees.
- **Customer LOB embedded in every order row**: duplicated serialized data makes updates impossible — put shared LOBs in their own table (unless you deliberately want a point-in-time snapshot).
- **max(ID)+1 key generation on a busy table**: read-locks the whole table and hands duplicate IDs to concurrent transactions.
- **One query per object in graphs**: loading 100 employees with per-employee skill queries costs 101 round-trips; join across the association table when it's measurably slow.

## Code Examples
```csharp
class EmployeeMapper...
    private void saveSkills(Employee emp) {
        deleteSkills(emp);
        foreach (Skill s in emp.Skills) {
            DataRow row = skillLinkTable.NewRow();
            row["employeeID"] = emp.Id;
            row["skillID"] = s.Id;
            skillLinkTable.Rows.Add(row);
        }
    }
    private void deleteSkills(Employee emp) {
        DataRow[] skillRows = skillLinkRows(emp);
        foreach (DataRow r in skillRows) r.Delete();
    }
```
- **What it demonstrates**: the delete-and-reinsert update strategy for an association (link) table — no diffing needed because nothing else references the links.

```csharp
class PlayerMapper...
    public Player Find(long key) {
        DataRow row = FindRow(key);
        if (row == null) return null;
        String typecode = (String) row["type"];
        switch (typecode) {
            case BowlerMapper.TYPE_CODE:     return (Player) bmapper.Find(row);
            case CricketerMapper.TYPE_CODE:  return (Player) cmapper.Find(row);
            case FootballerMapper.TYPE_CODE: return (Player) fmapper.Find(row);
            default: throw new Exception("unknown type");
        }
    }
```
- **What it demonstrates**: Inheritance Mappers — the abstract-level mapper reads the type code and delegates to the concrete mapper that instantiates the right subclass.

## Reference Tables

| Criterion | Single Table | Class Table | Concrete Table |
|---|---|---|---|
| Tables | One for whole hierarchy | One per class | One per concrete class |
| Joins on read | None | Join or multiple queries per object | None (when class is known) |
| Wasted space | Null columns for irrelevant fields | None | None, but superclass fields duplicated |
| Field refactoring (move up/down hierarchy) | No schema change | Schema change required | Table changes; superclass field change hits every table |
| Key handling | Simple | Shared/linked keys across tables | Hard: keys must be unique across hierarchy |
| Find on superclass | One table scan | Root table then dispatch | Query every table or outer join |
| Contention risk | One big, heavily locked table | Supertype table bottleneck | Load spread across tables |
| Best when | Modest subclass data, schema stability valued | Clean model↔schema mapping, normalization | Tables shared with non-object apps |

Collection-update strategies (Foreign Key Mapping): delete-and-insert (only for Dependent Mappings), back pointer (changes object model, simplest updates), diff vs database (extra read) or vs first-read copy (needed anyway for Optimistic Offline Lock).

Key generation options: DB auto-increment (easy; generated key invisible pre-commit), DB counter/sequence (ideal but nonstandard), GUID (always unique; big, index-unfriendly), max+1 scan (locks table — small systems only), key table (portable; use a separate transaction and batch).

## Worked Example
Orders and line items with a compound key. Table `orders(ID pk)`; `line_items(orderID, seq, primary key(orderID, seq))`. A generic `Key` class wraps an `Object[]`, defines equality element-by-element, and offers convenience constructors and `longValue(i)` accessors. The mapper Layer Supertype implements the default path for simple integral keys — `findStatementString`, `loadFindStatement`, `createKey`, `insertKey` are hook methods. `OrderMapper` uses the defaults; `LineItemMapper` overrides them to bind two parameters, build a two-part key from `orderID` and `seq`, and pull both parts back out with small helper methods. Insertion exposes the structural truth: a line item can't generate its own key because half of it belongs to its order, so the mapper's generic `insert(subject)` throws UnsupportedOperationException and a dedicated `insert(item, order)` builds the key from the order's ID plus the next sequence number, computed by scanning the order's in-memory line items. The lesson: hook methods keep the common case clean while compound keys pay their complexity cost only where they exist — and a key that borrows identity from a parent forces the parent into the insertion API.

## Key Takeaways
1. Choose keys once and boringly: meaningless, simple, long integer, generated by a sequence or a batched key table in its own transaction — every pattern downstream depends on this.
2. Collections invert in the database: the foreign key goes on the child; many-to-many forces a link table (Association Table Mapping).
3. Exclusive ownership is a simplification engine: Dependent Mapping, Embedded Value, and link tables all exploit "nothing else references this" to replace diffing with delete-and-reinsert and to skip identity machinery entirely.
4. Match value-persistence to queryability: Embedded Value when SQL must see the fields, Serialized LOB (prefer XML) when the graph is opaque to the database.
5. There's no free inheritance mapping — Single wastes columns, Class pays in joins, Concrete pays in duplication and key headaches; mix patterns within one hierarchy where it helps.
6. Structure all inheritance mapping with Inheritance Mappers: load/save hooks chaining up the class hierarchy, typed finds on concrete mappers, and a separate delegating mapper for the abstract level.
7. Optimize round-trips only where measured: multitable joins and method-object loaders cut 101 queries to 1 but complicate code — spend that complexity on the slow paths, not everywhere.

## Connects To
- **Ch 3 (Mapping to Relational Databases)**: the narrative chapter whose structural-mapping advice these patterns implement.
- **Ch 10 (Data Source Architectural Patterns)**: Data Mapper, Active Record, and Row Data Gateway are the hosts inside which these mappings live.
- **Ch 11 (O-R Behavioral Patterns)**: Identity Map caches by Identity Field; Unit of Work sequences inserts for Foreign Key Mapping (and conflicts with Dependent Mapping); Lazy Load breaks reference cycles.
- **Ch 13 (O-R Metadata Mapping)**: Metadata Mapping generates the repetitive mapper code these patterns otherwise hand-write.
- **Ch 18 (Base Patterns)**: Layer Supertype hosts the default key/find/insert behavior; Value Object is what Embedded Value persists; Service Stub motivates isolating key generation.
