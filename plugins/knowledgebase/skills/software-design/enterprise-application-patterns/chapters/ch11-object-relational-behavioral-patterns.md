# Chapter 11: Object-Relational Behavioral Patterns

## Core Idea
When a domain model moves data in and out of a relational database, three behavioral problems appear: knowing what changed so you can write it back (Unit of Work), never loading the same record into two objects (Identity Map), and not dragging the whole object graph into memory on every read (Lazy Load).

## Frameworks Introduced

- **Unit of Work**: Maintains a list of objects affected by a business transaction and coordinates the writing out of changes and the resolution of concurrency problems.
  - When to use: Any time you manipulate multiple objects per business transaction and need to synchronize in-memory state with the database — especially with a Domain Model, where dirty-flag traversal or per-change writes become unmanageable.
  - How: Track three change lists (new, dirty, removed). Three registration variants: **caller registration** (client explicitly registers each changed object — flexible but forgettable), **object registration** (setters call `markDirty()`, loads call `markClean()` — the usual choice; code generation, bytecode post-processing, or AOP can inject the calls), and **unit of work controller** (TOPLink style: the UoW mediates all reads, copies objects at read time, diffs at commit — no registration calls in domain objects, enables field-selective updates). At commit: open one system transaction, run concurrency checks, write everything in dependency order (topological sort or fixed table sequence — same table order across transactions also minimizes deadlocks), ideally as batched SQL.
  - Why it works / failure mode: Centralizing change tracking means one commit, one transaction, correct ordering — and it's the platform for offline locks. Failure mode: a missed registration call silently drops a write; a UoW shared across threads "lies the way to madness."

- **Identity Map**: Ensures that each object gets loaded only once by keeping every loaded object in a map; looks up objects using the map when referring to them.
  - When to use: Almost any time you load objects that can be modified — two in-memory copies of one row means inconsistent updates. Also doubles as a read cache.
  - How: Keyed by primary key (surrogate keys fit best). Decisions: **explicit** (`findPerson(1)`, compile-time checked — Fowler's preference) vs. **generic** (`find("Person", 1)`, reusable); **one map per class** (usual; one per inheritance tree to keep polymorphic lookups sane) vs. **one per session** (needs database-unique keys); **where**: inside the Unit of Work if you have one, else a session-scoped Registry. Read-only immutable data may live in a process-wide map; updatable objects always in session scope.
  - Why it works / failure mode: One map lookup per load guarantees one object per row and free caching. Failure mode: sharing an updatable map across sessions forces you to write transactional protection for the map itself.

- **Lazy Load**: An object that doesn't contain all of the data you need but knows how to get it.
  - When to use: Only when the deferred data requires an **extra database call** and usually isn't needed when the main object is used. Never for fields in the same row — extra columns are nearly free. Don't add it until you actively need it.
  - How — the four flavors:
    1. **Lazy initialization**: getter checks for null, loads on first access; requires self-encapsulation; couples domain to database (fits Active Record, Table/Row Data Gateway).
    2. **Virtual proxy**: stand-in object with the same interface that loads the real object on first method call; identity is a trap — multiple proxies for one conceptual object, so override equality. Safest for collections (Value Objects, identity doesn't matter).
    3. **Value holder**: wrapper object; `getValue()` triggers the load. Owning class knows about it and loses strong typing; never let it escape the owner.
    4. **Ghost**: the real object loaded with only its ID; any field access loads full state (state machine: GHOST → LOADING → LOADED). Goes straight into the Identity Map, which preserves identity and breaks cyclic-reference problems.
  - Practically you need only two degrees of laziness: full load and enough-for-a-list. Use per-use-case mappers (or a loading Strategy) to load the right subgraph.

## Key Concepts
- **Business transaction**: The logical unit of user work a UoW tracks, possibly spanning multiple system transactions and requests.
- **Caller vs. object registration**: Who tells the UoW about changes — the client explicitly, or the domain object's own setters.
- **Dirty object**: A loaded object whose state diverged from the database and must be updated at commit.
- **Topological sort of writes**: Ordering commits by foreign-key dependencies when the database checks referential integrity per statement.
- **Ripple loading**: One database call per element because a collection was filled with individual Lazy Loads.
- **Ghost**: A real object holding only its ID; loads its full state (possibly in commonly-used groups) on first access.
- **Light object**: A proxy/ghost pre-populated with cheap, commonly used fields.
- **Self-encapsulation**: All access to a field, even inside its own class, goes through the getter — prerequisite for lazy initialization.
- **Thread-scoped Registry**: Well-known place (e.g. ThreadLocal) where domain objects find the current Unit of Work or Identity Map.

## Mental Models
- Think of Identity Map as the answer to "a man with two watches never knows what time it is" — one row, one object, always.
- Think of a ghost as an object that is its own virtual proxy: every field lazy-initialized in one fell swoop.
- Use Unit of Work as the commit brain: application code never calls update methods; it registers facts and the UoW decides ordering, batching, and locking at commit.
- Laziness pays only when the work never happens: defer a load only if a real use case skips that data entirely.

## Anti-patterns
- **Write-per-change**: Saving on every object mutation multiplies database calls and forces a transaction open across the whole interaction.
- **Ripple loading**: Lazy-loading collection *elements* individually; instead make the collection itself the Lazy Load and fetch all contents in one query.
- **Multi-threaded Unit of Work**: Two threads sharing one UoW — "there lies the way to madness."
- **Proxy identity bugs**: Comparing virtual proxies with `==`; multiple proxies represent one object, so override and always use equality methods.
- **Speculative laziness**: Lazy Load adds complexity; splitting fields that live in the same row buys nothing.
- **Reversing the change set**: registerClean() implementations that remove objects from the dirty list — partial rollback of tracked state is always tricky.

## Code Examples
```java
class UnitOfWork...
  private List newObjects = new ArrayList();
  private List dirtyObjects = new ArrayList();
  private List removedObjects = new ArrayList();

  public void registerDirty(DomainObject obj) {
    Assert.notNull("id not null", obj.getId());
    Assert.isTrue("object not removed", !removedObjects.contains(obj));
    if (!dirtyObjects.contains(obj) && !newObjects.contains(obj)) {
      dirtyObjects.add(obj);
    }
  }

  public void commit() {
    insertNew();
    updateDirty();
    deleteRemoved();
  }

  private void insertNew() {
    for (Iterator objects = newObjects.iterator(); objects.hasNext();) {
      DomainObject obj = (DomainObject) objects.next();
      MapperRegistry.getMapper(obj.getClass()).insert(obj);
    }
  }

class DomainObject...
  protected void markDirty() { UnitOfWork.getCurrent().registerDirty(this); }

class Album...
  public void setTitle(String title) {
    this.title = title;
    markDirty();
  }
```
- **What it demonstrates**: Object registration — setters self-register with a ThreadLocal-current UoW; commit replays the three change lists through Data Mappers.

```java
class Supplier...
  public List getProducts() {
    if (products == null) products = Product.findForSupplier(getID());
    return products;
  }
```
- **What it demonstrates**: Lazy initialization in its entirety — null check in a self-encapsulated getter.

## Reference Tables

| Lazy Load flavor | Domain aware? | Identity safe? | Best with | Main cost |
|---|---|---|---|---|
| Lazy initialization | Yes (null check in getter) | Yes | Active Record, Table/Row Data Gateway | Couples domain to database |
| Virtual proxy | No | No — multiple proxies per object | Data Mapper; collections | Equality bugs; one proxy class per type (static languages) |
| Value holder | Yes (field typed as holder) | Yes, if never passed out | Domain classes needing generic laziness | Loses strong typing |
| Ghost | No (accessors trigger load) | Yes — lives in Identity Map from birth | Layer Supertype infrastructure | Every accessor must call Load(); ghost typing vs. inheritance |

| UoW registration variant | Who registers | Trade-off |
|---|---|---|
| Caller registration | Client code | Flexible (allows throwaway in-memory edits) but easy to forget |
| Object registration | Domain setters/loads | Habitual and reliable; still a bug when a call is missed — AOP/bytecode target |
| UoW controller (TOPLink) | The UoW itself, via read-time copies | No registration calls, field-selective updates; commit-time diff overhead |

## Worked Example
The C# ghost example wires all three patterns together. `EmployeeMapper.Find(key)` checks its `loadedMap` (an Identity Map); on a miss it creates a ghost — an `Employee` holding only its key, status GHOST — and maps it. No SQL runs yet. Every property (`Name { get { Load(); return _name; } }`) calls `Load()`, which asks a `DataSource` Registry (a Separated Interface, so the domain never sees mapper code) to find the right mapper and execute the find statement, transitioning GHOST → LOADING → LOADED. Inside `doLoadLine`, a simple value (name) is read from the cursor; a reference (department) is set via `depMapper.Find(...)`, yielding another ghost — the department's data loads only if touched; and the timesheet collection becomes a ghost `DomainList` with an attached `ListLoader` delegate that, on first access, runs one query and fills the whole list — collection-level laziness precisely to prevent ripple loading.

## Key Takeaways
1. Register changes as they happen and commit once: Unit of Work turns N small writes into one ordered, batched, concurrency-checked transaction.
2. Put the Identity Map inside the Unit of Work — the UoW is already the choke point for everything entering or leaving the database.
3. Check the map before every load; return the existing object or map the new one on the way in.
4. Prefer object registration; when even that is too error-prone, use a controller-style UoW or AOP/bytecode injection to keep persistence calls out of domain code.
5. Lazy Load only fields that cost an extra database call and often go unused — same-row data is effectively free.
6. Make collections lazy as a whole, never their elements; ghosts belong in the Identity Map immediately.
7. Two degrees of laziness suffice — full load and list-identification load — selected by per-use-case mappers or a loading strategy.

## Connects To
- **Ch 2 (Organizing Domain Logic)** / **Ch 9**: Domain Model is what makes explicit save-tracking untenable and these patterns necessary; Transaction Script often gets by with variables.
- **Ch 10 (Data Source Architectural Patterns)**: Data Mapper is what commit() invokes and what sets up proxies/ghost loaders; lazy initialization fits Active Record and the Gateways.
- **Ch 12 (O-R Structural Patterns)**: Identity Field determines map keys; Dependent Mapping removes the need for an Identity Map; Serialized LOB is the "same row, don't lazy-load" case.
- **Ch 16 (Offline Concurrency)**: Optimistic/Pessimistic Offline Lock run inside UoW commit and handle the cross-session conflicts Identity Map can't.
- **Ch 18 (Base Patterns)**: Registry locates the current UoW/map; Layer Supertype hosts mark/ghost machinery; Special Case covers null-as-legal-value and no-op UoWs for tests.
