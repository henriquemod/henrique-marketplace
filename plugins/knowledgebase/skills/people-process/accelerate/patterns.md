# Patterns — Accelerate

## Measure with the Four Key Metrics
**When to use**: assessing any team's delivery performance; testing whether a practice change helped.
**How**: track delivery lead time (commit → production), deployment frequency, time to restore service, change fail rate. Set team targets; compare against the 2017 profiles (high: on-demand deploys, <1h lead time, <1h MTTR, 0–15% fail).
**Trade-offs**: the construct excludes change fail rate statistically (still track it — it's highly correlated); requires a learning culture or the numbers will be gamed ("whenever there is fear, you get the wrong numbers").

## Capabilities Assessment (not Maturity)
**When to use**: planning a transformation roadmap.
**How**: measure the 24 capabilities across five categories (CD, architecture, product/process, Lean management/monitoring, culture); pick the biggest gap-to-benefit capabilities for your context; improve; re-measure. Never declare "done."
**Trade-offs**: less comforting than a maturity level; requires periodic re-measurement.

## Continuous Delivery Implementation
**When to use**: improving delivery performance, quality, culture, and team health at once.
**How**: version-control everything (configs above all); comprehensive reliable test automation owned by developers; deployment automation; trunk-based development (<3 branches, <1 day lifetime, no freezes); continuous testing on every commit; test data management; shift-left security.
**Trade-offs**: requires substantial automation investment and ongoing architectural simplification; payoff includes less rework, pain, and burnout.

## Flaky Test Quarantine
**When to use**: test suite produces false positives/negatives.
**How**: move unreliable tests to a separate quarantine suite run independently — or delete them (version control remembers).
**Trade-offs**: quarantined tests must be fixed or culled, not accumulated.

## Loosely Coupled Architecture (Testability + Deployability)
**When to use**: teams can't test without integrated environments or deploy without orchestration.
**How**: decouple via bounded contexts and APIs; test in isolation with test doubles/virtualization; verify with the six statements (large-scale changes without permission/dependency, no fine-grained coordination, deploy on demand, test on demand, business-hours deploys).
**Trade-offs**: "microservices" labels guarantee nothing — hold the outcomes strict; works on mainframes and monoliths too.

## Inverse Conway Maneuver
**When to use**: architecture keeps mirroring a dysfunctional org chart.
**How**: restructure into cross-functional teams owning design → deploy → operate for their service; let the architecture follow.
**Trade-offs**: reorganization cost; needs leadership air cover.

## Lightweight Change Approval + Segregation of Duties
**When to use**: CAB is throttling delivery; auditors demand segregation of duties.
**How**: peer review (pairing or intrateam code review) recorded in a system of record (PR approval / pipeline stage), plus production changes only via the automated pipeline from version control. Pipeline gives auditors full provenance.
**Trade-offs**: none found in the data — external approval doesn't improve stability, it only slows delivery.

## Lean Management Triad
**When to use**: managing software teams day to day.
**How**: WIP limits that expose obstacles and force process improvement + visual displays of quality/productivity/status shared with engineers and leaders + production monitoring data feeding daily business decisions. Use all three together.
**Trade-offs**: WIP limits alone don't predict performance; the combination does.

## Lean Product Development Loop
**When to use**: product decisions are big-batch, feedback-starved, or spec-locked.
**How**: slice to <1 week features; MVPs for validated learning; visualize flow business→customer; gather and *apply* customer feedback; give teams authority to change specs mid-flight.
**Trade-offs**: experimentation without visible flow + feedback + small batches becomes noise; expect the virtuous cycle with delivery capability.

## Shift Left on Security
**When to use**: security reviews bottleneck releases; vulnerabilities surface late.
**How**: infosec contributes to design and demos; security tests in the automated suite; preapproved libraries/packages/toolchains; platform-level compliance (cloud.gov pattern: 269/325 controls at platform level).
**Trade-offs**: requires infosec to shift from inspector to enabler; halves remediation time.

## Deployment Pain Reduction
**When to use**: deployments are feared, manual, off-hours, or invisible to devs.
**How**: design for deployability (tolerate environment variance, meaningful failure messages, independently updatable components); reproduce production from version control; push intelligence into app/platform (12-factor, PaaS single-command deploys). Ask teams what hurts; fix that.
**Trade-offs**: off-hours deployment requirements signal architecture work, not scheduling work.

## Burnout Remediation via Environment
**When to use**: exhaustion, cynicism, attrition.
**How**: audit Maslach's six risk factors (overload, control, rewards, community, fairness, values); fix the environment — blameless culture, purpose, development investment, ask-and-remove obstacles, decision authority; align lived values with individual values.
**Trade-offs**: slower than wellness perks; actually works.

## Transformational Leadership Development
**When to use**: growing leaders/managers in a transformation.
**How**: develop and measure the five dimensions (vision, inspirational communication, intellectual stimulation, supportive leadership, personal recognition); fund training budgets, conferences, hack days, yak days, 20%-style time; build cross-team trust, learning climate, tool choice.
**Trade-offs**: leadership's effect is entirely indirect — without practice investment, top-decile leaders produce average teams.

## Latent Construct Measurement
**When to use**: measuring anything conceptual (culture, satisfaction, pain) — or hardening system metrics.
**How**: define the concept; write one neutral single-purpose item per aspect; test discriminant validity, convergent validity, reliability; average into a score; retest periodically. Reuse the book's validated items where possible.
**Trade-offs**: more items than a "quick survey"; protects against rogue data and bad actors.

## Visual Management + Catchball (ING)
**When to use**: connecting strategy to daily work at scale.
**How**: Obeya rooms with strategic improvement / performance / roadmap / leadership-action zones; 15-minute stand-ups reporting WIP, obstacles, done; problems noted and escalated via IT-area/tribe leads, resolution relayed back; problems stay visualized until resolved; fixed % of time for improvement.
**Trade-offs**: copy the *why*, not the walls — teams must evolve their own standard work; go deep before going wide.
