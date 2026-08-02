# Chapter 13: Availability

## Core Idea
Divorcing a "want" from its cost produces unlimited desire (ask children how much ice cream they want: "all of it"). Frame availability as actual cost vs. avoided losses, define it per feature in a precise SLA, then meet the requirement with the cheapest adequate mix of load balancing and clustering.

## Frameworks Introduced

- **Cost-of-Nines Analysis (Gathering Availability Requirements)** — the answer to "how available?" is a financial calculation, never "100%" or "five nines because it sounds cool."
  - When to use: at project start, with the system's sponsors, before anyone writes an SLA.
  - How:
    1. Translate an availability level into downtime: 98% = 864 minutes of downtime per month.
    2. Price the downtime at the worst possible moment. At $1,500/hour peak revenue, 98% availability risks about $21,600/month; 99.99% cuts expected downtime cost to $108/month (4 minutes) — a gain of $21,492/month.
    3. Price the improvement: each additional "9" multiplies implementation cost by roughly 10× and annual operational cost by roughly 2×.
    4. Compare over the system's life: in the example, the added five-year lifecycle cost was $98,700 against $1,289,520 saved — a sound trade. Run the same math and sometimes the extra nine loses.
  - Why it works: it converts a fight about desire into a cost/cost trade-off both sides can reason about.

- **Documenting Availability Requirements (precise SLAs)** — "the system shall be available 99.9% of the time" has vagueness lurking behind every word; a year later that vagueness becomes a heated post-incident blamestorm.
  - How:
    1. Don't define availability for "the system" — define it per feature or business process (a hotel chain: property locator, online reservations, loyalty-club subscription, event bookings — revenue-generating features get the highest SLAs).
    2. Respect SLA Inversion (Antipattern 4.10): you cannot offer a better SLA than the worst external dependency a feature relies on; third-party-backed features (loyalty club) get at best a pass-through of the vendor's SLA. Write exclusions for external systems.
    3. Define "available" operationally via synthetic transactions from an automated monitoring device (never a human clicking, never the help desk), including: how often the synthetic transaction runs, from how many locations, maximum acceptable response time per step, which response codes/text patterns mean success and which mean failure, where the data is recorded, and the formula for percent availability (time-based or sample-based).
    4. Remember fast-but-wrong isn't available (50 ms responses full of errors) and slow-but-right isn't either (27.5-minute responses).
  - Why it works: paper is a thin shield when the fur flies, but a precise definition focuses the fight on data instead of persons.

- **Load Balancing** — distributing requests across a farm of servers to serve all requests correctly in the shortest feasible time; horizontal scaling implies some form of it, and multiplicity buys availability and capacity at once.
  - Options (see Reference Tables): DNS round-robin, reverse proxy, hardware load balancer — pick per the cost/requirement math above.

- **Clustering** — servers aware of each other, actively coordinating: active/active for load balancing, active/passive for redundancy.
  - How: apps with native clustering (WebSphere, WebLogic, Oracle, SQL Server) coordinate their own failover but inevitably have "master control" nodes — a weak point (especially if singular) and the first to hit capacity limits. Apps without native clustering can run under a cluster server (Veritas, Microsoft Windows Server Clustering Services) acting as an exoskeleton: heartbeats between nodes, a quorum volume for synchronization, and a scripted failover sequence (take over filesystems, start or reactivate the app, take over the virtual IP).
  - Failure modes: clusters pay heartbeat/state-synchronization overhead, so they scale sub-linearly and can flatten severely with node count — a practical size limit fully load-balanced farms (near-linear) don't share. Cluster servers are simultaneously marvelous and kludgy: finicky to configure, glitchy on failover, active/passive only — redundancy without scalability. A Band-Aid for applications that don't do it themselves.

## Key Concepts
- **Impulse**: a short, sharp shock to the system — a whack with a hammer; multiplicity of small servers improves resiliency to it.
- **Synthetic transaction**: monitoring work that emulates a real user, flagged (e.g., designated user ID) so it doesn't pollute production data — the correct instrument for measuring availability.
- **SLA Inversion**: promising a feature availability better than the worst of its external dependencies.
- **Reverse proxy**: demultiplexes calls arriving at one IP address out to multiple servers — the inverse of a normal proxy; can also cache static content to offload web servers.
- **Heartbeat**: keep-alive packets between clustered servers, usually on a separate network.
- **Quorum volume**: a shared network drive cluster servers use to synchronize their activities.
- **Active/active vs. active/passive**: both nodes serving vs. one serving and one waiting to take over — the difference between scalability-plus-redundancy and redundancy alone.
- **X-Forwarded-For**: the header well-behaved proxies add carrying the true client address — least reliable exactly when you need it most (tracing an attack), since malicious proxies won't set it honestly.

## Mental Models
- **Use the ice-cream question as a tell**: any availability requirement stated without its cost ("five nines") is a child's answer; reintroduce cost and the number usually drops.
- **Think per-feature, not per-system**: with Circuit Breakers in play, "the system" can be up while specific features are down — only feature-level SLAs are meaningful.
- **Buy nines like insurance**: 10× implementation and 2× annual operations per nine; buy exactly as much as the avoided losses justify.
- **Farms scale, clusters coordinate**: load-balanced farms approach linear scaling; clusters trade scaling for synchronized state — choose by which you actually need.

## Anti-patterns
- **"100%" or reflexive "five nines" requirements**: desire divorced from cost.
- **Vague SLA prose**: undefined "system," "available," and measurement method — a lawsuit-in-waiting settled during an outage postmortem.
- **DNS round-robin for enterprise callers**: Java callers cache the first resolved IP, pinning every future connection to one host and defeating balancing entirely.
- **URL-rewriting round-robin (www7.example.com)**: worse still — users bookmark individual servers instead of the front door.
- **SSL termination at the load balancer as an "accelerator"**: puts the load balancer on the wrong end of Moore's law and of scalability (there are more web servers than load balancers, and they're mostly idle); the genuine benefit is certificate management on one pair of devices instead of a dozen servers. Note the constraint: a load balancer cannot inspect SSL traffic it doesn't terminate — that would be a man-in-the-middle attack — so terminate at the balancer and keep application-level services, or terminate at the web servers and reduce the balancer to a smart switch.
- **Load balancing your load balancers**: once reverse proxies need their own balancing layer, you've outgrown the technique — move up.

## Reference Tables

Load-balancing options compared:

| Option | Layer / mechanism | Strengths | Weaknesses | Cost |
|---|---|---|---|---|
| DNS round-robin | L7, at address resolution: many IPs per service name | Trivial; oldest technique; fine for small/medium sites | Every server front-end IP must be routable (invites attack); no health awareness — keeps vending dead servers' IPs; balances only initial connections, not load; client holds all the control; Java IP caching defeats it | ~free |
| Reverse proxy (Squid, Apache mod_proxy; Apache 2.2 mod_proxy_balancer; Akamai = the world's biggest reverse-proxy "cluster") | L7 application intercepting every request; DNS resolves to one IP | Hides servers; can cache static content, offloading web servers and internal network; mod_proxy_balancer weights by configured server capacity | Not transparent: servers must generate URLs for other hostnames; source-IP logs useless (use X-Forwarded-For); Squid/Apache don't health-check origins — happily send requests to a dead server, wait for timeout, return an error; the proxy itself becomes the constraint | Cheap; avoids the ~$50,000 for a pair of hardware balancers |
| Hardware load balancer (Cisco 11500 CSS, F5 BigIP) | Switching at L4–L7, application-aware | Health checks pull dead servers from the pool; balances any connection-oriented protocol, not just HTTP/FTP; can shift whole sites for disaster-recovery failover; best redundancy/administration | SSL termination debate (see anti-patterns); price | Five digits low-end; six digits for a first-tier retailer |

Cost-of-nines example (peak revenue $1,500/hour, five-year life):

| | 98% | 99.99% |
|---|---|---|
| Downtime min/month | 864 | 4 |
| Downtime $/month | $21,600 | $108 |
| Added lifecycle cost | $0 | $98,700 |
| Net savings | $0 | $1,289,520 |

## Worked Example
**Buying the fourth nine.** A site earns $1,500/hour at peak — the worst possible time to be down. At 98% availability, worst-case monthly loss is about $21,600 (864 minutes down). Improving to 99.99% shrinks expected downtime cost to $108/month. The improvement isn't free: each nine costs roughly 10× more to implement and 2× more per year to operate; here the added implementation-plus-five-year-operations cost totaled $98,700. Over five years the avoided losses come to $1,289,520 — so spending $98,700 is a sound financial choice. The point isn't that four nines always win; it's that this arithmetic, not enthusiasm, decides.

## Key Takeaways
1. Decide availability with money: downtime minutes × peak revenue vs. ~10× implementation and ~2× annual operations per additional nine.
2. Write SLAs per feature, with synthetic-transaction measurement fully specified (frequency, locations, response-time ceilings, success/failure patterns, recording, formula) — and exclusions for external dependencies you can't out-promise.
3. DNS round-robin is nearly free and nearly blind; reverse proxies add control and caching but no health checks (Squid/Apache); hardware balancers add health checks, L4–L7 protocol generality, and DR traffic handoff at five-to-six-digit prices. Start cheap; no design is static — replace when you hit the constraint.
4. Terminate SSL at the balancer to keep application-level services and simplify certificates, or at the web servers for scalability — never expect content inspection of un-terminated SSL.
5. Farms scale near-linearly; clusters pay heartbeat and synchronization overhead and flatten with size; cluster servers give applications-without-native-clustering redundancy (active/passive) but never scalability.
6. Define the high-availability architecture early — each solution has unique considerations that shape development and deployment.

## Connects To
- **Ch 4 (SLA Inversion, Antipattern 4.10)**: the ceiling on any feature SLA.
- **Ch 5 (Circuit Breaker)**: why "the system is up" is not the same as "features are available."
- **Ch 8 (Capacity, Constraints)**: offloading static content helps only if web servers are the constraint.
- **Ch 11 (Networking)**: virtual IPs are the mechanism behind cluster failover and load-balancer service addresses.
- **Ch 17 (Transparency)**: the monitoring infrastructure that runs the synthetic transactions.
- **Modern practice**: cloud load balancers (ALB/NLB), health-checked target groups, and error-budget/SLO practice (SRE) are the direct descendants of the health-check table and the cost-of-nines argument.
