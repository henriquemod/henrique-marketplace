---
name: designing-data-intensive-applications
description: "Knowledge base from \"Designing Data-Intensive Applications\" by Martin Kleppmann. Use when applying Kleppmann's frameworks for replication, partitioning, transactions, consistency, consensus, storage engines, batch and stream processing, or data system architecture; studying the book; or referencing its concepts."
disable-model-invocation: true
---

<!-- argument-hint: [topic, framework name, or chapter number] -->

# Designing Data-Intensive Applications
**Author**: Martin Kleppmann | **Pages**: ~613 | **Chapters**: 12 | **Generated**: 2026-08-02

## How to Use This Skill

- **Without arguments** — load core frameworks for reference
- **With a topic** — ask about `replication`, `write skew`, `kafka vs rabbitmq`, or another indexed topic; I find and read the relevant chapter
- **With chapter** — ask for `ch09`; I load that specific chapter
- **Browse** — ask "what chapters do you have?" to see the full index

When you ask about a topic not covered in Core Frameworks below, I will read the relevant chapter file before answering.

---

## Core Frameworks & Mental Models

**Reliability, scalability, maintainability — the three requirements.** A *fault* is a component deviating from spec; a *failure* is the system stopping service — design so faults don't become failures, and test by inducing faults. Describe load with explicit *load parameters* (req/s, fan-out, read/write ratio) before any scaling talk; measure performance as *percentiles* (p95/p99/p999 — the mean lies; tails hit your most valuable users). Maintainability = operability + simplicity (kill accidental complexity with abstractions) + evolvability.

**The log is the unifying idea of the book.** Append-only sequences power storage engines (WAL, LSM-trees), replication (leader's change stream), total order broadcast (= consensus = a replicated log), and integration (Kafka-style event logs, CDC). When stuck on a data problem, ask: "what if this were an ordered, immutable, replayable log?"

**Turn random writes into sequential writes.** The recurring performance move: LSM-trees buffer in a memtable and flush sorted segments; replication ships logs; column stores batch via LSM. Trade-off: background compaction can lag and spike tail latencies.

**Storage engines: log-structured vs. update-in-place.** LSM-trees (Cassandra/RocksDB) favor write throughput and compression; B-trees favor predictable reads and transactional range locks; no rule replaces testing with your workload. OLTP (seek-bound, indexed point access) and OLAP (bandwidth-bound scans → column storage) are different machines — separate them.

**Rolling upgrades make compatibility permanent.** Old and new code always coexist, so every encoded byte needs *backward* compatibility (new code reads old data) and *forward* compatibility (old code reads new data — skip unknown fields, don't drop them). Use schema-driven binary formats (Avro/Protobuf/Thrift); never reuse field tags; only add fields with defaults. "Data outlives code."

**Replication: three architectures.** Single-leader (default — simple, conflict-free), multi-leader (only for multi-DC/offline/collaboration — conflicts become normal), leaderless quorums (w + r > n overlap; availability without failover, weak consistency). Async replication means lag: name the anomaly you protect against — *read-your-writes*, *monotonic reads*, *consistent prefix* — and implement that guarantee. Failover is the most dangerous routine operation: split brain, lost writes, timeout cascades.

**Concurrency = causality, not clocks.** Two operations are concurrent if neither knows about the other — wall-clock time is irrelevant, and last-write-wins by timestamp silently loses data under clock skew. Detect concurrency with version vectors; merge siblings deliberately (or CRDTs).

**Partitioning spreads data AND load.** Key-range (scans, hot-spot risk) vs. hash (uniform, no ranges); secondary indexes are local (fast writes, scatter/gather reads) or global (targeted reads, async writes). Rebalance by moving whole partitions — never hash mod N — with a human confirming.

**Transactions collapse errors into abortability.** Know isolation levels by the race conditions they prevent: read committed (dirty reads), snapshot isolation/MVCC (read skew), serializable (write skew, phantoms). *Write skew* is the silent killer: SELECT → decide → write-something-else lets the premise rot; only serializability, premise locks (FOR UPDATE), or materialized conflicts stop it. Serializable is affordable three ways: serial execution (tiny partitionable txns), 2PL (portable, slow tails), SSI (optimistic, low contention). Vendor level names lie — test the anomaly.

**Distributed systems = partial failure.** Networks lose and delay arbitrarily (timeout = *unknown*, not failed); clocks drift and jump (monotonic clocks for durations; never order events by wall clock); processes pause anywhere, for any length (GC, VM migration). Defenses: quorums ("truth is defined by the majority" — no single node decides), *fencing tokens* (the resource rejects stale lock-holders' writes), idempotent retries. State your system model (partially synchronous, crash-recovery) and keep *safety* unconditional, *liveness* conditional.

**The consistency staircase.** Eventual < causal (the strongest model that stays available under partitions) < linearizable (single-copy illusion + recency — pay for it only for locks, leadership, uniqueness). CAP is "best avoided" as a design tool. Lamport timestamps order events retrospectively; enforcing a constraint *now* requires total order broadcast — which *is* consensus (equivalent to atomic commit, CAS, locks, uniqueness). 2PC gives atomicity but blocks on coordinator failure; real consensus (Raft/Paxos: majority quorums + epochs) pays only at leadership change. Don't build it — outsource to ZooKeeper/etcd, and keep fast-changing state out of it.

**Batch: pure functions over immutable bounded inputs.** The Unix philosophy scaled: uniform interface (files → HDFS), composition, rerunnable jobs, reversible mistakes. Joins are shuffle choreography: sort-merge (default), broadcast hash (small side), partitioned hash (co-partitioned). Emit immutable bulk artifacts swapped atomically — never per-record writes from jobs. Dataflow engines (Spark/Flink) = MapReduce minus materialization tax.

**Streams: batch minus "bounded."** Message = task → AMQP queue; message = fact → log-based broker (Kafka: partitioned, offset-tracked, replayable). *CDC* turns the database's changelog into public infrastructure — the cure for dual writes (race-prone divergence). Streams and tables are duals: the table is the integral of its changelog. Window by event time (never processing time), expect stragglers; exactly-once = at-least-once + idempotence or atomic offset-output commit — end to end, including side effects.

**The dataflow architecture (Kleppmann's synthesis).** Designate *systems of record*; derive everything else (indexes, caches, views, ML features) via asynchronous, deterministic, replayable log consumers. Reprocessing is how systems evolve (old + new views side by side). Split consistency into *timeliness* (negotiable, self-healing) and *integrity* (non-negotiable): most constraints tolerate optimistic acceptance + async checking + apology/compensation; scope true uniqueness to one log partition instead of global locks. Audit by replay — integrity should be verifiable, not promised. And: data systems shape lives — engineer against bias, surveillance-creep, and eternal retention as deliberately as against data loss.

---

## Chapter Index

| # | Title | Key Frameworks |
|---|-------|----------------|
| [ch01](chapters/ch01-reliable-scalable-maintainable.md) | Reliable, Scalable, and Maintainable Applications | faults vs failures, load parameters, percentiles, Twitter fan-out |
| [ch02](chapters/ch02-data-models-query-languages.md) | Data Models and Query Languages | relational vs document vs graph, schema-on-read, declarative queries |
| [ch03](chapters/ch03-storage-and-retrieval.md) | Storage and Retrieval | LSM vs B-tree, OLTP/OLAP, column storage, star schema |
| [ch04](chapters/ch04-encoding-and-evolution.md) | Encoding and Evolution | backward/forward compatibility, Avro/Protobuf/Thrift, dataflow modes |
| [ch05](chapters/ch05-replication.md) | Replication | single/multi/leaderless, quorums, replication lag, version vectors |
| [ch06](chapters/ch06-partitioning.md) | Partitioning | key-range vs hash, local vs global indexes, rebalancing, hot spots |
| [ch07](chapters/ch07-transactions.md) | Transactions | ACID, isolation anomalies, write skew, SSI/2PL/serial execution |
| [ch08](chapters/ch08-trouble-with-distributed-systems.md) | The Trouble with Distributed Systems | partial failure, clocks, process pauses, fencing tokens, system models |
| [ch09](chapters/ch09-consistency-and-consensus.md) | Consistency and Consensus | linearizability, causality, total order broadcast, 2PC, Raft/ZooKeeper |
| [ch10](chapters/ch10-batch-processing.md) | Batch Processing | Unix philosophy, MapReduce, join algorithms, dataflow engines, Pregel |
| [ch11](chapters/ch11-stream-processing.md) | Stream Processing | Kafka vs AMQP, CDC, event sourcing, windows, exactly-once |
| [ch12](chapters/ch12-future-of-data-systems.md) | The Future of Data Systems | unbundling, timeliness vs integrity, coordination avoidance, ethics |

## Topic Index

- **ACID / isolation levels** → ch07
- **Avro / Protocol Buffers / Thrift** → ch04
- **B-trees / LSM-trees / SSTables** → ch03
- **CAP theorem** → ch09
- **Causality / happens-before** → ch05, ch09
- **Change data capture (CDC)** → ch11
- **Clocks / time / NTP** → ch08
- **Column storage / data warehouse / star schema** → ch03
- **Consensus / Raft / Paxos / ZooKeeper** → ch09
- **CRDTs / conflict resolution / siblings** → ch05
- **Dataflow architecture / unbundling** → ch12
- **Document vs relational vs graph models** → ch02
- **Event sourcing** → ch11
- **Exactly-once / idempotence** → ch11, ch12
- **Failover / split brain** → ch05, ch08
- **Fencing tokens / locks / leases** → ch08, ch09
- **Hot spots / skew** → ch06, ch10
- **Joins (batch)** → ch10; **joins (stream)** → ch11
- **Kafka / message brokers** → ch11
- **Lamport timestamps / version vectors** → ch05, ch09
- **Linearizability** → ch09
- **MapReduce / Spark / dataflow engines** → ch10
- **MVCC / snapshot isolation** → ch07
- **Partitioning / sharding / rebalancing** → ch06
- **Percentiles / tail latency** → ch01
- **Quorums (w + r > n)** → ch05
- **Replication (leader, multi-leader, leaderless)** → ch05
- **Replication lag (read-your-writes, monotonic reads)** → ch05
- **Rolling upgrades / schema evolution** → ch04
- **Secondary indexes (partitioned)** → ch06
- **Serializability / SSI / 2PL** → ch07
- **Stream processing / windows / stragglers** → ch11
- **Timeliness vs integrity / compensation** → ch12
- **Total order broadcast / 2PC / atomic commit** → ch09
- **Transactions** → ch07
- **Unix philosophy / batch outputs** → ch10
- **Write skew / phantoms / lost updates** → ch07

## Supporting Files

- [glossary.md](glossary.md) — all key terms with definitions
- [patterns.md](patterns.md) — all techniques and design patterns
- [cheatsheet.md](cheatsheet.md) — quick reference tables and decision guides

---

## Scope & Limits

This skill covers the book content only (1st edition, 2017). For hands-on implementation in your codebase, combine with project-specific tools. For topics beyond this book, check related skills or ask the agent directly.
