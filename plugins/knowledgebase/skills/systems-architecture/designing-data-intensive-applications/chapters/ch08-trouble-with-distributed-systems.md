# Chapter 8: The Trouble with Distributed Systems

## Core Idea
"The defining characteristic of distributed systems is partial failure": networks lose and delay packets arbitrarily, clocks drift and jump, and processes pause without warning — all *nondeterministically*. There is no shared state and no shared truth; every design must assume anything that can go wrong will, and the only defenses are timeouts, quorums, and explicit system models.

## Frameworks Introduced
- **Partial failure as the design premise**: on one computer, operations are deterministic — they work or everything crashes (a deliberate design choice: "always-correct computation"). Across a network, parts fail while others work, and *you often don't know which*. Distributed software must therefore "build tolerance of partial failures into software" — and test by *inducing* faults (Chaos Monkey, the Ch 1 callback).
- **The unreliable-network checklist** — when you send a request, all of these are indistinguishable from outside: request lost; request queued (recipient overloaded); remote node crashed; remote node paused (will resume); response lost; response delayed. "The usual way of handling this issue is a timeout" — and a timeout tells you *nothing* about whether the action was performed.
- **Timeout calibration trade-off**: long timeouts = slow failure detection (users wait); short timeouts = false positives — declaring a live node dead under load spike, transferring its work and making the overload worse (cascading failure risk); a prematurely "dead" node may perform its action *twice* (once before and once after the handoff). Better than constants: measure response-time distribution and adapt (jitter-tracking à la Phi Accrual failure detector — Akka, Cassandra; TCP retransmission timeouts likewise).
- **Why network delay is unbounded**: queueing at every hop — switch queues (congestion), OS run queues (busy CPU), VM monitor queues (virtualization pauses), TCP flow control and retransmission. Public clouds are "noisy neighbor" territory: delays balloon when someone near you starts a MapReduce job. Circuit-switched networks (telephony) have *bounded* delay by reserving capacity; datagram networks chose optimistic queueing for burst efficiency — "there is no correct value for timeouts; they need to be determined experimentally."
- **The two clocks**:
  - *Time-of-day clock*: wall time, NTP-synced — can **jump backward** (reset), skips leap seconds; "unsuitable for measuring elapsed time."
  - *Monotonic clock*: always advances; rate ≈ real time; value meaningless across nodes — the correct tool for timeouts and durations.
  - Clock error is real: drift ~30–200 ppm (Google assumes 200 ppm → 6 ms drift per 30 s sync; 17 s/day unsynced); VMs virtualize clocks; NTP is limited by network delay (~35 ms typical, spikes to ~1 s); misconfigured NTP goes unnoticed. "It's essential to monitor clock offsets between all machines."
- **Never order events by wall clock (LWW's flaw)**: a node with a lagging clock has its causally-*later* writes silently discarded by a faster-clocked node's earlier write — "a whole database written by one node can be dropped." Sub-clock-accuracy causality is invisible to timestamps; use logical clocks (version vectors, Ch 5/9). Google Spanner's TrueTime is the disciplined exception: the API returns an *uncertainty interval* [earliest, latest]; Spanner waits out the interval before committing to guarantee non-overlap — requiring GPS/atomic clocks per datacenter.
- **Process pauses**: any thread can stop for seconds or minutes at *any point*: stop-the-world GC, VM suspension/live migration, laptop lids, CPU steal time, disk/network I/O stalls, swapping. A node holding a lease can wake up *after* the lease expired and continue as if it still held it. "A node in a distributed system must assume that its execution can be paused for a significant length of time at any point, even in the middle of a function."
- **Fencing tokens** — the correctness fix for locks/leases: the lock service issues a **monotonically increasing token** with each grant; the protected resource *itself* rejects writes carrying an older token than one it has seen. "It is unwise for a service to assume that its clients will always be well behaved... a resource itself must take an active role in checking tokens." (ZooKeeper's zxid/cversion serve as tokens.)
- **Truth by majority (quorum)**: a node cannot trust its own judgment of its aliveness (a half-disconnected node may hear requests but have replies dropped; a GC-paused node was "declared dead" while frozen). "Major decisions cannot be safely made by a single node" — algorithms rely on quorum votes, and a node must accept being outvoted (abdicate leadership, stop writing).
- **System models** — assumptions made explicit:
  - Timing: *synchronous* (bounded delay — unrealistic), **partially synchronous** (usually bounded, occasionally unbounded — the realistic default), *asynchronous* (no clocks at all).
  - Node failures: *crash-stop*, **crash-recovery** (crash, lose memory, keep stable storage — the realistic default), *Byzantine* (arbitrary/malicious behavior).
  - Correctness splits into **safety** ("nothing bad happens" — must hold *always*, even in edge cases: e.g. uniqueness, monotonic sequence of fencing tokens) and **liveness** ("something good eventually happens" — may depend on luck: e.g. eventual availability). Design rule: safety must never be violated in any allowed fault scenario; liveness may be conditional ("if a majority is up and the network recovers").
- **Byzantine faults — when to care**: aerospace (radiation-flipped bits), multi-party systems without mutual trust (blockchains); *not* the typical datacenter — protocols are too expensive, and "a bug in the software could be regarded as a Byzantine fault" that BFT wouldn't save you from anyway (all nodes run the same software). Do add: checksums, input validation, sanity checks — cheap "weak forms of lying" protection.

## Key Concepts
- **Network partition (netsplit)**: one part of the network cut off from the rest by a fault. Real-world data: a medium datacenter ≈ 12 network faults/month; sharks bite undersea cables; a "limping" NIC dropping to 1 Kb/s can be worse than a dead one.
- **Split brain**: two nodes believing they're leader — the scenario fencing and quorums exist to survive.
- **Lease**: a lock with an expiry time; a leaseholder must account for the possibility that it paused past expiry.
- **Clock smearing**: spreading a leap second over a day (Google's approach) rather than jumping.
- **Batch-pause mitigation** (real-time-JVM aside): treat GC like planned node outage — warn the cluster, drain traffic, collect, resume; or restart processes before full GC (short-lived-object-only collection).
- **Hard real-time systems**: bounded-everything designs (car airbags) — possible but enormously expensive and lower-throughput; "for most server-side data processing systems, real-time guarantees are simply not economical."
- **Idempotence** (preview): the property that makes "maybe it was performed twice" survivable — Chs 11–12 develop it.

## Mental Models
- The telephone-network contrast: reliability is not free physics, it's an *engineering budget decision* — datagram networks bought throughput with unpredictability; you inherit the bill as timeouts.
- Treat "I am alive/I hold the lock/my clock is right" as *claims requiring external validation* — by quorum, by fencing token, by confidence interval — never by self-assessment.
- Model a clock reading as an interval, not a point (TrueTime made it literal).
- The knowledge asymmetry: after sending a message you know *nothing* until a reply arrives — and a missing reply means "unknown," not "failed."

## Anti-patterns
- **Relying on wall-clock timestamps for ordering or LWW conflict resolution** — causality violated within clock skew; data silently dropped.
- **Distributed lock without fencing** — the paused-client-writes-after-expiry corruption (HBase suffered exactly this bug).
- **Fixed short timeouts + automatic remediation** — false-positive death sentences that amplify overload into cascade.
- **Assuming your process runs continuously** — any code of the form "check lease, then (within milliseconds) act on it" has a pause-sized hole in the middle.
- **Building on unmonitored NTP** — quorum leaders with day-off clocks pass every test until they eat your data.
- **Reaching for Byzantine fault tolerance in a single-org datacenter** — cost without threat-model justification; spend it on checksums and validation instead.

## Reference Tables
| Assumption you'd like | Reality | Working defense |
|---|---|---|
| Messages arrive | Lost/queued/delayed arbitrarily | Timeouts + retry + idempotence |
| A reply means success; silence means failure | Silence means *unknown* | Design actions to be safe under uncertainty |
| Clocks agree | Drift, jumps, NTP failures | Monotonic clocks for durations; logical clocks for order; monitor offsets |
| My process keeps running | GC/VM/IO pauses at any point | Leases + fencing tokens; quorum decisions |
| I know I'm the leader | Majority decides, not you | Quorums; step down when outvoted |
| Nodes fail cleanly | Limping nodes, partial failure | Phi-accrual detection, measure distributions |

## Worked Example
The leased leader that corrupts storage — and its fix. A client acquires a 30-second lease on "writer for file X" from a lock service. It checks `lease.isValid()` and begins a write. Between the check and the write, a stop-the-world GC pauses the process for 40 seconds. The lock service, hearing no renewal, expires the lease; client 2 acquires it and starts writing. Client 1's GC ends; *it has no idea time passed*; its next instruction is the write — two writers, corrupted file. No amount of local care fixes this: the check-then-act gap can always contain a pause. The fix moves enforcement to the resource: the lock service stamps each grant with a monotonic token — client 1 holds token 33, client 2 gets 34. The storage service records the highest token seen (34) and *rejects* client 1's late write with 33. Safety now rests on a monotonic integer comparison at the resource, not on any client's sense of time. This one example contains the chapter: unbounded pauses, lease expiry, truth-by-majority, and a safety property enforced without trusting anyone's clock.

## Key Takeaways
1. Partial failure is the defining condition: parts fail, and you can't tell which — build tolerance in, and induce faults to test it.
2. A timeout is the only failure detector you get, and it conflates network, load, and death; calibrate experimentally, adapt continuously.
3. Use monotonic clocks for durations, never time-of-day; never order events by timestamp; monitor NTP offsets like a production metric.
4. Assume any process can pause anywhere for any length of time — protect resources with fencing tokens, not client-side checks.
5. Truth is defined by the majority: single nodes decide nothing important; quorum protocols and stepping down when outvoted are the norm.
6. State your system model (partially synchronous, crash-recovery) and separate safety (always) from liveness (eventually) — then prove safety under *all* allowed faults.

## Connects To
- **Ch 5**: failover, replication lag, and LWW are all applications of these failure modes.
- **Ch 9**: consensus is the systematic answer to "truth by majority"; total order broadcast generalizes fencing tokens.
- **Ch 7**: single-node transactions dodge this chapter entirely — a reason to avoid distribution when you can ("if you can avoid opening Pandora's box, it is generally worth doing so").
- **SRE practice**: phi-accrual detectors, GC-pause drains, clock-offset monitoring.
