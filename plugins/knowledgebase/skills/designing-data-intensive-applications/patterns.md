# Patterns & Techniques — Designing Data-Intensive Applications

## LSM-tree storage
**When to use**: write-heavy workloads; range queries needed; compressible data.
**How**: buffer writes in a memtable → flush as sorted SSTables → background compaction merges segments; WAL for crash safety; Bloom filters for missing keys.
**Trade-offs**: high write throughput and compression vs. compaction interfering with tail latencies and (unthrottled) falling behind under write pressure.

## B-tree storage
**When to use**: predictable read latency; strong transactional semantics (range locks attach to the tree).
**How**: fixed-size pages, in-place overwrite, WAL, latches.
**Trade-offs**: each key in exactly one place; ≥2× write amplification; fragmentation.

## Column-oriented storage
**When to use**: analytics scanning millions of rows, few columns.
**How**: store columns contiguously; bitmap + run-length compression; several sort orders as redundant copies; LSM-style write path.
**Trade-offs**: orders-of-magnitude scan speedups vs. expensive point updates.

## Schema evolution (Avro/Protobuf/Thrift)
**When to use**: any data crossing a process/time boundary.
**How**: numeric tags (Thrift/Protobuf) or writer/reader schema resolution with defaults (Avro); never reuse tags, never add required fields, preserve unknown fields on round-trips.
**Trade-offs**: discipline and registries vs. rolling upgrades that never corrupt data.

## Single-leader replication + careful failover
**When to use**: the default replication choice.
**How**: all writes to leader; async followers (semi-sync for durability); failover = detect (timeout) → elect most-up-to-date → reconfigure; prefer consensus-backed election; consider manual failover.
**Trade-offs**: simple, conflict-free vs. lag anomalies and failover hazards (split brain, lost writes).

## Session consistency patches
**When to use**: async replication with user-visible staleness.
**How**: read-your-writes (read own data from leader / timestamp routing); monotonic reads (pin user to replica); consistent prefix (co-partition causally related writes).
**Trade-offs**: targeted guarantees without paying for full linearizability.

## Quorum reads/writes (leaderless)
**When to use**: availability and latency over consistency; no failover wanted.
**How**: n replicas, write w, read r, w + r > n; read repair + anti-entropy; version vectors to detect concurrency; merge siblings (or CRDTs).
**Trade-offs**: no single point of failure vs. edge-case staleness (sloppy quorums, concurrent writes) and no linearizability. Avoid LWW unless loss is acceptable.

## Hot-key salting
**When to use**: celebrity keys overwhelming one partition.
**How**: append a small random suffix to the hot key to spread writes; reads gather all suffixes; track which keys are salted.
**Trade-offs**: write spread vs. read fan-out and bookkeeping.

## Fixed-partition rebalancing
**When to use**: hash-partitioned stores that must add nodes cheaply.
**How**: create many more partitions than nodes upfront; move whole partitions to new nodes; never hash mod N; human confirms rebalances.
**Trade-offs**: simple, minimal data movement vs. guessing partition count upfront.

## Atomic ops / FOR UPDATE / CAS against lost updates
**When to use**: every read-modify-write cycle.
**How**: prefer `UPDATE ... SET x = x + 1`; else `SELECT ... FOR UPDATE`; else compare-and-set; or rely on engines that auto-detect (PostgreSQL SI).
**Trade-offs**: near-free vs. silent counter/data loss.

## Serializability, three ways
**When to use**: write skew or phantoms possible (read → decide → write elsewhere).
**How**: serial execution (stored procedures, partitionable, tiny transactions — VoltDB/Redis); 2PL (portable, slow tails); SSI (optimistic, aborts on stale premises — PostgreSQL SERIALIZABLE).
**Trade-offs**: pick by contention: low → SSI; hot tiny transactions → serial; legacy → 2PL.

## Fencing tokens
**When to use**: any lock/lease protecting an external resource.
**How**: lock service issues monotonically increasing token per grant; the resource itself rejects older tokens.
**Trade-offs**: requires resource cooperation; the only fix for paused-client corruption.

## Outsourced coordination (ZooKeeper/etcd)
**When to use**: leader election, service discovery, partition maps, distributed locks.
**How**: linearizable CAS + total-ordered ops + ephemeral nodes + watches; store slow-changing metadata only; `sync()` before linearizable reads.
**Trade-offs**: proven consensus for free vs. an extra critical dependency; never for fast-changing app state.

## Log-based integration (CDC) — instead of dual writes
**When to use**: the same data needed in DB + search + cache + warehouse.
**How**: one system of record; tail its changelog (Debezium-style) into a compacted log; every other store is an ordered, replayable consumer; bootstrap from log start.
**Trade-offs**: eventual freshness vs. guaranteed convergence, backfill-for-free, fault containment.

## Event sourcing
**When to use**: domain history matters; views evolve; audit required.
**How**: append validated domain events (facts, with *why*); derive all state as materialized views; snapshot for speed; compensating events instead of deletion.
**Trade-offs**: replayability and evolvability vs. eventual reads and event-schema discipline.

## MapReduce-style joins
**When to use**: batch joins at scale.
**How**: sort-merge (default), broadcast hash (small side fits in RAM), partitioned hash (co-partitioned inputs); handle skew with hot-key sampling and spreading.
**Trade-offs**: shuffle cost vs. layout prerequisites.

## Immutable bulk output
**When to use**: batch jobs producing serving data (indexes, k-v stores).
**How**: build store/index files inside the job; bulk-load and atomically swap; never per-record external writes from tasks.
**Trade-offs**: full-file granularity vs. safe retries, instant rollback.

## Exactly-once stream processing
**When to use**: stream outputs where duplicates cost money.
**How**: checkpointing/microbatching inside the framework; then either atomic offset+output commit (Kafka transactions) or idempotent sinks (store the offset with the value); end-to-end operation IDs for client retries.
**Trade-offs**: throughput cost vs. duplicate effects; remember external side effects (emails) need their own idempotence.

## Windowed stream computation
**When to use**: aggregations/joins over unbounded streams.
**How**: choose tumbling/hopping/sliding/session window; use event time, not processing time; triple-timestamp to correct device clocks; handle stragglers (drop + monitor, or emit corrections); expire join state.
**Trade-offs**: bounded state vs. provisional results.

## Coordination-avoiding constraints
**When to use**: business rules that tolerate apology (stock, bookings, limits).
**How**: accept optimistically; route claims through one log partition for per-value ordering (uniqueness); verify asynchronously; compensate violations; reserve synchronous coordination for truly non-compensable invariants.
**Trade-offs**: rare apologies vs. global locks in every hot path.

## Audit by replay
**When to use**: integrity that must be verifiable, not promised.
**How**: immutable inputs + deterministic derivations; periodically re-derive and compare; track provenance via explicit dataflow.
**Trade-offs**: compute cost vs. detecting silent corruption years early.
