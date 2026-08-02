# Chapter 5: Stability Patterns

## Core Idea
Eight healthy patterns — the inverse of Chapter 4's killers — reduce, eliminate, or mitigate the effects of cracks in the system. None will help you pass QA; they buy you a full night's sleep after launch. "Count of patterns applied" is never a quality metric: develop a recovery-oriented mind-set, expect failures, and apply patterns judiciously to limit the damage each failure can do.

## Frameworks Introduced

- **Use Timeouts** — networks are fallible now and forever; never wait indefinitely for an answer that may never come. Hope is not a design method.
  - When to use: every Integration Point call, every blocking resource-pool checkout, every outbound request. Applies to Integration Points, Blocked Threads, and Slow Responses; by preventing blocked threads it averts Cascading Failures.
  - How: (1) Any resource pool that blocks threads must have a checkout timeout so threads eventually unblock whether resources appear or not. (2) Never call `Object.wait()` without a timeout argument; always use the timeout forms of `poll()`, `offer()`, `tryLock()` in `java.util.concurrent`. (3) Vendor client libraries are notoriously devoid of timeouts and often hide the socket — beware. (4) Centralize the recurring checkout-query-map-checkin sequence into a QueryObject/generic Gateway (e.g., Spring's `JdbcTemplate`) so timeout handling lives in one place — which also makes Circuit Breaker easy to bolt on. (5) On timeout, return a result to the caller — failure, success, or "queued for later" — rather than retrying inline. (6) Prefer delayed retries: queue the work and retry later, store-and-forward style, so the whole system recovers when the remote end heals.
  - Trade-offs / failure mode: half your code becomes error handling, but that's the essence of aiming for production instead of QA. Immediate retries are very likely to hit the same problem (data-center failures tend to last a while) and just push your response time past the caller's timeout. For a website on SOA, "fast enough" is anything under about 250 ms — beyond that you lose capacity and customers. Timeouts are only a stopgap for Unbounded Result Sets.

- **Circuit Breaker** — wrap dangerous operations in a component that can circumvent calls when the system is not healthy; the fundamental pattern for protecting against Integration Point problems. Unlike retries, it exists to *prevent* operations, not reexecute them. "Don't do it if it hurts" — when an Integration Point has a difficulty, stop calling it!
  - When to use: guarding Integration Points, Cascading Failures, Unbalanced Capacities, and Slow Responses.
  - How: three states. **Closed**: pass calls through; count failures; on success, reset the count; when the failure count (or frequency — a Leaky Bucket counter works well) exceeds a threshold, trip the breaker. **Open**: all calls fail immediately without attempting the operation — throw a *distinct* exception type so callers can handle "circuit open" differently; after a timeout, attempt reset. **Half-Open**: the next call is allowed through; success resets to Closed, failure re-trips to Open. Optionally track failure types separately (e.g., a lower threshold for remote-system timeouts than for connection-refused).
  - Trade-offs: an open breaker degrades functionality, which is a business decision — involve stakeholders in what happens when the circuit is open (accept an order without confirming inventory? without card verification?). A popped breaker always means a serious problem: log every state change, expose current state for monitoring, chart state-change frequency (a leading indicator of trouble elsewhere), and give operations a way to manually trip or reset. Pairs naturally with Timeouts, which supply the failure signal.

- **Bulkheads** — as on a ship, sealed partitions keep a single hull breach from sinking the whole vessel: partition your system so a failure in one part cannot destroy everything. "Save part of the ship."
  - When to use: whenever critical clients share a service, and especially in SOA where one service is effectively a single point of failure for the enterprise — if your application dying to a Chain Reaction halts the whole company, you'd better put in Bulkheads.
  - How: pick a useful granularity — physical redundancy (independent servers); dedicated server pools per critical client (protect critical clients by giving them their own pool to call: partition shared service Baz into Baz Pool 1 for Foo and Baz Pool 2 for Bar, removing the hidden linkage); CPU binding (a berserk process consumes only its bound CPU instead of all eight); thread-pool partitioning inside one process (reserve request-handling threads for admin use so a hung server still answers shutdown and post-mortem requests). Choose boundaries by cross-referencing business impact of each lost capability against system architecture — align with callers, functionality, or topology.
  - Trade-offs: partitioning costs efficiency — each partition needs its own reserve capacity, and demand projections must be more accurate, whereas a shared pool lets one client's surplus absorb another's spike. Virtualization recovers much of this: virtual servers per client on shared hardware, with capacity shifts as administrative changes (live VM migration in under ten seconds). CPU-bound app servers may test worse in isolation — test for maximum overall throughput, not best individual response time.

- **Steady State** — for every mechanism that accumulates a resource, some other mechanism must recycle that resource. The system should run indefinitely without human intervention, because every human touch on a server is an opportunity for unforced errors ("fiddling," followed by the "ohnosecond").
  - When to use: any accumulation — rows in the database, log files on disk, caches in memory.
  - How: (1) **Data purging** — purge with application logic, not DBA scripts, because only the application knows whether it still works when data vanishes (Hibernate breaks if items go missing from the middle of collections). Purging never makes the first release ("we've got six months after launch" — it always slips), but the fuse is lit at launch; symptoms of growth are steadily rising I/O rates and rising latency at constant load. (2) **Log rotation** — roll the logs by size (`RollingFileAppender` instead of `FileAppender`; `FileHandler` limit/count; `logrotate` for legacy code); don't keep unlimited logs, and don't leave them on production — copy to a staging area for analysis. A full filesystem jeopardizes stability: UNIX reserves the last 5–10% for root, so apps see I/O errors at 90–95% full. For SOX retention, keep logs on a nonproduction server and engage compliance staff early. (3) **Limit caching** — in-memory caching speeds applications up until it slows them down; if the key space is unbounded, enforce a size limit; unless keys are finite and items static, add invalidation (a periodic time-based flush beats LRU nine times out of ten).
  - Trade-offs / why it works: improper caching is the major cause of memory leaks, hence daily restarts, hence admins habitually logged in to production — which invites fiddling. Sludge buildup causes Slow Responses; Steady State prevents both and enforces operational discipline.

- **Fail Fast** — if slow responses are bad and no response is worse, a *slow failure response* is worst of all. If the system can determine in advance that it will fail, fail immediately so the caller's capacity isn't tied up waiting.
  - When to use: incoming requests (the mirror image of Timeouts, which protect outbound calls — two sides of the same coin). Averts Slow Responses and, with Timeouts, impending Cascading Failures; maintains capacity under partial failure.
  - How: check resource availability at the start of a transaction — the software mise en place: verify connections, check the state of circuit breakers around required Integration Points, start the transaction, and refuse immediately if anything critical is unavailable (a load balancer with an empty pool should refuse connections, not queue them). Do basic user input validation even before reserving any resources — don't check out a database connection and populate domain objects just to discover a missing parameter (but keep rich validity checks inside domain objects or an application facade to preserve encapsulation).
  - Trade-offs / failure mode: report *system* failures (resources unavailable) differently from *application* failures (bad parameters, invalid state) — a generic "error" can trip an upstream circuit breaker just because one user typed bad data and hit Reload four times.

- **Handshaking** — signaling between endpoints so the server can protect itself by throttling its own workload; cooperative demand control. Ubiquitous in low-level protocols (RS-232, modem negotiation, TCP's three-phase handshake), almost nonexistent at the application level.
  - When to use: when Unbalanced Capacities lead to Slow Responses — the server that can see it won't meet its SLA needs a way to ask callers to back off. An effective way to stop cracks from jumping layers, as in Cascading Failures.
  - How: HTTP, JRMP, IIOP, and DCOM don't handshake (most clients treat anything but 200/302/403 as fatal, despite 503's defined meaning), so: (1) pair a load balancer with a health-check page — the server signals "busy" (503 works) and the balancer stops routing to it; (2) in SOA, offer a health-check query clients call before the real request; (3) best of all, build handshaking into any custom socket protocol you create, so endpoints can tell each other when they're not ready to accept work.
  - Trade-offs: health checks double connections and requests — and most of a typical web-service call is TCP setup/teardown, so use them only when the added call costs much less than calling and failing. Load-balancer removal is a crude binary on/off control. Circuit Breaker is the client-side stopgap for servers that cannot handshake: instead of asking politely, call and track whether it works.

- **Test Harness** — a separate, *devious* server that emulates the remote end of each integration point so you can test every out-of-spec failure mode integration environments can't produce. Its job is to leave scars on the system under test — to make it cynical. Make your test harness act like a hacker.
  - When to use: verifying "nonfunctional" behavior at every Integration Point, in place of the unitary enterprise-wide integration-test environment (which version-locks the whole company and can verify only what happens when dependencies work *within spec* — but every system eventually operates outside of spec).
  - How: because the harness exists only for testing, it can call low-level network APIs directly and misbehave at every OSI layer: refuse connections; let them sit in the listen queue until the caller times out; SYN/ACK then send no data; send only RESET packets; report a full receive window and never drain; accept a connection and never reply; send one byte every thirty seconds; send HTML where XML is expected; send megabytes where kilobytes are expected; refuse all credentials. Leverage one shared "killer server" for common failures — different ports for different misbehaviors (e.g., 10200 accepts and never replies, 10201 replies with bytes from /dev/random, 10202 connects then drops immediately). Have the harness log requests, since victims often die without a whimper. Design it like an application server with pluggable, subclassable behavior per application protocol.
  - Trade-offs: mock objects can only produce behavior conforming to the defined interface (exceptions at layer boundaries); a harness runs as a separate server and can provoke network, protocol, and application-level errors alike. It supplements — never replaces — unit, acceptance, and FIT tests, which verify functional behavior.

- **Decoupling Middleware** — done well, middleware simultaneously integrates systems (passing data and events) and decouples them (removing specific knowledge of and calls to each other). Since Integration Points are the number-one cause of instability, decoupling there pays most.
  - When to use: at architecture time — this is the one pattern here that can't be retrofitted cheaply. "Decide at the last responsible moment": a nearly irreversible decision that ripples into every part of the system, so make it early rather than late.
  - How: understand the coupling spectrum — same time/same host/same process (in-process method calls) → interprocess (shared memory, pipes) → same time/different host (RPC: DCE RPC, DCOM, RMI, XML-RPC, HTTP) → different time/different host (message-oriented middleware: MQ, pub-sub, SMTP, SMS) → tuple spaces (JavaSpaces, TSpaces, GigaSpaces). Any synchronous request/reply forces the caller to stop and wait — tightly coupled middleware amplifies shocks, and synchronous calls are particularly vicious amplifiers of Cascading Failures. Message-oriented middleware decouples endpoints in both space and time and therefore *cannot* produce a cascading failure. The more fully you decouple servers, layers, and applications, the fewer Integration Point, Cascading Failure, Slow Response, and Blocked Thread problems you'll see — and the more independently adaptable each participant becomes.
  - Trade-offs: synchronous middleware buys logical simplicity (an RPC credit-card authorization gives an immediate proceed/decline answer); asynchronous design is inherently harder — exception queues, late responses, callbacks, and business decisions about acceptable financial risk when an answer never comes. Products are expensive, switching styles (request/reply → tuplespace) changes thinking at every level, and the choice is often made at enterprise level before your project starts. Learn many architectures and choose among them — not every system is a three-tier app with an Oracle database.

## Key Concepts

- **Recovery-oriented mind-set**: expect failures and design to minimize the damage each one does, rather than counting patterns applied.
- **Circuit breaker states**: Closed (normal, counting failures), Open (fail immediately, no attempt), Half-Open (one trial call decides reset or re-trip).
- **Leaky Bucket**: the counter pattern (from *Pattern Languages of Program Design 2*) suited to tracking failure frequency for tripping a breaker.
- **Damage containment**: the bulkhead principle — a single hull penetration must not sink the ship.
- **Fiddling**: handling something idly, ignorantly, or destructively — what admins do when systems demand routine manual care; followed by the "ohnosecond."
- **Sludge**: accumulating resources (database rows, log files, cache entries) that must be recycled at the accumulation rate or the bucket overflows.
- **Mise en place**: gathering every ingredient before starting the request — the Fail Fast resource check at transaction start.
- **Store-and-forward**: queue-and-retry-later semantics (like mail servers) that let the overall system recover when a remote server heals, without losing work.
- **Health check**: an application-level workaround for protocols that can't handshake — a page or query that reports readiness to accept work.
- **Coupling spectrum**: middleware ranged from in-process calls (same time/host/process) through RPC to message-oriented middleware and tuple spaces (different time/different host).

## Mental Models

- **Think of Timeouts and Fail Fast as two sides of the same coin**: Timeouts protect you from someone else's failure on *outbound* requests; Fail Fast reports why you can't serve an *incoming* request. Both attack latency.
- **Think of a fuse as a component designed to fail first**: the circuit breaker's ancestor burns up before the house does — controlled failure of a part to save the whole; and unlike a fuse, a breaker is resettable.
- **Think of every accumulation as the calculus bucket**: filling at one rate, it must drain at the same rate or greater, or it overflows — and when it overflows, servers go down.
- **Use "make the system cynical" when designing tests**: real-world dependencies will be nasty and vicious, so the harness must be too; a system that has only met polite collaborators is untested.

## Anti-patterns

- **No-argument blocking calls** (`Object.wait()`, plain `poll()`/`take()`/`lock()`): you might end up waiting forever; always use the timeout-taking form.
- **Immediate inline retries**: the failure that caused a timeout is probably still there; retrying makes the user wait even longer for their error message and can push you past *their* timeout.
- **Queueing connection requests at a dead load balancer pool** "hoping" a server frees up: violates Fail Fast.
- **Deferring data purging to "six months after launch"**: the fuse is lit at launch; emergency releases eat the six months every time.
- **The reentrant universal exception handler**: one logging handler that logs exceptions raised while logging exceptions consumed eight UltraSPARC III CPUs and all memory when the filesystem filled, then crashed the JVM.
- **Generic error responses**: reporting bad user input the same way as resource exhaustion can trip an upstream circuit breaker over one user hitting Reload.
- **Unbounded, uninvalidated caches**: the major cause of memory leaks, daily restarts, and admins camped on production boxes.

## Reference Tables

Pattern → antipatterns it mitigates (as stated in this chapter):

| Pattern | Mitigates |
|---|---|
| Use Timeouts | Integration Points, Blocked Threads, Slow Responses; averts Cascading Failures; stopgap for Unbounded Result Sets |
| Circuit Breaker | Integration Points, Cascading Failures, Unbalanced Capacities, Slow Responses |
| Bulkheads | Chain Reactions, SOA single-point-of-failure; preserves partial functionality |
| Steady State | Slow Responses (sludge); fiddling-induced outages; memory leaks |
| Fail Fast | Slow Responses; helps avert Cascading Failures; preserves capacity under partial failure |
| Handshaking | Unbalanced Capacities → Slow Responses; stops cracks jumping layers (Cascading Failures) |
| Test Harness | Out-of-spec failures at every Integration Point |
| Decoupling Middleware | Integration Points, Cascading Failures, Slow Responses, Blocked Threads |

## Worked Example

**"Black" — Fail Fast at a studio photography company.** The previous generation of print-rendering software, when any color profile, image, background, or alpha mask was missing, "rendered" a full black image of zero-valued pixels. The black print went through the whole pipeline — wasting paper, chemicals, and time — until quality checkers pulled it and sent it back for diagnosis (usually developers called to the printing facility). Because the order was now late, the remake was expedited to the head of the line, disrupting all other work. The new renderer applied Fail Fast: on job arrival it checked for the presence of every font, image, background, and alpha mask, and preallocated memory so no later allocation could fail; any failure was reported to job control immediately, before wasting minutes of compute time, and broken orders were pulled from the pipeline. Software-induced remake rate dropped to zero. The coda proves both patterns at once: the one resource *not* preallocated was disk space for the final image — Steady State was waived because the customer claimed a "rock-solid purging process" (one guy occasionally deleting files). A little less than a year after launch the drives filled, and the single place Fail Fast had been broken was the single place the renderer burned minutes of rendering before throwing an IOException into a log.

## Key Takeaways

1. Networks are fallible now and forever: put a timeout on every outbound call and every blocking resource checkout, and prefer queued delayed retries over immediate ones.
2. Wrap every dangerous operation in a Circuit Breaker driven by your Timeouts; when an integration point hurts, stop calling it — and make every state change visible to operations, with manual trip/reset controls.
3. Partition capacity — servers, VMs, CPUs, thread pools — so one failure can't take everything; accept the reserve-capacity cost consciously, or use virtualization to soften it.
4. For every mechanism that accumulates a resource, build the mechanism that recycles it: purge data with application logic, roll logs by size off-box, and cap and invalidate every cache.
5. Fail fast on incoming work: validate cheap things first, gather your mise en place, refuse immediately when required resources or breakers are unavailable — and report system failures differently from bad input.
6. Build handshaking (or at least health checks) so servers can throttle their own workload instead of being victims of demand.
7. Test with a harness as vicious as production — one killer server, one misbehavior per port — because integration environments only exercise in-spec behavior, and every system eventually runs out of spec.
8. Decoupling Middleware is the one nearly irreversible decision here: message-oriented middleware cannot produce a cascading failure, but asynchronous design is inherently harder — decide early, with eyes open.

## Connects To

- **Ch2 (The Exception That Grounded an Airline)**: Bulkheads would have kept airport check-in running even when channel-partner fare lookups died.
- **Ch4 (Stability Antipatterns)**: each pattern here is the named countermeasure to Ch4's killers — see the Reference Table.
- **Ch6 (Stability Summary)**: the judgment layer — identify threats, apply the matching pattern.
- **Ch10 (Capacity Patterns, Use Caching Carefully)**: expands Steady State's in-memory caching rules.
- **Ch17 (Transparency)**: where circuit-breaker state exposure, logging, and trending live.
- **Modern practice**: these patterns are now library primitives — Hystrix/Resilience4j/Polly (circuit breakers, bulkheads, timeouts), Kubernetes liveness/readiness probes (health checks/handshaking), chaos engineering and Toxiproxy (test harness), and message brokers/queues (decoupling middleware).
