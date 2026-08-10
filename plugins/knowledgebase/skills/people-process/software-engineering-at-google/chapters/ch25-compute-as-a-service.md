# Chapter 25: Compute as a Service

## Core Idea
"Just give me hardware to run my stuff" must evolve, as an organization scales, into a common managed compute service — and the "cattle, not pets" model that such a service imposes fundamentally changes how you must architect software: replaceable nodes, transient local state, and no hardcoded hosts.

## Frameworks Introduced
- **Cattle, not pets**: engineer every server/container so a new instance can be stamped out fully automatically, with no manual setup.
  - When to use: any fleet beyond a handful of machines; mandatory for autohealing and automated scheduling.
  - How: a pet is nursed back to health by a panicked human and is hard to replace; cattle are named replica001–replica100 and automation removes a failed one and provisions a replacement. Requirements: no manual environment tweaks, all durable state off-machine, discovery via indirection rather than hostnames.
  - Why it works / failure mode: with pets, maintenance burden grows linearly-to-superlinearly with fleet size; with cattle the system self-heals. Failure mode: cattle alone isn't enough — the *architecture* must also tolerate a moderate ongoing failure rate (dynamic work assignment, graceful drain).
- **The evolution of taming compute**: SFTP/SSH by hand → shell-script deploys → automated monitoring and restart ("while true; do run && break; done", autohealing policies) → automated scheduling (a central service owning the machine list) → containerization for multitenancy (cgroups + chroot/overlay filesystems, cheaper than VMs) → rightsizing/autoscaling (automation sets resource parameters humans get wrong and never update).
  - When to use: as you grow along three axes — number of applications, replicas per application, size of the largest application — expect each manual practice to need automation before it collapses.
- **Batch vs. serving jobs**: batch runs to completion and cares about aggregate throughput; serving runs indefinitely and cares about per-request latency.
  - How to exploit the distinction: serving jobs must be overprovisioned for spikes/outages, so their machines idle at ~30% utilization; schedule batch work into the slack and reclaim resources (freeze CPU, kill for RAM) when serving needs them. At Google this means batch effectively runs for free. Also: throttle rescheduling for serving jobs and give termination warning so in-flight requests drain — batch tolerates unwarned kills.
- **Managing state for cattle**: treat all in-process and local state as transient; put anything that must survive into replicated persistent storage (itself cattle, via 3–5-way replication and consensus). Legitimate local-state uses: caches, warm-up data pulls, and batched writes for data that may perish. Cardinal rule: *provision the cache to meet latency goals, but provision the core application for the total load* — losing the cache layer must not be an outage.
- **Choosing a compute service (trade-off axes)**: centralization vs. customization; level of abstraction (bare metal → VMs → persistent containers → serverless); public vs. private cloud.
  - How: expect high lock-in (Hyrum's Law on every property of the platform plus the ecosystem of logging/monitoring/config tooling around it); mitigate with open source architectures (Kubernetes), running open layers atop low-level cloud (Knative on EC2), multicloud on the same OSS base, or hybrid cloud for overflow. Serverless wins for small teams (vendor absorbs management overhead, scale-to-zero) but requires truly stateless code; persistent containers win once a cluster is genuinely shared across many teams — prefer solutions with a break-out path (Knative → Kubernetes).

## Key Concepts
- **Compute as a Service (CaaS)**: renting/allocating the computing power to run programs, delivered as an automated service (Borg; Kubernetes/Mesos are open source descendants).
- **Borg**: Google's 2003-era cluster manager, precursor of Kubernetes, unifying batch and serving jobs into one pool per datacenter.
- **Multitenancy**: many jobs sharing machines, requiring isolation of CPU/RAM, dependencies, filesystem, and security.
- **Containers**: lightweight isolation via cgroups/chroot/overlay filesystems — and, crucially, an *abstraction boundary* between deployed software and the changing machine beneath it.
- **Rightsizing/autoscaling**: automation replacing human-set resource requirements, which drift stale until a spike hits the eroded slack; over half of Borg's resource usage is now automation-determined.
- **Service discovery**: an indirection layer resolving a durable identifier to the current backend addresses, with load balancing on top — the antidote to hardcoded hostnames.
- **Idempotency**: retried mutating requests must equal one request; achieved e.g. with client-assigned identifiers, and needed because reschedules and zombie replicas duplicate requests.
- **Serverless**: multitenant *framework servers* that dynamically load user-written handlers — no team-owned servers, reactive scaling to zero, but truly stateless code only.
- **Global WorkQueue**: Google's 2002 batch-only predecessor to Borg, born from Jeff Dean's "logistical, time-consuming nightmare" of 50+ hand-managed machines.

## Mental Models
- Think of a container as the API between application teams and the machine-management team: when the machine changes, only the container layer adapts, and thousands of applications don't.
- Apply Hyrum's Law to your platform: every observable property of the compute environment (PID ranges, filesystem layout, which shell wraps your command) will be depended upon — platform "internals" are an implicit API with your whole fleet as users.
- Use the markers analogy for one-off compute: a thousand core-hours costs far less than a day of engineer time, so give engineers near-unlimited low-priority batch quota instead of an approval process — but unlike markers, guard against accidentally occupying a thousand machines (quotas).
- Think of complementary workloads as free capacity: serving slack is already paid for; batch riding in it costs nothing extra.

## Anti-patterns
- **Pets at scale**: per-team hand-managed machine pools multiply management overhead and diverge in practice, making org-wide changes (new architecture, datacenter moves) progressively harder.
- **Human-set resource configs left to rot**: launch-time CPU/RAM numbers never track program growth; the slack silently erodes until a spike causes an outage.
- **State in the wrong place**: leader servers with irreplaceable in-memory state, statically sharded data, or hostname-addressed servers — all make replicas non-cattle and turn machine failure into unavailability.
- **Overcommitting serving slack with more serving**: the slack exists precisely for spikes and outages; only reclaimable batch work may borrow it.
- **Unbounded per-user customization of the platform**: Cloud's live-migration needs and Search's survive-disk-failure needs each bifurcated Borg; accreted power-user features spread by config copy-paste until the API surface became unwieldy and untestable — whitelist power features and weigh each accommodation against coherence.
- **Assuming provider portability**: even with open source layers, Hyrum's Law makes provider-specific dependence hard to prevent; Zimki's 2007 shutdown with three months' notice is the cautionary tale.

## Worked Example
**The million-document batch job, and the bash→ash rollback.** Processing 1M documents at 1 doc/second is ~12 days on one machine; shard across 200 workers and it's 100 minutes. But under Borg the scheduler *will* kill and move workers, so static assignment loses 50 minutes per death. The cattle-compatible design divides the work into 1,000 chunks of 1,000 documents, dynamically assigned: a worker finishes a chunk, reports, takes another — a failure now loses at most one chunk (the MapReduce/Flume pattern). The same chapter's Hyrum's Law counterpoint: Borg ran user commands via `/usr/bin/bash -c $CMD`; to save memory the team switched to lightweight `ash`. "Safe" — except some teams, also chasing memory, had already overlaid `bash` with custom "execute the second argument" code. The switch to ash bypassed their overlay, their memory usage rose, alerts fired, and the change was rolled back. Likewise Borg's 32,000-PID default became load-bearing (five-digit PIDs in log record names; `{hostname, timestamp, pid}` assumed unique) — fixing PID exhaustion became a multi-phase project still ongoing eight years later. Every observable platform behavior is someone's dependency.

## Key Takeaways
1. Scale demands one common compute infrastructure for the whole organization — shared management, shared tooling, and resource efficiency; avoid per-team pools.
2. Write software for cattle: dynamic work assignment in small chunks, graceful drain on eviction notice, all durable state in replicated external storage, service discovery instead of hostnames, idempotent retryable APIs.
3. Mix batch into serving slack: overprovision serving for spikes, then reclaim-on-demand lets batch run nearly free.
4. Automate resource sizing; humans set container sizes wrong and never update them.
5. Provision caches for latency but the core system for total load, so cache loss degrades latency instead of causing an outage.
6. Treat platform observables as Hyrum's Law surfaces — prefer community-hardened container systems where these lessons are already baked in, and whitelist power-user features before copy-paste spreads them.
7. Express service configuration in a standardized, checked-in configuration language — a prerequisite for deployment automation and org-wide changes (e.g., swapping every memcached).
8. Choose your compute service deliberately: lock-in is high; favor open source architectures, break-out paths from serverless, and multicloud/hybrid options if provider risk matters. Serverless suits small teams; shared persistent containers amortize best across many teams.

## Connects To
- **Ch 1 (What Is Software Engineering?)**: Hyrum's Law recurs as the central hazard of platform evolution; the markers story returns as the one-off compute quota argument.
- **Ch 22 (Large-Scale Changes)**: "cattle vs. pets" is explicitly borrowed across domains — commits and containers alike.
- **Ch 23 (Continuous Integration)**: Forge/TAP-scale testing rides on this shared compute pool.
- **Ch 24 (Continuous Delivery)**: standardized, version-controlled service configuration is the requirement CD automation stands on.
- **Kubernetes / SRE book**: Borg is Kubernetes's direct ancestor (Kubernetes benefited from Borg's API-cleanup lessons); retries-with-backoff and cascading-failure handling point to SRE practice.
- **Book's Afterword**: the closing message — software engineering is about sustainability: over a codebase's expected lifespan you must be able to react to change in platforms, libraries, and product direction, and build responsibly (inclusion, equity, accessibility), not just innovate. A unified, abstracted compute layer is one of the concrete mechanisms that buys that flexibility.
