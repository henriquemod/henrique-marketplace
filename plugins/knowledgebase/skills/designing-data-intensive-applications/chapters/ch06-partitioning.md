# Chapter 6: Partitioning

## Core Idea
Partitioning (sharding) splits a dataset too big for one machine into pieces spread across nodes; the whole game is spreading data *and query load* evenly — avoiding hot spots — while keeping rebalancing cheap and requests routable to the right partition.

## Frameworks Introduced
- **Key-range vs. hash partitioning**:
  - *Key range* (Bigtable/HBase, RethinkDB, early MongoDB): each partition owns a contiguous sorted range. Range queries are efficient; hot-spot risk when access concentrates on adjacent keys (the timestamp trap). Rebalanced by *dynamic splitting*.
  - *Hash of key* (Cassandra, MongoDB hash mode, Voldemort): a good hash (MD5-class; not Java's `hashCode` — process-dependent!) spreads keys uniformly across hash ranges. Kills range queries (Cassandra compromise: compound primary key — hash the first column for the partition, sort the rest within it, enabling "one-to-many within a partition" queries like a user's timeline). Rebalanced by fixed partition counts.
  - Decision: need range scans → key range and accept hot-spot vigilance; point lookups dominate → hash.
- **Skew and hot-spot relief**: hashing fixes *data* skew but not *access* skew — a celebrity key still hammers one partition. "Most data systems are not able to automatically compensate"; the application-side technique is key salting: append a 2-digit random number to a hot key (spreads writes over 100 keys; reads must now gather all 100) — apply only to the few hot keys, and track which they are.
- **Secondary index partitioning — document vs. term**:
  - *Document-partitioned (local) index*: each partition indexes only its own documents. Writes touch one partition (fast, no distributed transaction); reads must **scatter/gather** all partitions — "prone to tail latency amplification." Used by MongoDB, Cassandra, Elasticsearch, SolrCloud, VoltDB.
  - *Term-partitioned (global) index*: index itself partitioned by the indexed value (term). Reads hit only the partitions containing the wanted terms (and support term-range scans if partitioned by term rather than hash); writes now touch multiple index partitions — in practice updated *asynchronously* (Dynamo GSIs: usually a fraction of a second, but can lag).
  - Decision: read-heavy filtered queries → term-partitioned and accept async index lag; write-latency-sensitive → document-partitioned and accept scatter/gather.
- **Rebalancing strategies** ("what not to do: hash mod N" — changing N remaps almost every key):
  - *Fixed number of partitions*: create far more partitions than nodes (e.g. 1,000 across 10 nodes); new nodes *steal whole partitions*; only partition-to-node assignment changes. Simple, operationally dominant (Riak, Elasticsearch, Couchbase, Voldemort). Choosing the count is a bet on future total size — too big: per-partition overhead; too small: expensive moves.
  - *Dynamic partitioning*: split a partition when it exceeds a size (HBase: 10 GB default), merge when it shrinks; count adapts to data volume. Caveat: an empty database starts as one partition — all load on one node until first split (mitigated by *pre-splitting*).
  - *Partitions proportional to nodes*: fixed count per node (Cassandra: 256 vnodes); new node splits random existing partitions — the classic consistent-hashing shape.
  - Operations rule: rebalancing is expensive (rerouting + bulk data movement); keep a **human in the loop** — fully automatic rebalancing composes lethally with automatic failure detection (an overloaded slow node looks dead → rebalancing loads it more → cascade).
- **Request routing (service discovery)** — three placements of the "who owns key X" knowledge: any-node-forwards (gossip: Cassandra), routing tier (ZooKeeper-fed: HBase/Kafka/SolrCloud), or partition-aware clients. The hard part is *agreement* during rebalancing — either a coordination service (ZooKeeper) holds the authoritative map, or gossip protocols spread it.

## Key Concepts
- **Partition = shard** (= region in HBase, tablet in Bigtable, vnode in Cassandra/Riak, vBucket in Couchbase).
- **Skew**: unequal partition load; a disproportionately loaded partition is a **hot spot**.
- **Consistent hashing**: hash-ring assignment with pseudorandom boundaries — "actually doesn't work very well for databases" in its original CDN form; rarely used as-is (the term is often misused to mean hash partitioning).
- **Scatter/gather**: querying all partitions and combining results — the cost signature of local secondary indexes.
- **Pre-splitting**: creating an initial set of partitions on an empty key-range database to avoid the one-node start.
- **Combined replication**: each partition's copies live on different nodes; each node is leader for some partitions, follower for others — partitioning and replication compose orthogonally.
- **Parallel query execution**: MPP warehouses decompose join/filter/aggregate queries across partitions — the Ch 10 topic in miniature.

## Mental Models
- Partitioning goal in one line: every node takes a fair share of *data and load*; 10 nodes should give ~10× throughput — anything less is skew.
- The three "where does the routing knowledge live" options (node/tier/client) recur in every distributed system you'll ever meet.
- A secondary index is either "with the data" (cheap writes, expensive reads) or "with the term" (the reverse) — there is no third place.
- Rebalancing moves *assignments*, not keys: good schemes (fixed/dynamic partitions) never re-shuffle the keyspace itself.

## Anti-patterns
- **hash mod N** for node assignment — every rebalance remaps nearly all keys.
- **Timestamp-prefixed keys under key-range partitioning** — today's partition takes all writes while the rest idle; prefix with a varying dimension (sensor name, then timestamp) instead.
- **Java `Object.hashCode()` (and kin) as partition hash** — different values in different processes.
- **Fully automatic rebalancing + automatic failure detection** — the overload-declared-dead-rebalance-overload spiral; require operator confirmation.
- **Ignoring GSI/async index lag** — term-partitioned indexes are eventually consistent; reading your own just-indexed write may fail.

## Reference Tables
| Choice | Wins | Loses | Watch for |
|---|---|---|---|
| Key-range partitioning | Range scans, sorted adjacency | Hot spots on sequential keys | Timestamp keys |
| Hash partitioning | Uniform spread | Range queries | Access skew still possible |
| Local (document) index | One-partition writes | Scatter/gather reads | Tail latency amplification |
| Global (term) index | Targeted reads | Multi-partition writes | Async lag |
| Fixed partition count | Simple, whole-partition moves | Must guess count upfront | Per-partition overhead |
| Dynamic splitting | Adapts to volume | Cold start (one partition) | Pre-split on load |

## Worked Example
Partitioning a sensor-network database. Keys are `(timestamp)` under key-range partitioning: ranges make "all readings from March" a single-partition scan — but *all writes today* land on the current-time partition; yesterday's nodes sit idle. Fix: key = `(sensor_name, timestamp)` — writes spread across sensors, and "one sensor's March" is still a contiguous scan (you give up "all sensors in one time range" as a single scan; query per-sensor and merge). Now add a secondary index on `color` for a used-car-style dataset: document-partitioned means writing car #306 touches only partition 3's index, but "all red cars" queries every partition and merges (scatter/gather — one slow partition sets the response time). Term-partitioned means `color:red` lives on exactly one index partition — one-partition reads — but now selling a red car with silver trim writes index entries on two different partitions, so systems do it asynchronously. Every arrow in this example is one row of the table above, chosen by whether your pain is write fan-out or read fan-out.

## Key Takeaways
1. Partition to spread data *and load*; skew can make 10 nodes perform like 1.
2. Key-range for scans, hash for uniformity; Cassandra's compound key (hash first column, sort the rest) is the practical hybrid.
3. Secondary indexes go local (fast writes, scatter/gather reads) or global (targeted reads, async multi-partition writes) — pick by your read/write balance.
4. Rebalance by moving whole partitions (fixed count or dynamic splitting); never hash mod N; keep a human confirming the move.
5. Routing knowledge lives in the nodes (gossip), a routing tier (ZooKeeper), or the client — and the hard problem is keeping it consistent during rebalancing.
6. Hot keys are the application's problem: salt them, and know which keys are hot.

## Connects To
- **Ch 5**: every partition is itself replicated; leader-per-partition is the standard composition.
- **Ch 7/9**: writes spanning partitions raise atomicity questions → distributed transactions and consensus.
- **Ch 9**: ZooKeeper-style coordination services hold the partition map.
- **Ch 10**: MPP parallel query execution; batch jobs partition the same way mappers do.
