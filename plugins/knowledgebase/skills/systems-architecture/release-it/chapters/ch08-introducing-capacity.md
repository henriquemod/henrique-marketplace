# Chapter 8: Introducing Capacity

## Core Idea
Capacity is the maximum throughput a system can sustain, for a given workload, while keeping response time acceptable for each individual transaction — and in every system exactly one constraint determines it. The glib myths that CPU, storage, and bandwidth are "cheap" collapse the moment you apply the multiplier effects that dominate real costs.

## Frameworks Introduced

- **Precise Capacity Vocabulary** — marketers use these words loosely; architecture requires precision.
  - **Performance**: how fast the system processes a single transaction (measurable in isolation or under load). Customers don't actually care about it; they care about throughput or capacity — while end users care *only* about the performance of their own transactions: when response time exceeds their expectation, the system is down as far as they know.
  - **Throughput**: transactions processed per time span; affected by performance but not linearly.
  - **Scalability**: either the shape of throughput under varying load (requests/sec vs. response time graph) or the modes of adding capacity — Nygard uses the latter sense.
  - **Capacity**: maximum sustainable throughput, for a given workload, at acceptable per-transaction response time. There is no single fixed capacity number: change the workload (holiday interest shifts) and capacity changes dramatically. "Acceptable" is a judgment — over two seconds and ecommerce customers walk away; a financial exchange gets milliseconds; a travel system might get 500 ms for an availability search but 30 seconds to confirm a reservation.

- **The Constraint (Theory of Constraints, per Goldratt's *The Goal*)** — exactly one limiting factor hits its ceiling first and determines system capacity; everything else then queues work or drops it on the floor.
  - When to use: any capacity projection or improvement effort.
  - How:
    1. Reject linear projection ("10,000 users at 50% CPU means 20,000 users total, right?") — capacity effects are nonlinear.
    2. Any nonconstraint metric is useless for projecting or increasing capacity — if smoke is trickling out of the database, web-server CPU tells you nothing.
    3. Find the constraint via correlation: the constraining variable correlates strongly (coefficient 0.8–1.0) with driving variables until its limit, then the correlation breaks down — demand keeps rising while service falls off. That breakdown is the well-known **knee** in load-test charts.
    4. Once identified, elevate the constraint: increase the resource or decrease usage of it. Improvements to the constraint are reliably predictable — until something else becomes the constraint.
  - Why it works: with only one binding limit at a time, effort anywhere else is wasted; e.g., an Oracle server with 50 MTS processes makes request #51 wait no matter how idle the app and web tiers are; if app-server RAM is the constraint, new sessions cause paging while the database "gets to kick back and relax."

- **Driving and Following Variables (systems thinking, per Senge's *The Fifth Discipline*)** — no single formula yields a capacity number; model the web of interrelations.
  - How: driving variables are outside your control (page requests/sec, user demand, clock, calendar); following variables move in response and include every directly measurable performance statistic (CPU, free memory, I/O rates, page swapping, bandwidth). Decompose layer by layer: a following variable in one relationship is a driving variable in the next — database I/O drives app-server response time, which drives web-server memory usage. One following variable may correlate with several drivers. The constraint is a limit in one of the following variables.

- **Horizontal vs. Vertical Scaling** — "getting wide" vs. "getting big."
  - Horizontal: add servers behind a load balancer/virtual IP. Shared-nothing architectures (each server knows nothing of the others) give nearly linear growth; clusters scale horizontally too but sub-linearly due to management overhead. Web servers are perfectly horizontally scalable.
  - Vertical: add CPUs/RAM to existing chassis; once maxed out, it's a **forklift upgrade**. Databases usually scale this way — clustering three or more redundant DB servers gets unwieldy; run a beefy pair with failover.
  - Trade-off: vertical has higher initial cost (big chassis are the expensive end of the product line); horizontal lets you spend infrastructure dollars incrementally and exploit the time value of money.

## Key Concepts

- **Performance**: speed of a single transaction.
- **Throughput**: transactions per time span, always limited by a bottleneck — optimizing any nonbottleneck part will not increase it.
- **Capacity**: max sustainable throughput at acceptable response time, per workload.
- **Constraint**: the one limiting factor that determines capacity at any moment.
- **Knee**: the flattening in a load chart where correlation between demand and service breaks — a constraint has already been reached.
- **Driving variable**: externally imposed input (demand, clock, calendar) causally correlated to following variables.
- **Following variable**: any measurable statistic that responds to drivers; can itself drive the next layer.
- **Forklift upgrade**: replacing a server's entire chassis to grow vertically.
- **Managed storage**: drives plus interconnects, allocation, redundancy, and backups — a service, not a device; charged back at up to $7/GB against under $1/GB raw.

## Mental Models

- **Think of capacity as revenue**: capacity is fundamentally a measure of how much revenue the system can generate in a period of time — bad design choices that reduce capacity directly cut top-line revenue and force capital and operational spending to compensate.
- **Always look for the multiplier effects** — they dominate costs. One wasted unit rarely stays one unit: it multiplies across servers, mirrors, backups, page views, and network hops.
- **Use "slow is worse than down" across layers**: when one layer exceeds capacity it degrades, and slow response in one layer triggers cascading failure in another — which is why capacity problems become stability problems (as in the Ch7 launch).
- **Treat the wasteful cycle as the user's wait**: CPU cycles are clock time, and clock time is latency; every wasted cycle makes a user wait.

## Anti-patterns (Capacity Myths)

- **"CPU is cheap"**: chips are cheap; cycles are not. 250 ms of extra processing per transaction × 1M transactions/day = 69.4 hours of compute time daily; at an 80% load factor that's **four additional servers**. Thread pools make it nonlinear: the longer a request thread is checked out, the higher the probability incoming requests queue. App latency also holds web-server resources hostage (two sockets, request-state memory, partial response buffers) — app-server CPU usage directly drives web-server memory usage. And marginal CPU cost is stepped: the "breaking" CPU that forces a new chassis costs ~1.2× on entry-level Sun v440s, while a Sun Fire 6900 chassis runs over $200,000 and a minimal Sun E25K chassis over $1M — "a million dollars will pay for a lot of profiling and optimization." Be sure you need that 73rd CPU.
- **"Storage is cheap"**: a dollar per megabyte a decade prior, under fifty cents per gigabyte by 2007 ($147 for 500 GB SATA) — but storage is a *service*: OS + apps + config + logs + temp space on **every** server (20 servers = 20 GB, not 1 GB); RAID 1 boot volumes double disks (100% overhead), RAID 5 adds 20%; so 1 GB mirrored across twenty servers looks like 40 GB; one extra gigabyte can blow the backup window and force more parallel tape drives. Local: under $1/GB. Enterprise chargeback: up to $7/GB.
- **"Bandwidth is cheap"**: an OC3 ran $7,500–$12,000/month; a load-balanced pair from different carriers gives a theoretical 310 Mbps for $15,000–$24,000/month. Burstable connections bill overage per megabit-minute (like kilowatt-hours) — cheaper until your daily peak routinely exceeds committed bandwidth ("If you get Slashdotted, hang on to your wallet"). Broadband users make it worse: TCP pulls as fast as the client can receive, so one 6 Mbps cable user consumes the bandwidth of ~13 dial-up users (44 Kbps line, ~38–39 Kbps after PPP overhead); corporate users land about the same as home broadband. Multiplier: just 1,024 junk bytes per page × 1M pages/day ≈ 1 GB of unnecessary transfer daily — and most pages carry far more junk than that.
- **Linear projection**: extrapolating capacity from a nonconstraint metric (CPU at 50% → double the users) is the capacity equivalent of testing witches by flotation.

## Reference Tables

| Term | Definition | Key property |
|---|---|---|
| Performance | Speed of one transaction | Users judge the system by it |
| Throughput | Transactions per time span | Limited by the single constraint |
| Scalability | How capacity is added (or throughput vs. load curve) | Horizontal ("wide") vs. vertical ("big") |
| Capacity | Max sustainable throughput at acceptable response time | Workload-dependent; no fixed number |

## Worked Example

**The 250-millisecond tax.** An application spends an extra 250 ms of processing per transaction. At one million transactions a day that's 250,000 seconds = 69.4 hours of compute time every day. At 80% server load factor, the waste alone demands four extra servers — before counting the thread-pool queueing effect, the web-server memory held during each slow response, or the chassis step-cost if those servers cross a CPU-count threshold. The same author watched a system improve over eighteen months to handle **four times the demand on two-thirds of the original hardware**, entirely from software design changes: elevating constraints beats buying iron.

## Key Takeaways

1. Define terms precisely: performance (one transaction's speed), throughput (volume per time), capacity (max sustainable throughput at acceptable response time, per workload).
2. Exactly one constraint sets capacity; find it via the correlation breakdown at the knee, then elevate it — improving nonconstraint metrics improves nothing.
3. Always look for multiplier effects; they dominate cost in CPU, storage, and bandwidth alike.
4. Understand cross-layer effects: one layer's following variable is the next layer's driver, and slowdowns cascade into stability failures.
5. Try to do the most work when nobody is waiting for it.
6. Place safety limits on everything — timeouts, maximum memory consumption, maximum connections — and protect request-handling threads.
7. Monitor capacity continuously: every release, traffic shift, and marketing campaign can change which force dominates.

## Connects To

- **Ch7 (Trampled by Your Own Customers)**: the capacity problem that became a stability problem; the 4×-load-on-fewer-servers ending proves software-driven capacity gains.
- **Ch9 (Capacity Antipatterns)**: the specific design choices that squander cycles, bytes, and memory this chapter priced out.
- **Ch4 (Stability Antipatterns)**: slow response is worse than no response — capacity exhaustion triggers cascading failures.
- **Theory of Constraints (Goldratt) and systems thinking (Senge)**: the book's explicit foundations for capacity reasoning.
- **Modern practice**: cloud autoscaling changes the pricing but not the math — per-request waste still multiplies into real invoices (now itemized monthly), and shared-nothing horizontal scaling is now the default architecture assumption.
