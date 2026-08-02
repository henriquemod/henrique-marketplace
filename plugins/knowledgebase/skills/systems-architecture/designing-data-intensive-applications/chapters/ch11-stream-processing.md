# Chapter 11: Stream Processing

## Core Idea
Stream processing is batch processing with the "bounded" assumption removed: unbounded event streams processed continuously. The load-bearing insight is the **log**: message brokers and event logs are "the streaming equivalent of a filesystem," a database's changelog is a stream, and streams and tables are two views of the same thing.

## Frameworks Introduced
- **The two broker families** — pick by replay needs:
  - *AMQP/JMS-style* (RabbitMQ, ActiveMQ): broker assigns individual messages to consumers; per-message acks; messages deleted once acknowledged. Right for **asynchronous RPC / task queues**: order doesn't matter, processing is expensive, parallelize per-message, never re-read.
  - *Log-based* (Kafka, Kinesis, DistributedLog): an append-only, partitioned, disk-retained log; consumers track a per-partition **offset**; parallelism = partitions; messages *stay* — anyone can re-read from any offset. Right for high-throughput ordered streams feeding **derived state** — and replayability makes it "more like batch: repeatable, experimentable, recoverable."
  - Trade-off details: log-based delivers a partition's messages to one consumer node (a slow *message* blocks its partition — head-of-line blocking; expensive-per-message workloads with unimportant order fit JMS better); offsets make acknowledgment trivial (a single number per partition, like a replication log sequence number); retention is a circular buffer of the disk (~11 days at 6 TB/150 MB/s) and, crucially, **the broker's performance stays constant whether you read from yesterday or now** — unlike queue-backlog collapse in memory-based brokers.
- **Databases as streams — change data capture (CDC)**: the replication log, freed from being an internal implementation detail: capture every write as an event stream and feed search indexes, caches, warehouses, derived stores — all as *log consumers*. Implementations parse the replication log (Debezium for MySQL, Bottled Water for PostgreSQL, Maxwell, Kafka Connect); ordering is preserved; consumers are async (a slow index can't hurt the OLTP path — but replication-lag anomalies from Ch 5 apply).
  - *Initial state*: consistent snapshot mapped to a log position, then stream from there — or **log compaction** (keep only the latest value per key; the compacted log *is* a full database copy, replayable forever; Kafka supports this).
- **Event sourcing**: the same log idea applied at the *application* level — store immutable domain events ("student cancelled enrollment"), not state overwrites ("delete row"). Events say *why*, survive schema-of-intent changes, and let you rebuild any state view. Distinctions from CDC: events are semantic and application-authored; a **command** becomes an *event* only after validation — once written it is a fact, "part of an immutable append-only log," even if later cancelled by a compensating event. Log compaction can't drop earlier events (they're not overwrites) — snapshot instead. Current state answer: replay, or maintain materialized views.
- **Streams and tables are duals**: a table is the integral of its change stream; a change stream is the derivative of a table ("applying the log of changes gives you the table; the table's updates give you the log"). Immutable events + mutable derived views = the database unbundled: "the truth is the log; the database is a cache of the log" (Pat Helland). Many read-optimized views can be derived from one write-optimized log — and you "separate the form data is written in from the form it is read in" (a principled CQRS).
- **The three stream joins**:
  - *Stream-stream* (e.g. search impressions ⋈ clicks within an hour): both sides windowed; keep state (indexed recent events) on the join key; emit on match/expiry.
  - *Stream-table* (event enrichment, e.g. activity ⋈ user profile): keep a CDC-maintained local copy of the table in the processor; query per event.
  - *Table-table* (materialized view maintenance, e.g. Twitter timelines from tweet-CDC ⋈ follow-CDC): both inputs are changelogs; output is a stream of changes to the joined view.
  - Hazard — **joins are time-dependent**: if the profile changed mid-stream, which version joins? Cross-partition event ordering is undetermined (*slowly changing dimensions* in warehouse-speak: version the joined record; result becomes nondeterministic-but-reproducible only if you join against a specific version).
- **Reasoning about time**:
  - *Processing time vs. event time*: windowing by processing wall-clock is fragile — a restart/backlog makes "last minute's rate" spike artifactually (a Ch 8 lesson applied). Event time is what you usually mean, but events **straggle**: a mobile client's offline buffer arrives hours late. You never know a window is complete — handle stragglers by ignoring (+ monitor), or emitting corrections. Clock skew of devices: log three timestamps (device event time, device send time, server receive time) and correct with the offset.
  - *Window types*: **tumbling** (fixed, non-overlapping — each event in exactly one), **hopping** (fixed, overlapping for smoothing), **sliding** (all events within an interval of each other), **session** (activity-bounded, no fixed duration — ends at inactivity timeout).
- **Fault tolerance without "wait until finished"**: a stream never finishes, so batch's discard-and-retry needs finer grain — *microbatching* (Spark Streaming: ~1 s implicit tumbling batches), *checkpointing* (Flink: rolling snapshots at barriers in the stream), both giving exactly-once *inside* the processor; external side effects still escape. Full **exactly-once (effectively-once)** requires either atomically committing outputs + offsets together (Kafka transactions, Google Cloud Dataflow) or — often better — **idempotent writes** (Kafka offset stored *with* the value in the sink; replayed writes overwrite themselves). State recovery: replicate processor state, or rebuild from the replayable log (compacted topics; Samza/Kafka Streams changelog topics).

## Key Concepts
- **Event**: "a small, self-contained, immutable object containing the details of something that happened at some point in time" — the streaming record.
- **Backpressure (flow control)**: blocking the producer when the consumer can't keep up (Unix pipes and TCP do it; brokers buffer instead).
- **Load shedding vs. buffering vs. backpressure**: the three responses to producer > consumer rates.
- **Consumer patterns**: load balancing (share work) vs. fan-out (everyone gets everything); log-based brokers do both (consumer *groups* fan out; partitions balance load).
- **Complex event processing (CEP)**: pattern queries over streams ("this sequence of events") — queries persist, data flows past them ("the relationship between queries and data is reversed").
- **Materialized view maintenance**: the application-level purpose of many stream processors — keeping caches, indexes, aggregates in step with a source of truth.
- **Dataflow through services vs. through logs**: replacing request/response chains between services with subscribed streams (faster local lookups, one-way data dependencies — e.g. exchange-rate stream vs. exchange-rate service).
- **Immutability's limits**: privacy/legal deletion (Datomic excision), high-churn workloads where the changelog dwarfs the state, and fragmentation concerns.

## Mental Models
- The log is the database inside-out: writes append; every "table" anywhere (cache, index, aggregate) is a materialized, disposable view.
- Ask "AMQP or Kafka?" as "is a message a *task* (do once, forget) or a *fact* (retain, replay, derive)?"
- Windows and joins are *state machines fed by time*: what state do I hold, keyed by what, expired when?
- The end of a window is a belief, not a fact — design for stragglers (corrections or accepted loss), never for "complete."
- Exactly-once = at-least-once + idempotence or atomic offset-output commit; it is an end-to-end property, not a broker feature.

## Anti-patterns
- **Using a message queue where you'll ever need to re-read** — acked messages are gone; derived-state pipelines on AMQP-style brokers can't recover or backfill.
- **Windowing by processing time while claiming event-time semantics** — every deploy, backlog, or GC pause becomes a fake traffic anomaly.
- **Trusting device clocks (or any single clock) for event time** — triple-timestamp and correct offsets.
- **Dual writes**: application writes to database *and* index *and* cache directly — race conditions (two writers interleave differently in each system) and partial-failure divergence with no arbiter; the fix is one ordered log with all systems as consumers (single-leader thinking generalized).
- **"The broker gives me exactly-once" complacency** — side effects (emails, external APIs) still fire on retries; make the *effect* idempotent end-to-end.
- **Unbounded join/window state** — state keyed by user/session with no expiry is a slow-motion OOM.

## Reference Tables
| | AMQP/JMS broker | Log-based broker |
|---|---|---|
| Delivery | per-message assignment, ack, delete | partitioned append-only log, offsets |
| Order | not guaranteed (redelivery reorders) | total per partition |
| Replay | impossible after ack | any offset, anytime |
| Parallelism | per message | per partition |
| Fits | task queues, async RPC | event streams, derived data, CDC |

| Window | Shape | Use |
|---|---|---|
| Tumbling | fixed, disjoint | per-minute counts |
| Hopping | fixed, overlapping | smoothed aggregates |
| Sliding | interval-relative | "any 5-minute burst" |
| Session | activity-bounded | user sessionization |

## Worked Example
Keeping a search index fresh, three ways. (a) *Dual write*: the app writes the record to PostgreSQL, then POSTs it to Elasticsearch. Two clients doing this concurrently can interleave in opposite orders in the two systems (X's write first in the DB, Y's first in the index) — permanent silent divergence; and if the second write fails, nobody repairs it. (b) *Batch rebuild*: nightly job re-indexes everything — consistent but hours stale, the Ch 10 answer. (c) *CDC*: PostgreSQL is the single leader; Debezium tails its WAL and publishes each committed change to a Kafka topic (compacted, keyed by primary key); Elasticsearch is a consumer applying changes in log order. Order is now decided exactly once (by the DB), the index can lag but never diverge, a *new* consumer (cache, warehouse, ML feature store) bootstraps by reading the compacted topic from the beginning, and re-indexing after a mapping change is "read the log from offset 0 again" — the batch rebuild and the live feed have become the same mechanism. This is the chapter's whole argument in one pipeline: one ordered immutable log, all state derived, everything replayable.

## Key Takeaways
1. Message = task → AMQP-style broker; message = fact → log-based broker; replayability is the dividing line.
2. CDC turns the database's replication log into public infrastructure: one ordered changelog, all derived systems as consumers — the systematic cure for dual writes.
3. Event sourcing stores *why* (immutable domain events); state is always a rebuildable view; commands become facts only after validation.
4. Stream ⋈ stream needs windows, stream ⋈ table needs a CDC-fed local copy, table ⋈ table maintains materialized views — and all joins are time-version-sensitive.
5. Use event time, expect stragglers, treat window closure as provisional; know your four window shapes.
6. Exactly-once is end-to-end: microbatch/checkpoint inside the framework, plus idempotent or atomically-committed outputs at the edges.

## Connects To
- **Ch 3**: log-structured storage and compaction, now as a broker's data model.
- **Ch 5**: the replication log escapes the database (CDC); replication-lag caveats apply to consumers.
- **Ch 9**: total order broadcast *is* a durable log; per-partition order is the achievable consistency.
- **Ch 10**: same processing model, unbounded input; batch rebuild and stream catch-up unify.
- **Ch 12**: this architecture generalized into the application-design philosophy.
