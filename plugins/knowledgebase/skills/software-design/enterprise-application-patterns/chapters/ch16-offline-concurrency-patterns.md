# Chapter 16: Offline Concurrency Patterns

## Core Idea
A business transaction spans multiple system transactions, so the database's concurrency control can't protect it — you must manage conflicts yourself, either by detecting them at commit (optimistic) or preventing them up front with your own lock manager (pessimistic).

## Frameworks Introduced

- **Optimistic Offline Lock** (Rice): Prevents conflicts between concurrent business transactions by detecting a conflict and rolling back the transaction.
  - When to use: Chance of conflict between sessions is low. Make it your default — far easier to implement and less defect-prone than pessimistic locking.
  - How: Add a `version` column (plus `modifiedBy`/`modified` for good error messages) to each record. Session keeps the version it loaded. Every UPDATE/DELETE adds `AND version = ?` to the where clause and increments the version; row count 1 = lock acquired, 0 = conflict → roll back the system transaction and abort or retry. Acquisition MUST happen in the same system transaction that commits the changes. Alternative when you can't add a column: put every field in the where clause. Never use timestamps for the check — clocks are unreliable, especially across servers.
  - Why it works / failure mode: A single SQL statement atomically acquires the lock and applies the change. Failure mode: it only catches write-write conflicts by default — inconsistent reads (data you read but didn't change) slip through unless you version-check read dependencies too. And conflicts surface only at commit, after the user has done all the work.

- **Pessimistic Offline Lock** (Rice): Prevents conflicts between concurrent business transactions by allowing only one business transaction at a time to access data.
  - When to use: Conflict is likely, or the cost of losing work is unacceptable. Use it as a complement to optimistic locking on the records that need it — never lock everything.
  - How: Three phases. (1) Pick a lock type: **exclusive write lock** (lock only to edit — best concurrency, readers may see stale data), **exclusive read lock** (lock even to load — safest, worst concurrency), or **read/write lock** (read and write locks mutually exclusive; multiple concurrent read locks allowed — best of both, hardest to implement and to explain to domain modelers). (2) Build a lock manager: a single table (in-memory singleton, or a DB table once you're clustered) mapping lockable ID → owner (session/business-transaction ID). Business code talks only to the manager, never to lock objects. (3) Define the protocol: lock before loading (guarantees freshness), lock the ID rather than the object, release on business transaction completion, and on lock failure throw immediately — aborting beats waiting, and never waiting makes deadlock impossible. Serialize lock-table access (a DB uniqueness constraint on the lockable ID does it for exclusive locks). Handle abandoned sessions with timeouts, e.g. tied to HTTP session expiry.
  - Why it works / failure mode: Conflicts surface at the *start* of work, not the end. Failure mode: the lock table is a serial bottleneck, and a wrong strategy (locking everything, wrong lock type) degrades a multi-user system into a single-user one — no technical implementation rescues a bad locking strategy.

- **Coarse-Grained Lock** (Rice & Foemmel): Locks a set of related objects with a single lock.
  - When to use: Objects are edited as a group (customer + addresses, lease + assets — an Evans/DDD aggregate), or per-object locking causes lock-table contention or forces loading whole groups just to lock them.
  - How: Two implementations. **Shared version**: every member of the group points at the *same* version object instance (same row, not equal value); incrementing it locks the whole group, and it doubles as the lockable token for a shared pessimistic lock. **Root lock**: lock only the aggregate root; every member navigates to its root (direct link or parent chain with Lazy Load) and the mechanism locks that instead. Trade-offs: shared version means joins to the version table on nearly every select; root lock means navigation loads and possible staleness by the time you reach the root.

- **Implicit Lock** (Rice): Allows framework or layer supertype code to acquire offline locks.
  - When to use: All but the simplest applications — one forgotten lock call silently breaks the whole scheme, and locking bugs evade test suites.
  - How: List every mandatory locking task (store/check/increment versions; acquire read locks on load; release all locks at completion) and push them into Layer Supertype, mapper decorators, or code generation. Exception: don't implicitly acquire *write* locks — the framework can't know when failing is acceptable, and implicit write locks hide concurrency costs from the domain discussion. Instead, have the framework *verify* at commit that the write lock is held, throwing a concurrency exception (not an assert) if not.

## Key Concepts
- **Business transaction**: A unit of work spanning multiple requests/system transactions that must appear atomic and consistent to the user.
- **System transaction**: A database transaction; the only scope in which the DBMS guarantees anything.
- **Lost update**: Two sessions edit the same record; the second commit silently overwrites the first.
- **Inconsistent read**: A session reads data that another session changes mid-business-transaction, invalidating derived results even though nothing it *wrote* conflicts.
- **Version check on reads**: Adding read-dependencies to the change set (or a separate check list) so optimistic locking also detects inconsistent reads; rereading the version needs repeatable-read isolation or stronger — otherwise increment it.
- **checkCurrent**: An early advisory check that data is still current; useful to fail fast, but never a guarantee against commit-time conflict.
- **Lock manager**: The single authority that grants/denies lock requests, mapping lockable IDs to owners; exactly one table per system.
- **Lock owner**: The business transaction — in practice usually the session ID, which is interchangeable as long as transactions run serially within a session.
- **Aggregate**: (Evans) A cluster of objects treated as a unit for data changes, with a root as sole access point — the natural boundary for a Coarse-Grained Lock.
- **Merge**: Conflict resolution instead of rollback (the SCM model); powerful with optimistic locking but each business object type needs its own merge logic.

## Mental Models
- Think of an Optimistic Offline Lock as a lock you only acquire *at commit time* — a successful pre-commit validation is the lock. That's why incrementing versions before the commit transaction is pointless.
- Think of source control as the canonical optimistic system: high concurrency, conflicts rare, and a merge strategy means users rarely redo work. Your app is SCM with hundreds of record types instead of one.
- Ask "when will conflict maximize concurrency while minimizing lost work?" — not "optimistic or pessimistic?". They're complements: optimistic by default, pessimistic only where conflict is frequent or expensive.
- Concurrency management is a domain problem wearing a technical costume: whether an address change invalidates a tax calculation, or two users appending to one collection is a conflict, are business questions no locking pattern answers for you.

## Anti-patterns
- **Long system transactions as the lazy fix**: Holding a DB transaction across user think-time; transaction systems aren't built for it. (Though for a rare, short business transaction, measure before ruling it out.)
- **Timestamp-based optimistic checks**: System clocks drift, especially across servers — use a version count.
- **Waiting on unavailable locks**: Waiting across system transactions invites deadlock and 20-minute holds; throw immediately instead, and deadlock handling disappears.
- **Locking every record pessimistically**: Creates massive contention and a de facto single-user system.
- **Explicit locking left to developer discipline**: "If an item might be locked anywhere it must be locked everywhere" — one forgotten call corrupts data invisibly; that's the entire case for Implicit Lock.
- **Skipping rollback on concurrency exception**: The commit's system transaction must roll back or partial changes leak into the record data.
- **Unnatural object relationships for cheap locking**: Don't warp the model just to enable a Coarse-Grained Lock driven by performance alone.

## Code Examples
```java
class LockingMapper implements Mapper {
    private Mapper impl;
    public LockingMapper(Mapper impl) { this.impl = impl; }

    public DomainObject find(Long id) {
        ExclusiveReadLockManager.INSTANCE.acquireLock(
            id, AppSessionManager.getSession().getId());
        return impl.find(id);
    }
    public void insert(DomainObject obj) { impl.insert(obj); }
    public void update(DomainObject obj) { impl.update(obj); }
    public void delete(DomainObject obj) { impl.delete(obj); }
}

// Registry wraps every mapper so no developer can forget the lock:
public void registerMapper(Class cls, Mapper mapper) {
    mappers.put(cls, new LockingMapper(mapper));
}
```
- **What it demonstrates**: Implicit Lock via a GoF decorator — every `find()` acquires the exclusive read lock before loading, invisibly to business code.

```sql
UPDATE customer SET name = ?, modifiedBy = ?, modified = ?, version = ?
    WHERE id = ? AND version = ?
-- row count 1 = lock acquired; 0 = conflict, roll back
```
- **What it demonstrates**: The whole Optimistic Offline Lock mechanism in one statement — check and update are atomic.

## Reference Tables

| Dimension | Optimistic Offline Lock | Pessimistic Offline Lock |
|---|---|---|
| Assumes conflict is | Rare | Likely (or too costly to allow) |
| Conflict surfaces | At commit — work already done | At start — before work begins |
| Concurrency | High (everyone works simultaneously) | Reduced (serialized access) |
| Implementation cost | Low — a version column + where clause | High — lock manager, protocol, timeouts, session choreography |
| Infrastructure | None beyond schema | Lock table, serialization, lost-session cleanup |
| Failure cost to user | Redo entire business transaction | Abort up front, no lost work |
| Default role | System-wide default | Targeted complement for hot/expensive records |

| Pessimistic lock type | Lock needed to | Concurrency | Complexity |
|---|---|---|---|
| Exclusive write lock | Edit | Highest | Low |
| Exclusive read lock | Load | Lowest | Low |
| Read/write lock | Read blocks writes; writes block all; many readers OK | Middle | High |

## Worked Example
The billing inconsistent-read: a charge-generation session loads a customer's address to compute sales tax while a separate maintenance session edits that address. Tax depends on location, so the computed rate may be wrong — but plain optimistic locking never notices, because the charge session didn't *change* the address. Fix: the charge session declares its read dependency, version-checking the address at commit (add it to the change set, or keep a separate read list). Fowler's Unit of Work variant does this with `registerRead()`: `commit()` walks the read list and calls `increment()` on each dependent's version — the blunt increment chosen because the isolation level is unknown (a version *reread* only suffices under repeatable read or stronger) — rolling back the system transaction on any `ConcurrencyException`. Coarser alternatives: a Coarse-Grained Lock over customer + address, or one long transaction for the problem spot.

## Key Takeaways
1. Once a business transaction crosses system-transaction boundaries, ACID no longer protects you — pick an offline strategy deliberately, per record type.
2. Default to Optimistic Offline Lock; add Pessimistic Offline Lock only where conflicts are frequent or losing finished work is unacceptable. The right question is how to maximize concurrency while minimizing conflicts, not which pattern "wins".
3. Optimistic lock acquisition and the data change must share one system transaction — the versioned UPDATE/DELETE gives you both in a single atomic statement.
4. Version-check what you *read and depended on*, not just what you wrote — inconsistent reads are the silent killer, and which reads matter is a business question.
5. Pessimistic lock managers should fail fast: throw on unavailable locks (no deadlock handling needed), lock IDs before loading, release at business-transaction end, and plan for abandoned sessions.
6. Group-edited objects (aggregates) deserve one Coarse-Grained Lock — a shared version or a root lock — cutting both code and lock-table contention.
7. Locking mechanics belong in the framework (Implicit Lock): mandatory steps a developer can forget will eventually be forgotten, and locking bugs don't show up in tests. But keep write-lock *acquisition* explicit — it's a domain decision.

## Connects To
- **Ch 5 (Concurrency)**: The narrative companion — defines business vs. system transactions, isolation levels, and the lost update/inconsistent read problems these four patterns solve.
- **Ch 11 (Unit of Work)**: Unit of Work is where offline locks are acquired — the commit hook for version increments, consistent-read checks, and write-lock verification.
- **Ch 9 / Ch 10 (Domain Model, Data Mapper)**: All the chapter's implementations hang locking off Data Mappers and a Layer Supertype, which is precisely what makes Implicit Lock possible.
- **Ch 15 (Identity Map, Lazy Load)**: Identity Map prevents two versions of one object inside a transaction (and makes shared versions point to one instance); Lazy Load walks the path to an aggregate root without loading the world.
- **Ch 17 (Session State patterns)**: Where the session — the lock owner and version holder — actually lives across requests.
