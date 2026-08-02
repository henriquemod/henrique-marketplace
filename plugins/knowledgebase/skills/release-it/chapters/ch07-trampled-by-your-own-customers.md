# Chapter 7: Case Study — Trampled by Your Own Customers

## Core Idea
A retailer's complete commerce-stack replacement crashed 30 minutes after launch despite three months of intensive load testing — because every test script "obeyed the rules," while real traffic is rude, crude, and vile. Test the abusive paths, not just the happy path, and build in safety devices that cut off bad behavior before it saturates you.

## Frameworks Introduced

- **"Every website project is really an enterprise integration project with an HTML interface"** — there is no such thing as a pure website project; front end and back end aiming at each other is a moving-target integration, governed by Conway's Law.
  - When to use: scoping any "greenfield" web build; replacing an entire commerce stack at once carries joint-probability failure risk in a tightly coupled architecture (system fails if any one component fails).

- **Conway's Law** (Melvin Conway, Datamation, 1968) — "Organizations which design systems are constrained to produce designs whose structure are copies of the communication structures of these organizations."
  - When to use: prescriptively (create the communication structure you want the software to embody) and descriptively (map the software's structure to reveal the organization's real communication structure). Note it's the *communication* structure, not the org chart — two developers in different departments who talk directly will produce an interface mirroring that channel.

- **The "Concurrent User" Fiction** — there is no such thing as a concurrent user; there are only sessions, and counting sessions overestimates users.
  - How: the user actually leaves at the *start* of the dead time; the server can't distinguish "never clicking again" from "hasn't clicked yet," so it applies a timeout — the session is guaranteed to outlast the user. Capacity depends entirely on workload mix: 100% front-page viewers yield vastly more capacity than 100% buyers. Active-session count is one of the most important measurements of a web system, but it is not a user count.

- **Configuration Override Structure** — a level of indirection separating environment-specific properties from the application code base.
  - When to use: when config files are written for the test environment (here: 15 applications, 500+ integration points, thousands of files, a database password repeated across 100+ files on 20 servers).
  - How: each property that varies per environment lives in exactly one place, in an override layer outside the code base, so releases deploy without overwriting production config. Side benefit: production database passwords stay out of QA and out of source control.

- **The Gateway Page** (built at the CDN edge in one day post-launch) — three capabilities that should have been in the application from the start:
  1. Cookie check: requesters that don't handle cookies properly get redirected to an explanation page instead of a session.
  2. Session throttle: a dial controlling what percentage of new sessions get the real home page; the rest get a polite "come back later." An engineer watched session counts for three weeks, ready to pull back — vital because a fully saturated server farm took nearly an hour to recover.
  3. IP blocklist for observed shopbots and request floods.

## Key Concepts

- **CDN (Content Delivery Network / edge network)**: accelerator caching images and static content near the browser, removing up to 80% of requests from origin servers.
- **Session**: a series of discrete request impulses tied together by an identifier — an abstraction to ease programming, not a measure of users.
- **Sessions as the Achilles heel**: every application server's weak point; each session consumes RAM, and with replication enabled, CPU and network bandwidth on every page request.
- **Noise**: traffic that doesn't follow the application's intended usage — spiders, scrapers, shopbots, broken clients — which may merely bleed capacity or may take the site down.
- **Testing gap**: the difference between "tested the way it was meant to be used" and tested the way the world will actually use it.
- **Session replication by serialization**: session bound to its original instance, serialized to a session backup server after every page request; scales surprisingly well *only while session data stays small* (IDs and keys, not whole carts or 2,000-row search results).

## Mental Models

- **Think of load-test scripts as polite testers who only click buttons in the right order** — the perverse tester who does the last thing you'd expect is the model to emulate for load, too.
- **Think of missing safety devices as a car crash on a foggy freeway**: when something goes wrong, new request threads just pile into the ones already broken or hung.
- **Treat every temporary fix as permanent**: "nothing is as permanent as a temporary fix" — most of the launch-week hacks stayed for a year or two.

## Anti-patterns

- **Aiming for QA**: building everything to pass testing rather than to run in production — config for the test topology, single instances where production clusters, no production firewalls in QA (a penny-wise, pound-foolish saving on network gear paid back in downtime and failed deployments).
- **Load testing only the happy path**: no script hit the same URL 100 times per second without cookies — and had one done so, the team would likely have dismissed the resulting crash as "unrealistic."
- **Fully dynamic pages that never change**: the home page — served five million times a day, identical every time — required more than 1,000 database transactions per build and traversal of ~80 categories for menu JavaScript, because personalization was a selling point marketing had never decided how to use.
- **Whole objects in sessions**: entire serialized shopping carts and full search results (up to 2,000 results) in session memory forced the team to disable session failover entirely — mid-checkout users on a dying instance got dumped back to their carts, and most just left.

## Worked Example

**The launch timeline.** Three-year project, 300+ people, replacing store, content management, customer service, and order processing. Launch = a CDN metadata change scheduled for 9:00 a.m. Central, ~8 minutes to propagate worldwide. 9:05 — 10,000 active sessions. 9:10 — 50,000. 9:30 — 250,000. Site crashed. (The CDN had even accidentally launched the site the Saturday before via a botched metadata entry — an hour to diagnose, another to reverse.)

**Why testing missed it.** Marketing demanded 25,000 concurrent users. The first load-test run locked up every application server at 1,200 — capacity needed to improve twentyfold. A dedicated daily conference call (test manager, load-vendor engineer, architect, DBA, author) ran twelve hours a day for three months; config changes turned around same-day, code in two or three days, and after 60+ builds capacity reached 12,000 active sessions (~10,000 customers) without crashing. Marketing relaunched the target at 12,000 — "a slow site beats no site."

**Root cause: sessions from noise.** Scripts mimicked real cookie-carrying browsers; production didn't. Search engines (~40% of visits) sent users to old URLs, and since all `.html` requests routed to app servers, every one created a session just to serve a 404. Cookie-less spiders created a session per request — one search engine generated up to 10 sessions/second. Commercial price-scraping services hid behind rotating subnets and User-Agent strings (ARIN still identified them); amateur shopbots polled a PlayStation 2 page once a minute, three years after the shortage; "random weird stuff" (a Navy-base machine endlessly re-requesting its last URL) piled on more.

**The remediation and its cost.** CDN gateway page (cookie check, throttle, IP blocking) in one day; throttle reached 100% only by week three. Static home-page copy for unidentified visitors. Lawyers sending cease-and-desist notices to scrapers (they always come back, sometimes in disguise). Six requisitioned-but-idle servers reallocated; one sysadmin's 36-hour shift provisioned them — app-server capacity doubled in two days from bare metal. Session failover turned off. Every fix cost real money: throttled customers don't order, failed-over checkouts abandoned, hardware plus operations cost, and a year of remediation instead of revenue features. **None of it was necessary**: two years later the same site handled four times the load on fewer servers with no hardware refresh — purely software improvement.

## Key Takeaways

1. Real traffic is hostile and broken: cookie-less spiders, scrapers, bots, and misbehaving clients will find you on day one — load-test the abuse, not just scripted "realistic" flows.
2. Sessions are the Achilles heel of every application server; anything that creates sessions without users (404s routed through the app tier, cookie-ignoring crawlers) is a capacity time bomb.
3. Build safety devices into the application — cookie gating, session throttles, IP blocking — before launch; retrofitting them at the CDN under fire works but costs revenue for weeks.
4. Build for production, not for QA: config indirection with each varying property in exactly one place, production topology (firewalls, clusters) represented in testing.
5. Don't dynamically generate what never changes; a static copy of a 1,000-transaction page is a one-day fix worth millions.
6. Keep sessions small — keys and IDs, never serialized carts or result sets — or session replication becomes the thing you must turn off.
7. Nothing is as permanent as a temporary fix; and the cheapest capacity of all is the software you should have written the first time.

## Connects To

- **Ch4 (Stability Antipatterns)**: tightly coupled architecture, unbounded result sets, and users-as-attackers made a capacity problem into a stability collapse.
- **Ch8 (Introducing Capacity)**: this launch is the motivating case; the same system's later improvements demonstrate constraint-driven capacity work.
- **Ch9 (Capacity Antipatterns)**: Overstaying Sessions and Wasted Space in HTML generalize this outage's root causes.
- **Modern practice**: bot management/WAF rate limiting (Cloudflare, Akamai), feature-flagged traffic shedding, and edge caching are today's productized versions of the gateway page.
