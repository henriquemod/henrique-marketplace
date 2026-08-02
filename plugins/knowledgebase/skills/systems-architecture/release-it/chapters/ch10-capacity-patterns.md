# Chapter 10: Capacity Patterns

## Core Idea
Choosing a design optimized for scaling effects is the opposite of premature optimization — it obviates optimization altogether. Four patterns (Pool Connections, Use Caching Carefully, Precompute Content, Tune the Garbage Collector) exploit multiplier effects: move cost out of the per-request path and pay it once, at the moment content or state actually changes. Nygard saw two of these patterns (Precompute Content and Use Caching Carefully) save one retailer a budgeted $10 million in extra holiday hardware — nearly a week of sales.

## Frameworks Introduced

- **Pool Connections** — connection pooling is basic; there's no excuse not to do it, except doing it poorly.
  - When to use: any database or remote-service connection. New database connection setup (TCP + authentication + session setup) easily costs 400–500 ms; only thread creation is more expensive.
  - How:
    1. Never let callers block forever on checkout — every checkout call gets a timeout, and the caller must know what to do when no connection comes back (protect request-handling threads).
    2. Size for maximum throughput: undersized pools cause Resource Pool Contention (Antipattern 9.1) and added latency; oversized pools stress the database servers.
    3. Choose a checkout strategy: **per-page** (one connection checked out for the whole page, usually via a transaction manager wrapping the page in one transaction — safest against deadlock when multiple pools exist because checkout/checkin order can be enforced, but needs a higher connection-to-thread ratio), **per-fragment** (each page fragment checks out/in its own connection — higher throughput, fewer connections per thread, no global transaction knowledge needed, but more deadlock-prone), or **hybrid** (fragments manage their own connections attached to a page-spanning transaction — deadlock safety of per-page plus isolation of per-fragment, but needs per-page-sized pools and is hard to debug because a fragment can see uncommitted data earlier fragments wrote).
    4. Monitor pool contention — how long threads wait to check out — or the capacity enhancer becomes a capacity killer.
  - Why it works / failure mode: eliminates up to 500 ms from every transaction. Failure mode: a connection in a bad state errors instantly and gets returned to the pool while good connections stay checked out doing real work — so the bad connection is disproportionately available. One bad connection out of ten causes more than 10% of requests to error.

- **Use Caching Carefully** — caching is a double-edged sword: done well it multiplies capacity; misused, it creates new problems.
  - When to use: when the cost of generating an item once, plus hashing and lookup costs, is less than generating it every time. Caching an item is a bet on that inequality.
  - How:
    1. Make maximum memory of every application-level cache configurable; an unbounded cache eats memory needed for requests and drives the garbage collector into a serious slowdown.
    2. Monitor hit rates whatever size you set — a low-hit-rate cache buys nothing and may be slower than no cache; an object used once per server lifetime should never be cached.
    3. Don't cache trivial objects — Nygard found content caches with hundreds of entries that were a single space character (a JSP conditional on a Boolean employee flag, cached per-user).
    4. In Java, hold cached items via SoftReference so the collector can reap them under memory pressure — the cache then helps GC instead of fighting it (modern equivalent: any cache with memory-pressure-aware eviction, e.g., Caffeine with weight limits).
    5. Build a flush/invalidation mechanism — every cache must be flushed eventually; but a flush is expensive, so rate-limit how often one can be triggered or you get Attacks of Self-Denial. Invalidation strategy affects capacity: point-to-point notification works at ten or twelve app servers; at hundreds you need a message queue or multicast — and with multicast, stagger the reload so servers don't hammer the database simultaneously.
    6. Compare access frequency against change frequency — never cache things likely to change before they're used again.
    7. For very large objects (images), working sets bigger than RAM, or data fetched over WAN links, go multilevel: hot data in memory, secondary cache on disk.
  - Why it works / failure mode: relieves database CPU/IO at the price of app-server RAM — a deliberate trade of stress between variables. Failure mode: cached page fragments starving the JVM (megabytes of content parked in the old generation) makes the app server very slow, and cold caches make the first unlucky user wait minutes.

- **Precompute Content** — when content changes far less often than it's served, render it once at change time and serve the stored result.
  - When to use: any content presented many times before it changes — e.g., a retail category menu queried and rendered a million times a day when top-level categories change quarterly and small changes weekly. Especially valuable when you can identify the precise moment content changes.
  - How:
    1. Identify site sections where change frequency is orders of magnitude below serve frequency.
    2. Regenerate rendered HTML fragments at content-change time (factor the cost out of request handling and into the deployment/publish process); serve the stored fragment as-is.
    3. Handle personalization with "punch outs": precompute the bulk of the page, leave slots for the personalized fragments. A retail home page might have ~100 customer-specific bytes (greeting, saved cart) against ~100 KB identical for every customer.
    4. It's not all-or-nothing: precompute high-traffic areas, leave low-traffic pages fully dynamic. Slashdot and Fark precompute their main pages every few minutes; each version is still viewed hundreds or thousands of times before the next update.
  - Why it works: flips the multiplier — dynamic rendering pays the cost a million times a day for a benefit realized once a week; precomputing delivers the benefit a million times a day and pays the cost once a week. Costs: storage per piece, identifier-to-file lookup at runtime (hot items may still merit an in-memory copy), and generation cost concentrated at change time. Distinct from caching: no memory trade-off, no warm-up, no thrash.

- **Tune the Garbage Collector** — in Java, GC tuning is the quickest, easiest capacity win.
  - When to use: any JVM application at production volume. Untuned apps typically spend ~10% of time collecting garbage; get it to 2% or less.
  - How:
    1. Get visibility: `-verbosegc` (route stdout somewhere) or jconsole on Java 5+ (modern equivalent: GC logs + JDK Flight Recorder / ZGC-era collectors).
    2. Ensure sufficient heap, then adjust generation-size ratios — collectors are optimized for the bimodal object-lifespan distribution ("infant mortality": most objects die in microseconds in eden; a small population lives as long as the program).
    3. Tune in production only — user access patterns drive optimal settings; dev and QA can't reproduce them.
    4. Retune after every major release and across the demand cycle — even small releases change user behavior (promotions, feature prominence), and last release's perfect settings can be totally wrong for the next.
  - Why it works: GC behavior derives entirely from application behavior and demand; bonus — the tuning exercise often surfaces memory leaks.

## Key Concepts
- **Multiplier effect**: small per-request costs multiplied by production request volume; the lens for finding capacity leverage points.
- **Per-page connection model**: one connection per page request under one transaction — deadlock-safe, connection-hungry.
- **Per-fragment connection model**: each fragment checks out/in independently — higher throughput, deadlock-prone, no global transaction context needed.
- **Bad-connection amplification**: a failing pooled connection returns to the pool fastest and is checked out disproportionately often.
- **Cache bet**: cost of generating once + hashing/lookup < cost of generating every time; if false, the cache is a net loss.
- **SoftReference cache**: cache entries the JVM may reclaim under memory pressure, making the cache cooperate with GC.
- **Punch out**: a personalized slot inside an otherwise precomputed page.
- **Infant mortality**: Sun's term for the dominant population of objects created and discarded within microseconds.
- **Generational heap**: eden + survivor spaces (young generation), tenured generation, and permanent generation (class/method definitions); the young generation is collected far more often.

## Mental Models
- **Think of every per-request cost as multiplied by daily volume**: a query-plus-render that runs a million times a day for content that changes weekly is on the wrong side of the multiplier — move the cost to change time.
- **Treat a cache entry as a wager, not a default**: you're betting generation-once beats generation-every-time; hit-rate monitoring is how you settle the bet.
- **Use better design instead of optimization**: you never optimize your way from bubble sort to quicksort — Hoare's full quote warns against chasing small gains, not against designing for scale.
- **Tune GC like a seasonal crop, not a one-time install**: settings derive from live user behavior, so retune per release and per demand season.

## Anti-patterns
- **Unbounded caches**: consume memory better spent handling requests until the GC death-spiral makes the "optimization" a slowdown.
- **Caching trivial or single-use objects**: bookkeeping cost and lost memory outweigh any gain (the hundred cached single-space strings).
- **No flush mechanism / unthrottled flush**: caches never invalidated serve stale data; flushes triggered freely become self-inflicted load spikes (Attacks of Self-Denial).
- **Checkout without timeout**: a pool that blocks callers forever converts contention into a hung system.
- **Object pooling for ordinary objects**: a Java 1.2-era superstition ("object creation is the second most expensive thing"); on modern JVMs pool bookkeeping overwhelms construction cost. Pool only genuinely expensive resources: network/database connections and worker threads.
- **Excessively dynamic content**: rendering per-request what was published nightly (see Worked Example).

## Reference Tables

Object pooling vs. disposable objects — overhead formatting 50,000 names (JDK 1.4.2, commons-pool):

| OS | CPU | Pooled overhead | Disposable overhead |
|---|---|---|---|
| Windows XP Pro | 1.86 GHz | 20.30% | 10.17% |
| Linux 2.6.14 | 2.66 GHz | 31.46% | 23.42% |
| Mac OS 10.4.4 | 1.67 GHz | 24.69% | 15.69% |

Pooling loses on every platform — the pool's bookkeeping costs more than just creating the objects.

## Worked Example
**The Profanity Masker.** At the retailer from Chapter 7's launch disaster, GC statistics showed almost 10 MB of garbage created per page request. The cause: a custom component wrapped around every piece of product text — name, short and long descriptions, specs, each music track name, each movie actor — up to twenty instances per product detail page. Each one tokenized its content with StringTokenizer, compared every word against a Vector (not even an ArrayList) of eleven dirty words, and rebuilt the string, replacing matches with first-letter-plus-asterisks. Twenty times a page, five million page views a day — for content that was published nightly and could not spontaneously turn profane during the day. Postscript: the content was copyrighted material from record companies and studios, aggregated by a vendor; by contract it couldn't be altered at all, so the business sponsor demanded the masker's removal on legal grounds. Nobody ever learned why it was written. Lesson chain: per-request work on publish-time data is the multiplier effect at its worst — precompute at publish time, or in this case, don't compute at all.

## Key Takeaways
1. Design for scaling effects instead of optimizing later — "later" means "never" on a tight schedule, and optimization can't turn a bubble sort into a quicksort.
2. Pool connections always; give every checkout a timeout; size pools by measuring how long threads wait; watch for the bad-connection error amplifier.
3. Cap every cache's memory, monitor hit rates, don't cache cheap or single-use items, use SoftReferences (or pressure-aware eviction) in Java, and build a rate-limited flush.
4. Precompute anything served many times per change; use punch outs for the few personalized bytes; regenerate at the moment content changes.
5. Precomputing ≠ caching: caching trades app-server RAM against database load and suffers warm-up and thrash; precomputed content on disk does not.
6. Tune the GC in production, target ≤2% GC time from a typical untuned 10%, and retune every major release and demand season.
7. Never pool ordinary objects — only connections and threads are expensive enough to justify the bookkeeping.

## Connects To
- **Ch 8 (Capacity)**: the myths about capacity (Section 8.5) supply the multiplier math these patterns exploit.
- **Ch 9 (Capacity Antipatterns)**: Resource Pool Contention is the failure mode Pool Connections must avoid; these patterns are the cures to Ch 9's wounds.
- **Ch 7 (Trampled by Your Own Customers)**: the Profanity Masker comes from that launch; excess per-request work is what got the site trampled.
- **Ch 4 (Attacks of Self-Denial)**: an unthrottled cache flush is a self-inflicted attack.
- **Ch 17 (Transparency)**: GC retuning requires the ongoing visibility and routine measurement processes described there.
- **Modern practice**: connection pools (HikariCP), CDN/edge caching and static-site generation are today's Precompute Content; cache stampede protection and jittered invalidation are the multicast-reload advice modernized.
