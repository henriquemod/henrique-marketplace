# Chapter 1: Reliable, Scalable, and Maintainable Applications

## Core Idea
Data-intensive applications are built from standard building blocks (databases, caches, search indexes, stream and batch processors) composed into one system; the hard part is meeting three nonfunctional requirements — **reliability** (correct under faults), **scalability** (strategies for growth), and **maintainability** (life stays good for the teams operating and changing it).

## Frameworks Introduced
- **Faults vs. failures**: a *fault* is one component deviating from spec; a *failure* is the system as a whole stopping to provide its service. You cannot reduce fault probability to zero — design fault-tolerance so faults don't become failures.
  - When to use: any reliability discussion; scoping what you tolerate (tolerating *every* kind of fault, e.g. the planet being swallowed by a black hole, is impossible — say which faults you tolerate).
  - How: classify the fault (hardware / software / human), then either add redundancy or tolerance; deliberately trigger faults to test the machinery (Netflix Chaos Monkey).
- **The three fault classes**:
  - *Hardware faults* — typically random and uncorrelated (disk MTTF 10–50 years; on a 10,000-disk cluster expect ~one disk death per day). Countered with redundancy (RAID, dual power, hot-swap) and increasingly with software fault-tolerance, which also enables rolling upgrades.
  - *Software errors* — systematic, correlated across nodes (a bug triggered by an unusual input, e.g. the 2012 leap second crashing Linux kernels; runaway processes; cascading failures). Countered with careful design, process isolation, measuring/monitoring guarantees in production.
  - *Human errors* — configuration errors by operators are a leading cause of outages. Countered with well-designed abstractions and admin interfaces, sandboxes, decoupled non-production environments, easy recovery (fast rollback, gradual rollout), telemetry, and training.
- **Load parameters**: describe load with numbers specific to your architecture — requests/sec, read/write ratio, simultaneously active users, cache hit rate, or (Twitter) the distribution of followers per user.
  - When to use: before any scalability discussion — "if the system grows in a particular way, what are our options?" is meaningless without a load description.
- **Response time percentiles**: report response time as a distribution, not an average. p50 (median), p95, p99, p999 = the threshold that 50/95/99/99.9% of requests beat.
  - When to use: SLOs/SLAs, performance dashboards, capacity decisions.
  - How: high percentiles ("tail latencies") matter because they hit users with the most data — often the most valuable customers (Amazon runs SLOs on p999). Amazon judged optimizing p9999 too expensive for the benefit.
  - Why it works / failure mode: the mean hides outliers and is not the "typical" experience; averaging percentiles from multiple machines is mathematically wrong — aggregate histograms instead.
- **Scaling up vs. scaling out**: vertical (more powerful machine) vs. horizontal (distribute across machines, *shared-nothing*). Good architectures mix both: several fairly powerful machines beats a huge number of tiny VMs. There is no *magic scaling sauce* — a scalable architecture is built around assumptions about which operations are common and which are rare (the load parameters).
- **The three facets of maintainability**:
  - *Operability* — make it easy for operations to keep the system healthy: visibility (monitoring), automation support, avoiding single-machine dependencies, good docs and defaults, predictable behavior.
  - *Simplicity* — remove **accidental complexity** (complexity not inherent in the problem, only in the implementation) with good abstractions.
  - *Evolvability* — make change easy; closely tied to simplicity and good abstractions (the book returns to this as *evolvability* of data, Ch 4).

## Key Concepts
- **Data-intensive** (vs. compute-intensive): limited by data amount, complexity, or speed of change — not CPU.
- **Reliability**: "continuing to work correctly, even when things go wrong."
- **Fault-tolerant / resilient**: systems that anticipate faults and cope with them.
- **Latency vs. response time**: response time = what the client sees (service time + network + queueing delays); latency = the duration a request is waiting to be handled.
- **Head-of-line blocking**: a few slow requests at the front of a queue delay all subsequent ones — queueing, not service time, dominates high percentiles.
- **Tail latency amplification**: when serving one user request requires many backend calls, the slowest backend call sets the pace — the more calls, the higher the chance one is slow.
- **Elastic**: automatically adds computing resources under load (vs. manually scaled — simpler, fewer operational surprises).
- **Fan-out**: number of requests to other services needed to serve one incoming request.

## Mental Models
- Think of reliability targets like fault budgets: pick which faults you tolerate; prefer *tolerating* over *preventing*, except for security (a compromise can't be undone).
- Use load parameters as the axis of every scaling conversation: "how does performance change if I increase this parameter and keep resources fixed?" and "how much must I add to keep performance unchanged?"
- Treat percentiles as user experience, not statistics: p999 is your best customer's worst request.
- Think of maintainability as designing for the *next* engineer and the *operations* team, not the CPU.

## Anti-patterns
- **Reporting average response time** — hides the tail that defines the user experience.
- **Load-testing with sequential requests** — clients must keep sending independently of response times, or the test artificially shortens queues and measures nothing real.
- **Premature scaling**: building for hypothetical future load with an architecture that doesn't match today's load parameters — "an untested idea of what load will look like" beats iterating fast only if those assumptions turn out right; usually it's counterproductive.
- **Blaming human error and adding process** — instead design systems that make "doing the right thing easy and the wrong thing hard" (sandboxes, gradual rollouts, fast rollback).

## Worked Example
Twitter home timelines (load data from November 2012). Posting runs at 4.6k tweets/sec average, 12k/sec peak; home timeline reads run at 300k/sec — almost two orders of magnitude more reads than writes. Approach 1: insert tweets into a global collection; on read, JOIN tweets from everyone the user follows. Approach 2: maintain a per-user home-timeline cache (a mailbox); on post, fan the tweet out into every follower's cache — reads become cheap precomputed lookups. Twitter started with approach 1, buckled under read load, and switched to approach 2: with ~75 followers on average, 4.6k tweets/sec becomes 345k cache writes/sec — fine, except some users have 30M+ followers, so one tweet can trigger 30 million writes (target delivery: under five seconds). The final design is a hybrid: fan-out on write for most users, but celebrities are excepted — their tweets are fetched and merged at read time. The lesson: the *distribution of followers per user* (weighted by tweet frequency) is the key load parameter, and the right architecture does more work at write time or read time depending on which is cheaper for *your* ratio.

## Key Takeaways
1. Say which faults you tolerate; prefer tolerating faults over preventing them, and test the tolerance by inducing faults deliberately.
2. Hardware faults are random; software faults are systematic and correlated; human error is the leading cause — each class needs different defenses.
3. Describe load with explicit load parameters before discussing scale; the architecture that wins depends on which operations dominate.
4. Measure response time as percentiles from the client's side; watch p95/p99/p999, and remember queueing delay dominates the tail.
5. An architecture scaling to one level of load is unlikely to survive 10× that load — expect to rebuild, and design around your actual common operations.
6. Maintainability = operability + simplicity + evolvability; good abstractions are the main tool for all three.

## Connects To
- **Ch 4**: evolvability at the data-encoding level (rolling upgrades, schema evolution).
- **Ch 5–6**: fan-out and read/write ratios drive replication and partitioning choices.
- **Ch 8**: the fault classes return with full force in distributed systems.
- **SRE practice**: percentile SLOs, error budgets, and chaos engineering all descend from these framings.
