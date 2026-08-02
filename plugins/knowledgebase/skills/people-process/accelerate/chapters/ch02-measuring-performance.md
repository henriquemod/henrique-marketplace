# Chapter 2: Measuring Performance

## Core Idea
Software delivery performance can be measured validly with four metrics — lead time, deployment frequency, time to restore, change fail rate — that focus on global outcomes (not outputs), and it predicts organizational performance.

## Frameworks Introduced
- **The Four Key Metrics (software delivery performance)**:
  - **Delivery lead time** — time from code committed to code successfully running in production. (Lean's lead time split: the "fuzzy front end" of design/validation is high-variance and hard to clock; the delivery half is measurable and low-variance, so measure that.)
  - **Deployment frequency** — how often you deploy to production/app store; a measurable proxy for batch size (frequency is the reciprocal of batch size).
  - **Time to restore service (MTTR)** — in complex systems failure is inevitable, so ask "how fast do we recover?" instead of "how long between failures?"
  - **Change fail rate** — % of production changes that degrade service or require remediation (hotfix, rollback, fix-forward, patch); Lean's "percent complete and accurate."
  - When to use: benchmarking teams, setting improvement targets, testing whether a practice actually helps.
  - How: survey or instrument each measure using the book's ordinal buckets (e.g. lead time from "less than one hour" to "more than six months"), then compare against the high/medium/low profiles.
- **Two criteria for a good performance measure**: (1) global outcome — doesn't pit dev against ops; (2) outcomes not output — doesn't reward busywork.
- **Cluster analysis for performance profiles**: let the data (not a priori "good/bad" judgments) group teams into high/medium/low performers; all four measures classify significantly.

## Key Concepts
- **Wall of confusion**: dev rewarded for throughput, ops for stability → poor code thrown over the wall, painful change management erected in response.
- **The delivery performance construct**: statistically, only lead time + deploy frequency + time to restore form a valid construct; change fail rate is strongly correlated but not part of it.
- **Organizational performance**: validated scale of profitability, market share, productivity; high performers are 2× as likely to exceed these goals — and 2× as likely to exceed noncommercial goals (efficiency, customer satisfaction, mission goals).
- **Strategic vs non-strategic software**: keep software that differentiates you in-house; buy commodity (payroll, office tools) as SaaS.

## Mental Models
- **Reject the three bad productivity metrics**: lines of code (rewards bloat; a 10-line solution beats 1,000), velocity (relative, team-dependent, gameable, kills cross-team collaboration), utilization (above a threshold, no slack to absorb unplanned work; queue theory: as utilization → 100%, lead time → infinity).
- Read the research figures as: boxes = measured constructs, arrows = predictive relationships ("drives/predicts/impacts") — this is prediction, not mere correlation.
- 2017 high performer profile: multiple deploys/day, lead time < 1 hour, MTTR < 1 hour, change fail 0–15%. Low: weekly–monthly deploys, lead time and MTTR in weeks/months, change fail 31–45%.

## Anti-patterns
- **Rewarding output over outcomes**: LoC quotas, velocity-as-productivity, utilization targets near 100%.
- **Assuming speed costs stability**: the data shows high performers do better on all four measures at once ("bimodal IT" rests on this false assumption).
- **Measurement as control in fear cultures**: "whenever there is fear, you get the wrong numbers" (Deming) — fix culture before deploying metrics.
- **Medium-performer trap**: taking on new work while ignoring critical rework racks up technical debt → fragile systems → higher change fail than even low performers.

## Worked Example
How the taxonomy is built: put every respondent's four metrics into hierarchical cluster analysis with no semantic labels. Each year, three statistically distinct groups emerge; high performers are better on all four measures simultaneously. Then use Table 2.3 (the 2017 profiles above) to place your own team: e.g. a team deploying weekly, with one-month lead time, one-day MTTR, and 20% change fail sits between medium and low — its fastest lever is likely batch size (deploy more frequently) plus building quality in, since attempts to "work harder" on tempo alone showed up in 2017's data as low performers losing stability ground.

## Key Takeaways
1. Measure software delivery with the four key metrics; set team targets on them.
2. Good measures are global (system-level) and outcome-focused; anything else invites gaming and silo wars.
3. Software delivery performance predicts organizational performance — commercial and noncommercial — so it's a competitive weapon, not an IT concern.
4. Don't outsource strategic software; delivery capability belongs in the core of the business.
5. Deploy metrics only in a learning culture; in pathological cultures they become control instruments and yield lies.

## Connects To
- **Ch 3**: culture must be understood before deploying a measurement program.
- **Ch 12/13**: the cluster analysis and construct-validity machinery behind these claims.
- **Lean theory (Reinertsen)**: lead time elevation and batch-size reduction as core Lean levers.
