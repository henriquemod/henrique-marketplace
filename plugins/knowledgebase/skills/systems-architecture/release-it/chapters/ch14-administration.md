# Chapter 14: Administration

## Core Idea
An easy-to-administer system gets good uptime; a difficult or annoying one gets neglected, deprecated, implemented incorrectly, maybe sabotaged. Win administrators as allies by understanding their motivations — for them, unlike developers and users, every release is more work and new unknown failure modes — and committing to making their work easier.

## Frameworks Introduced

- **"Does QA Match Production?" (Match Topology, Not Just Config)** — the post-incident "gimme" question: easy to ask, very expensive to answer, guaranteed to find *some* difference. The expensive part is sorting known-and-harmless discrepancies from risky ones — and in Nygard's experience, configuration discrepancies are usually not the culprit anyway. The real culprit is a **topology mismatch**: the number and connectivity of servers and applications (nodes = server/app instances, arcs = connections/dependencies; UML deployment diagrams depict this well but are underused).
  - How to match topology without busting the budget:
    1. **Keep them separated** — apps that share a host in QA but run separately in production hide dependencies (two apps silently expecting one shared directory; "last-minute cron jobs running rsync don't count"). Use virtualization (VMware in 2007; containers/VMs now) to give each app its own virtual host on shared hardware — with the bonus of snapshotting versions for deployment testing.
    2. **Zero, one, many** — the only sensible numbers in computer science. One instance in QA vs. a production cluster hides one-to-many problems (e.g., point-to-point vs. multicast cache invalidation). You don't need production's full dozen in QA, but you must run more than one.
    3. **Just buy the gear** — hours of downtime from firewalls or load balancers that existed only in production cost more than the network gear; QA needs a product from the same vendor and product line (not top-of-line). Where else are you testing firewall configuration changes?
    4. **You play the way you practice** — develop with firewalls in the architecture from day one and the rules are documented as you go; retrofitting rules onto a 95%-complete system is agony. Every firewall hole is an integration point — track them together.

- **Configuration Files (as an Administrator's UI)** — configuration properties are part of the system's user interface, serving its most overlooked constituency: the people who keep it running.
  - How:
    1. Separate production configuration from basic plumbing. Spring-style wiring that mixes both forces admins to hand-edit a 5,000-line XML file to change one database password — 4,999 lines of land mines; it should never be possible for an administrator to break object associations inside the application ("wearing your guts on the outside").
    2. Keep production config files outside the installation directory — upgrades overwrite it, admins copy whole install trees between servers (uncompressing WebLogic 9's 500 MB alone takes ten minutes on a 2 GHz box), and tape restores can roll config back months.
    3. Separate per-machine properties from farm-wide-identical properties so nobody has to ask "are those supposed to be different?" — and periodically verify that horizontally scaled machines that should match actually do. Trust, but verify.
    4. Name properties by function, not nature: `hostname` is like naming a variable `integer`; `authenticationServer` tells the admin to go looking for LDAP or Active Directory.
    5. Version-control configuration files — with constraints: a secure repository (they contain database passwords), linkage to change control (see *why* a change was made), automated deployment of authorized changes from the repository, and an automated audit to catch crisis-time edits never backported to the repo without silently overwriting them.
  - Why it works: hidden linkages and high complexity are two of the biggest drivers of operator error; clear, separated, verified configuration removes the "unforced errors."

- **Start-up and Shutdown (Clean Lifecycle)** — an application must know, and announce, whether it started correctly; nobody watches a 3 a.m. reboot.
  - How:
    1. Build a clean start-up sequence: components start in order, and the app accepts no work until start-up completes successfully — it may bind sockets but not accept connections until the master switch flips. Like opening a store: you don't unlock the doors because one employee arrived.
    2. Pre-initialize part of the connection pool at boot as a self-test — a form of Fail Fast (Pattern 5.5); if the pool can't create any connections, the whole app should be in a failure state. But failure state ≠ abort-and-exit: a running application can be interrogated for internal state; a halted one cannot.
    3. Clean shutdown: a mode that completes in-flight transactions while accepting no new work, then exits — moderated by a timeout (Pattern 5.1) or shutdown might never finish. Don't lock the doors with customers inside; don't rudely abort either.

- **Administrative Interfaces (Command Line over GUI)** — spiffy Java GUIs demo well and are a nightmare in production: you can't script clicking.
  - Why: GUIs force the same manual process on every server, every time (one order-management system's clean shutdown took clicks-plus-minutes on six servers — guess how often it was observed; with a one-hour change window you can't spend half of it waiting on a GUI). Remote access through tortured SSH-tunnel routes makes X/HTTP forwarding painful enough that admins fall back to `kill -9`.
  - How: the best long-term interface is the command line — admins build scaffolding of scripts, logging, and automated actions around it. A workable step back: pure HTML admin GUI, scriptable via Perl/Ruby HTTP client libraries (today: REST/CLI admin endpoints, IaC).

## Key Concepts
- **Topology**: the number and connectivity of servers and application instances — the graph of nodes and dependency arcs; the usual real difference between QA and production.
- **Hidden dependency**: a coupling that "just works" in QA because of co-location (shared host, shared directory) and silently breaks in production.
- **Zero, one, many**: the fundamental multiplicities; one-to-one QA cannot reveal one-to-many production behavior.
- **Release-value asymmetry**: developers and users see releases as added value; administrators see more work, changed behavior, vanished log messages, and new undetectable failure modes — both views are simultaneously correct.
- **Plumbing vs. configuration**: internal wiring (bean definitions, object relationships) vs. environment-specific properties (hosts, ports, passwords) — must live in separate files.
- **Master switch**: the gate between "started" and "accepting work."
- **Function-named property**: `authenticationServer`, not `hostname` — the name tells the admin what the value is for.

## Mental Models
- **Treat admins as users and config as UI**: property names, file layout, and lifecycle commands deserve the same design care as customer-facing screens.
- **You play the way you practice**: whatever constraint (firewalls, multiplicity, gear) is absent in development will be mishandled in production.
- **Open like a store, close like a store**: no customers in before staff are ready; no locking the doors on customers still inside — bounded by a timeout.
- **When a production bug escapes QA, suspect topology before configuration**: the graph differed, not usually the property files.

## Anti-patterns
- **Config scavenger hunts**: obscurely named files buried in the code base; ambiguous names (`hostname` — mine, my caller's, or someone else's?).
- **Mixing passwords into plumbing files**: one-line edits in 5,000-line minefields; obtuse breakage from collateral edits.
- **Config under the install directory**: destroyed by upgrades, cloned by tree-copies, clobbered by restores.
- **Accepting work before start-up completes / aborting on start-up failure**: the first produces bogus errors, the second produces a corpse that can't be interrogated.
- **Shutdown by abort (`kill -9` culture)**: the predictable end-state of unscriptable admin GUIs.
- **Click-driven administration**: unscriptable, unrepeatable, skipped under time pressure.

## Key Takeaways
1. Make administrators' work easier and they'll do a better job — because they can and because they'll want to.
2. Match QA to production in topology: separate co-located apps (virtualize), run "many" where production runs many, buy the same line of network gear, and practice with firewalls from day one.
3. Separate plumbing from production properties, keep config out of the install tree, split shared from per-machine values and verify the shared ones stay synchronized, name properties by function, and version-control config with secure repo + change control + automated deploy + automated audit.
4. Start up in order, accept no work until ready, pre-warm the connection pool as a Fail Fast self-test, and expose failure state rather than exiting.
5. Shut down by draining in-flight transactions with a timeout.
6. Every administration duty must be scriptable; command line first, HTML second, desktop GUI never for long-term operation.

## Connects To
- **Ch 4 (Integration Points, Antipattern 4.1)**: firewall rules and integration points are the same inventory.
- **Ch 5 (Use Timeouts 5.1, Fail Fast 5.5)**: the lifecycle sequence applies both patterns at boot and shutdown.
- **Ch 12 (Security)**: password-file hygiene is the sharpest case of the config-separation rules.
- **Ch 17 (Transparency)**: start-up failure announcements presume monitoring; a running-but-failed app exists to be interrogated.
- **Modern practice**: containers and IaC solved topology-matching and config drift by construction (images, declarative environments, secret stores, health/readiness probes are the master switch); the underlying rules are Nygard's, unchanged.
