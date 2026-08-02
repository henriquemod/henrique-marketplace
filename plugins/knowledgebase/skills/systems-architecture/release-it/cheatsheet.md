# Cheatsheet — Production Judgment (Release It!)

## The reflexes

1. **Every out-of-process call gets a timeout** — default socket reads block forever; slow failure is worse than fast failure.
2. **When calling it hurts, stop calling it** — trip the circuit breaker; retrying prevents nothing.
3. **Never let the other side dictate terms** — bound rows (LIMIT: "zero, one, and lots"), time (timeouts), and rate (handshaking) in every query, API, and protocol.
4. **Cracks propagate; design the crackstoppers** — decide what's indispensable and build crumple zones that fail first. Undesigned failure modes emerge anyway.
5. **Release 1.0 is the beginning of life, not the end of the project** — never trade a one-time development expense for a recurring operational expense.
6. **For every accumulation, a recycler** (Steady State) — data purges, log rolls, cache caps; production needs no routine human fiddling.

## Stability decisions

| Situation | Do | Because |
|---|---|---|
| Any blocking API call | Use the timeout-taking form | no-arg `wait()`/reads block forever |
| Operation timed out | Return an answer; queue a delayed retry | immediate retries hit the same problem |
| Integration point flaky | Circuit Breaker driven by timeouts | prevent operations, don't reexecute |
| Critical clients share a service | Bulkheads (pools per client, reserved threads) | one consumer can't starve the rest |
| Required resource missing at transaction start | Fail Fast, before doing work | burning cycles to discard the result is the worst waste |
| Back end must survive unknown callers | Test at 10× peak on the most expensive transaction | slow-and-recover passes; hang/crash fails |
| Dependency can't be made to misbehave in tests | Point a killer test harness at it | integration environments only test in-spec |
| Choosing middleware | MOM if you can accept async | decoupled in space and time → no cascading failure |
| Marketing plans a promotion | Static landing page, no deep links or session IDs in email | good marketing can kill you at any time |

## Diagnostic tells

| If you see | Suspect |
|---|---|
| All threads in `socketRead0()`, no network traffic | firewall silently dropped idle connections (reads block forever) |
| All threads at `getConnection()` | connection leak exhausted the pool |
| Low CPU everywhere + all request threads busy | blocked threads on a no-timeout resource pool |
| Multiple independent apps hang together | their one common dependency |
| Crash intervals accelerating across a farm | chain reaction from a load-related leak/race |
| Sessions ≫ plausible users, accelerating | cookie-ignoring bots creating a session per request |
| Monitoring green while users are down | status-page monitoring skipping the real service path |
| Rising DB I/O or latency at constant load | data-purging debt (eutrophication) coming due |
| Averaged latency "high" during outage | timeouts not averaged in; true latency is infinite |
| Bug escaped QA | topology mismatch (multiplicity, co-location) before config drift |
| Pager "normally" fires nightly | false-positive training destroyed situational awareness |

## Thresholds & numbers Nygard commits to

- Website + SOA "fast enough": **< 250 ms**; Fail Fast when the 20-transaction moving average breaches SLA.
- DB connection setup: **400–500 ms** → always pool; never pool ordinary objects (overhead 20–31% vs 10–23%).
- Session timeout: **avg think time + 1σ** (~10 min retail, 5 media, 20 travel), not the default 30.
- Load test at **2–5× the ~2% conversion rate**; never capacity-plan for 100% buyers.
- Node loss: survivors gain **~15%** load in an 8-way farm; **2×** in a 2-node cluster.
- Five 99.9% dependencies → you cap at **99.5%**; each extra nine ≈ **10× build cost, 2× ops cost**.
- Remote call ≈ **1,000×** local; batch into coarse interfaces.
- GC: untuned ~10% of time → tune to **≤ 2%**, in production, every release.
- Waste math: 250 ms × 1M transactions/day = **69.4 CPU-hours/day** = 4 servers. "Cheap" resources aren't, times a million.
- Nominal metric range: **mean ± 2σ for the same hour of the week**.

## Capacity & availability choices

- Find the **constraint** (where a following variable stops correlating with demand — the knee); improving nonconstraint metrics improves nothing.
- Scale **wide** (shared-nothing, near-linear) unless it won't parallelize (databases: beefy pair + failover).
- Load balancing: DNS round-robin (browsers only — Java caches one IP) → reverse proxy (no origin health checks) → hardware LB (health checks, costs five-to-six digits). Clustering = redundancy, not scalability.
- Price availability, don't vow it: downtime minutes × peak hourly revenue vs. cost of the next nine. SLAs **per feature**, measured by synthetic transactions, with exclusions for dependencies you can't out-promise.

## Deployment & change

- Zero-downtime releases: **Expansion** (nullable columns, bridging triggers, versioned URLs/interfaces, explicit column lists — never `SELECT *`) → **Rollout** (per-version LB pools, orderly drain) → **Cleanup** (drop bridges, add NOT NULL/RI).
- Version every protocol with an overlap window; auto-detect file formats.
- Another system wants your data → **web service behind a virtual IP, never database access** — not even views, not even stored procedures.
- Start-up: accept no work until pools are pre-warmed (a built-in Fail Fast self-test). Shutdown: drain with a timeout.
- Config: plumbing and environment properties in separate files, outside the install dir, under version control; passwords in their own owner-only files.
- Every admin duty scriptable — GUIs don't scale to 30 servers, and unscriptable shutdowns end in `kill -9`.
