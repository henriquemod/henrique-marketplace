# Chapter 10: Batch Processing

## Core Idea
Batch processing takes a *bounded, immutable* input and derives an output from it — the Unix philosophy (small tools, uniform interface, immutable inputs, composition) scaled out to clusters. MapReduce made it fault-tolerant on unreliable machines; dataflow engines (Spark, Flink, Tez) keep the model and remove the materialization overhead.

## Frameworks Introduced
- **The Unix philosophy as a data-engineering framework**: (1) each program does one thing well; (2) expect every program's output to become another's input — no interactive clutter, no rigid formats; (3) prototype early; (4) prefer tools over unskilled help. Enablers: the **uniform interface** (files/pipes as byte streams, often newline-separated records), **separation of logic from wiring** (stdin/stdout — loose coupling, inversion of control), and **immutable inputs** (rerun anything, anytime, without damage). A `sort | uniq -c | sort -rn` pipeline processes gigabytes by spilling to disk and "wins impressively" over in-memory scripting.
- **MapReduce = Unix at datacenter scale**: mapper extracts (key, value) pairs from each input record; the framework partitions by key, sorts, and merges (the **shuffle**); reducer receives each key with all its values. Distributed filesystem (HDFS/GFS: shared-nothing, replicated blocks, namenode metadata) replaces files-and-pipes as the uniform interface.
  - *Put the computation near the data*: mappers run on the machines holding their input blocks.
  - *Workflows*: real work = chains of jobs wired by directory convention; schedulers (Airflow, Oozie, Luigi) manage the DAG.
  - Fault tolerance: tasks are stateless, retriable, outputs made visible atomically only on success — "your code does not need to worry about implementing fault-tolerance mechanisms."
- **The three distributed join algorithms** (grouping "all related data in the same place"):
  - *Sort-merge join* (reduce-side): map both inputs by join key; shuffle brings matching records to the same reducer (secondary sort orders, e.g., the user record before their events). No assumptions about input; pays a full sort/shuffle.
  - *Broadcast hash join* (map-side): small input fits in memory → load it as a hash table in *every* mapper of the big input. No shuffle at all.
  - *Partitioned hash join* (map-side): both inputs already partitioned identically (same key, same hash, same partition count) → hash-join each partition pair independently.
  - Decision: small table → broadcast; co-partitioned inputs → partitioned hash; otherwise → sort-merge. (Map-side joins require knowing the physical layout — metadata catalogs like HCatalog track it.)
- **Handling skew**: a linchpin key (celebrity) sends one reducer a mountain. Fixes: skewed-join (sample for hot keys; spread a hot key's records over random reducers, replicating the other side); sharded-join (Crunch: explicit hot keys); Hive map-side join on hot keys; or two-stage aggregation (randomized reducer round, then combine).
- **Where batch output goes — and the philosophy of it**:
  - *Search indexes* (the original use case: Google's index), *recommendations, key-value stores for serving*. Rule: **never write to an external database record-by-record from inside a job** (network round-trip throughput, overwhelmed serving store, side effects breaking the clean-retry model). Instead **build immutable output files** (e.g. Voldemort/ElephantDB store files) inside the job and bulk-load/atomically swap them.
  - Outputs are *derived data*: rerunnable, rollback-able ("minimizing irreversibility" — buggy code? revert the code, rerun, done; the input was never touched). Contrast a database you mutated: no such undo.
- **MapReduce's limits → dataflow engines** (Spark, Tez, Flink): full materialization of every intermediate state to HDFS is wasteful — a job can't start until all its predecessors finish (stragglers dominate), mappers often just re-read what reducers wrote, and replication of temp data is overkill. Dataflow engines model the whole workflow as one DAG of **operators**; sort only where needed, pipe results directly (memory/local disk), co-locate operators, skip unnecessary map stages. Fault tolerance without full materialization: track lineage / recompute lost partitions (RDDs), which requires knowing whether operators are **deterministic** (nondeterminism must be killed — fixed random seeds, no clock reads, sorted hash iterations — or cascading recomputation breaks).
- **Graphs — the iterative case (Pregel/BSP)**: batch graph algorithms (PageRank, shortest paths, recommendations) are iterative "repeat until done" — an awkward fit for single-pass MapReduce (whole-input rewrite per iteration). Pregel: computation as **vertices sending messages along edges**; a vertex processes its messages each superstep, remembers its state, "thinks like a vertex." Fault tolerance by checkpointing all vertex state each superstep. Caveat: cross-machine message overhead dominates; "if your graph fits on one machine — even on disk — a single-machine algorithm quite possibly outperforms the cluster" (the COST paper's lesson).
- **Declarative creep**: joins are declared, and the framework chooses the algorithm (query-optimizer style); Hive/Spark SQL/Impala add column storage, vectorization, cost-based choices — MPP-database techniques inside general batch engines. The difference from MPP databases stays: arbitrary code as first-class citizen (ML libraries, custom parsers), raw-data-first (schema-on-read, "sushi principle: raw data is better"), and fault tolerance per-task rather than per-query.

## Key Concepts
- **Bounded input**: known, fixed size — a job can finish; the definition that separates batch from streams.
- **Derived data vs. system of record** (Part III's framing): batch outputs are always derived — rebuildable from inputs.
- **ETL**: extract-transform-load; MapReduce as "a general-purpose ETL tool."
- **Combiner / secondary sort / sessionization**: shuffle-adjacent tools (pre-aggregate map output; order values within a key; group events per user session).
- **Materialization** vs. **pipelining**: writing intermediate state out fully vs. streaming it to the next operator as produced.
- **Straggler**: the slow task that delays a whole stage — the reason materialization barriers hurt (see Ch 1 tail latency).
- **"Building for frequent faults"**: MapReduce's per-task retry and disk-spilling were designed for Google's mixed clusters where preemption ran ~5%/task-hour — an environment property, not a law; on dedicated clusters, dataflow engines' optimism wins.
- **Hadoop vs. MPP warehouse**: same algorithms, different philosophy — open storage of raw bytes + many processing models on one cluster vs. curated schema + SQL only.

## Mental Models
- Batch is a *pure function over immutable inputs*: inputs untouched, outputs replaceable — that's what makes retries safe, experiments cheap, and bugs reversible ("human fault tolerance").
- The shuffle is "bringing all related data to the same place" — every join and grouping is some choreography of that one move.
- Choose join algorithms like a query optimizer would: sizes and layouts first, code second.
- Treat determinism as a fault-tolerance requirement, not a style preference — recomputation-based recovery silently depends on it.

## Anti-patterns
- **Writing to the serving database from inside the job** — throughput death by round-trip, cluster-sized write pressure on the store, and side effects that outlive failed tasks.
- **In-place mutation of inputs** — destroys rerunnability; batch's entire fault model assumes immutable inputs.
- **Ignoring skew in joins/groups** — one celebrity key turns a 5-minute job into a 5-hour one; sample for hot keys and handle them specially.
- **Cluster-first graph processing** — distributed iteration overhead easily loses to one big machine (know COST: the Configuration that Outperforms a Single Thread).
- **Nondeterministic operators in lineage-recovered engines** — clock reads, unseeded randomness, hash-order iteration: recomputed partitions silently diverge.

## Reference Tables
| Join | Requirement | Shuffle? | Use when |
|---|---|---|---|
| Sort-merge (reduce-side) | none | full | default; no layout knowledge |
| Broadcast hash (map-side) | one side fits in RAM | none | big ⋈ small |
| Partitioned hash (map-side) | identical partitioning both sides | none | outputs of same-keyed prior jobs |

| | MapReduce | Dataflow engines (Spark/Flink/Tez) |
|---|---|---|
| Intermediate state | Materialized to HDFS, replicated | Pipelined; memory/local disk |
| Stage barriers | Full stage must finish | Operators start as input arrives |
| Recovery | Retry task from disk | Lineage recomputation / checkpoints |
| Sorting | Always (shuffle) | Only where needed |

## Worked Example
The web-server log, twice. Unix: `cat access.log | awk '{print $7}' | sort | uniq -c | sort -r -n | head -n 5` — five composable single-purpose tools; the two sorts spill to disk, so "gigabytes of log files" are no problem; change of requirements (strip query strings? distinct IPs per URL?) is an edit to one pipeline stage. Now the same job as MapReduce across a cluster: mapper = the `awk` (extract URL as key); shuffle = the first `sort` (all identical URLs now adjacent at one reducer); reducer = `uniq -c` (count the run); final ranking = a second small job (the `sort -rn`). Every Unix stage has an exact distributed twin — the mapper is your per-record logic, the shuffle is `sort`, the reducer is your per-key logic — and the distributed filesystem plays stdin/stdout. This mapping is the chapter: if you can phrase an analysis as "extract → group same keys together → summarize each group," you can run it on one laptop with pipes or ten thousand machines with MapReduce, unchanged in essence.

## Key Takeaways
1. Batch = bounded immutable input → derived output; immutability is what buys safe retries, cheap experiments, and reversible mistakes.
2. The uniform interface (files/pipes; the distributed filesystem) plus separated wiring is why small tools compose into big systems.
3. All distributed joins are shuffle choreography: sort-merge by default, broadcast for small tables, partitioned-hash for co-partitioned inputs; treat skew as a first-class threat.
4. Emit output as immutable bulk artifacts (index/store files) swapped in atomically — never per-record external writes from inside a job.
5. Dataflow engines are MapReduce minus the materialization tax: DAG operators, pipelined execution, lineage-based recovery — requiring deterministic operators.
6. For iterative graph work use Pregel-style message passing — but check whether one machine beats your cluster first.

## Connects To
- **Ch 3**: batch jobs *build* the very structures Ch 3 described (SSTable-like store files, warehouse columns).
- **Ch 6**: partitioning by key hash is the shuffle; hot spots are skewed joins.
- **Ch 11**: drop the "bounded" assumption and every idea here becomes stream processing.
- **Ch 12**: derived data, rebuildable from a system of record, becomes the whole application architecture.
