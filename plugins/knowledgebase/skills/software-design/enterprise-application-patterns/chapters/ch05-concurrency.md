# Chapter 5: Concurrency

## Core Idea
Enterprise developers mostly escape concurrency's hardest problems by riding on transaction managers — but the moment a business interaction spans multiple database transactions, you must manage *offline concurrency* yourself, choosing deliberately between optimistic and pessimistic control based on conflict frequency and the pain a conflict inflicts on users.

## Frameworks Introduced
- **Optimistic Offline Lock**: Apply optimistic concurrency control across business transactions — everyone works on their own copy; conflicts are detected at commit by comparing a version marker (timestamp or sequential counter) against the shared data.
  - When to use: First choice for offline concurrency — when conflicts are rare or their consequences mild, and you want maximum liveness with the simplest implementation.
  - How: (1) Read data along with its version marker. (2) Let the user work freely across requests. (3) At commit, compare your version marker to the current one; if equal, commit and bump the marker; if not, reject the update and make the user redo the work.
  - Why it works / failure mode: It works because the lock is "held" only during commit, so concurrent sessions never block each other. It fails when conflicts are frequent or expensive — a user who loses an hour of lease data entry to a late conflict rejection loses faith in the system.
- **Pessimistic Offline Lock**: Prevent conflicts up front — whoever checks out the data first blocks everyone else from editing it until the business transaction completes.
  - When to use: When the results of a conflict are too painful for users to absorb — you must know early that you're in trouble, and you accept reduced liveness and harder programming.
  - How: Acquire a lock spanning system transactions before letting the user edit; hold it for the life of the business transaction; release on commit or cancel. Design lock types (read/write) with real domain input — this is not a purely technical, after-the-requirements decision.
  - Why it works / failure mode: Conflict *prevention* instead of detection — no wasted user work. Failure modes: reduced concurrency, hanging sessions leaving things locked, and deadlocks.
- **Coarse-Grained Lock**: Manage the concurrency of a group of related objects with a single lock instead of locking every object individually.
  - When to use: When per-object locking creates unmanageable complexity; choosing good lock groups requires domain knowledge.
  - How: Identify object clusters that change together (e.g., an aggregate root and its children) and attach one lock/version to the whole group.
- **Implicit Lock**: Have framework or supertype code acquire locks automatically rather than trusting application developers to remember.
  - When to use: Always worth considering with either offline lock pattern — forgotten-lock bugs are hard to find.
  - How: Route data access through a layer that acquires the appropriate lock as a side effect of loading or editing.

## Key Concepts
- **Lost update**: Two sessions edit the same data; the second write silently overwrites the first, destroying it.
- **Inconsistent read**: Reading two correct pieces of data at different moments yields a combination that was never true at any single point in time.
- **Correctness vs. liveness**: The essential concurrency trade-off — mechanisms that guarantee safety reduce how much concurrent work can proceed; you often trade some correctness for throughput.
- **Request / session**: A request is a single client call with a response; a session is a long-running sequence of requests the user regards as one logical interaction.
- **Isolation (technique)**: Partition data so only one active agent can reach it — programs enter an isolated zone where concurrency can be ignored; good concurrency design maximizes work done in such zones.
- **Immutability**: Data that never changes can be shared freely without any concurrency control; also, read-only applications can run off copied data sources.
- **System transaction**: A database-supported transaction delimited by begin/commit — ACID guaranteed by the RDBMS.
- **Business transaction**: A multi-request unit of work meaningful to the *user* (log in, set up payments, click OK); users expect ACID from it, but it can't usually be one system transaction.
- **Offline concurrency**: Concurrency control for data manipulated across multiple system transactions — the gap the application must bridge itself.
- **Lock escalation**: A transaction locking many rows gets promoted to a table lock, shutting everyone out — why a single "object" table at the Layer Supertype level is dangerous.

## Mental Models
- Think of an **optimistic lock as conflict detection and a pessimistic lock as conflict prevention** — choose by asking: how often will people collide, and how much will a collision hurt?
- Use the **source-code-control analogy**: optimistic locking is check-out-freely-merge-at-commit; pessimistic is exclusive checkout. Business data rarely automerges, which is why conflict severity matters more than with code.
- Think of **transactions as the framework that lets you use concurrency more while worrying about it less** — so keep as much work as possible inside a single system transaction before reaching for offline patterns.
- Use **isolated zones**: create per-request object graphs that no other thread can reference, so application developers never touch explicit synchronization.

## Anti-patterns
- **Long transactions as a scaling strategy**: spanning a system transaction across user requests turns the database into a bottleneck; refactoring from long to short transactions later is complex and poorly understood. (But if your concurrency needs are genuinely modest, a long transaction avoids much pain — use it while you can get away with it.)
- **Version-checking every datum you merely read**: controlling access to data that doesn't matter creates needless conflicts and waits — separate data you *used* (a summed charge list, a zip code feeding a tax calculation) from data you merely *displayed* (a product pick list).
- **Clever deadlock schemes**: it's easy to believe a scheme is deadlock-proof and then find a chain you didn't consider — prefer simple, conservative combinations (acquire all locks up front *plus* a timeout) even if they victimize unnecessarily.
- **Explicit synchronization in application code**: lock-and-synchronize bugs produce systems that work 99% of the time and throw random, unreproducible fits — application developers should almost never handle these mechanisms.
- **Object pooling for cheap objects**: pooled objects need synchronized access; in modern VMs object creation is fast, so fresh per-request objects avoid concurrency bugs and can actually improve scalability.
- **Static/global mutable state**: any use must be synchronized; if you need global memory, use a Registry backed by thread-specific storage.

## Reference Tables

| Isolation Level | Dirty Read | Unrepeatable Read | Phantom |
|---|---|---|---|
| Read Uncommitted | Yes | Yes | Yes |
| Read Committed | No | Yes | Yes |
| Repeatable Read | No | No | Yes |
| Serializable | No | No | No |

Pick isolation per transaction, not globally — balance correctness against liveness case by case; only serializable guarantees correctness.

| Server concurrency model | Isolation | Resource cost | Notes |
|---|---|---|---|
| Process-per-session | Best | Highest | No multithreading worries at all |
| Pooled process-per-request | Nearly as good | Moderate | Must release request resources at request end (Apache mod-perl model) |
| Thread-per-request | None — threads share memory | Lowest | Requires disciplined isolated zones; a rogue thread can corrupt the process |

Fowler and Rice favor process-per-request over thread-per-request for most teams: equally scalable, more robust, fewer threading headaches — few teams ever measure the difference anyway.

## Worked Example
Martin and David against a source-code control system. Lost update: Martin spends minutes editing `checkConcurrency` while David quickly changes `dateImportantParameter` in the same file and commits; Martin's later write overwrites David's, losing it forever. Inconsistent read: Martin counts seven classes in the locking package, takes a phone call while David commits two more there plus three in multiphase, then counts eight in multiphase — total fifteen, an answer that was *never* true (correct answers: twelve before, seventeen after). Under serializable isolation Martin is guaranteed twelve or seventeen; each weaker level admits a specific error — phantoms (repeatable read), unrepeatable reads (read committed), dirty reads including David's later-rolled-back files (read uncommitted). The same pair also demonstrates deadlock: Martin locks Customer, David locks Order, each then needs the other's file — resolved by victim-picking, timeouts, acquire-all-locks-up-front, or a fixed lock ordering (alphabetical: David, holding Order, can't then request Customer).

## Key Takeaways
1. Keep every business transaction inside a single system transaction whenever you possibly can — offline concurrency patterns are a last resort, not a destination.
2. Choose Optimistic Offline Lock by default; switch to Pessimistic Offline Lock only when late conflict discovery would be too painful for users.
3. Concurrency strategy is a user-experience decision requiring domain knowledge, not a purely technical one deferred until after requirements.
4. Analyze which read data actually *matters* (feeds calculations) versus what was merely displayed — control only the former.
5. Never make a transaction span user think-time; start it at request begin and commit at request end, and watch for lock escalation on hot tables.
6. On the application server, buy isolation instead of programming it: process-per-request, per-request object graphs, no statics, pooled only for expensive resources like database connections.
7. Atomicity and durability of a business transaction come cheap (commit phase in one system transaction, with Unit of Work tracking changes); isolation is the hard property — that's what the offline lock patterns exist for.

## Connects To
- **Ch 6**: Session State — business-transaction data that isn't yet committable is session state; this chapter's business/system transaction split motivates that whole discussion.
- **Ch 2**: Domain logic choice determines change tracking — Domain Model pairs with Unit of Work; Transaction Script tracks changes manually.
- **Ch 11 (Offline Concurrency patterns)**: Full pattern write-ups of Optimistic Offline Lock (416), Pessimistic Offline Lock (426), Coarse-Grained Lock (438), Implicit Lock (449).
- **Ch 18 (Base patterns)**: Registry (480) as the thread-safe alternative to static variables.
