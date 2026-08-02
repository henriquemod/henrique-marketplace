# Chapter 12: The Future of Data Systems

## Core Idea
No single tool serves all use cases, so applications inevitably *compose* data systems — and the most robust way to compose them is dataflow: designate systems of record, derive everything else via asynchronous log-driven transformations, enforce correctness with end-to-end idempotence and asynchronous constraint checking rather than distributed transactions. (Kleppmann flags this chapter as personal opinion and informed speculation.)

## Frameworks Introduced
- **Data integration via ordered logs**: when the same data must live in several forms (OLTP + search + cache + warehouse + ML features), don't dual-write — funnel all writes through a system of record and derive the rest by consuming its changelog in a deterministic order. "Updating a derived data system based on an event log can often be made deterministic and idempotent, making it quite easy to recover from faults" — distributed transactions across heterogeneous systems (XA) are the alternative and the book's verdict is blunt: log-based integration wins on fault containment, loose coupling, and scalability; XA amplifies failures.
  - Limits: total order has limits at scale — cross-partition, cross-datacenter, cross-service event ordering is undefined ("most consensus algorithms are designed for... a single node's throughput"; causal-dependency capture across streams is unsolved research).
- **Batch + stream unified**: derived views need both reprocessing (historical, for *evolving* the view — "the whole point of reprocessing is to produce a *different* view of the data," enabling gradual schema/product migrations with old and new views side by side) and stream updates (freshness). The **lambda architecture** pioneered the both-at-once idea but doubled every codebase (batch layer + speed layer); the trajectory is *unification* — replayable logs, exactly-once semantics, and event-time windowing in one engine (Flink-style; "batch is a special case of streaming").
- **Unbundling the database**: a database's internal machinery (index maintenance = a derived view kept in sync by an internal "trigger" on the write path) can be recomposed *across* systems: the event log plays the role of the write-ahead log, stream processors play index-builders, and each specialized store (search, cache, graph, ML) is one "index" of the shared log. "Unbundled databases": Unix philosophy applied to databases — "making internal features available as standalone components." Composition beats federation: writing (keeping derivations in sync) is the hard part, not unified reading.
  - Design consequence: *application code as derivation function* — state machines consuming streams, producing streams; stable message-passing fabric (the log) + replaceable transformation logic.
- **Dataflow all the way to the client**: if derived state is "just a view of the log," extend the subscription to end-user devices — UIs as materialized views that update live (offline-first apps, server-sent events/WebSockets); "thinking of reads as events" — even queries can be modeled as stream joins against materialized state (read-event sourcing enables e.g. reproducible reads and tracking causal dependencies of what a user *saw*).
- **Correctness without coordination — the end-to-end argument applied**:
  - *The duplicate problem is end-to-end*: TCP dedup, broker acks, even 2PC don't help if the *user* clicks twice or the app server retries — you need an **end-to-end operation identifier** (e.g. a client-generated UUID per attempt) carried through the whole flow; the sink dedups on it. "The transaction machinery alone is not enough: you need the end-to-end flow to be idempotent."
  - *Uniqueness needs ordering; ordering can be a log*: funnel all claims on a constraint (username, seat, balance) through one log partition; the first claim wins deterministically — "uniqueness checking can be scaled out by partitioning based on the value that needs to be unique" — no linearizable global store needed, only per-partition order.
  - *Timeliness vs. integrity*: split "consistency" into **timeliness** (users see up-to-date state — violated = temporary staleness, self-healing) and **integrity** (no corruption, no lost/contradicted data — violated = permanent until repaired). "In most applications, integrity is much more important than timeliness." Streaming systems can guarantee integrity *without* distributed transactions: exactly-once via idempotence + fault-tolerant logs.
  - *Compensation over prevention*: many business "constraints" don't actually need synchronous enforcement — overbooked flights get compensation, overdrafts get fees; **the apology workflow already exists in the business**, so optimistically accept, check asynchronously, apologize rarely. "Coordination-avoiding data systems": accept the write, verify integrity after the fact, compensate when needed — vastly cheaper than global serializability, and often what reality does anyway (checks bounce; stock runs out).
- **Trust, but audit**: integrity should be *checked*, not assumed — silent corruption (disk, network, software bugs, subtle misconfigurations) is real; "don't just blindly trust what your software promises." Event-sourced systems audit naturally: immutable inputs, deterministic derivations, replay-to-verify (compare with certificate transparency / Merkle-tree thinking; blockchains as widely-replicated audit logs). "Being explicit about dataflow makes the provenance of data much clearer."
- **The ethics coda**: engineers building data systems are building society's infrastructure. Named dangers: algorithmic decisions that are discriminatory ("bias amplification": models trained on biased data launder prejudice into "algorithmic objectivity"), unaccountable and un-appealable; **surveillance as the business model** ("data as the pollution problem of the information age" — Bruce Schneier); consent that isn't meaningful; breaches as a certainty over time. Prescriptions: treat "data" as *surveillance* in your design reviews (try the word substitution), collect less ("data minimization"), delete sooner, encrypt and control access, audit flows — and remember "we should not forever carry the burden of our past actions": forgetting is a feature. "We carry a responsibility to work toward the kind of world that we want to live in."

## Key Concepts
- **System of record vs. derived data** (the Part III spine): authoritative first-write home vs. anything rebuildable from it; designating which is which is *the* architectural decision.
- **Schema migration by dual views**: keep old and new derived views during transition; move users gradually; drop the old view when empty — the railway gauge analogy.
- **Stream processor as transaction executor**: a partitioned log + deterministic processor executes "transactions" serially per partition (Ch 7's serial execution, distributed by partitioning) — multi-partition operations decompose into idempotent multi-stage dataflow.
- **Read-path vs. write-path**: derived views shift work from read time to write time (precomputation); caches/indexes are points on that spectrum ("the role of caches, indexes, and materialized views is simple: they shift the boundary between the read path and the write path").
- **Offline-first**: devices as replicas with local state, syncing via streams — replication-lag models (Ch 5) applied to the last mile.
- **Dataflow languages as future direction**: spreadsheets already do change-propagation; the vision is that same recalculation model with database durability across systems.
- **Correctness stack**: fault-tolerant log + deterministic derivation + end-to-end IDs + auditing — an alternative foundation to "wrap everything in serializable transactions."

## Mental Models
- Ask of every dataset: "what is this derived *from*?" If the answer is "nothing — users write here," it's a system of record; everything else should be regenerable by replay.
- The database inside-out: log = WAL, stream processors = index maintainers, stores = indexes, applications = triggers/views — the whole data infrastructure is one database exploded into components.
- Timeliness buys UX; integrity buys survival — spend coordination on integrity only, and cover timeliness with async + read-your-writes patches.
- "Would the business actually apologize here?" is a constraint-design question: if yes (usually), enforce asynchronously and compensate; if truly never (rare), pay for synchronous coordination on that narrow constraint only.
- Loose coupling triad: log-based integration gives you *fault* containment (a crashed consumer catches up later), *evolution* containment (rebuild views independently), and *team* containment (producers don't know consumers).

## Anti-patterns
- **Dual writes to parallel systems** — the root integration sin (Ch 11); race-prone, partial-failure-prone, arbiter-less.
- **Distributed transactions as the integration default** — XA's blocking, coordinator SPOF, failure amplification; reserve synchronous coordination for the few constraints that truly cannot be compensated.
- **Lambda-architecture double-build forever** — maintaining the same logic in two frameworks; unify on replayable-log engines instead.
- **Global ordering ambitions** — demanding a total order across services/datacenters puts consensus in every hot path; scope order to partitions and capture causality only where it matters.
- **Assuming ACID means never corrupted** — bugs, disks, and operators corrupt data anyway; without auditing/replay you find out years later, from backups you can no longer verify.
- **"We have the data, so let's use it"** — surveillance-by-default, dark-pattern consent, indefinite retention; ethical debt compounds like technical debt.

## Reference Tables
| Guarantee wanted | Coordination answer (Ch 7/9) | Dataflow answer (Ch 12) |
|---|---|---|
| No duplicate effect | 2PC around every hop | End-to-end operation ID + idempotent sink |
| Uniqueness | Linearizable CAS / global lock | All claims through one log partition; first wins |
| Multi-object invariant | Serializable transaction | Single-partition serial processing, or async check + compensation |
| Cross-system consistency | XA/heterogeneous 2PC | One system of record + derived consumers |
| Correctness over time | trust the transaction layer | audit: replay deterministic derivations, verify |

## Worked Example
Uniqueness and money without distributed transactions. *Username claim*: route every request for name `alice` (by hash of name) to partition 17 of a "claims" log; a single-threaded processor consumes partition 17 in order, keeps a local map of taken names, and emits "granted" or "rejected" events; clients wait for their decision event. Total order exists exactly where the constraint lives — one partition — and nowhere else; throughput scales by adding partitions for *different* names. *Cross-"partition" payment* (debit A, credit B): the classic "needs atomic commit" example becomes a two-stage dataflow — append a single `transfer(id, A→B, $50)` event to a log (atomic because it's one append); a downstream processor emits the debit and credit as separate events, each carrying the transfer `id`; consumers applying debits/credits deduplicate on `id`, so crashes and retries can't double-apply. The invariant "A and B change together, eventually and exactly once" holds via ordering + idempotence; nothing ever blocked on a coordinator. If a check later fails (insufficient funds), a compensating event reverses the credit and an apology flows to the user — which is how banks have always actually worked (settlement + bounced checks, not global locks).

## Key Takeaways
1. Compose systems around one system of record and log-derived views; asynchrony is what contains faults and enables independent evolution.
2. Reprocessing is a feature, not disaster recovery: it is how schemas, products, and views evolve gradually and reversibly.
3. Exactly-once is end-to-end: operation IDs from the client down, idempotent application at every sink — transactions alone can't provide it.
4. Split consistency into timeliness (negotiable, self-healing) and integrity (non-negotiable); spend coordination only on integrity that genuinely can't be compensated.
5. Most constraints tolerate optimistic acceptance + async checking + apology — the coordination-avoiding pattern that matches real business processes.
6. Audit by replay: immutable inputs and deterministic derivations make integrity *verifiable*, not just promised.
7. Data systems shape people's lives: engineer against bias, surveillance-creep, and eternal retention as deliberately as against data loss.

## Connects To
- **Ch 7**: serial execution per partition, generalized; the transaction retry problem, finally solved end-to-end.
- **Ch 9**: where consensus is still genuinely required — and how to shrink its blast radius to single partitions.
- **Ch 10/11**: the mechanics this chapter composes (batch reprocessing, CDC, exactly-once streams).
- **External**: the end-to-end argument (Saltzer/Reed/Clark), CQRS/event sourcing practice, certificate transparency, GDPR-era data minimization.
