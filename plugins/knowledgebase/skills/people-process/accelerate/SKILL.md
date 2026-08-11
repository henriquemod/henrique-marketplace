---
name: accelerate
description: "Knowledge base from \"Accelerate: The Science of Lean Software and DevOps\" by Nicole Forsgren, Jez Humble, and Gene Kim. Use when applying the DORA frameworks for the four key metrics, DevOps capabilities, continuous delivery, Westrum culture, Lean management, or transformation strategy; studying the book; or referencing its concepts."
disable-model-invocation: true
---

<!-- argument-hint: [topic, capability, metric, or chapter number] -->

# Accelerate — The Science of Lean Software and DevOps
**Authors**: Nicole Forsgren, Jez Humble, Gene Kim | **Pages**: ~286 | **Chapters**: 16 + appendices | **Generated**: 2026-08-02

## How to Use This Skill

- **Without arguments** — load core frameworks for reference
- **With a topic** — ask about `four key metrics`, `trunk-based development`, `Westrum culture`, or another indexed topic; I find and read the relevant chapter
- **With chapter** — ask for `ch05`; I load that specific chapter
- **Browse** — ask "what chapters do you have?" to see the full index

When you ask about a topic not covered in Core Frameworks below, I will read the relevant chapter file before answering.

---

## Core Frameworks & Mental Models

**The four key metrics.** Measure software delivery performance with delivery lead time (commit → running in production), deployment frequency (proxy for batch size), time to restore service, and change fail rate. Good measures are global (don't pit dev against ops) and outcome-based (don't reward busywork) — which disqualifies lines of code, velocity, and utilization (queue theory: as utilization → 100%, lead time → infinity). High performers beat low performers 46× on deploy frequency, 440× on lead time, 170× on MTTR, 5× on change fail — and there is **no speed/stability tradeoff**: building quality in delivers both. Delivery performance predicts organizational performance (2× as likely to exceed profitability/market-share/productivity goals) — so keep strategic software in-house.

**Capabilities, not maturity.** Maturity models are static, lock-step, and "done"-oriented; capability models are outcome-based, multidimensional, and context-specific. The research identifies **24 capabilities** in five categories: continuous delivery (version control for everything, deployment automation, CI, trunk-based development, test automation, test data management, shift-left security, CD itself), architecture (loose coupling, empowered tool choice), product/process (customer feedback, visible work flow, small batches, team experimentation), Lean management/monitoring (lightweight change approval, monitoring for business decisions, proactive health checks, WIP limits, visual displays), and culture (generative culture, learning climate, cross-team collaboration, meaningful work/tools, transformational leadership). Notably NOT predictive: system age/type, whether dev or ops deploys, and change approval boards.

**Westrum culture.** Pathological (power-oriented: fear, hoarded information), bureaucratic (rule-oriented: turf, "by the book — their book"), generative (performance-oriented: mission first). Culture predicts information flow, and information flow predicts performance. Diagnose with six contrasts: cooperation, how messengers are treated, responsibility sharing, bridging, failure response (scapegoating/justice/inquiry), novelty. Failure in complex systems is emergent — "human error" starts the investigation, never ends it. **You change culture by changing behavior, not minds** (Shook): implementing CD and Lean management practices measurably improves culture.

**Continuous delivery.** Five principles: build quality in; work in small batches; computers do repetitive tasks, people solve problems; relentless continuous improvement; everyone is responsible. Keep branches under a day and active branches under three (no code freezes); make developers own test creation/maintenance (green must mean releasable — quarantine or delete flaky tests); version-control configuration above all (it correlates with performance more than app code). CD also reduces deployment pain, burnout, and rework (high performers: 21% unplanned/rework vs 27% for low).

**Architecture: loose coupling wins.** The biggest 2017 contributor to CD — bigger than automation — is whether teams can test without integrated environments and deploy independently, during business hours, without permission or coordination. System type (mainframe, packaged, greenfield, microservices) doesn't matter; these outcomes do. Use the inverse Conway Maneuver: shape teams to get the architecture. High performers *increase* deploys/developer/day as teams grow. Let teams choose their tools; standardize only the platform and preapproved security dependencies, and win adoption through usability.

**Lightweight change approval.** External CABs are negatively correlated with tempo and restore time and uncorrelated with change fail rate — worse than no approval process. Use peer review plus a deployment pipeline; in regulated settings, a reviewer-of-record plus pipeline-only production changes satisfies segregation of duties with a better audit trail. Lean management = WIP limits that drive improvement + visual displays shared broadly + monitoring data used for daily business decisions — effective only in combination.

**Lean product development.** Small batches (<1 week slices, MVPs), visible flow business→customer, customer feedback gathered and applied, and team authority to change specs without outside approval. Forms a virtuous cycle with delivery capability: each drives the other, and both drive organizational performance.

**Sustainable work.** Deployment pain predicts poor performance and culture — just ask teams what hurts; off-hours deployment requirements are an architecture defect. Burnout: fix the environment, not the person (Maslach's six factors: overload, control, rewards, community, fairness, values); its strongest correlates are pathological culture, deployment pain, ineffective leaders, weak DevOps investment, and poor org performance. Identity, job satisfaction, and eNPS are measurable, driven by the same practices, and predict organizational performance. Diversity makes teams smarter — but only with inclusion.

**Transformational leadership amplifies; it never substitutes.** Five dimensions: vision, inspirational communication, intellectual stimulation, supportive leadership, personal recognition. Bottom-third leadership halves the odds of high performance, yet top-10% leaders show no edge without team execution — leadership works only through the practices it enables. Invest via training budgets, conferences, hack days, yak days, slack time; support culture through cross-team trust, learning climate, and tool choice.

**The science.** Four years of primary, quantitative, theory-driven survey research (~23,000 responses). Claims sit on Leek's ladder: descriptive → exploratory (correlation) → inferential predictive ("drives/predicts", via regression) — never randomized-causal. Measure fuzzy concepts as latent constructs (multiple neutral items, validity + reliability tests); ask about behaviors ("tests run on check-in?"), never labels ("do you do CI?"). Surveys see what system data can't: the full system, its boundaries, and how people feel.

---

## Chapter Index

| # | Title | Key Frameworks |
|---|-------|----------------|
| [ch01](chapters/ch01-accelerate.md) | Accelerate | capabilities vs maturity, 24 capabilities, 46×/440×/170×/5× |
| [ch02](chapters/ch02-measuring-performance.md) | Measuring Performance | four key metrics, performance profiles, org performance |
| [ch03](chapters/ch03-measuring-and-changing-culture.md) | Measuring and Changing Culture | Westrum typology, culture measurement, behavior-first change |
| [ch04](chapters/ch04-technical-practices.md) | Technical Practices | CD principles, trunk-based dev, test automation, rework |
| [ch05](chapters/ch05-architecture.md) | Architecture | loose coupling, testability/deployability, inverse Conway, tool choice |
| [ch06](chapters/ch06-integrating-infosec.md) | Integrating Infosec | shift left on security, Rugged DevOps, platform compliance |
| [ch07](chapters/ch07-management-practices.md) | Management Practices | Lean management triad, CAB evidence, lightweight approval |
| [ch08](chapters/ch08-product-development.md) | Product Development | small batches, MVP, team experimentation, virtuous cycle |
| [ch09](chapters/ch09-making-work-sustainable.md) | Making Work Sustainable | deployment pain, Maslach burnout factors, values alignment |
| [ch10](chapters/ch10-employee-satisfaction-identity.md) | Employee Satisfaction, Identity, Engagement | eNPS, identity construct, diversity & inclusion |
| [ch11](chapters/ch11-leaders-and-managers.md) | Leaders and Managers | transformational leadership, investment playbook, learning climate |
| [ch12](chapters/ch12-science-behind-the-book.md) | The Science Behind This Book | analysis levels, correlation vs prediction, clustering |
| [ch13](chapters/ch13-psychometrics.md) | Introduction to Psychometrics | latent constructs, validity/reliability, survey-writing |
| [ch14](chapters/ch14-why-use-a-survey.md) | Why Use a Survey | surveys vs system data, bad-actor math, proxies |
| [ch15](chapters/ch15-data-for-the-project.md) | The Data for the Project | target population, snowball sampling, behavioral items |
| [ch16](chapters/ch16-high-performance-leadership.md) | High-Performance Leadership and Management | Obeya, catchball, ING model, leader standard work |

## Topic Index

- **A/B testing** → ch08, ch12
- **Architecture / loose coupling** → ch05
- **Batch size / small batches** → ch02, ch08
- **Burnout** → ch09
- **CAB / change approval** → ch07
- **Change fail rate** → ch02
- **Cluster analysis / performance groups** → ch02, ch12
- **Continuous delivery** → ch04
- **Continuous integration** → ch04
- **Conway's law / inverse Conway** → ch05
- **Culture (Westrum)** → ch03, ch13
- **Deployment automation / deployment pipeline** → ch04, ch07
- **Deployment frequency** → ch02, ch05
- **Deployment pain** → ch09
- **DevSecOps / Rugged** → ch06
- **Diversity & inclusion** → ch10
- **eNPS / employee loyalty** → ch10
- **Four key metrics** → ch02
- **Identity / job satisfaction** → ch10
- **Lead time** → ch02, ch14
- **Leadership (transformational)** → ch11, ch16
- **Lean management (WIP, visual displays, monitoring)** → ch07, ch16
- **Lean product management / MVP** → ch08
- **Maturity vs capability models** → ch01
- **Measurement / metrics design** → ch02, ch13, ch14
- **Monitoring / proactive notification** → ch07, ch13
- **MTTR / time to restore** → ch02
- **Obeya / visual management / catchball** → ch16
- **Psychological safety** → ch03, ch16
- **Psychometrics / latent constructs** → ch13
- **Research methods / sampling** → ch12, ch15
- **Scaling teams** → ch05
- **Security / shift left** → ch06
- **Surveys vs system data** → ch14
- **Team experimentation** → ch08
- **Test automation / test data** → ch04
- **Tool choice** → ch05, ch11
- **Trunk-based development** → ch04
- **Unplanned work / rework** → ch04
- **Version control** → ch04, ch14
- **24 capabilities** → ch01, cheatsheet

## Supporting Files

- [glossary.md](glossary.md) — all key terms with definitions
- [patterns.md](patterns.md) — all techniques and implementation patterns
- [cheatsheet.md](cheatsheet.md) — benchmarks, decision rules, tells & smells, lever table

---

## Scope & Limits

This skill covers the book content only (research through 2017; later DORA/State of DevOps reports evolved the metrics and cohorts). For hands-on implementation in your codebase, combine with project-specific tools. For topics beyond this book, check related skills or ask the agent directly.
