# Cheatsheet — Accelerate

## Performance benchmarks (2017)

| Metric | High | Medium | Low |
|---|---|---|---|
| Deploy frequency | On demand (multiple/day) | Weekly–monthly | Weekly–monthly (worse avg) |
| Lead time (commit→prod) | < 1 hour | 1 week–1 month | 1 week–1 month (worse avg) |
| MTTR | < 1 hour | < 1 day | 1 day–1 week |
| Change fail rate | 0–15% | 0–15% | 31–45% |

High vs low: 46× deploy frequency, 440× lead time, 170× MTTR, 5× change fail. New work vs unplanned/rework: high 49%/21%, low 38%/27%.

## Decision rules

- **Speed vs stability?** False choice — build quality in and get both; anyone proposing the tradeoff is reasoning from dogma, not data.
- **Choosing what to improve** → pick capabilities by team-context gap, because capability models are multidimensional; never adopt a maturity model (static, lock-step, "done"-oriented).
- **When asked for a CAB** → offer peer review + deployment pipeline, because external approval doesn't correlate with stability and slows everything; it's worse than no process. Regulated? Reviewer-of-record + pipeline-only production changes satisfies segregation of duties and gives auditors better evidence.
- **Branching** → trunk-based: <3 active branches, <1 day lifetime, no freezes. Long-lived branches acceptable only for part-time OSS contributors.
- **Tests flaky?** → quarantine suite or delete them; a green build must mean releasable.
- **Who writes tests?** → developers; QA-created or outsourced suites don't correlate with performance.
- **What to version-control first?** → system and application *configuration* — it correlates with performance more than app code does.
- **Microservices proposal** → judge by outcomes only: can teams test without integrated environments and deploy independently during business hours? If not, the label is worthless; if yes, even a mainframe qualifies.
- **Standardize tools?** → only the platform and preapproved security libraries; let teams choose their own tools, and win platform adoption via usability, not mandate.
- **Adding headcount slows you down** → the bottleneck is coupling (architecture + org), not talent; apply the inverse Conway Maneuver. High performers *increase* deploys/dev/day as they grow.
- **Security bottleneck** → shift left (design reviews, demos, automated security tests, preapproved deps); high performers spend 50% less time remediating.
- **Culture change mandate** → change behavior, not minds: implement CD + Lean management; culture follows routines (Shook, Jannes Smit).
- **Choosing a culture metric** → the 7 Westrum Likert items at *team* level; never proxy culture with turnover/retention (confounded and gameable).
- **Measuring anything fuzzy** → latent construct: multiple neutral items, validity + reliability tests, averaged score. Ask about behaviors ("tests run on check-in?"), never labels ("do you do CI?").
- **Dashboards green but users complain** → trust the pattern in human reports; your instrumentation only sees inside the box (IBM storage story).
- **Burnout on the team** → fix the environment, not the person: audit Maslach's six factors (overload, control, rewards, community, fairness, values); check the five correlates (culture, deployment pain, leaders, DevOps investment, org performance).
- **Deployments need off-hours windows** → that's an architecture defect, not a scheduling fact; invest until business-hours zero-downtime deploys.
- **Reading the research** → "predicts/drives" = inferential (regression, theory-driven); correlation = exploratory only; nothing in the book is randomized-causal.

## Tells & smells

- Devs answer "I've never thought about deployments" → barriers hide downstream consequences; expect low performance.
- Executives rate DevOps maturity higher than practitioners → believe the practitioners.
- Medium performers doing *more* manual work than low performers (deploys 47% vs 43%, change approval 67% vs 59%) → the J-curve of transformation: rearchitecture debt in flight, not regression.
- Requirements handed down, no authority to change specs → expect disengagement and mediocre org performance.
- "We'll copy Spotify/ING's model" → implementation thinking; study the why, run your own experiments.

## Levers by outcome

| You want | Turn these levers |
|---|---|
| Delivery performance | CD practices, loose coupling, trunk-based dev, lightweight approval, Lean product mgmt |
| Generative culture | CD + Lean management practices, identity, blameless inquiry |
| Less burnout | Generative culture, less deployment pain, effective leaders, DevOps investment |
| Org performance | Delivery performance, Lean product mgmt, identity, job satisfaction |
| Retention/eNPS | High performance, customer-feedback visibility, values alignment, tools & resources |

## Manual work benchmarks (high / medium / low)

Config management 28/47/46% · Testing 35/51/49% · Deployments 26/47/43% · Change approval 48/67/59%.
