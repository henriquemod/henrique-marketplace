# Chapter 7: Transactions

## Core Idea
A transaction is an abstraction layer that collapses "a large class of errors" — crashes, power failures, concurrency races — "down to a simple transaction abort," so the application just retries. The chapter's framework: know exactly which race conditions each isolation level does and does not prevent, because "isolation levels are hard to understand, and inconsistently implemented in different databases."

## Frameworks Introduced
- **ACID, precisely** (in practice "one database's ACID does not equal another's"):
  - *Atomicity* — **abortability**, not concurrency: on fault, all of a transaction's writes are discarded; the app can safely retry. ("Abortability would have been a better term.")
  - *Consistency* — the application's invariants hold; this is a property of the *application*, not the database ("the C doesn't really belong in ACID" — it was "tossed in to make the acronym work," per Joe Hellerstein).
  - *Isolation* — concurrent transactions can't step on each other; formally serializability, in practice usually something weaker.
  - *Durability* — committed data survives faults; perfect durability doesn't exist (correlated disk failures, firmware bugs) — replication + backups in combination.
- **The race-condition taxonomy** (each defines an isolation level by what it prevents):
  - *Dirty read* — reading uncommitted data. Prevented by **read committed**.
  - *Dirty write* — overwriting uncommitted data. Prevented by almost everything (row locks).
  - *Read skew (nonrepeatable read)* — seeing different parts of the DB at different points in time (e.g. backup + restore = permanent inconsistency). Prevented by **snapshot isolation** via MVCC.
  - *Lost update* — two read-modify-write cycles; one clobbers the other (counters, wiki pages). Prevented by atomic operations (`UPDATE counters SET value = value + 1`), explicit `SELECT ... FOR UPDATE`, automatic detection (PostgreSQL/Oracle snapshot isolation — *not* MySQL InnoDB), or compare-and-set.
  - *Write skew* — two transactions read the same objects, then update *different* objects based on what they read; the premise of each write is invalidated by the other. Only **serializable** prevents it generally. Pattern: SELECT checks a requirement → application decides → write changes the requirement's truth.
  - *Phantom* — a write changes the result of another transaction's search query; worst when the query checks for *absence* (no row to lock). Fixes: index-range (next-key) locks under 2PL; artificial conflict rows ("materializing conflicts" — last resort).
- **The write-skew spotting drill**: doctors on-call (both doctors read "2 on call," both go off call → 0 on call), meeting-room double-booking, multiplayer move conflicts, double-spending, username claiming — all share the shape *read → decide → write elsewhere*. Uniqueness constraints save the username case; the rest need serializability or explicit locks on the read set.
- **The three serializability implementations**:
  - *Actual serial execution* (VoltDB, Redis, Datomic): one transaction at a time on one CPU core — viable since RAM got cheap and OLTP transactions are short. Requires **stored procedures** (no network round-trips mid-transaction: "interactive transactions would spend most time waiting"), and cross-partition transactions are vastly slower — data must partition cleanly.
  - *Two-phase locking (2PL)*: readers block writers and writers block readers (shared/exclusive locks held to commit); plus predicate or index-range locks for phantoms. The decades-long standard (MySQL serializable, SQL Server); cost: terrible tail latency (one stalled transaction queues everyone), frequent deadlocks.
  - *Serializable snapshot isolation (SSI)* (PostgreSQL `SERIALIZABLE`, FoundationDB): **optimistic** — run on a snapshot without blocking; at commit, detect whether the transaction acted on outdated premises (reads of since-overwritten MVCC versions; writes affecting prior reads) and abort. Wins when contention is low; aborts waste work when contention is high; read-only transactions get consistency for free. "Perhaps the least disappointing" option.
  - Decision: low contention → SSI; hot-key contention with tiny fast transactions → serial execution; legacy/portability → 2PL and accept latency.
- **Retry discipline**: aborted transactions should be retried, but beware — retrying after an *ack lost in the network* applies twice (need app-level idempotence); retrying under *overload* amplifies overload (limit retries, exponential backoff); side effects outside the DB (emails!) happen on every attempt; permanent errors (constraint violations) must not be retried.

## Key Concepts
- **Read committed**: default in PostgreSQL, Oracle, SQL Server; implemented with row locks (writes) + remembered old values (reads — "no dirty-read locks," or one slow writer would stall all readers).
- **Snapshot isolation / MVCC**: each transaction reads from a consistent snapshot defined by transaction IDs — "readers never block writers, writers never block readers." Named `REPEATABLE READ` in PostgreSQL/MySQL, `SERIALIZABLE` in Oracle — the naming chaos is itself a warning.
- **Visibility rule**: a row version is visible if its creator committed before the snapshot began and it isn't deleted (or the deleter hadn't committed).
- **Index in MVCC**: either index all versions and filter (PostgreSQL), or append-only/copy-on-write B-trees (CouchDB, Datomic, LMDB).
- **Single-object atomicity**: even one-key writes need crash-safety (log) and isolation (latches); atomic increment and compare-and-set are single-object tools — "not transactions in the usual sense."
- **When you need multi-object transactions**: foreign-key/reference consistency, denormalized data sync, secondary-index updates — all break in "very difficult to reason about" ways without them.
- **Predicate lock**: a lock on a *search condition* (all rooms in a time range), including objects that don't exist yet — the complete but slow anti-phantom tool; index-range locks are the practical approximation (lock a superset).
- **Two-phase locking phases**: acquiring locks while running; releasing at end (commit/abort) — hence "two-phase." (Do not confuse with two-phase *commit*, Ch 9.)

## Mental Models
- Read the isolation ladder as "which anomalies am I still exposed to?" — not as marketing tiers. Weak isolation levels "have been causing a lot of trouble" in real money-losing systems; don't take "ACID" on faith.
- Write skew detector: anywhere your code does `SELECT` → `if` → `INSERT/UPDATE` *of something other than what you selected*, the premise can rot between read and write.
- MVCC's core bargain: pay in storage (version chains) and vacuum work; get non-blocking consistent reads, long-running read transactions (backups, analytics) for free.
- Optimistic (SSI) vs. pessimistic (2PL/serial) is a bet on contention: low contention rewards optimism; high contention punishes it with aborts.

## Anti-patterns
- **Assuming `REPEATABLE READ` means the same thing everywhere** — MySQL's doesn't detect lost updates; Oracle's `SERIALIZABLE` is actually snapshot isolation; "no one really knows what repeatable read means."
- **Read-modify-write in application code without a concurrency tool** — the lost-update factory; use atomic ops, `FOR UPDATE`, or CAS. (Beware: ORMs make it easy to write this accidentally.)
- **Checking a constraint with a SELECT, then writing** (write skew) — the check is stale by the time you write; lock the read set or go serializable.
- **Guarding uniqueness with snapshot isolation** — phantoms slip through; use a unique constraint and handle the violation.
- **Treating transaction abort as an error to bubble up** — the entire *point* of aborts is safe retry; but retry with idempotence, backoff, and side-effect discipline.
- **Leaderless/Dynamo-style "transactions"** — quorum writes don't give you any of this; last-write-wins conflict resolution + read-modify-write = silent loss.

## Reference Tables
| Anomaly | Read committed | Snapshot isolation | Serializable |
|---|---|---|---|
| Dirty read | ✔ prevented | ✔ | ✔ |
| Dirty write | ✔ | ✔ | ✔ |
| Read skew | ✘ | ✔ | ✔ |
| Lost update | ✘ | partial (engine-dependent) | ✔ |
| Write skew | ✘ | ✘ | ✔ |
| Phantoms | ✘ | mostly ✘ (in write-skew form) | ✔ (index-range locks / SSI) |

## Worked Example
The on-call doctors (write skew end-to-end). Invariant: ≥1 doctor on call. Alice and Bob (both on call) simultaneously request leave. Each transaction: `SELECT count(*) FROM doctors WHERE on_call = true AND shift_id = 1234` → sees 2 → `UPDATE doctors SET on_call = false WHERE name = <self> AND shift_id = 1234` → commit. Under snapshot isolation both snapshots show 2; the two UPDATEs touch *different rows*, so no lock conflict, no lost update — both commit; zero doctors on call; invariant broken. Fixes, in order of preference: (1) run `SERIALIZABLE` — SSI detects that each transaction's read set was changed by the other's commit and aborts one; (2) explicitly lock the premise: `SELECT ... FOR UPDATE` on *all* on-call rows for the shift, serializing the two requests; (3) restructure so the premise is a row you *write*: a per-shift row holding the on-call count, decremented atomically — turning write skew into an ordinary conflict the database can see. The general lesson: the database only detects conflicts on what you *write*; write skew hides because the conflicting object is something you only *read*.

## Key Takeaways
1. Atomicity = safe retry; isolation = defined blindness to concurrency; know both by their anomalies, not their acronyms.
2. Read committed and snapshot isolation are the workhorses; MVCC gives consistent snapshots without blocking readers or writers.
3. Lost updates have cheap fixes (atomic ops, FOR UPDATE, CAS, auto-detection); use them everywhere you read-modify-write.
4. Write skew and phantoms are the silent killers: any read→decide→write-elsewhere pattern needs serializability, explicit premise locks, or materialized conflicts.
5. Serializability today is genuinely affordable via one of three routes — serial execution (partitionable, tiny transactions), 2PL (portable, slow tails), SSI (optimistic, low contention) — pick by contention profile.
6. Isolation level names lie across vendors; test the anomaly, not the label.

## Connects To
- **Ch 5**: single-object atomic ops vs. the multi-leader conflict world that lacks transactions entirely.
- **Ch 9**: distributed transactions, 2PC, and why cross-partition serializability escalates to consensus.
- **Ch 12**: the book's later argument that many invariants can be protected more scalably without cross-partition transactions.
