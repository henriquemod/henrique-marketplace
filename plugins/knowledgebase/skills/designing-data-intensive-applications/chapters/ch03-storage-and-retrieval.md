# Chapter 3: Storage and Retrieval

## Core Idea
Storage engines split into two schools for OLTP — **log-structured** (append-only: SSTables, LSM-trees) and **update-in-place** (B-trees) — and a separate world for analytics (**column-oriented storage**). Knowing how each works tells you which tool fits your workload and what a tuning parameter will actually do.

## Frameworks Introduced
- **The index trade-off**: "well-chosen indexes speed up read queries, but every index slows down writes." Databases don't index everything by default; you choose, using knowledge of query patterns.
- **Hash index (Bitcask model)**: in-memory hash map from key → byte offset in an append-only log; compaction throws away duplicate keys, keeping the latest value per key.
  - When to use: many writes per key, all keys fit in RAM (e.g. per-URL view counters).
  - How: segment the log; compact and merge segments in the background; crash recovery via snapshots of the hash map; tombstones for deletes.
  - Limits: no range queries; the hash map must fit in memory.
- **SSTables and LSM-trees**: keep each log segment *sorted by key* (Sorted String Table).
  - How: writes go to an in-memory balanced tree (the *memtable*); when big enough, flush to disk as an SSTable; reads check memtable, then SSTables newest-first; background compaction merges segments (mergesort-style). A write-ahead log covers crash loss of the memtable.
  - Why it works: sorting enables sparse in-memory indexes (one key per few KB), efficient merging, and range queries — while all disk writes stay sequential. Used by LevelDB, RocksDB, Cassandra, HBase; same idea in Lucene's term dictionaries.
  - Tuning lever: *size-tiered* vs. *leveled* compaction strategies.
  - Gotcha: looking up a *missing* key is expensive (checks every segment) — engines add Bloom filters.
- **B-trees**: fixed-size pages (~4 KB) in a balanced tree; every update overwrites a page in place; splits keep the tree balanced; a *write-ahead log (WAL)* makes crashes safe; latches protect concurrent access.
  - Why it endures: n-key branching factor of several hundred → "a four-level tree of 4 KB pages with a branching factor of 500 can store up to 256 TB"; each key exists in exactly one place (good for attaching locks/transactional semantics).
- **B-tree vs. LSM decision**: see Reference Table. Rule of thumb from the book: "LSM-trees are typically faster for writes, whereas B-trees are thought to be faster for reads." No quick rule decides it — *test empirically with your workload*.
- **OLTP vs. OLAP separation**: user-facing transaction processing (huge request volume, few records per query, seek-time-bound, index-driven) vs. analytics (few queries, millions of rows scanned each, bandwidth-bound). Companies split them: OLTP systems stay online-critical; the **data warehouse** is a separate, ETL-fed copy analysts can hammer freely.
- **Star schema**: warehouse modeling with a huge central *fact table* (one row per event, often 100+ columns, petabytes) referencing *dimension tables* (who/what/where/when/how/why). *Snowflake* = further-normalized dimensions; star is preferred for analyst simplicity.
- **Column-oriented storage**: store each column's values contiguously instead of each row's.
  - Why it works: analytic queries touch 4–5 of 100+ columns; reading only those columns slashes I/O. Column values compress extremely well (bitmap encoding + run-length encoding on low-cardinality columns); compressed bitmaps double as fast AND/OR filters; vectorized processing keeps the CPU pipeline full.
  - Writes: in-place updates are impossible with compressed sorted columns — so writes go through an LSM-style in-memory store merged into column files (Vertica's approach).
  - Sort orders: rows can be sorted by the columns queries filter on most; C-Store replicates data in *several different sort orders* — redundancy doubling as index.

## Key Concepts
- **Log**: append-only sequence of records — "the world's simplest database" is two lines of bash appending to a file.
- **Memtable**: in-memory sorted structure (red-black/AVL tree) buffering writes before SSTable flush.
- **Compaction**: merging segments, discarding overwritten/deleted values.
- **Write amplification**: one logical write becoming multiple physical disk writes (B-tree: WAL + page + splits; LSM: repeated compaction rewrites) — a direct throughput cost and an SSD-wear concern.
- **Clustered index**: row data stored *within* the index (InnoDB primary key) vs. **heap file** (index points to rows elsewhere) vs. **covering index** (some columns stored in the index, answering queries "from the index alone").
- **Concatenated (multi-column) index**: keys combined in order — (lastname, firstname) finds lastname prefixes, useless for firstname alone.
- **In-memory databases**: RAM-cheap era engines (Redis, VoltDB, MemSQL); the win is *not* avoiding disk reads (OS caches do that) but avoiding the overhead of encoding data structures *for* disk; durability via logs/snapshots/replication; *anti-caching* evicts LRU data to disk for datasets larger than memory.
- **Data cube / materialized view**: precomputed aggregate grids — fast reads, expensive writes; used in warehouses, not OLTP.

## Mental Models
- Every storage engine is some arrangement of two moves: append to a log (fast, sequential, crash-friendly) or overwrite a page (bounded space, one home per key). All else is engineering around their weaknesses.
- Think of an index as a *derived structure*: redundant, rebuildable from the primary data, purchased with write speed.
- Random writes → sequential writes is the recurring performance trick of the whole book (LSM here; replication logs, event logs later).
- For analytics think in columns and scans, not rows and seeks: compression × only-needed-columns × vectorization is why warehouses win.

## Anti-patterns
- **Running analytics on the OLTP database** — expensive ad-hoc scans strangle the queries end users are waiting on; that's what warehouses (and ETL) are for.
- **Assuming benchmark rankings transfer** — "benchmarks are often inconclusive"; measure with your workload.
- **Ignoring compaction debt** — at high write throughput, if compaction can't keep up, unmerged segments accumulate until the disk fills, and engines typically *don't throttle incoming writes*: you need explicit monitoring.
- **Indexing everything** — every index taxes every write; index from actual query patterns.

## Code Examples
```bash
# The world's simplest database (append-only log + full scan)
db_set ()  { echo "$1,$2" >> database; }
db_get ()  { grep "^$1," database | sed -e "s/^$1,//" | tail -n 1; }
```
- **What it demonstrates**: appending is the fastest possible write (and the seed of all log-structured storage); `db_get` is O(n) — the cost that indexes exist to remove.

## Reference Tables
| Dimension | LSM-trees | B-trees |
|---|---|---|
| Write throughput | Higher (sequential writes, sometimes lower write amplification) | Lower (≥2 writes: WAL + page) |
| Read speed | Slower (check memtable + many segments; Bloom filters help) | Predictable (one home per key) |
| Compression / space | Better; periodic rewrite removes fragmentation | Fragmentation from page splits |
| Latency profile | Compaction can spike high percentiles | More predictable |
| Transactions | Multiple copies of a key across segments | Locks attach directly to tree ranges |
| Failure mode to watch | Compaction falling behind unbounded | — |

## Worked Example
From two-line bash to LSM. The `db_set` log grows forever and `db_get` scans everything. Fix reads with an in-memory hash of key→offset (Bitcask): now reads are one seek, writes still append; fix unbounded growth with segmenting + compaction. But no range queries and the hash must fit in RAM. So sort the segments by key (SSTable): now a *sparse* index suffices (one key every few KB — jump to the nearest indexed key, scan forward), merging segments is a linear mergesort, and range scans fall out for free. Keep incoming writes in a memtable, flush sorted, WAL for crashes — you have derived Cassandra/RocksDB's architecture from first principles, and every piece exists to patch a specific weakness of the piece before it.

## Key Takeaways
1. Log-structured vs. update-in-place is the fundamental OLTP storage split; LSM favors writes, B-trees favor predictable reads — verify empirically.
2. The systematic trick of LSM storage: turn random writes into sequential writes.
3. Every index is a write-time tax paid for read-time speed; choose indexes from query patterns.
4. OLTP and OLAP have opposite bottlenecks (seek time vs. disk bandwidth) — separate the systems.
5. For analytics: column storage + compression + late materialization beats row stores by orders of magnitude on scan-heavy queries.
6. Understanding engine internals is what makes database tuning parameters meaningful rather than cargo-culted.

## Connects To
- **Ch 5/11**: replication logs and event logs reuse the append-only log idea.
- **Ch 7**: B-trees' one-home-per-key underlies range-lock serializability; storage engines shape isolation implementation.
- **Ch 10**: warehouse ETL is a batch job; MapReduce output often builds these very indexes.
