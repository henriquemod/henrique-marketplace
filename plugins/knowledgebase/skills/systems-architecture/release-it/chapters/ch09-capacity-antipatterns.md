# Chapter 9: Capacity Antipatterns

## Core Idea
Capacity antipatterns make applications do more work than necessary — turning electricity into heat instead of revenue. Nobody deliberately selects a design that harms capacity; teams select functional designs without regard to their capacity effects, and the multiplier effects (per page, per request, per server) do the damage.

## Frameworks Introduced (the ten antipatterns)

- **9.1 Resource Pool Contention** — pools (especially database connection pools, since a new connection takes up to 250 ms) improve throughput until threads outnumber resources; then most pools block the requesting thread indefinitely.
  - How bad: with 4 connections shared by 30 threads, over 80% of CPU time goes to waiting. Throughput curves are near-linear until threads exceed pool size — that's the load-test knee; extra request threads add nothing once contention begins.
  - How to fix: eliminate contention at regular peak load; if possible size the pool equal to the request-thread pool (added DB connections mostly cost RAM on the database server — expensive, but cheaper than lost revenue), while verifying one database node can carry *all* connections during cluster failover; configure bounded blocking (e.g., Commons `maxWait`, JBoss `<blocking-timeout-millis>`) and write application code that handles the resulting null/exception; expose and poll pool metrics (block frequency, high-water mark, created/destroyed counts) — most pool classes are poorly transparent.
  - Failure mode: a vicious cycle — contention slows transactions, slower transactions increase contention; with multiple pools, throughput can drop exponentially as response time rises. Indefinite blocking converts this capacity problem into the Blocked Threads stability antipattern. Watch the multiplier on the DB side: 20 machines × 5 instances × 50 connections = 5,000 connections; at 1 MB each, 5 GB of database RAM just for mostly idle connections.
  - Modern equivalent: identical math for HikariCP/pgbouncer sizing, HTTP client pools, and serverless-to-RDS connection storms.

- **9.2 Excessive JSP Fragments** — compiled JSPs are classes; each loads into the JVM's permanent generation, and the customary `-noclassgc` startup flag means they never unload. With unbounded JSP counts (one site had 25,000+ fragments used as promo *content*, never retired) the permgen fills and GC degrades toward a de facto crash.
  - How: don't use code for content — static content belongs in HTML fragments behind a caching content repository, not in executable templates; if stuck, remove `-noclassgc` to trade degeneration for consistently lower but stable performance.
  - Timeless principle + modern equivalent: never let unbounded content growth consume a bounded code-cache; today this is metaspace bloat, per-tenant compiled templates, or generating code where a CMS/object store belongs.

- **9.3 AJAX Overkill** — background requests multiply request rates: think time drops from 5–10 seconds between clicks to 1–3 seconds between HTTP requests. Used well AJAX cuts bandwidth; used poorly it hammers web and app tiers.
  - How:
    1. Interaction design: AJAX is a technique, not a goal — apply it to a single user task (Gmail's "send an email"); a whole-site single-master-page design broke the Back button and made pages change without feedback.
    2. Request timing: never poll (early tutorials fired autocomplete every 250 ms); send only after input actually changes, with a delay (~500 ms after typing stops).
    3. Session thrashing: configure session affinity so AJAX requests hit the server holding the session — and always include the session cookie, or every AJAX request creates a new wasted session.
    4. Response formatting: return data, not HTML fragments; prefer JSON over XML for parse cost and size — but never `eval()` JSON into the interpreter's scope (one rogue programmer away from executing malicious code in every user's browser).
    5. Grow the web tier's connection limits (e.g., Apache `MaxClients`) for the higher request rate.
  - Modern equivalent: SPA/API chattiness — the same discipline applies to fetch-heavy React apps, polling vs. websockets/SSE, and over-fetching REST endpoints.

- **9.4 Overstaying Sessions** — the Java default 30-minute session timeout is overkill; the user is gone at the *start* of the timeout window, and every resident session threatens memory-constrained application servers in direct proportion to its tenure.
  - How: measure the average and standard deviation of intra-session think time from live traffic and set the timeout to **one standard deviation past the average** — in practice ~10 minutes for retail, ~5 for a media gateway, up to 20 for travel sites.
  - Better: make the session unnecessary. If everything in the session is an in-memory copy of persistent state, the session is purely a cache that can be discarded and rebuilt anytime. Keep keys to persistent objects, not whole objects (use soft references if you must hold objects). Users don't understand sessions — carts and search results shouldn't evaporate because someone spent twenty minutes comparison shopping elsewhere; persist them so users pick up where they left off in an hour or a week. Only financially sensitive data (cards, national ID numbers) justifies transience.
  - Modern equivalent: stateless services with external session stores (Redis) and persistent carts are this pattern's victory — the timeout math still applies to any per-user server state.

- **9.5 Wasted Space in HTML** — every needless byte is generated by app-server CPU, buffered, checksummed, and routed through every switch, firewall, and web server on the path, then downloaded over the user's link. Cutting a page from 200 KB to 150 KB (a common 25% reduction) saves ten seconds of dial-up time per view and 33% of the web tier's per-request buffer RAM; larger pages also hold web-server connections longer, and users contend for connections like threads contend for pools.
  - Three bloat sources:
    1. **Whitespace**: template engines replace tags but keep the coder's formatting — one front page of 100+ JSP fragments generated over 600 KB of HTML, a third of it newlines and spaces, costing ~$15,000/year in bandwidth alone; an app-server output filter usually costs less CPU than the RAM and bandwidth of not filtering.
    2. **Spacer images**: a 53-byte `<img>` shim vs. a 5-byte `&nbsp;` saves 48 bytes × 12–40 shims/page × 1M pages/day = 576,000,000 bytes/day — and each distinct spacer URL triggers cache-revalidation requests that eat web-server connections that could serve revenue transactions.
    3. **Layout tables**: table superstructure ships with every page; a stylesheet downloads once. CSS-formatted pages ran less than half the size of table-formatted equivalents.
  - Timeless principle + modern equivalent: omit needless characters; today that's minification, Brotli/gzip, tree-shaken bundles, and auditing the megabytes of framework JS that took the place of whitespace.

- **9.6 The Reload Button** — a slow site invites Reload (users click after ~10 seconds; a J2EE full GC alone could produce a 15-second response). The browser abandons its socket and fires a duplicate request, but nothing tells the application server to stop the first one — with buffered connectors, the drop may go unnoticed until the full page is built. Transactional duplicates can block on or even deadlock with the original.
  - How: there is no good answer to Reload — make the site fast enough that users never click it; Reload hurts precisely when the site is already suffering.
  - Don't serialize on source address: CDNs and corporate proxies collapse many users onto one IP, and queuing the retry behind the abandoned request guarantees more frustrated reloads. Instead, write application code that tolerates the same user executing the same transaction several times without deadlocking (affinity may route the retry to a different server anyway).
  - Modern equivalent: idempotency keys, request deadlines/cancellation propagation, and retry-storm protection — the duplicate-under-stress dynamic now comes from client SDK auto-retries too.

- **9.7 Handcrafted SQL** — ORM-generated SQL is predictable and repetitive, which is *good* for capacity: a DBA can tune the database for those access patterns. Developer handwritten SQL is idiomatic and unpredictable — untunable one-offs that general tuning may even harm.
  - The four common sins: joining on nonindexed columns; joining too many tables; treating set-based SQL as a procedural/OO language (join five tables to fetch one row, then repeat the query 100 times); abusing exotic features (a page-long eight-way union of five-table nonindexed joins whose plan held ~40 table scans). Beware also ORM N+1 queries on collections.
  - How: minimize handcrafted SQL — first try hints, indexes, or views in the database; apply the DBA laugh test ("if it doesn't pass, it doesn't ship"); verify gains against production-sized data (scrubbed production extracts or a purpose-built generator — an hour or two writing one pays off many times), since dev-database wins evaporate under production query plans. Dynamically *assembled* queries (query-by-example WHERE-clause concatenation, dynamic joins) belong in reporting systems, never transactional ones.
  - Modern equivalent: the same review applies to ORM escape hatches, GraphQL resolvers, and query builders — plus `EXPLAIN` in CI against realistic volumes.

- **9.8 Database Eutrophication** — like a lake slowly choking on sludge, databases accumulate data and drift from their indexes until the system goes belly-up; tiny dev/QA data sets hide it all until a year or two of production.
  - Three fronts:
    1. **Indexing**: ORM-mapped relationships bypass the DBA review that foreign keys get — index any column that is the target of an ORM association traversal, or inherit table scans; on toy data (often fully cached) you cannot even measure the difference, and a table scan may genuinely be the fastest plan. Keep the data architect involved throughout development (especially agile projects, where relationships churn), and own the first iteration of indexes yourself — you know the access patterns better than the DBA.
    2. **Partitioning**: growth-rate guesses go flat wrong (one order system went from 1 GB of audit logs per *year* to 1 GB per *day* in a single release), spaghettifying physical storage. Partition on a column with a small finite value set that clusters related rows (e.g., day-of-week → seven partitions) so storage can be reorganized under a live table without downtime.
    3. **Historical data**: a transactional database should hold only the data needed to process transactions — enforce a rigorous archival-and-purge regimen; keep reporting and ad hoc analysis out of production entirely (OLTP schemas are wrong for warehousing anyway; a star schema serves reports better), using multilevel storage for old-but-visible data like order history.
  - Modern equivalent: data-retention policies, read replicas/warehouses (OLTP → OLAP pipelines), and time-based partitioning are now table stakes — the failure mode is unchanged.

- **9.9 Integration Point Latency** — a remote call takes at least 1,000× a local call, and the calling thread does nothing while it waits. "Location transparency" for remote objects is discredited: remote calls have different failure modes than local ones, and transparency seduces developers into chatty interfaces where each fine-grained method call pays its own latency toll.
  - Why it's a capacity problem, not just a performance one: the blocked thread still holds memory, CPU slices, possibly database connections, and possibly row/page locks — and it can't process queued work (opportunity cost). Latency "is like the house advantage in blackjack — the more often you play, the more it works against you": expose yourself as seldom as possible with coarse-grained interfaces.
  - Modern equivalent: the same rule governs microservice fan-out, chatty REST/gRPC call chains, and per-item external API calls — batch endpoints and BFF aggregation are today's Summary Objects.

- **9.10 Cookie Monsters** — cookies were designed for small state (a session identifier, under ~100 bytes; RFC 2109, Kristol & Montulli); stuffing whole objects into them invites disaster. The recurring antipattern: serializing an anonymous user's shopping cart into a cookie to avoid database rows.
  - Why it fails: browsers return cookies months or years later, so the serialized form outlives the code that wrote it (deserialization errors become routine business); products in the cart change or vanish (referential integrity in an interceptor); and **the client can lie** — nothing stops a user from editing the cookie to price everything at $0.01, or a sophisticated attacker from crafting a serialized object to subvert pricing rules. Never trust cookie data even when it's "just data." Capacity-wise, a 4 KB cookie is resent on *every* request (crossing the wire two to four times and parsed twice per hop), squeezing users' thin upstream bandwidth — all to avoid writing a purge job for abandoned carts.
  - How: serve small cookies — identifiers only; keep session data on the server where clients can't alter it.
  - Modern equivalent: oversized JWTs and client-side state blobs repeat this exactly — sign/verify server-side, keep tokens minimal, validate everything a client returns.

## Key Concepts

- **Contention knee**: the point where active threads exceed pooled resources and added threads stop adding throughput.
- **High-water mark**: peak resources checked out of a pool since startup — a key transparency metric.
- **Think time**: the pause between a user's requests; the denominator of your request rate, slashed by AJAX.
- **Table scan**: the slowest way to find rows — the database iterates every row; the signature of unindexed access.
- **N+1 (and 1+N) problem**: one query/call for a collection plus one (or more) per member — in ORMs and remote interfaces alike.
- **Database eutrophication**: gradual sludge buildup — unpurged data and unindexed access — that eventually suffocates the system.
- **OLTP schema**: optimized for fast transactional inserts; typically terrible for reports and ad hoc queries.
- **Location transparency**: the discredited claim that callers shouldn't distinguish local from remote calls.

## Mental Models

- **Think of every per-request byte and cycle through the multiplier**: × pages/day × network hops × servers — 48 bytes becomes 576 MB/day; 250 ms becomes four servers.
- **Treat predictability as tunability**: databases (and downstream systems generally) can be tuned only for predictable access patterns; unpredictable one-off queries can't be made fast.
- **Think of latency exposure as the casino's house edge**: each remote round-trip is another hand played against you; play fewer, bigger hands.
- **Assume the client lies**: any state that leaves your server (cookies, hidden fields, tokens) returns stale, corrupted, or malicious.

## Anti-patterns

All ten sections above are the named antipatterns: **Resource Pool Contention**, **Excessive JSP Fragments**, **AJAX Overkill**, **Overstaying Sessions**, **Wasted Space in HTML**, **The Reload Button**, **Handcrafted SQL**, **Database Eutrophication**, **Integration Point Latency**, **Cookie Monsters**.

## Worked Example

**RMI across the seas (Integration Point Latency).** A fat-client Java app used RMI against a server fronting the enterprise data warehouse. U.S. users expanded a tree node in under a second; U.K. users waited **twenty minutes** — and lobbied for a multimillion-dollar local server and warehouse replica. The cause was a 1+N chatty interface: one remote call fetched a node's child collection, then the client called each child three more times (name, type, child count). The fix was one coarse-grained method returning a collection of "Summary Objects" carrying exactly the three fields the tree control needed. After deployment, U.K. users got the same subsecond response as U.S. users — no replica, no warehouse, no millions. Latency didn't shrink; the number of times it was paid did.

## Key Takeaways

1. Eliminate resource-pool contention at normal peak: size pools to the request-thread pool where possible, bound the blocking time, handle pool exhaustion in code, and instrument the pool.
2. Don't use code for content, and don't let unbounded content growth fill a bounded memory region.
3. Apply AJAX (and any client chattiness) only where it serves a real user task; never poll, keep session affinity, and return minimal JSON.
4. Set session timeouts from measured think time (average + one standard deviation, ~5–20 minutes by domain) — and better, make sessions pure caches of persistent state so users, not timers, own their carts.
5. Omit needless characters: strip whitespace, kill spacer images, prefer CSS to layout tables — every byte pays tolls at every hop, a million times a day.
6. Make the Reload button irrelevant with speed, and make transactions idempotent because duplicates will arrive anyway.
7. Keep SQL predictable: prefer ORM-generated patterns, pass the DBA laugh test, and validate against production-sized data.
8. Fight database eutrophication: index every ORM-traversed column, partition for churn, purge sludge relentlessly, and never run reports in production.
9. Minimize integration-point exposure: coarse-grained interfaces, never chatty remote protocols — blocked threads hold resources everyone else needs.
10. Serve small cookies: identifiers out, state stays server-side, and never trust what comes back.

## Connects To

- **Ch4 (Stability Antipatterns)**: Resource Pool Contention degenerates into Blocked Threads; capacity exhaustion is how stability crises begin.
- **Ch7 (Trampled by Your Own Customers)**: Overstaying Sessions and wasted dynamic generation were that launch's killers.
- **Ch8 (Introducing Capacity)**: every antipattern here is a multiplier effect on the CPU/storage/bandwidth cost math.
- **Ch10 (Capacity Patterns)**: the positive counterparts — caching carefully, precomputing content, and tuning GC.
- **Modern practice**: connection-pool sizing (HikariCP guidance), N+1 detection (ORM query logging, APM), idempotency keys, JWT minimalism, and OLTP/OLAP separation are the direct descendants of these ten.
