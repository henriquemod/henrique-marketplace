# Patterns & Antipatterns — Release It!

## Stability patterns (Ch 5)

**Use Timeouts** — every outbound call and blocking checkout gets a timeout; never no-arg `wait()`. Centralize checkout-query-map-checkin into a QueryObject/Gateway; on timeout return an answer and queue a delayed retry, never an immediate one. Half the code becomes error handling — that is aiming for production.
**Circuit Breaker** — wrap dangerous operations: Closed (count failures, Leaky Bucket) → Open (fail immediately, distinct exception) → Half-Open (one trial call resets or re-trips). Decide open-circuit business behavior with stakeholders; log/expose/trend every state change; give ops manual trip/reset. Exists to prevent operations, not retry them.
**Bulkheads** — partition capacity (server pools per critical client, VMs, CPU binding, reserved thread pools) so one failure can't take everything. Costs reserve capacity per partition; pick granularity by business impact.
**Steady State** — for every mechanism that accumulates a resource, another must recycle it: purge data with application logic, roll logs by size off the production box, cap and invalidate every cache (periodic flush beats LRU nine times out of ten). The goal: no routine human touches on production.
**Fail Fast** — the inbound mirror of Timeouts: validate cheap input first, verify resources and breaker states at transaction start (mise en place), refuse immediately if anything critical is missing. Report system failures differently from bad user input so upstream breakers don't trip.
**Handshaking** — let the server throttle its own workload: load balancer + health-check page returning 503, health-check query before real SOA calls, handshaking built into custom protocols. HTTP/RMI don't handshake natively; Circuit Breaker is the client-side stopgap.
**Test Harness** — a devious server that misbehaves at every OSI layer (refuses connections, never replies, one byte per thirty seconds, HTML instead of XML, megabytes instead of kilobytes). Integration environments only test in-spec behavior; mocks only misbehave within the defined interface.
**Decoupling Middleware** — move down the coupling spectrum from synchronous RPC toward message-oriented middleware: MOM decouples in space and time, so it cannot produce a cascading failure. Nearly irreversible — decide early. Async is genuinely harder (exception queues, late responses).

## Stability antipatterns (Ch 4)

**Integration Points** — the number-one killer. Every socket/RPC/DB call will hang, fail slowly, or violate its protocol. Defend with Timeouts, Circuit Breaker, Decoupling Middleware, Handshaking; debug with packet capture; test with a cynical harness.
**Chain Reactions** — homogeneous farms with a common defect (leak, race): each death raises survivors' load (~15% in an 8-way farm; doubles in a 2-node cluster). Bulkheads slow it; only fixing the defect stops it.
**Cascading Failures** — cracks jump layers via unprotected calls and exhausted pools. Bounded pool waits + Timeouts + Circuit Breaker; preventing cascades is the key to resilience.
**Users** — sessions are the app server's Achilles heel: bots and scrapers create sessions without users; buyers are the most expensive users; test at 2–5× the ~2% conversion rate. Keep sessions minimal (SoftReference caches of persistent state).
**Blocked Threads** — the proximate cause of most failures. Use proven concurrency primitives, timeout every wait, distrust `synchronized` domain methods, harness-test vendor libraries. Hangs are designed out, not tested out.
**Attacks of Self-Denial** — marketing kills you: deep links, session-creating landing pages, mass emails. Demand static landing pages, no session IDs in mail, dedicated promo infrastructure; there is no such thing as limited distribution.
**Scaling Effects** — point-to-point patterns are O(n²); safe in QA's 2-server topology, fatal in production's 20. Replace with broadcast/pub-sub/queues; stress-test shared services at production fan-in.
**Unbalanced Capacities** — 3,000 front-end threads calling 450 back-end threads: the front end can always overwhelm the back end. Circuit Breaker in front, Handshaking + Bulkheads behind, test at 10× peak on the most expensive transaction.
**Slow Responses** — worse than refusal: they hold resources on both sides while users hit Reload. Self-monitor latency, Fail Fast when the moving average breaches SLA.
**SLA Inversion** — availability is the joint probability of every dependency: five 99.9% dependencies cap you at 99.5%. Decouple, degrade gracefully, write SLAs per feature.
**Unbounded Result Sets** — query-and-loop with no LIMIT lets the other system dictate terms. Bound every query and protocol; the only sensible numbers are zero, one, and lots; test on production-sized data.

## Capacity patterns (Ch 10)

**Pool Connections** — connection setup costs 400–500 ms; pool with checkout timeouts, size to the request-thread pool, monitor wait times and high-water marks.
**Use Caching Carefully** — cache only when generate-once + lookup beats generate-every-time: capped memory, monitored hit rates, SoftReferences, rate-limited invalidation. A low-hit-rate cache is worse than none.
**Precompute Content** — content served a million times a day and changed weekly gets rendered at change time, with punch outs for the personalized bytes.
**Tune the Garbage Collector** — measure in production (untuned apps spend ~10% in GC; target ≤2%); retune every release. Never pool ordinary objects — pooling overhead exceeds disposable-object cost on modern JVMs.

## Capacity antipatterns (Ch 9)

**Resource Pool Contention** — threads > pooled resources; bound the wait, instrument the pool, handle exhaustion in code.
**Excessive JSP Fragments / Wasted Space in HTML / AJAX Overkill / Cookie Monsters** — per-request waste through the multiplier: code-as-content bloat, whitespace and layout tables, background requests cutting think time from 5–10 s to 1–3 s, whole objects in cookies resent every request. Trim the page, debounce the client, keep cookies to identifiers, never trust returned data.
**Overstaying Sessions** — set timeout to average think time + one standard deviation (~10 min retail); better, make the session a discardable cache keyed to persistent state.
**The Reload Button** — slow responses breed duplicate requests; be fast, make transactions idempotent, never serialize on source IP.
**Handcrafted SQL** — ORM SQL is predictable and tunable; hand SQL passes the DBA laugh test and production-sized data or doesn't ship.
**Database Eutrophication** — index every ORM-association target, partition high-churn tables, archive and purge rigorously, keep reporting off the OLTP schema.
**Integration Point Latency** — remote calls cost ≥1,000× local; coarse-grained interfaces (Summary Objects), minimize round-trips — a 1+N tree took 20 transatlantic minutes, subsecond after one batched call.

## General design (Ch 11–14)

**Multihomed Servers** — bind sockets to explicit configured interfaces; the API default binds to every network including admin and backup.
**Virtual IPs** — clients connect only to the service address; code for mid-conversation failover (distinct error handling, bounded retry).
**Least Privilege + Configured Passwords** — per-app OS user, never root; passwords in owner-only files outside the install tree; disable core dumps.
**Load balancing ladder** — DNS round-robin (free, health-blind, defeated by Java IP caching) → reverse proxy (cheap, caches static, no origin health checks) → hardware load balancer (health checks, L4–L7, DR handoff, five-to-six-digit price). Clustering gives redundancy, not scalability.
**Match QA topology to production** — separation, multiplicity (zero/one/many), same network gear, firewalls from day one; topology mismatch, not config drift, is the usual escaped-bug cause.
**Clean start-up/shutdown** — accept no work until start-up completes (pre-warmed pool as Fail Fast self-test); drain in-flight work with a timeout. Admin functions scriptable, CLI first.

## Operations (Ch 16–18)

**Recovery-Oriented Computing** — damage containment, automatic fault detection, component-level restart: bouncing one component takes minutes; restarting the world takes hours.
**Four Perspectives of Transparency** — historical trending (OpsDB), future projection (yesterday's-weather correlations, re-validated each release), present status (red/yellow/green with exact definitions, missing-expected-event alarms), instantaneous behavior (thread dumps, JMX). Monitoring is an exoskeleton: expose everything, keep policy outside the app.
**Operations Database** — Feature/Node/Observation model + Expectations derived from your own history; unifies business and system metrics; apply Steady State to its data.
**Message codes** — externalized log strings with catalog keys, so ops and dev talk about "OPS-2114," not paraphrases; ERROR only for operator-actionable conditions.
**Zero-Downtime Deployment** — Expansion (versioned URLs/interfaces, nullable columns, bridging triggers, explicit column lists) → Rollout (bake servers, per-version LB pools) → Cleanup (drop bridges, add constraints). Releases as routine as a haircut.
**Protocol Versioning** — overlap window where endpoints speak N and N+1; version in a frozen-simple handshake; without it the fastest team moves at the slowest partner's pace.
**No Integration Databases** — "don't do it — not even with views, not even with stored procedures." Wrap a redundant web service behind a virtual IP; bulk needs get snapshots/ETL under quota.
**Loose Clustering** — depend on service names, never instances; no unique roles, no start-up ordering, no O(n²) peer knowledge.
