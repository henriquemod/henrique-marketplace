# Chapter 23: Continuous Integration

## Core Idea
CI is the continuous assembling and testing of your entire rapidly evolving ecosystem — code, config, microservices, data, and platforms — and its central design question is *which tests to run when*, trading fast/reliable presubmit signals against larger, slower, less deterministic post-submit and release-candidate testing.

## Frameworks Introduced
- **CI (redefined for scale)**: "the continuous assembling and testing of our entire complex and rapidly evolving ecosystem."
  - When to use: whenever breakage can come from beyond your own repo — upstream microservices, config, data, ML models, OS/runtime changes.
  - How: treat everything that can change under you as a dependency to integrate continuously; at each stage of the change's life, decide (1) which tests run and (2) how to compose the system under test (SUT), balancing fidelity against setup cost.
- **Presubmit vs. post-submit rule of thumb**: run only fast, reliable tests on presubmit; push slower, less deterministic ones to post-submit.
  - When to use: designing any CI pipeline where engineer wait-time matters.
  - How: presubmit runs the project's small tests (unit tests) — accept some coverage loss and catch escapes post-submit with rollbacks; post-submit runs everything potentially affected via dependency-graph analysis; RC promotion re-runs larger suites per environment; production runs the same suite as probers.
  - Why it works / failure mode: a change passing Google's presubmit has 95%+ chance of passing everything, so optimistic integration is cheap (avg. 11-minute wait); fails if flaky tests pollute presubmit — engineers get blocked debugging failures unrelated to their change.
- **"CI Is Alerting"** (Titus Winters): CI is the left-shift of production monitoring/alerting — same conceptual framework, earlier in the workflow.
  - When to use: setting CI policy (greenness targets, commit-blocking rules, test triage).
  - How: apply SRE insights — 100% green is as wrongly expensive as 100% uptime; be liberal about disabling tests failing for irrelevant reasons; don't block commits when a red root cause is understood and won't affect production; demand *actionable* signals ("if it isn't actionable, it shouldn't be alerting; if it doesn't violate the SUT's invariants, it shouldn't be a test failure").
- **Hermetic testing**: run larger-scoped tests against an entirely self-contained environment (no production backends).
  - When to use: larger-scoped tests you want on presubmit, where stability is paramount; failure isolation.
  - How: fully sandbox the stack (feasible for smaller apps; Google ships out-of-the-box sandbox configs for databases), use fakes, or record/replay of live backend responses; balance record/replay's false positives (over-caching hides problems) vs. false negatives (under-caching causes submit-blocking cache updates).

## Key Concepts
- **Continuous Build (CB)**: integrates latest changes at head, builds and tests; "breaking the build" includes breaking tests.
- **True head vs. green head**: the latest committed change vs. the latest change the CB has verified; sync to green for stability, to true head to submit.
- **Release candidate (RC)**: a cohesive deployable unit of code, configuration, and dependencies that passed the CB — promote the *same* artifacts, unrebuilt, through environments.
- **Continuous Delivery (CD)**: continuous assembling of RCs, then promotion and testing through a series of environments — sometimes reaching production.
- **Mid-air collision**: two changes touching different files that together break a test during the presubmit window; rare but daily at Google scale.
- **Version skew**: a distributed system running multiple incompatible versions of code, data, or configuration at once — a canarying hazard, often caught during RC promotion.
- **TAP (Test Automation Platform)**: Google's global continuous build — gateway for ~50,000 changes/day, 4+ billion test cases/day, batching changes and auto-splitting failing batches to find culprits.
- **Build Cop**: the rotating team member who drops everything to fix a red build, preferring rollback over forward-fix.
- **Probers**: the RC test suite run continuously against production to verify both production's health and the tests' relevance.
- **Culprit finding**: identifying which change (or which system) caused a failure — via batch splitting, binary search tools, and staged "upstream microservice" environments.

## Mental Models
- Think of the life of a code change as a left-to-right timeline (edit → presubmit → post-submit → RC → staging → prod → user reports): every step rightward multiplies the cost of a bug, so shift feedback loops left.
- Think of CI as monitoring for the pre-deploy half of the lifecycle: unit tests are cause-based alerts, end-to-end tests are black-box probes — highest fidelity, paid for in flakiness, cost, and debugging difficulty.
- Treat configuration as code: static config belongs in version control, rides inside the RC, and gets tested with the exact code that will use it — "silly" config problems cause a large share of production bugs.
- Use rollback as the complement of testing: tests give confidence to change, rollbacks give confidence to undo; without either one, the other loses its value.
- CI cost is not new cost — it's cost shifted left from production firefighting, where it was larger, more stressful, and paid by users.

## Anti-patterns
- **Running every test on presubmit**: too expensive in engineer wait-time, still can't prevent mid-air collisions; use a fast, reliable subset and optimistic integration.
- **Chasing 100% green**: like 100% uptime, the last fraction costs more than it's worth; a hard "no commits unless green" policy is misguided when the root cause is understood and harmless.
- **Silently commenting out failing tests**: failures get forgotten; instead disable-with-tagged-bug so the suite stays green while known issues stay tracked.
- **Letting flaky tests block presubmit**: many engineers debug the same irrelevant failure; remove flaky tests from presubmit while flakiness is investigated.
- **Rebuilding artifacts per environment**: recompiling an RC between stages destroys the fidelity of earlier testing; promote identical containers/binaries.
- **Letting brittle proxies stand in for end-to-end signals**: asserting byte-identical streams because there's no "roughly the same image" check — same failure mode as arbitrary-threshold alerts.

## Worked Example
**Google Takeout's CI transformation.** Takeout grew from a 2011 backup product into a platform serving 10+ Google products with 90+ plug-ins, and each growth stage broke its CI. (1) *Broken dev deploys*: per-product custom instances caused nightly config/startup failures unit tests couldn't catch — the team added sandboxed mini-environments on presubmit verifying every server starts under every config, preventing 95% of config-broken servers and halving nightly deploy failures; end-to-end tests that couldn't be presubmit-safe (test accounts) moved to a two-hourly post-submit CI cutting RCs from green head, shrinking the culprit set 12x. (2) *Indecipherable logs*: failures dumped to logs didn't scale to 90 plug-ins — a parameterized suite with red/green UI and failure messages that deep-link to the relevant log search cut the team's involvement in debugging client failures by 35%. (3) *Accidentally testing "all of Google"*: running the same suite against production isolated which failures were in Takeout's build vs. upstream microservices. (4) *Keeping it green*: failing tests get tagged with a bug filed to the owning team, the framework suppresses tagged failures, tests query feature flags to know which output to expect during rollouts, and automation prompts tag cleanup when tagged tests pass past a time limit (checking the bug API) — a mostly self-maintaining suite, minus tests explicitly tagged flaky.

## Key Takeaways
1. Design CI as an answer to "which tests, when, against what SUT" — presubmit gets fast and reliable, post-submit gets broad and slower, RC promotion re-tests per environment, and production gets probers.
2. Integrate optimistically: a fast presubmit subset plus disciplined post-submit failure handling (Build Cop, preferred rollback, auto-rollback on high confidence) beats exhaustive presubmit gating.
3. Put static config in version control and inside the RC; promote the same artifacts through every environment without rebuilding.
4. Make CI feedback accessible (unified test history, flake classification anyone can query) and actionable (failure messages that link to the exact logs) — you're automating the *understanding* of feedback.
5. Apply alerting discipline to tests: not actionable → not an alert; invariant not violated → not a failure; disable-with-tracked-bug rather than tolerate red or comment out.
6. Use hermetic backends (sandboxes, fakes, record/replay) to make larger tests presubmit-worthy and to isolate failures from production noise.
7. Use the dependency graph to select the minimal test set per change; faster runs for smaller changes also nudges engineers toward small, focused changes.
8. Can't afford CI? You're already paying — in production firefighting; CI shifts that cost left where it's smaller.

## Connects To
- **Ch 11 (Testing Overview)**: bug-cost growth over time, hermetic tests, and flaky/brittle test taxonomy underpin all CI policy here.
- **Ch 14 (Larger Testing)**: record/replay and SUT-composition trade-offs come from the larger-testing toolbox.
- **Ch 22 (Large-Scale Changes)**: TAP and its train are the shared testing substrate for LSC shards.
- **Ch 24 (Continuous Delivery)**: CD picks up where the CB leaves off — RC promotion, feature flags, and selective deployment.
- **Ch 25 (Compute as a Service)**: Forge/Blaze's datacenter-scale parallelism is what makes 4B tests/day affordable.
- **Accelerate (Forsgren et al.)**: the cited evidence base that CI/CD practices drive organizational performance.
- **Site Reliability Engineering (SRE)**: error budgets, actionable alerting, and cause-based vs. black-box signals map directly onto CI policy.
