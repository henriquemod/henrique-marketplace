---
name: release-it
description: "Knowledge base from \"Release It! Design and Deploy Production-Ready Software\" by Michael T. Nygard. Use when applying Nygard's stability patterns (Circuit Breaker, Bulkheads, Timeouts, Fail Fast, Steady State), diagnosing production outages, capacity planning, availability/SLA design, transparency/monitoring, or zero-downtime deployment; studying the book; or referencing its concepts."
disable-model-invocation: true
---

<!-- argument-hint: [topic, pattern name, or chapter number] -->

# Release It! — Design and Deploy Production-Ready Software
**Author**: Michael T. Nygard | **Pages**: ~350 | **Chapters**: 18 (4 parts: Stability, Capacity, General Design Issues, Operations) | **Generated**: 2026-08-02

## How to Use This Skill

- **Without arguments** — load core frameworks for reference
- **With a topic** — ask about `circuit breaker`, `capacity`, `sessions`, or another indexed topic; I find and read the relevant chapter
- **With chapter** — ask for `ch04`; I load that specific chapter
- **Browse** — ask "what chapters do you have?" to see the full index

When you ask about a topic not covered in Core Frameworks below, I will read the relevant chapter file before answering.

---

## Core Frameworks & Mental Models

**Design for production, not for QA.** Most software is designed to pass testing, not to survive years of operation — the analog of pre-"design for manufacturability" products with unreachable screws. Release 1.0 is the beginning of the system's life, not the end of the project, and architecture decisions are financial decisions: never trade a one-time development expense for a recurring operational expense (downtime runs $100,000+/hour for tier-1 retailers; $5,000 of release automation returned 4,000% ROI). Feature complete ≠ production ready.

**Cracks propagate — design the crackstoppers.** Every outage is a chain of small events moving through tightly coupled layers, and the events are not independent: each failure raises the probability of the next. Bugs cannot be eliminated, so they must be survived — accept failure's inevitability, decide which features are indispensable, and build crumple zones that fail first and keep cracks away from them. If you don't design your failure modes, you get whatever unpredictable ones emerge: an unhandled `SQLException` grounded an airline because no layer stopped the crack. Write **cynical software** that expects bad things, doesn't trust itself, and puts up internal barriers even between its own components.

**The eleven stability antipatterns.** Integration Points (the number-one killer — every socket, RPC, and DB call will eventually hang), Chain Reactions, Cascading Failures (the number-one accelerator), Users, Blocked Threads (the proximate cause of most failures), Attacks of Self-Denial, Scaling Effects, Unbalanced Capacities, Slow Responses, SLA Inversion, and Unbounded Result Sets. They compound: blocked threads at an unprotected integration point plus unbalanced capacities turn one slow dependency into a total outage "no one designed in, but no one designed out either."

**Slow is worse than dead.** A fast failure lets the caller move on; a slow one blocks threads for minutes to forever (default socket reads never time out; firewall-dropped connections block writes 20–30 minutes), draining pools and cascading upward while users hammer Reload. Timeout every out-of-process call and every wait; Fail Fast when your own monitored latency breaches SLA. You can't prove code deadlock-free, but you can guarantee no deadlock lasts forever.

**Circuit Breaker.** Wrap dangerous operations in three states — Closed (pass through, count failures), Open (fail immediately with a distinct exception), Half-Open (one trial call resets or re-trips). Drive it with timeouts, decide open-circuit business behavior with stakeholders, and treat every state change as an operations event: logged, trended, manually trippable. It exists to *prevent* operations, not retry them — when calling it hurts, stop calling it. Pair with **Bulkheads** (partition capacity so one failure can't sink everything) and **Steady State** (for every accumulation — data, logs, cache — a recycling mechanism, so production needs no human fiddling).

**Never let the other side dictate terms.** In every query, API, and protocol, the caller states what it will accept: rows (LIMIT — "the only sensible numbers are zero, one, and lots"), time (timeouts), and rate (handshaking). Your availability is the joint probability of your dependencies' — five 99.9% dependencies cap you at 99.5% — so decouple, degrade gracefully, and write SLAs per feature, never for "the system."

**The constraint rules capacity.** Capacity is maximum sustainable throughput at acceptable response time, and exactly one constraint determines it — find it where a following variable stops correlating with demand (the knee in the load chart); improving anything else improves nothing. The **multiplier effect** is the real price tag: 250 ms of waste × 1M transactions/day = 69.4 CPU-hours = four servers; "CPU/storage/bandwidth are cheap" dies at production volume. Hunt multipliers: pool connections (setup costs 400–500 ms), cache only when the bet pays (capped, hit-rate-monitored), precompute content served a million times per change, keep sessions small and short (think time + 1σ, not 30 minutes).

**Test for the world, not the happy path.** A site that survived three months of load testing died in 30 minutes because scripts obeyed the rules and real traffic — cookie-ignoring bots creating 10 sessions/second, scrapers, Reload-hammering users — did not. Sessions are the application server's Achilles heel. Script the abusers, test at 2–5× the ~2% conversion rate, and use a devious **Test Harness** that misbehaves at every OSI layer, because integration environments only test in-spec failures.

**Transparency has four perspectives.** Historical trending (an Operations Database unifying business and system metrics), future projection ("yesterday's weather" correlations, re-validated every release), present status (red/yellow/green with exact definitions — including *missing expected events* like batch jobs that didn't run), and instantaneous behavior (thread dumps, monitoring). Different constituencies need different perspectives; expose every metric but keep thresholds and alerting policy outside the app — monitoring is an exoskeleton. Close the loop with a human observation rhythm (OODA), or transparency is expensive false security.

**Releases shouldn't hurt.** Zero-downtime deployment phases every change: **Expansion** (versioned asset URLs and interfaces, nullable-for-now columns, bridging triggers, explicit column lists — never `SELECT *`) → **Rollout** (per-version load-balancer pools, orderly drains) → **Cleanup** (drop bridges, add constraints). High release cost rationally blocks improvement, so drive it toward zero. And adaptation's hardest rule: **integration databases — don't do it**, not even with views; wrap a web service behind a virtual IP instead.

---

## Chapter Index

| # | Title | Key Frameworks |
|---|-------|----------------|
| [ch01](chapters/ch01-introduction.md) | Introduction | design for production, architecture as financial decision |
| [ch02](chapters/ch02-exception-grounded-airline.md) | The Exception That Grounded an Airline (case) | thread dumps, restore service first, post-mortem method |
| [ch03](chapters/ch03-introducing-stability.md) | Introducing Stability | cracks, impulse/stress/strain, cynical software, longevity testing |
| [ch04](chapters/ch04-stability-antipatterns.md) | Stability Antipatterns | all 11 antipatterns, from Integration Points to Unbounded Result Sets |
| [ch05](chapters/ch05-stability-patterns.md) | Stability Patterns | Timeouts, Circuit Breaker, Bulkheads, Steady State, Fail Fast, Handshaking, Test Harness, Decoupling Middleware |
| [ch06](chapters/ch06-stability-summary.md) | Stability Summary | antipattern → pattern mapping |
| [ch07](chapters/ch07-trampled-by-your-own-customers.md) | Trampled by Your Own Customers (case) | sessions vs. users, bots, load-test gaps |
| [ch08](chapters/ch08-introducing-capacity.md) | Introducing Capacity | constraint, driving/following variables, scaling, capacity myths |
| [ch09](chapters/ch09-capacity-antipatterns.md) | Capacity Antipatterns | pool contention, session bloat, chatty clients & integrations |
| [ch10](chapters/ch10-capacity-patterns.md) | Capacity Patterns | Pool Connections, Use Caching Carefully, Precompute Content, Tune GC |
| [ch11](chapters/ch11-networking.md) | Networking | multihomed servers, virtual IPs |
| [ch12](chapters/ch12-security.md) | Security | least privilege, configured passwords |
| [ch13](chapters/ch13-availability.md) | Availability | cost of nines, load balancing, clustering |
| [ch14](chapters/ch14-administration.md) | Administration | QA-vs-prod topology, config design, scriptable admin |
| [ch15](chapters/ch15-design-summary.md) | Design Summary | Part III recap |
| [ch16](chapters/ch16-phenomenal-cosmic-powers.md) | Phenomenal Cosmic Powers, Itty-Bitty Living Space (case) | recovery-oriented computing, component-level restart |
| [ch17](chapters/ch17-transparency.md) | Transparency | four perspectives, logging, monitoring, OpsDB, OODA |
| [ch18](chapters/ch18-adaptation.md) | Adaptation | adaptable design, protocol versioning, zero-downtime releases |

## Topic Index

- **AJAX / chatty clients** → ch09
- **Attacks of Self-Denial (promotions, marketing)** → ch04
- **Availability requirements / cost of nines** → ch13
- **Blocked threads / hung servers** → ch04, ch16
- **Bots, scrapers, spiders** → ch07
- **Bulkheads** → ch05
- **Caching (limits, invalidation)** → ch05, ch10
- **Capacity definitions & constraints** → ch08
- **Cascading failures** → ch04
- **Chain reactions** → ch04
- **Circuit Breaker** → ch05
- **Clustering** → ch11, ch13
- **Configuration files / secrets** → ch07, ch12, ch14
- **Connection pooling & sizing** → ch09, ch10
- **Cookies / client-held state** → ch09
- **Cracks / failure modes / crackstoppers** → ch03
- **Dashboards (red/yellow/green)** → ch17
- **Database eutrophication (indexing, purging, partitioning)** → ch09
- **Decoupling middleware / MOM** → ch05
- **Deployment, zero-downtime (expansion/rollout/cleanup)** → ch18
- **Downtime economics** → ch01, ch13
- **Fail Fast** → ch05
- **Firewall idle-connection drops** → ch04
- **Garbage collection tuning** → ch10
- **Handshaking / health checks** → ch05
- **Incident response / post-mortems** → ch02, ch16
- **Integration databases (avoid)** → ch18
- **Integration points / socket failure modes** → ch04
- **Integration point latency / N+1** → ch09
- **Load balancing (DNS RR, reverse proxy, hardware)** → ch13
- **Load testing methodology** → ch07
- **Logging practices / message codes** → ch17
- **Longevity testing** → ch03
- **Monitoring systems / SNMP / JMX** → ch17
- **Multihomed servers / interface binding** → ch11
- **Multiplier effects / capacity cost math** → ch08, ch09, ch10
- **Operations database (OpsDB)** → ch17
- **Precomputed content** → ch10
- **Protocol versioning** → ch18
- **QA vs. production topology** → ch14
- **Recovery-oriented computing / component restart** → ch16
- **Reload button / idempotency** → ch09
- **Retry storms** → ch04
- **Scaling (horizontal vs. vertical, shared-nothing)** → ch04, ch08
- **Security (least privilege, passwords)** → ch12
- **Sessions (memory, timeouts, vs. users)** → ch04, ch07, ch09
- **SLAs / SLA Inversion** → ch04, ch13
- **Slow responses** → ch04
- **SQL (handcrafted, unbounded, LIMIT)** → ch04, ch09
- **Start-up / shutdown / admin interfaces** → ch14
- **Steady State (purging, log rotation)** → ch05
- **Synthetic transactions** → ch13
- **Test Harness (killer server)** → ch05
- **Thread dumps** → ch02, ch16
- **Timeouts** → ch04, ch05
- **Transparency (four perspectives)** → ch17
- **Unbalanced capacities** → ch04
- **Virtual IPs / failover** → ch11

## Supporting Files

- [glossary.md](glossary.md) — all key terms with definitions
- [patterns.md](patterns.md) — all patterns and antipatterns with when/how/trade-offs
- [cheatsheet.md](cheatsheet.md) — decision rules, diagnostic tells, thresholds

## Scope & Limits

This skill covers the book content only (1st edition, 2007 — examples are JVM/Java EE era; the principles transfer, and modern equivalents include service meshes, container orchestration, and observability stacks). For hands-on implementation in your codebase, combine with project-specific tools. For topics beyond this book, check related skills or ask the agent directly.
