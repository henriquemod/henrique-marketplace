---
name: software-engineering-at-google
description: "Knowledge base from \"Software Engineering at Google\" by Titus Winters, Tom Manshreck & Hyrum Wright. Use when applying Google's frameworks for engineering culture, code review, testing strategy, deprecation, monorepos/trunk-based development, CI/CD, large-scale changes, or leadership at scale; studying the book; or referencing its concepts (Hyrum's Law, Beyoncé Rule, One-Version Rule)."
disable-model-invocation: true
---

<!-- argument-hint: [topic, framework name, or chapter number] -->

# Software Engineering at Google
**Authors**: Titus Winters, Tom Manshreck, Hyrum Wright | **Pages**: ~602 | **Chapters**: 25 | **Generated**: 2026-08-09

## How to Use This Skill

- **Without arguments** — load core frameworks for reference
- **With a topic** — ask about `code review`, `deprecation`, `test doubles`, or another indexed topic; I find and read the relevant chapter
- **With chapter** — ask for `ch09`; I load that specific chapter
- **Browse** — ask "what chapters do you have?" to see the full index

When you ask about a topic not covered in Core Frameworks below, I will read the relevant chapter file before answering.

---

## Core Frameworks & Mental Models

### Software engineering is programming integrated over time
Programming produces code; software engineering keeps it valuable for its whole **expected life span** — which varies ~100,000x (hours to decades). Ask "how long must this live?" before choosing any practice. **Sustainability** means you *can* react to valuable change over that span, whether or not you choose to. Three dimensions distinguish engineering from programming: **time** (upgrades will happen — prefer them early and often), **scale** (costs must grow sublinearly with the org), and **trade-offs** (decide from evidence and cost, not taste or seniority).

### Hyrum's Law
"With a sufficient number of users of an API, it does not matter what you promise in the contract: all observable behaviors of your system will be depended on by somebody." Interfaces are constrained by observed behavior, not documentation. Corollaries: changing anything observable is a breaking change for someone; the only defense is tests (Beyoncé Rule) and owning your users' migrations (Churn Rule).

### The scaling rules
- **Beyoncé Rule**: infra changes answer only for breakage visible in CI — if you liked a behavior, you should have put a test on it.
- **Churn Rule**: the expert infra team migrates its users itself (ideally with tooling); never broadcast migration work to thousands of customers.
- **Shift left**: defects get exponentially cheaper the earlier they're caught — layer IDE → static analysis → presubmit → review → CI → production.
- **Code is a liability**: functionality is the asset; every line is carrying cost. Deleting and deprecating are first-class engineering work (design systems for their own decommissioning).

### Culture: humility, respect, trust
All team dysfunction traces to a deficit in one of the **three pillars**. The **Genius Myth** is false — software is a team sport; hiding work increases risk (**bus factor**, late feedback). Fail fast, hold **blameless postmortems**, and build **psychological safety** — it is the prerequisite for knowledge sharing. Prefer written, canonical, discoverable knowledge (docs as code, go/ links) over tribal knowledge; apply **Chesterton's fence** before deleting what you don't understand.

### Leadership: serve, then scale
**Servant leadership**: remove obstacles, don't command. Motivate through autonomy, mastery, purpose — not carrots and sticks. At scale, the **Three Always**: *Always Be Deciding* (identify blinders → name trade-offs → decide, then iterate), *Always Be Leaving* (build a self-driving team that survives your bus), *Always Be Scaling* (protect attention; do the top 20% of tasks, delegate the middle, drop the rest).

### Measurement: GSM
Before measuring anything, ask if anyone will act on the result — if not, don't measure. Derive **Goals → Signals → Metrics** in that order to avoid the **streetlight effect**; triangulate quantitative logs with qualitative surveys, and when they disagree, distrust the numbers. Never metric individual engineers.

### Process: rules, review, docs
Style rules must **pull their weight**; **optimize for the reader**, not the writer; automate every checkable rule and stop debating trivia. Code review needs exactly three bits — **LGTM** (peer comprehension), **ownership** approval, **readability** certification — kept fast via small (~200-line) changes and "approve when it improves, not when perfect". Documentation is code: owned, reviewed, canonical, dated.

### Testing: the pyramid with teeth
Classify tests by **size** (resource limits: small/medium/large) and **scope**; default to the smallest test that validates the behavior; mix ~80/15/5. Flakiness >1% destroys trust. Unit tests should be **unchanging** (only behavior changes touch them), go through **public APIs**, assert **state not interactions**, test **behaviors not methods**, and stay **DAMP not DRY**. For doubles: real implementation > contract-tested **fake** > stub > interaction testing. Larger tests buy back the fidelity doubles lose — structure them as SUT / data / action / verification.

### Source & builds: One Version, one trunk
The **One-Version Rule**: for every dependency, exactly one allowed version — choice creates diamond dependencies. **Trunk-based development** with feature flags beats long-lived branches; release branches are cherry-pick-only and abandoned, never merged back. Builds are pure functions: artifact-based (Bazel model), hermetic, reproducible, cacheable. **SemVer is an estimate, not proof** — trust CI evidence.

### Sustained velocity: CI/CD and scale tooling
**CI is alerting for code**: fast, reliable presubmits; the rest post-submit; rollback first, fix forward later. Release on a **train** — when releasing hurts, do it more often and cheaper, never slower; gate exposure by **staged rollout** behind **flag guards**. Mechanical changes beyond ~500 edits go through **LSC tooling** (generate, shard, batch-test, global-approve). Fleet-wise: **cattle, not pets** — for machines and commits alike.

---

## Chapter Index

| # | Title | Key Frameworks |
|---|-------|----------------|
| [ch01](chapters/ch01-what-is-software-engineering.md) | What Is Software Engineering? | programming over time, Hyrum's Law, Beyoncé/Churn Rules |
| [ch02](chapters/ch02-how-to-work-well-on-teams.md) | How to Work Well on Teams | humility/respect/trust, bus factor, blameless postmortems |
| [ch03](chapters/ch03-knowledge-sharing.md) | Knowledge Sharing | psychological safety, Chesterton's fence, go/ links |
| [ch04](chapters/ch04-engineering-for-equity.md) | Engineering for Equity | build with everyone, design for least-like-you user |
| [ch05](chapters/ch05-how-to-lead-a-team.md) | How to Lead a Team | servant leadership, autonomy/mastery/purpose, up-or-out |
| [ch06](chapters/ch06-leading-at-scale.md) | Leading at Scale | Three Always, self-driving team, 20/60/20 |
| [ch07](chapters/ch07-measuring-engineering-productivity.md) | Measuring Engineering Productivity | GSM, QUANTS, triage gate |
| [ch08](chapters/ch08-style-guides-and-rules.md) | Style Guides and Rules | rules pull weight, optimize for reader, style arbiters |
| [ch09](chapters/ch09-code-review.md) | Code Review | LGTM/ownership/readability bits, small changes |
| [ch10](chapters/ch10-documentation.md) | Documentation | docs like code, five doc types, know your audience |
| [ch11](chapters/ch11-testing-overview.md) | Testing Overview | test sizes, 80/15/5, Beyoncé Rule, flakiness |
| [ch12](chapters/ch12-unit-testing.md) | Unit Testing | unchanging test, behaviors not methods, DAMP |
| [ch13](chapters/ch13-test-doubles.md) | Test Doubles | real>fake>stub>interaction, contract tests |
| [ch14](chapters/ch14-larger-testing.md) | Larger Testing | SUT/data/action/verification, record/replay |
| [ch15](chapters/ch15-deprecation.md) | Deprecation | advisory vs compulsory, code as liability |
| [ch16](chapters/ch16-version-control-and-branch-management.md) | Version Control & Branch Management | One-Version Rule, trunk-based development |
| [ch17](chapters/ch17-code-search.md) | Code Search | five search intents, Kythe, latency budgets |
| [ch18](chapters/ch18-build-systems-and-build-philosophy.md) | Build Systems & Build Philosophy | artifact-based builds, hermeticity, 1:1:1 |
| [ch19](chapters/ch19-critique-googles-code-review-tool.md) | Critique: Google's Code Review Tool | attention set, three-part scoring |
| [ch20](chapters/ch20-static-analysis.md) | Static Analysis | effective false positives, Tricorder criteria |
| [ch21](chapters/ch21-dependency-management.md) | Dependency Management | four models, SemVer limits, MVS, Live at Head |
| [ch22](chapters/ch22-large-scale-changes.md) | Large-Scale Changes | LSC process, Rosie, 500-edit rule |
| [ch23](chapters/ch23-continuous-integration.md) | Continuous Integration | CI is alerting, presubmit vs post-submit, TAP |
| [ch24](chapters/ch24-continuous-delivery.md) | Continuous Delivery | flag guards, release trains, staged rollout |
| [ch25](chapters/ch25-compute-as-a-service.md) | Compute as a Service | cattle not pets, Borg, choosing a compute service |

## Topic Index

- **Beyoncé Rule** → ch01, ch11
- **Bias & inclusive design** → ch04
- **Branch management / feature flags** → ch16, ch24
- **Build systems (Bazel, hermeticity)** → ch18
- **Bus factor / SPOF** → ch02, ch03, ch06
- **CI / continuous build** → ch23
- **Code review (process)** → ch09; (tooling) → ch19
- **Code search / navigation** → ch17
- **Culture & teamwork** → ch02, ch03
- **Dependency management / SemVer** → ch21
- **Deprecation & turndown** → ch15
- **Deployment / releases** → ch24
- **Documentation** → ch10
- **Hyrum's Law** → ch01, ch21, ch22, ch25
- **Knowledge sharing / mentorship** → ch03
- **Large-scale changes / refactoring at scale** → ch22
- **Leadership (team)** → ch05; (org/scale) → ch06
- **Metrics & productivity** → ch07
- **Monorepo / One-Version Rule** → ch16, ch18, ch21
- **Postmortems** → ch02
- **Serverless / Kubernetes / compute** → ch25
- **Static analysis** → ch20
- **Style guides & linting** → ch08, ch20
- **Test doubles (mocks, fakes, stubs)** → ch13
- **Testing strategy / test sizes** → ch11; unit → ch12; integration/e2e → ch14
- **Trunk-based development** → ch16

## Supporting Files

- [glossary.md](glossary.md) — all key terms with definitions
- [patterns.md](patterns.md) — all techniques and design patterns
- [cheatsheet.md](cheatsheet.md) — decision rules, thresholds, tells & smells

---

## Scope & Limits

This skill covers the book content only (first edition, 2020). For hands-on implementation in your codebase, combine with project-specific tools. For DevOps metrics science see the `accelerate` skill; for team dynamics see `peopleware`; for schedule/organization classics see `mythical-man-month`.
