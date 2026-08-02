# Chapter 2: Case Study — The Exception That Grounded an Airline

## Core Idea
A single uncaught SQLException in one `finally` block grounded a globe-spanning, multibillion-dollar airline: tiny programming errors snowball, and because interconnected systems are coupled, a bug in one system propagates to everything that depends on it. Bugs cannot be eliminated, so they must be survived.

## Frameworks Introduced

- **Restore Service First** — in any incident, restoring service takes precedence over investigation.
  - When to use: the moment an outage is declared, before any diagnosis deeper than target selection.
  - How:
    1. Collect post-mortem data only if it does not lengthen the outage. Pre-built scripts that take thread dumps of all Java applications and database snapshots are the perfect balance: not improvised, doesn't prolong the outage, aids later analysis. "When the fur flies, improvisation is not your friend."
    2. Figure out what to *target*. You can always "reboot the world" layer by layer — almost always effective, but slow. Usually one culprit is locking everything up.
    3. Diagnose like a doctor: symptoms alone (a fever) are rarely specific — hundreds of diseases cause fevers. Combine symptoms with structure: two hung application sets at the same time pointed at their only shared dependency (CF).
  - Why it works: treating a patient for every known disease is painful, expensive, and slow; targeted restarts got IVR green as soon as the first CF server bounced.

- **Post-mortem as Murder Mystery** — "Manage perceptions after a major incident. It's as important as managing the incident itself."
  - When to use: after every major outage.
  - How:
    1. Treat clues by reliability: server logs from the outage window are reliable; people's statements are not — witnesses mix observation with speculation and present hypotheses as facts.
    2. Expect no corpse: servers are back up, so the failing state is gone; the failure may or may not have left traces in logs and monitoring data.
    3. Collect: application-server log files, thread dumps, configuration files; database and cluster-server configuration files. Compare current configs against the pre-outage nightly backup — that reveals whether anyone changed configs afterward to cover up a mistake.
    4. Start from "post hoc, ergo propter hoc" (a.k.a. "you touched it last"): not always right, but in operations a good place to begin — here, the database failover three hours earlier.
  - Why it works: an independent investigation also allays fears of a whitewash; after a large outage, blame floats in the air looking for someone to land on.

- **Survive Bugs, Don't Just Prevent Them** — the chapter's closing argument.
  - When to use: whenever the response to an outage is "this must never happen again."
  - How: code review would have caught this bug only if a reviewer knew the internals of Oracle's JDBC driver or spent hours per method; the regular test profile didn't exercise the method enough (once you know where to look, the stress-test environment reproduced it easily). It is fantasy to expect every such bug to be driven out. Ask the better question: "How do we prevent bugs in one system from affecting everything else?"
  - Why it works: every enterprise is a mesh of interconnected, interdependent systems that must not allow one bug to cause a chain of failures — the motivation for the stability patterns that follow.

## Key Concepts

- **Core Facilities (CF)**: the airline's first-generation SOA service handling flight searches for kiosks, IVR, and channel-partner feeds — the single shared dependency that spread the failure.
- **Thread dump**: a dump of every JVM thread's stack (`kill -3` / SIGQUIT on UNIX, Ctrl+Break on Windows); with one, an application "is an open book" — libraries, thread pools, protocols, and the exact blocked line, source code unseen.
- **RMI's fatal property**: EJB remote calls ride RMI, and RMI calls can *never* be made to time out — the caller is wholly vulnerable to problems in the remote server.
- **Resource pool exhaustion**: a pool configured to block requesting threads forever when empty converts a slow leak into a total hang.
- **Severity 1 case**: the highest-priority incident classification, opened when all kiosks nationwide went red.
- **SLA (service-level agreement)**: contract between service provider and client, usually with substantial financial penalties — the approaching one-hour limit forced the restart decision.
- **Status-page monitoring**: URL probing that hits only a status page says nothing about real application health — CF's HTTP threads were idle and healthy while every EJB thread was hung.
- **Decompilation as last resort**: with no legitimate source access (only binaries deployed to production — good security, inconvenient mid-crisis), Nygard decompiled the production binaries (with JAD) to find the smoking gun.

## Mental Models

- **Think of an incident as a snowball**: the biggest issues start with something very small; scale grows with momentum, so the interesting question is what let it keep rolling.
- **Diagnose from common dependencies**: when multiple independent systems hang simultaneously, hypothesize a shared third entity in trouble before suspecting coincidence.
- **Distrust "well-constructed" cleanup code**: a `try..finally` that has appeared in published Java books still leaked every connection in the pool — correctness lives in the spec (`Statement.close()` *may* throw SQLException), not in the idiom's popularity.
- **Redundancy is not resilience**: CF had redundant CPUs, fans, drives, NICs, power, switches, split racks, a second site thirty miles away, and no single point of failure — and was taken down anyway by software coupling.

## Anti-patterns

- **Unhandled exception in cleanup**: if `stmt.close()` throws, `conn.close()` never runs; the JDBC spec allows `java.sql.Statement.close()` to throw SQLException, so your code has to handle it.
- **Blocking forever on an exhausted pool**: after forty leaked connections, every future call blocked at `connectionPool.getConnection()` — in every app-server instance independently.
- **Timeout-free remote calls**: RMI/EJB callers blocked in `SocketInputStream.socketRead0()` reading a response that would never come, so CF's hang became its callers' hang.
- **Monitoring the status page, not the health**: CF "looked green" throughout the outage because monitoring never touched the EJB path.
- **Calling a stateless session bean a "web service"**: the loose label hid the fact that callers were on RMI's no-timeout transport rather than HTTP with configurable timeouts.

## Code Examples

The decompiled smoking gun (the only facility CF had implemented yet):

```java
public class FlightSearch implements SessionBean {
    private MonitoredDataSource connectionPool;

    public List lookupByCity(...) throws SQLException, RemoteException {
        Connection conn = null;
        Statement stmt = null;
        try {
            conn = connectionPool.getConnection();
            stmt = conn.createStatement();
            // Do the lookup logic
            // return a list of results
        } finally {
            if (stmt != null) {
                stmt.close();   // can throw SQLException...
            }
            if (conn != null) {
                conn.close();   // ...so this never executes
            }
        }
    }
}
```

The mechanism: JDBC connections created before the failover pointed at an IP that had moved hosts; TCP state doesn't carry over, so socket writes eventually throw IOException. Oracle's driver checks only its own internal status when creating a statement — so it happily creates a Statement that cannot be used; executing it throws, and *closing* it also throws (the driver tries to tell the server to release resources). Each such call leaks one connection.

## Worked Example

**Timeline (all times Pacific; the outage cost hundreds of thousands of dollars and stranded thousands of passengers):**

- **Thursday ~11 p.m.** — Planned, routine manual failover of the CF database from database 1 to database 2 via Veritas Cluster Server (shuts down Oracle, remounts RAID filesystems, reassigns the virtual IP in about one minute; app servers, pointed at the virtual IP, can't tell anything changed). Done dozens of times before. Maintenance applied to each host in turn; monitoring shows continuous availability; no downtime planned, none occurs.
- **~12:30 a.m.** — Change marked "Completed, Success." The local engineer, 22 hours into his shift, goes to bed.
- **~2:30 a.m. (5:30 a.m. Eastern — prime commuter check-in on the Eastern seaboard)** — Every check-in kiosk in the country goes red at once; minutes later the IVR servers follow. Severity 1 case opened; scripted thread dumps and DB snapshots taken; one kiosk app server restarted, to no effect.
- **Diagnosis under the one-hour SLA clock** — Kiosks and IVR share exactly one dependency: CF, already suspect after the failover. CF monitoring shows green (status page only). Team restarts the CF application servers: IVR recovers with the first restart. Kiosks stay red until, on a hunch, the lead engineer restarts the kiosks' own app servers. All green. Total incident: a little more than three hours.
- **The long tail** — Airlines don't staff enough gate agents for manual check-in: off-shift agents called in at union time-and-a-half; the backlog isn't cleared until nearly 3 p.m. Half-empty planes can't push back; inbound flights are shuffled to other gates, inconveniencing even already-checked-in travelers; the delays make Good Morning America and the Weather Channel. The FAA report card (on-time arrivals/departures, complaints) partly drives CEO compensation — hence the CEO stalking the operations center.
- **Root-cause chain** — failover moves the DB's IP → every pooled JDBC connection is "an accident waiting to happen" → `lookupByCity` executes, statement close throws SQLException → connection never closed → after 40 calls per instance the pool is exhausted → all CF EJB threads block at `getConnection()` → callers on timeout-free RMI block in `socketRead0()` (first twenty callers per instance got a SQLException wrapped in an InvocationTargetException wrapped in a RemoteException; after that, pure blocking) → all forty request-handling threads on every kiosk app server hang → nationwide outage. The gate-agent and call-center apps hadn't yet migrated to CF — the only reason it wasn't worse.

## Key Takeaways

1. Restore service first; investigate second — and pre-build automated data collection (thread dumps, snapshots) so the two don't conflict.
2. Target restarts by finding the common dependency; don't reflexively reboot the world.
3. Handle exceptions in cleanup paths: the JDBC spec says `Statement.close()` can throw, so it will — right after a database failover.
4. Never make remote calls that cannot time out; RMI's programming model is pleasant and "really dangerous."
5. Monitor real health (the actual service path), not a status page.
6. Preserve evidence and manage perceptions: compare configs to pre-outage backups, treat human accounts as unreliable, and show the client the investigation is independent.
7. Bugs will happen and cannot be eliminated — design so a bug in one system cannot take down everything else.

## Connects To

- **Ch3**: this outage is re-analyzed there as crack propagation — every layer where the failure could have been stopped.
- **Ch4 (Stability Antipatterns)**: Integration Points, Blocked Threads, and Cascading Failures are this incident, named.
- **Ch5 (Stability Patterns)**: Use Timeouts and Circuit Breaker are the direct remedies.
- **Modern practice**: blameless-postmortem culture, health checks that exercise real dependencies (readiness vs. liveness probes), and connection-pool checkout timeouts as defaults in modern pools (e.g., HikariCP).
