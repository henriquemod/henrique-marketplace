# Chapter 4: Technical Practices

## Core Idea
Continuous delivery — a concrete set of technical capabilities, not a buzzword — measurably drives delivery performance, quality, culture, and even reduces burnout and deployment pain.

## Frameworks Introduced
- **The five principles of continuous delivery**:
  1. **Build quality in** (Deming: cease dependence on inspection) — detect and fix issues when they're cheap.
  2. **Work in small batches** — fast feedback, course-correct early; the goal is making the cost of pushing a single change very low.
  3. **Computers perform repetitive tasks; people solve problems** — automate regression testing and deployment; free humans for design and improvement.
  4. **Relentlessly pursue continuous improvement** — high performers are never satisfied; improvement is everyone's daily work.
  5. **Everyone is responsible** — throughput, quality, stability are system-level outcomes; management makes them transparent and sets measurable, time-bound goals.
- **CD foundations**: comprehensive configuration management (provision/build/test/deploy fully automated from version control), continuous integration (short-lived branches merged to trunk daily, every change triggers build + unit tests, failures fixed immediately), continuous testing (automated unit + acceptance tests on every commit; testers do exploratory testing continuously; nothing is "done" until tests pass).
- **Drivers of CD (2017 model)**: version control of everything, test automation, deployment automation, trunk-based development, shift-left security, test data management, loosely coupled architecture, empowered tool choice.
- **CD outcomes**: higher delivery performance, lower change fail rate, generative culture, stronger organizational identity, less deployment pain, less burnout, less rework.

## Key Concepts
- **Continuous delivery (first-order construct)**: teams can deploy on demand throughout the lifecycle, and fast feedback on quality/deployability is available to everyone and acted on as highest priority.
- **Unplanned work / rework**: the strongest quality proxy — high performers spend 49% of time on new work and 21% on unplanned/rework; low performers 38%/27%.
- **Failure demand (Seddon)**: demand caused by failing to do the thing right the first time; CD attacks it via small batches and in-process testing.
- **Trunk-based development**: fewer than three active branches, branch lifetime under a day, no code freeze/stabilization periods.

## Mental Models
- **Version-control everything — configs most of all**: keeping system and application configuration in version control correlated more with performance than keeping application code there.
- **Tests developers own are tests that work**: reliable suites (pass ⇒ releasable; fail ⇒ real defect) and developer-created/maintained acceptance tests predict performance; QA-only or outsourced suites do not. TDD's real payoff: it forces testable design.
- **Flaky test policy**: quarantine unreliable tests into a separate suite — or just delete them (version control remembers).
- **Unplanned work is the fuel-light analogy** (Visible Ops): planned fixes are heeding the low-fuel light; unplanned work is running out of gas on the highway and sending six engineers down it with gas cans.

## Anti-patterns
- **Agile without technical practices**: adopting Scrum ceremonies while treating XP-style engineering (CI, TDD) as optional — the practices are where the outcomes come from.
- **Long-lived feature branches**: discourage refactoring and intra-team communication; "GitHub Flow" with lingering branches fails the CI bar (exception: part-time open-source contributors).
- **QA-owned or outsourced test automation**: uncorrelated with performance.
- **Manual regression and deployment as the norm**: burns human time on what computers do better; drives deployment pain.

## Worked Example
The version-control construct, as measured: respondents rate agreement (Likert 1–7) with four statements — application code in VCS; system configurations in VCS; application configurations in VCS; build/config automation scripts in VCS. Together these predict IT performance. The surprising detail worth retelling: the config items outweigh the code item — most teams treat configuration as a second-class citizen, and the data says that's backwards. The same Likert-construct pattern measures each capability (test automation, trunk-based development, etc.), which is how "we do DevOps" becomes a number you can regress against outcomes.

## Key Takeaways
1. Implement CD via its foundations: config management, CI, continuous testing, trunk-based development, test data management, shift-left security.
2. Developers must own test creation and maintenance; invest until a green build means "releasable."
3. Keep branches under a day and active branches under three; never institute code freezes.
4. Track unplanned work/rework percentage as your quality gauge.
5. CD investment pays twice: better delivery outcomes and more humane work (less pain, less burnout, stronger identity).

## Connects To
- **Ch 5**: architecture and tool choice — the two CD drivers with their own chapter.
- **Ch 3**: CD practices drive generative culture.
- **Ch 9**: deployment pain and burnout, the human outcomes of these practices.
- **Deming's 14 points; Reinertsen's batch-size economics; Humble & Farley's *Continuous Delivery***.
