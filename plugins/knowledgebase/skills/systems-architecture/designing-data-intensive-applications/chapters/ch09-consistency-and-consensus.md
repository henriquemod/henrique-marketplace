# Chapter 9: Consistency and Consensus

## Core Idea
Linearizability makes replicated data look like a single copy (simple but slow and partition-fragile); causality is the weaker order that's actually achievable cheaply; and where neither suffices — uniqueness, atomic commit, leadership — you have reached **consensus**, a family of equivalent problems solved once (Paxos/Raft/Zab) and then outsourced (ZooKeeper).

## Frameworks Introduced
- **Linearizability**: "make a system appear as if there were only one copy of the data, and all operations on it are atomic." Once any read returns the new value, all later reads must too — a **recency guarantee**.
  - When you actually need it: locks and leader election (split-brain prevention), uniqueness constraints (username/seat/balance), cross-channel timing dependencies (e.g. file store + message queue racing).
  - What is *not* linearizable: snapshot isolation (by design — snapshots are stale), quorum reads in Dynamo-style systems (race windows even with w + r > n; fixable only with synchronous read repair on reads and read-before-write — and LWW kills it anyway).
  - What *can* be: single-leader systems reading from the leader (if you're sure who the leader is — a Ch 8 problem), consensus algorithms (ZooKeeper, etcd).
  - Distinguish from **serializability**: serializability = transactions behave as in *some* serial order (isolation); linearizability = recency on a single object; *strict serializability* = both. SSI is serializable but explicitly not linearizable (snapshot reads are stale).
- **The CAP reframing**: the theorem is "either Consistent or Available when Partitioned" — network faults are not a choice, so the only question is what you do *during* one: linearizable systems become unavailable in the minority partition; non-linearizable systems can stay available on every node. The book's verdict: CAP's definitions are narrow (one consistency model, one fault type), it "has little practical value for designing systems," and "is best avoided" as a design tool. Deeper: even without partitions, linearizability is *slow* — the Attiya-Welch result says response time is inherently proportional to network delay uncertainty; multi-core CPUs already sacrifice linearizability for performance (memory barriers exist because RAM isn't linearizable).
- **Causality and the two orders**: linearizability = one total timeline; causality = partial order — "two events are ordered if they are causally related; concurrent events are incomparable... version histories like a timeline with branching and merging." Causal consistency is "the strongest possible consistency model that does not slow down due to network delays and remains available in the face of network failures."
- **Lamport timestamps**: (counter, node ID) pairs; every message carries the max counter seen; recipients bump their counter to match. Gives a **total order consistent with causality** — but only *after the fact*: you cannot decide "is this username free *right now*" from Lamport timestamps, because a smaller-timestamped operation may still be in flight on an unreached node. (Contrast version vectors: they *detect* concurrency; Lamport timestamps *arbitrate* a total order but lose concurrency information.)
- **Total order broadcast**: messages delivered to all nodes, reliably, *in the same order* — exactly the missing piece. Equivalent to consensus (each delivery slot is one consensus decision) and to a replicated append-only log. From it: state machine replication (apply same ops in same order everywhere → consistent replicas), linearizable CAS (append your claim; watch the log; you win if your claim is the first for that key), fencing tokens (the log position *is* the token).
- **Two-phase commit (2PC)** — atomic commit across nodes: coordinator sends *prepare*; each participant durably promises "I will commit if told to" (surrendering its right to abort); coordinator durably logs the decision (the **commit point**), then sends *commit/abort*, retrying forever.
  - The flaw: a participant *in doubt* (prepared, coordinator crashed) can only **wait** — locks held, rows blocked, potentially until an administrator intervenes. "2PC is called a blocking atomic commit protocol." Coordinator = a non-replicated single point of failure grafted onto otherwise redundant systems.
  - In practice (XA transactions): a C API/JVM interface for heterogeneous 2PC across databases + message brokers; enables exactly-once-ish message processing across systems, but: orphaned in-doubt transactions are real (locks held indefinitely; heuristic decisions break atomicity), the coordinator lives in application servers (statefulness smuggled back in), and XA is a lowest-common-denominator (no deadlock detection, no SSI across systems). Cloud vendors largely refuse to implement it — "amplifies failures... distributed transactions have a tendency of amplifying failures, which runs counter to our goal of building fault-tolerant systems."
- **Fault-tolerant consensus** (Paxos, Raft, Zab, VSR): properties — *uniform agreement* (no two nodes decide differently), *integrity* (decide once), *validity* (decide a proposed value), **termination** (every non-crashed node eventually decides — the fault-tolerance property 2PC lacks; requires a majority alive). All implement total order broadcast; all work in **epochs** (ballot/term numbers): a would-be leader collects a quorum for its epoch; every decision also requires a quorum with no higher epoch known — *two overlapping quorums* replace 2PC's wait-for-everyone. FLP impossibility (no deterministic consensus in the asynchronous model) is escaped with timeouts/randomness.
  - Costs: majority required (a partitioned minority stalls), synchronous durable voting, fixed membership (dynamic reconfiguration is hard), and timeout-based leader detection — unstable networks can thrash leadership (Raft's known edge cases).
- **Outsourced consensus — ZooKeeper/etcd**: linearizable atomic CAS + total-ordered ops (zxid) + failure detection (session heartbeats, ephemeral nodes) + change notifications (watches). This combination implements: leader election, lock services with fencing tokens, partition assignment/rebalancing, service discovery, membership. Design intent: hold *slow-changing metadata* (minutes/hours), never fast application state; apps integrate via Curator-style recipes. "Outsourcing some of the work of coordination to an external service" — a few thousand lines you should not write yourself.

## Key Concepts
- **The consensus-equivalent problem family**: linearizable CAS registers, atomic transaction commit, total order broadcast, locks/leases, membership/coordination, uniqueness constraints — "all reducible to one another"; solve one, solve all.
- **The three leader-failure options**: wait for recovery (XA's choice — termination unfulfilled), manual failover ("consensus by act of God"), automatic election (requires real consensus — "kicks the can down the road": consensus still needed, but only for leadership changes, not every write).
- **Read your own linearizable state from ZooKeeper**: reads from replicas may be stale; `sync()` before read for linearizability.
- **In-doubt / orphaned transaction**: prepared but undirected; the reason XA recovery tools exist.
- **Epoch number** (ballot/view/term): monotonically increasing leadership generation — the consensus-world fencing token.
- **Membership service**: quorum + failure detection deciding *which nodes are alive* — the registry other decisions depend on.
- **Limits of the single-copy model**: consensus-per-write is expensive; hence real systems use consensus for leadership + ordinary replication for data.

## Mental Models
- The consistency staircase: eventual < causal (+ read-your-writes etc.) < linearizable; each step costs availability and latency — climb only as far as the *invariant* requires.
- "Kicking the can down the road" is the correct architecture: pay consensus rarely (leader election), amortize it over cheap leader-sequenced writes.
- A replicated log is the universal solvent: total order broadcast = log = state machine replication = fencing tokens = the Ch 11 event log.
- Ask of any constraint: does it need to reject *now* (uniqueness → consensus/leader) or can it detect-and-repair *later* (most business rules → Ch 12's compensations)?

## Anti-patterns
- **Using CAP to design** ("we're an AP system") — the theorem's scope is one narrow consistency model and one fault type; name the actual guarantee and the actual fault instead.
- **Believing quorum reads/writes make Dynamo-style systems linearizable** — they don't ("It is safest to assume that a leaderless system with Dynamo-style replication does not provide linearizability").
- **Home-rolling leader election / distributed locks** on timestamps or heartbeats — use ZooKeeper/etcd, get epochs and fencing for free.
- **XA across heterogeneous systems as the default integration** — blocking, coordinator SPOF, lowest-common-denominator semantics; prefer log-based integration (Ch 11) and idempotence (Ch 12).
- **Consensus for fast-changing data** — thousands of writes/sec through ZooKeeper is a misuse; it stores coordination metadata, not application state.

## Reference Tables
| Guarantee | Ordering | Survives partition? | Cost | Get it from |
|---|---|---|---|---|
| Eventual consistency | none | yes (fully available) | conflicts surface | Dynamo-style, async replication |
| Causal consistency | partial order | yes | version tracking | version vectors, causal systems |
| Lamport total order | total, causal-consistent, retrospective | yes | can't enforce constraints "now" | logical clocks |
| Linearizability | total + recency | minority side unavailable | latency ∝ network uncertainty | single leader + consensus |
| Atomic commit (2PC) | n/a | blocks on coordinator crash | in-doubt locks | XA — reluctantly |
| Fault-tolerant consensus / TOB | total | majority side continues | majority quorums per decision | Raft/Paxos/ZooKeeper |

## Worked Example
Unique usernames, three ways. Goal: two concurrent registrations of `alice` — exactly one must win. (1) *Lamport timestamps*: both requests get timestamps; the total order retroactively ranks them — but to answer "is a smaller-timestamped claim still out there?" you'd have to hear from *every* node (one unreachable node blocks everything): total order isn't enough, you need to know when it's *final*. (2) *Linearizable CAS*: a register per username, `CAS(alice, unclaimed → user1)`; recency guarantees the second CAS sees the first — this is exactly what a single-leader DB's unique constraint does; but now leadership itself must survive failover without split brain. (3) *Total order broadcast*: both append claims to the shared log; every node reads the log; *the first `alice` claim in the log wins, deterministically, on every node* — no extra communication. And (3) is how (2)'s leadership is made fault-tolerant in the first place (the log is the consensus). The example shows the reductions concretely: uniqueness → CAS → total order broadcast → consensus — one problem in three costumes.

## Key Takeaways
1. Linearizability = single-copy illusion + recency; demand it only for locks, leadership, uniqueness, and cross-channel races — it costs latency always and availability under partition.
2. Causal consistency is the sweet spot when you don't need "now": partial order, partition-tolerant, cheap.
3. Lamport timestamps order retrospectively; enforcing a constraint *at write time* requires knowing the order is final — that's total order broadcast, i.e., consensus.
4. 2PC solves atomic commit but not fault tolerance: prepared participants block on a crashed coordinator; XA in practice amplifies failures.
5. Consensus (Raft/Paxos): majority quorums + epochs give a total order that survives leader failure; pay for it at leadership changes, not every write.
6. Don't implement any of this: ZooKeeper/etcd exist precisely to outsource linearizable CAS, ordering, failure detection, and notifications for slow-changing coordination state.

## Connects To
- **Ch 5**: failover done right = consensus-based leader election; version vectors vs. Lamport timestamps.
- **Ch 8**: epochs are fencing tokens; quorums are "truth by majority" formalized.
- **Ch 11**: total order broadcast = replicated log = Kafka-style event log — the bridge to derived data.
- **Ch 12**: when to *avoid* consensus: idempotence, compensations, and asynchronous constraint checking.
