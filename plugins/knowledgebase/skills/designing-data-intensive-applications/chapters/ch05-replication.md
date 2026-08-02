# Chapter 5: Replication

## Core Idea
Replication — keeping the same data on several machines — serves high availability, disconnected operation, latency, and read scalability, but "turns out to be a remarkably tricky problem": the entire difficulty is in handling *changes* to replicated data, and every scheme is a trade-off between consistency, availability, latency, and conflict pain.

## Frameworks Introduced
- **The three replication architectures**:
  - *Single-leader* (primary/secondary): all writes to one leader, change stream to followers; reads anywhere (maybe stale). Easy to reason about, no conflicts. The default.
  - *Multi-leader*: several nodes accept writes and exchange change streams. Use *only* when you must: multi-datacenter (local write latency, datacenter fault tolerance), clients with offline operation (every device is a "datacenter"), collaborative editing. Cost: write conflicts are now normal, and "autoincrementing keys, triggers, and integrity constraints" all become problematic — "often considered dangerous territory."
  - *Leaderless* (Dynamo-style: Cassandra, Riak, Voldemort): client (or coordinator) writes to n replicas directly; reads query several nodes in parallel and use versioning to spot stale replicas. No failover at all; tolerant of node flakiness; only weak consistency.
- **Sync vs. async replication decision**: synchronous followers guarantee durability but one slow node blocks all writes — "impractical for all followers to be synchronous." Practical patterns: *semi-synchronous* (exactly one sync follower, promoted target), or fully async (common; a failed leader loses recently "committed" writes). Chain replication is the research alternative.
- **Failover procedure and its hazards**: detect leader death (timeout) → elect new leader (most up-to-date follower) → reconfigure clients and old leader. Everything can go wrong: lost async writes (discarding them; GitHub's MySQL failover reused old primary keys and *leaked private data via Redis*), **split brain** (two leaders, both accepting writes), timeout tuning (too short → needless failovers under load spikes, which make the load worse). "There are no easy solutions" — some teams prefer manual failover.
- **Replication-lag consistency models** (guarantees an app can ask for under async replication):
  - *Read-after-write (read-your-writes)*: users always see their own submissions. Implement: read own-modifiable data from leader; or track update timestamps and route/wait accordingly; *cross-device* read-after-write needs centralized metadata.
  - *Monotonic reads*: never see time go backward across queries. Implement: pin each user to one replica (hash of user ID).
  - *Consistent prefix reads*: see causally ordered data (the question before its answer); a partitioning problem — related writes to the same partition, or explicit causal tracking.
- **Quorums (leaderless)**: with n replicas, write to w, read from r; **w + r > n** guarantees overlap — some read replica has the latest write. Common: n odd (3 or 5), w = r = (n+1)/2. Tune: read-heavy → w = n, r = 1 (but one down node kills writes).
  - *Limitations*: even w + r > n returns stale values in edge cases — sloppy quorums break overlap; concurrent writes need merging; concurrent read/write races; partial write failures are not rolled back. "Don't take the guarantees too literally" — no lag metrics exist, monitoring is weak.
- **Sloppy quorum + hinted handoff**: during a partition, accept writes on *reachable* nodes outside the home set; hand them home when the network heals. Raises write availability, *destroys* the overlap guarantee — "only an assurance of durability," off by default in Riak-style systems... know your setting.
- **Concurrency detection — the happens-before framework**: operation A happens-before B if B knows about/depends on A; if neither happens-before the other, they are **concurrent** (wall-clock time is irrelevant — network delay means a later clock time can still be causally independent).
  - Mechanics: server keeps a version number per key; clients must send back the version they last read; the server can then tell what a write *overwrites* (everything ≤ that version) vs. what is concurrent (must be kept as **siblings**). Across replicas this generalizes to **version vectors** (one counter per replica).
  - Conflict resolution: LWW (timestamp — Cassandra's only mode; "achieves convergence at the cost of durability": concurrent writes silently die, and clock skew can kill even non-concurrent ones); or keep siblings and merge (application logic; shopping-cart union — but deletions need tombstones); or CRDTs (Riak datatypes) that merge automatically.

## Key Concepts
- **Replication log implementations**: statement-based (breaks on NOW()/RAND()/side effects), WAL shipping (couples replicas to storage-engine byte format — blocks rolling version upgrades), **logical (row-based) log** (decoupled; also feeds change-data-capture), trigger-based (flexible, heavyweight).
- **Setting up a follower**: consistent snapshot + replay log from snapshot's position (PostgreSQL: log sequence number; MySQL: binlog coordinates).
- **Catch-up recovery**: a restarted follower replays the log from where it left off.
- **Eventual consistency**: "if you stop writing and wait, replicas converge" — a deliberately vague guarantee; the lag can be seconds or unbounded.
- **Replication topologies** (multi-leader): all-to-all (default; can deliver causally-related writes out of order — needs version vectors), circular/star (MySQL default; one node's failure breaks the flow).
- **Read repair & anti-entropy**: the two catch-up mechanisms in leaderless systems — fix stale replicas on read; background process syncs differences. Without anti-entropy, rarely-read keys can stay stale indefinitely.
- **Monitoring staleness**: leader-based systems can measure lag (log position subtraction); leaderless systems largely cannot — "eventual" is unquantified.

## Mental Models
- Choose replication architecture by asking one question first: *can I route all writes through one node?* Yes → single-leader; no (multi-DC latency, offline, collaboration) → accept conflict-resolution complexity.
- Think of replication lag guarantees as *promises to a user's session*, not global properties — each model patches one specific user-visible anomaly.
- Concurrency is about causal dependency, not wall-clock time: "two operations are concurrent if neither knows about the other."
- The version vector is the shopping cart's memory: it lets the store distinguish "you replaced the cart" from "you and your partner both added items."

## Anti-patterns
- **LWW on data you can't afford to lose** — concurrent writes are silently discarded and reported as successes; safe only for immutable keys (e.g. UUID-keyed writes).
- **Auto-failover with too-short timeouts** — load spike → slow responses → "leader is dead" → failover traffic makes everything worse.
- **Multi-leader by accident** (e.g. two clustering layers both doing writes, external tools like BDR without understanding conflict handling) — subtle corruption: autoincrement clashes, trigger double-fires.
- **Assuming quorum = linearizable** — it is not (Ch 9); sloppy quorums, concurrent writes, and partial failures all leak staleness.
- **Trusting cross-datacenter sync replication** — a single-DC-grade guarantee at inter-DC latency turns every write into a WAN round trip; usually the wrong default.

## Reference Tables
| | Single-leader | Multi-leader | Leaderless |
|---|---|---|---|
| Writes go to | one leader | any leader | w of n replicas |
| Conflicts | none | on concurrent cross-leader writes | on concurrent writes |
| Failover | required (hazardous) | per-leader | none (quorum absorbs) |
| Latency profile | leader is a hotspot | local-DC writes | tunable via w/r |
| Consistency | can be strong-ish | weak | weak; w+r>n at best |
| Use when | default | multi-DC, offline clients, collaboration | high availability + low latency > consistency |

## Worked Example
Why w + r > n works — and where it leaks. Take n = 3, w = 2, r = 2. A write must be confirmed by 2 nodes; a read queries 2. Any 2-node write set and 2-node read set must overlap in ≥1 node, so some read response carries the newest value; version numbers tell you which. Node down? With w=2 you still write; with r=2 you still read: one node's failure is absorbed with zero failover machinery. Now the leaks: (1) a network partition strands you with only 1 home replica reachable — a *sloppy* quorum writes to a neighbor node instead; your later read of 2 *home* nodes may include zero nodes that saw the write. (2) Two clients write concurrently — both "succeed"; without sibling-keeping the replica set can't say which wins, and LWW picks by (skewed) clock. (3) A write succeeds on 1 node then fails on others (below w): it reports failure but is *not rolled back* — later reads may or may not see it. Quorums give you overlap, not transactions.

## Key Takeaways
1. Use single-leader replication until you have a reason not to; multi-leader and leaderless buy availability and latency at the price of weak consistency and conflict handling.
2. Async replication is the norm; know exactly what you lose on failover, and treat failover as the most dangerous routine operation in the system.
3. Name the anomaly you're defending against — read-your-writes, monotonic reads, consistent prefix — and implement that guarantee explicitly; don't hope.
4. Quorum overlap (w + r > n) is a probability-raiser, not a proof; sloppy quorums and concurrency erode it.
5. Detect concurrency with version vectors and happens-before, never wall clocks; merge conflicts deliberately (siblings, CRDTs) or accept LWW's data loss knowingly.
6. Transactions exist so applications don't have to solve all this by hand — "a whole new dimension of problems" arises when you give them up.

## Connects To
- **Ch 6**: replication × partitioning = the two axes of distributed data.
- **Ch 8**: why clocks and timeouts (failover's foundations) are unreliable.
- **Ch 9**: linearizability — what quorums don't give you; consensus — what failover actually requires.
- **Ch 11**: the replication log escapes the database and becomes the event stream (CDC).
