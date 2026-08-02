# Cheatsheet — Designing Data-Intensive Applications

## Decision rules
- **Distribute only when forced.** "If you can avoid opening Pandora's box and simply keep things on a single machine, it is generally worth doing so." A single node dodges Chs 5–9 entirely.
- **When reads ≫ writes, precompute at write time** (fan-out on write); when a key is too hot (celebrity), flip back to compute-on-read for that key only.
- **When a write is a fact you may re-read/derive from → log-based broker (Kafka). When it's a task to do once → AMQP queue.**
- **When the same data feeds several systems → one system of record + CDC consumers.** Dual writes are always a bug waiting.
- **When you read-modify-write → atomic op > FOR UPDATE > CAS**, in that order of preference.
- **When code does SELECT → decide → write elsewhere → you have write skew**; only serializable isolation, premise locks, or materialized conflicts save you.
- **When a lease/lock guards an external resource → fencing tokens at the resource**, because any process can pause anywhere for any duration.
- **When ordering events → logical clocks (version vectors, Lamport, log position), never wall clocks.** LWW by timestamp silently loses data under clock skew.
- **When a constraint can be apologized for (most can) → accept optimistically, check asynchronously, compensate.** Pay consensus/linearizability only for never-apologize invariants — and scope them to one log partition.
- **When choosing an isolation level → name the anomaly you fear**, then take the cheapest level in the table below; test the anomaly, not the vendor's label.
- **Rebalancing/failover → keep a human confirming.** Automatic detection + automatic remediation compounds overload into cascade.

## Storage engine choice
| Workload signal | Pick |
|---|---|
| Write-heavy, range scans, compressible | LSM (RocksDB/Cassandra) — watch compaction lag |
| Predictable read latency, transactional ranges | B-tree (the relational default) |
| Scan millions of rows, few columns | Column store / warehouse |
| Sub-ms, dataset fits RAM | In-memory (Redis/VoltDB) |
No quick rule decides LSM vs. B-tree — *test with your workload*.

## Replication chooser
| Constraint | Architecture |
|---|---|
| Can route all writes to one node | Single-leader (default) |
| Multi-DC local writes / offline clients / co-editing | Multi-leader + real conflict resolution (siblings/CRDTs, not LWW) |
| Availability & latency over consistency, no failover | Leaderless, w + r > n, n=3or5, w=r=(n+1)/2 |
Read-heavy quorum: w = n, r = 1 (one dead node blocks writes). Sloppy quorum = durability only, overlap voided.

## Isolation ladder (take the cheapest level that kills your anomaly)
| Fear | Minimum level |
|---|---|
| Dirty reads/writes | Read committed |
| Read skew (backups, long reads) | Snapshot isolation (MVCC) |
| Lost update | Atomic ops / SI with detection (PG yes, MySQL no) |
| Write skew, phantoms | Serializable: SSI (low contention) / serial execution (hot, tiny, partitionable) / 2PL (legacy) |

## Partitioning
- Range scans needed → key-range partitions; guard against sequential-key hot spots (prefix with sensor/user, never bare timestamp).
- Point lookups → hash; Cassandra hybrid: hash first key column, sort the rest.
- Secondary index: local (fast writes, scatter/gather reads) vs. global/term (targeted reads, async writes) — pick by read/write ratio.
- Rebalance by moving whole partitions; **never hash mod N**; pre-split empty range-partitioned tables.

## Distributed-systems reflexes (Ch 8)
- Timeout tells you *unknown*, not *failed* — design every action to be safe if it secretly succeeded (idempotence + retry).
- Monotonic clock for durations; monitor NTP offsets; clock reading = interval, not point.
- Single node decides nothing important: quorums decide; step down when outvoted.
- Safety must hold under *all* faults; liveness may say "eventually."

## Numbers the book commits to
- Percentiles: watch p95/p99/p999; the mean lies; Amazon SLOs on p999.
- Quorums: n odd (3 or 5), w = r = (n+1)/2.
- Clock drift budget: ~200 ppm (6 ms per 30 s sync); NTP over WAN ~35 ms typical, ~1 s spikes.
- 10,000-disk cluster → ~1 disk death/day. Medium datacenter → ~12 network faults/month.
- HBase dynamic split default: 10 GB/partition; Cassandra: 256 vnodes/node.
- Expect ~10× load growth to force a redesign ("architecture rarely survives two orders of magnitude").

## Tells & smells
- "We write it to both stores" → dual-write divergence; move to CDC.
- REPEATABLE READ in the config, money in the schema → check lost-update behavior per engine.
- Timestamp conflict resolution ("latest wins") → data loss under clock skew, guaranteed eventually.
- Rebalancing storms after latency spikes → your failure detector's timeout is too tight.
- Backlog processed after an outage produces weird metrics → you windowed on processing time.
- One reducer/partition always slow → skewed hot key; sample and salt.
- "The broker guarantees exactly-once" → ask what happens when the *email* is sent twice.
