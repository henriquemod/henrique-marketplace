# Chapter 4: Stability Antipatterns

## Core Idea
Eleven recurring forces create, accelerate, or multiply cracks in systems — and since highly interactive complexity plus tight coupling (the "technology frontier" of *Inviting Disaster*) guarantees that things *will* break, your job is not to eliminate every failure source but to recognize these antipatterns and design the cracks' propagation paths out. Assume the worst, because cracks happen.

## Frameworks Introduced

- **Integration Points** — the number-one killer of systems. Every socket, process, pipe, RPC, or database call can and will hang.
  - When to spot it: any feed in or out of your system — the more integrations, the more risk (one retail replatform needed a dedicated integration PM with a database of feeds; every single synchronous integration point caused at least one outage).
  - How it kills systems: networks fail fast (connection refused, milliseconds) or slow (dropped ACK, listen-queue blocking — connection timeouts are measured in *minutes*; a full listen queue blocks the caller inside the kernel; Java's default socket read blocks forever). A slow response is far worse than no response: blocked threads reduce capacity until, with all threads blocked, the server is effectively down. Failures arrive as protocol violations, slow responses, or outright hangs — never as tidy error responses. Vendor client API libraries are the prime blocking hazard (uncontrollable internal pooling, synchronized callbacks → deadlock minefield).
  - Defenses: beware this necessary evil; prepare for the many forms of failure; know when to peel back abstractions (tcpdump/Wireshark — debug at the packet level, capture in production, analyze offline); remember failures propagate quickly; apply **Circuit Breaker, Timeouts, Decoupling Middleware, Handshaking**. Build a cynical test harness per integration and flip its failure switches under heavy load.
  - Why it matters: cascading failures begin here — "your code isn't defensive enough" is the transmission mechanism.

- **Chain Reactions** — one node's death raises load on its peers, making each survivor more likely to fail the same way.
  - When to spot it: horizontally scaled, load-balanced farms where every node runs the same code — so the same defect (memory leak, race condition) lives in every node. Eight-way farm: one node dies, each survivor goes from 12.5% to 14.3% of total load — only +1.8% of total but ~15% more per-server. Two-node cluster: the survivor's load *doubles*.
  - How it kills systems: crashes accelerate — a search farm with a leaking engine showed 5–6 minutes between first and second crash, 3–4 to the third, and the last two seconds apart. Blocked threads cause it too: one hung app stops answering, the balancer redistributes its traffic onto the rest.
  - Defenses: one server down jeopardizes the rest; hunt for resource leaks (increased traffic makes survivors leak faster); hunt for obscure timing bugs; defend with **Bulkheads** (partitioning splits one chain reaction into slower separate ones) and **Circuit Breaker** on the calling side. Only fixing the underlying defect truly eliminates it.

- **Cascading Failures** — a crack in one layer triggers a crack in a calling layer; the number-one crack accelerator.
  - When to spot it: layered/SOA systems (really a DAG of dependencies). A database failure that the app layer handles badly becomes an app-layer failure.
  - How it kills systems: the failure "jumps the gap" via blocked threads — usually a resource pool (connection pool) drained because none of its calls return — or via an overly aggressive retrying caller ("Hammer Time": upper layer retries transient-looking errors ever harder until it burns 100% CPU calling and logging failures against a dying lower layer).
  - Defenses: stop cracks from jumping the gap; scrutinize resource pools (safe pools always limit how long a thread can wait to check out a resource); defend with **Timeouts** (you always come back from the call) and **Circuit Breaker** (stop calling the troubled point). Preventing cascading failures is the very key to resilience.

- **Users** — every user consumes memory and does weird, random things; some are malicious, and sometimes they gang up on you.
  - When to spot it: traffic growth, session bloat, conversion-rate spikes, scrapers, deep-link floods.
  - How it kills systems: sessions are the Achilles heel of web apps — each session eats memory during its dead time after the last request; low memory turns "recoverable" into JVM-crashing (native malloc failures in Type 2 drivers, loggers that can't even allocate a log event). Expensive-to-serve users (buyers — checkout hits credit card auth, tax, address, inventory, shipping integration points) stress front and back ends; a standard retail conversion rate is 2%, so load-test at 4–10% (but don't capacity-plan for 100% — you'd spend ten times too much on hardware). Unwanted users: a misconfigured proxy replayed one URL from every 30 seconds accelerating to 4–5/sec with no session cookie — each request a new session plus a "last login" write, 100,000 transactions deadlocking on one profile row → site down. Anyone can request deep links without cookies and drop the socket; the app server processes anyway — one broadband desktop can create hundreds of thousands of sessions. Competitive-intelligence scrapers ignore robots.txt and session cookies. Script kiddies and botnet DDoS attack the application layer, saturating your own outbound bandwidth.
  - Defenses: users consume memory — keep sessions minimal, treat the session only as a cache you can purge (SoftReference payloads: GC reclaims softly reachable objects before OutOfMemoryError; code must handle a null payload); users do weird things — test with chaos, not just scripts; malicious users are out there — patchable systems, current frameworks, "no excuse for a successful SQL injection attack in 2007"; users gang up — stress-test deep links and hot URLs; block identified scrapers at the network (expire old blocks) or via terms-of-use lawyers — both are pest control, not permanent fixes.

- **Blocked Threads** — the proximate cause of most failures: the interpreter runs happily while every request thread waits for something that will never happen.
  - When to spot it: "gradual slowdown" and "hung server"; anywhere you check resources out of pools, use caches/registries, or call external systems. The system isn't down — it's just in a funk; only external synthetic-transaction monitoring sees what users see.
  - How it kills systems: four compounding parts — (1) error conditions and exceptions create too many permutations to test, (2) unexpected interactions break previously safe code, (3) timing matters (hang probability rises with concurrency), (4) developers never hit their app with 10,000 concurrent requests. So you cannot test hangs out of a system. Case: a textbook cache-proxy (`RemoteAvailabilityCache`) with expiring entries hung the whole site when the undersized inventory system crashed — one thread blocked inside `create()` forever, every caller blocked on the synchronized `get()`. "No one designed this failure mode in, but no one designed it out either."
  - Defenses: scrutinize resource pools (database deadlocks and bad exception handling lose connections forever); use proven concurrency primitives (`java.util.concurrent`, never your own pool or producer/consumer queue); defend with **Timeouts** — you can't prove no deadlocks exist, but you can ensure none lasts forever (never infinite `wait()`); beware code you cannot see — beat up vendor libraries with a devious test harness, prefer inspectable open source. Distrust synchronized methods on domain objects: they break on multiple servers and serialize request threads; Java even lets a subclass add `synchronized` invisibly (a Liskov Substitution violation you can't see at the call site).

- **Attacks of Self-Denial** — the system, or the extended system including humans, conspires against itself; the self-inflicted flash mob.
  - When to spot it: marketing emails to a "select group" (any offer for 10,000 users attracts millions; deal sites share coupon codes in milliseconds), deep links that bypass the CDN, embedded session IDs in URLs, one rogue server hammering a shared lock manager.
  - How it kills systems: a retailer's Xbox 360 preorder email — exact date/time, deep link accidentally bypassing Akamai — took the site down in sixty seconds. Amazon's 1,000 Xbox 360s at $100 (Nov 2006) sold in five minutes while millions of reloads prevented anything else from selling. "Good marketing can kill you at any time" (Paul Lord). Machine-induced version: a singular lock manager serializing thousands of threads across hundreds of servers on one hot item's write lock.
  - Defenses: keep the lines of communication open (know what marketing is launching; static "landing zone" pages for first click; no mass emails with deep links); protect shared resources (watch for "Fight Club bugs" — front-end load causing exponentially increasing back-end processing; shared-nothing where possible, else decoupling middleware, horizontal scaling of the shared resource, or fallback modes such as optimistic instead of pessimistic locking); expect rapid redistribution of any cool or valuable offer — there is no such thing as limited distribution. If you pre-allocate dedicated servers for the promo, apply **Fail Fast** when they melt so the rest of the site survives.

- **Scaling Effects** — patterns safe at dev/QA scale (one or two servers) break when one side of a many-to-one relationship grows; the square-cube law for software.
  - When to spot it: point-to-point communication among app instances (connections grow O(n²) — fine for two servers, painful at a hundred); "common services" shared by an entire layer.
  - How it kills systems: a database that holds up with two app servers crashes with ten. Exclusive-use shared resources saturate: backlog exceeds the listen queue → failed transactions → (for cache/lock managers) stale data or lost integrity.
  - Defenses: examine production versus QA environments (this defect cannot be tested out — it must be designed out); replace point-to-point with UDP broadcast, multicast, pub/sub messaging, or message queues — "do the simplest thing that will work"; stress-test shared resources heavily and ensure clients keep working when the shared resource slows or locks. Shared-nothing scales nearly linearly; approximate it by reducing fan-in (e.g., paired failover servers instead of central session store).

- **Unbalanced Capacities** — the front end can always overwhelm the back end because their capacities aren't matched; a special case of Scaling Effects.
  - When to spot it: compare server/thread ratios across tiers — the book's example: front end 20 hosts, 75 instances, 3,000 request threads calling a back end with 6 hosts, 6 instances, 450 threads. QA is one-to-one; production may be ten-to-one or worse. Over short periods your hardware capacity is fixed — you can't add servers for a spike.
  - How it kills systems: normal traffic mix keeps the back end alive; one marketing promo (free installation, one day only) multiplies the fraction of scheduling calls 2–10x and floods it. Matching capacities is a misuse of capital (99% idle infrastructure) — so unprotected imbalance is the norm.
  - Defenses: examine server and thread counts ("3,000 threads calling into seventy-five threads is not in the ballpark" — use capacity modeling to get in the ballpark); observe near Scaling Effects and Users (traffic-pattern shifts, Slashdot/Digg funnels); stress both sides of the interface — front end: **Circuit Breaker**; back end: **Handshaking** to throttle callers, **Bulkheads** to reserve capacity for other transaction types. Test the back end at ten times highest-ever demand against its most expensive transaction: slowing down and recovering is fine; crashing, hung threads, empty or nonsense replies mean it will start a cascading failure. Use a Test Harness to mimic a wilting back end and verify the front degrades gracefully.

- **Slow Responses** — generating a slow response is worse than refusing a connection or returning an error: it ties up resources in caller *and* called system.
  - When to spot it: excessive demand with no slack; memory leaks (high CPU that's all garbage collection); network stalls from hand-rolled socket protocols whose `read()` doesn't drain the receive buffer; WAN congestion with chatty protocols.
  - How it kills systems: slow responses propagate upward layer by layer as a gradual cascading failure; on websites they generate *more* traffic as users hammer Reload.
  - Defenses: know that Slow Responses triggers Cascading Failures (upstream systems slow down and break when your latency exceeds their timeouts); consider **Fail Fast** — if the system tracks its own responsiveness (Transparency), refuse work when e.g. the moving average of the last twenty transactions exceeds the 100 ms SLA, either as an in-protocol error or by refusing connections (documented, expected by callers); hunt for memory leaks and resource contention (too-few DB connections → slow responses → worse contention: a self-reinforcing cycle).

- **SLA Inversion** — a system that must meet a high-availability SLA depends on systems of lower availability; commitment by wishful thinking.
  - When to spot it: map every dependency and its SLA — including transport, DNS, SMTP, message queues/brokers, SAN, partners. Project Frammitz: engineered for 99.99% (just over four minutes downtime/month) but depending on partner apps with *no* SLA, partner DNS at 99%, spam-cannon DNS at 98.5%.
  - How it kills systems: built naively, availability is the *joint probability*: P(up) = (1 − P(internal failure)) × P(each dependency up). Five external services at 99.9% each cap you at 99.5%. Strictly, you can do no better than your worst provider — with a no-SLA dependency you cannot offer an SLA at all.
  - Defenses: don't make empty promises; examine every dependency (SLA inversion lurks in network infrastructure); decouple your SLAs — survive when dependencies go down (decoupling middleware, at minimum circuit breakers per dependency), and write SLAs per *feature*: features with no external dependencies get your maximum SLA; features requiring third parties inherit the third party's SLA degraded by your own failure probability. "When calling third parties, service levels only decrease" — the IT Second Law of Thermodynamics.

- **Unbounded Result Sets** — send a query, loop over the whole result set: the caller lets the other system dictate terms. A failure in handshaking.
  - When to spot it: any query-and-loop without an explicit limit; master/detail traversals (customer→orders, orders→order lines, profiles→site visits, audit trails — any association that accumulates unlimited children); dev/test datasets too small to ever show the problem.
  - How it kills systems: five million rows instead of the usual hundred exhausts memory or spins long after the user leaves. Works against databases, distributed objects, web services, even AJAX.
  - Defenses: use realistic, production-sized data volumes in testing; don't rely on the data producers ("the only sensible numbers are zero, one, and lots" — any multi-row query can return too many); put limits into application-level protocols too (WS calls, RMI, DCOM, XML-RPC). The caller should always indicate how much response it will accept — TCP does it with the window field, search APIs with count/offset. ORM tools limit queries but usually not association traversal. Unbounded result sets are a common cause of Slow Responses and can result from violated Steady State.

## Key Concepts
- **Technology frontier**: the zone where highly interactive complexity and tight coupling turn rapidly moving cracks into full-blown failures (from *Inviting Disaster*).
- **Highly interactive complexity**: enough hidden internal linkages that operators' mental models are wrong, so instinctive operator actions inflate minor issues into major incidents (Three Mile Island; Norman's refrigerator dials).
- **Tight coupling**: structure that lets a crack in one component radically raise stress on its neighbors, like one failed catwalk bolt.
- **Listen queue**: the OS backlog of half-open connections; the worst place for a caller to be — blocked in the kernel for minutes.
- **Single point of failure (SPOF)**: any device, node, or cable whose removal fails the larger system.
- **Conversion rate**: percentage of visitors who buy (~2% standard retail) — buyers are the most expensive users to serve.
- **Session dead time**: the window after a user's last request during which the session still occupies memory.
- **Softly reachable**: an object referenced only through SoftReference — guaranteed to be reclaimed before OutOfMemoryError.
- **Script kiddie**: attacker using downloaded tools rather than crafted exploits; dangerous through sheer numbers.
- **Shared-nothing architecture**: servers operate with no coordination or centralized services; capacity scales roughly linearly, at the cost of things like session failover.
- **Fight Club bug**: increased front-end load causing exponentially increasing back-end processing.
- **SLA (service-level agreement)**: contractual, quantitative service obligation with financial penalties for violation.

## Mental Models
- **Think of failures as cracks**: each antipattern creates, accelerates, or multiplies cracks; integration points originate them, cascading failures accelerate them. Design where the crack goes, don't pretend it won't start.
- **Treat every arrow on the architecture diagram as a lie**: the "connection" is an abstraction over packets over electrons; when debugging integration failures, peel the abstraction (packet capture) because failures violate the high-level protocol.
- **Use "slow is worse than dead" when triaging failure modes**: fast failures free the caller to act; slow responses tie up both sides and propagate upward. Prefer refusing work to queueing it forever.
- **Assume the caller sets the terms**: in every API and protocol, the consumer must say how much it will accept (rows, bytes, time). Whenever the remote side dictates volume or duration, you've found a latent antipattern.
- **The system isn't down, it's in a funk**: hung ≠ crashed, but only engineers care; monitor externally with synthetic transactions because a running process proves nothing.

## Anti-patterns
This whole chapter is the antipattern catalog (above). Embedded smaller traps:
- **LIFO connection pools + firewall idle timeouts**: last-in/first-out reuse keeps N−1 connections idle past the firewall's one-hour expiry; the firewall silently drops them and writes block for the full TCP retry cycle (Linux tcp_retries2=15 → ~20 minutes; HP-UX 30; reads can block forever).
- **Rolling your own connection pool**: always harder than you think; proving safe concurrency plus metrics exposure is a tedious grind — use proven libraries.
- **Synchronized methods on domain objects**: breaks data integrity across servers and serializes request threads.
- **Double-checked locking**: just doesn't work in Java; all the fixes don't work either.
- **Retry-on-transient-error without error discrimination**: becomes Hammer Time — the caller pounds a struggling dependency to death.
- **The spider trap (1998)**: randomly generated self-links to "trap" the AltaVista indexer — an elaborate way to DDoS yourself; search engines always have more bandwidth than you; cost >$10,000 in bandwidth charges.
- **Session as Bag of Holding**: whole search result sets stored for pagination; requery per page instead.
- **Naive DoS thresholds**: e.g. 15 connections/minute per source IP — by that definition every AJAX application is a denial-of-service attack.

## Code Examples
Limit rows at the query when handcrafting SQL (no standard syntax):

```sql
-- Microsoft SQL Server
SELECT TOP 15 colspec FROM tablespec
-- Oracle (since 8i)
SELECT colspec FROM tablespec WHERE rownum <= 15
-- MySQL and PostgreSQL
SELECT colspec FROM tablespec LIMIT 15
```

Breaking out of the processing loop after N rows is an incomplete fallback — it protects the app server but wastes database capacity.

## Reference Tables

| Antipattern | Primary defenses (Ch5 patterns) |
|---|---|
| Integration Points | Circuit Breaker, Timeouts, Decoupling Middleware, Handshaking, Test Harness |
| Chain Reactions | Bulkheads (partition), Circuit Breaker (callers), fix the underlying defect |
| Cascading Failures | Timeouts, Circuit Breaker, bounded resource-pool checkout waits |
| Users | Minimal sessions (SoftReference), stress tests on hot/deep URLs, network blocks |
| Blocked Threads | Timeouts everywhere, proven concurrency primitives, vendor-library testing |
| Attacks of Self-Denial | Communication with marketing, static landing zones, Bulkheads, Fail Fast |
| Scaling Effects | Design out point-to-point (multicast/pub-sub/queues), reduce fan-in |
| Unbalanced Capacities | Capacity modeling, Circuit Breaker (front), Handshaking + Bulkheads (back), Test Harness |
| Slow Responses | Fail Fast on self-monitored latency, hunt leaks/contention |
| SLA Inversion | Decouple dependencies, per-feature SLAs, circuit breakers per dependency |
| Unbounded Result Sets | LIMIT in queries and protocols, production-sized test data |

## Worked Example
**The 5 a.m. Problem (Integration Points).** All ~30 app server instances at a site hung within a five-minute window at almost exactly 5 a.m. daily — just as East Coast traffic ramped. Thread dumps: every request thread blocked in low-level socket calls inside the Oracle JDBC (OCI thick) driver. tcpdump showed app servers sending packets to the database with *no replies* — and the database side showed no traffic at all (the dog that didn't bark). Root cause chain: (1) a firewall between tiers expunges connections idle more than one hour from its finite connection table, silently — no reset, no ICMP, packets just dropped; (2) TCP endpoints keep believing in the connection and retransmit (tcp_retries2=15 ≈ 20-minute write blocks on Linux, 30 on HP-UX; reads block forever); (3) the resource pool used LIFO checkout, so overnight (~100 transactions/hour) one connection served everything while the other thirty-nine sat idle past the firewall timeout; (4) at morning ramp-up, threads checked out dead connections and blocked; soon the one good connection was held by a thread blocked elsewhere. Total site hang. Candidate fixes all failed the same way — validity-test queries and age-based discards would themselves block or send packets through the dead path. The actual fix: enable Oracle's **dead connection detection** — the database pings clients periodically; the ping traffic resets the firewall's "last packet" time, keeping connections alive. Lesson chain: abstractions (the "connection") hide middleboxes; slow failures are deadlier than fast ones; know when to open up abstractions.

**Black Monday (Unbounded Result Sets), compact.** 100+ commerce instances randomly spiked to 100% CPU then died of HotSpot memory errors; ops couldn't keep more than 25% of capacity up. The last query before each death hit the database-backed JMS message table — designed for ≤1,000 rows, it held 10M+. Each server did `SELECT ... FOR UPDATE` on *all* rows, locked them, exhausted memory building objects, crashed (native malloc in the Type 2 JDBC driver), rolled back — and the next server stepped off the same cliff. One missing LIMIT clause; a day and a half of manual recovery.

## Key Takeaways
1. Integration points are the number-one killer of systems; every single one will eventually hang, refuse, or lie — wrap each with timeouts, circuit breakers, handshaking, or decoupling middleware.
2. Slow is worse than down: slow failures block threads for minutes-to-forever and tie up both sides; prefer fast failure and Fail Fast when your own latency breaches SLA.
3. Blocked threads are the proximate cause of most failures — hangs can't be tested out (too many permutations, timing, and no one tests at 10,000 concurrent), so use proven primitives, bounded waits, and timeouts on everything.
4. Cracks jump layers: chain reactions (peer-to-peer within a layer) feed cascading failures (layer to layer); bulkheads slow the former, circuit breakers plus timeouts stop the latter — preventing cascades is the key to resilience.
5. Capacity is fixed over short horizons and the front end can always overwhelm the back end; model the thread ratios, then stress both sides at 10x peak on the most expensive transaction — slow-and-recover passes, crash/hang/nonsense fails.
6. Your availability is the joint probability of every dependency's; decouple, degrade gracefully, and write SLAs per feature — service levels only go down.
7. Never let the other side dictate terms: bound every result set, every session's memory, every wait — the only sensible numbers are zero, one, and lots.
8. Attacks of self-denial come from inside the building: know what marketing is launching, forbid deep links in mass emails, and expect any limited offer to be unlimited in practice.

## Connects To
- **Ch2 (The Exception That Grounded an Airline)**: the case study is these antipatterns in action — one blocked thread at an integration point cascading system-wide.
- **Ch3 (Introducing Stability)**: defines the cracks/impulse/strain vocabulary these antipatterns build on.
- **Ch5 (Stability Patterns)**: the direct inverse — Timeouts, Circuit Breaker, Bulkheads, Steady State, Fail Fast, Handshaking, Test Harness, Decoupling Middleware are cited throughout as the remedies.
- **Ch8 (Capacity)**: "transactions too slow = demand exceeds capacity" definition; Resource Pool Contention (9.1) shows the throughput effect of blocked pools.
- **Ch13 (Availability)** and **Ch17 (Transparency)**: crafting non-naive SLAs; self-monitoring that makes Fail Fast on latency possible.
- **Modern practice**: circuit breakers/timeouts now ship in service meshes and resilience libraries (Resilience4j, Envoy); retry budgets and exponential backoff answer Hammer Time; chaos engineering operationalizes "flip the harness switches under load"; autoscaling softens but does not repeal Unbalanced Capacities; TCP keepalive/connection-pool max-lifetime settings are the standard cure for the 5 a.m. problem.
