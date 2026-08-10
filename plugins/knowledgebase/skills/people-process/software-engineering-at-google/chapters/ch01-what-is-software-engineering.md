# Chapter 1: What Is Software Engineering?

## Core Idea
Software engineering is "programming integrated over time": what separates it from programming is time (code must survive change), scale (organizations and codebases must grow sustainably), and the trade-offs you must decide with imperfect data.

## Frameworks Introduced
- **Software engineering is programming integrated over time**: programming is the immediate act of producing code; software engineering is the policies, practices, and tools that keep that code useful for its whole life span while a team collaborates on it.
  - When to use: to decide which practices a project actually needs — integration tests, CD, SemVer, and dependency management matter for long-lived code, not for a script that dies tomorrow.
  - How: (1) Ask "What is the expected life span of this code?" — answers vary by a factor of ~100,000, from hours to decades. (2) Place the project on that spectrum. (3) Adopt only the sustainability practices proportionate to that life span. (4) Somewhere between 5 and 10 years, every project crosses the transition where it must react to changing externalities.
  - Why it works / failure mode: it prevents both under-engineering long-lived systems and gold-plating throwaway code. Failure mode: assuming one set of "best practices" applies universally across the spectrum.

- **Hyrum's Law**: "With a sufficient number of users of an API, it does not matter what you promise in the contract: all observable behaviors of your system will be depended on by somebody."
  - When to use: any time you change software others depend on, or estimate the cost of such a change.
  - How: treat it like entropy — it can be mitigated, never eradicated. (1) Be explicit about interface promises. (2) Assume every observable behavior (ordering, timing, error text) has dependents anyway. (3) Price the breakage-investigation cost into any change. (4) Where possible, randomize incidental behaviors (e.g., hash ordering) so dependencies can't form — knowing even that can be depended on.
  - Why it works / failure mode: it converts wishful thinking ("we documented it, so we can change it") into realistic change planning. Failure mode: ignoring it until a "backward-compatible" upgrade breaks half the company.

- **The scaling-policy test**: judge every repeated organizational task by whether human effort scales sublinearly with organization/codebase growth.
  - When to use: evaluating any policy or process the organization must do repeatedly (deprecations, merges, upgrades, reviews).
  - How: imagine the organization 10x or 100x larger. Does the work a single engineer must do grow with org size or codebase size? If yes, and there's no automation or optimization mechanism, the policy doesn't scale — replace it (e.g., Churn Rule, Beyoncé Rule below).

- **The Churn Rule**: infrastructure teams must migrate their users to new versions themselves, or upgrade in place backward-compatibly — never push migration work onto every customer team.
  - When to use: deprecating or upgrading widely used internal infrastructure.
  - How: a dedicated group of experts learns the whole migration problem once and applies it everywhere, gaining economies of scale; forcing every user team to migrate means each does a worse job, then throws the knowledge away. Expertise scales better.

- **The Beyoncé Rule**: "If a product experiences outages or other problems as a result of infrastructure changes, but the issue wasn't surfaced by tests in our Continuous Integration (CI) system, it is not the fault of the infrastructure change." Colloquially: "If you liked it, you should have put a CI test on it."
  - When to use: enabling infrastructure teams to change shared code safely at scale.
  - How: one-off bespoke tests outside common CI don't count; infra teams only answer for breakage visible in CI, so they never need to hunt down every affected team to ask how to run their tests.

- **Shifting left**: find problems earlier in the developer workflow (conception → design → implementation → review → testing → commit → canary → production); the further left a defect is caught, the cheaper the fix.
  - When to use: deciding where to invest in quality tooling (static analysis, review, tests).
  - How: layer defense-in-depth so no single check must be perfect; prefer checks that fire before commit, when the author still holds full context.

## Key Concepts
- **Sustainability (software)**: for the expected life span of your code, you are *capable* of reacting to whatever valuable change comes along — you may choose not to, but you must be able to.
- **Expected life span**: the maintenance lifetime of code, varying by a factor of ~100,000 (minutes to decades), which determines which practices apply.
- **Technical debt (hand-wavy definition)**: things that "should" be done but aren't yet — the delta between your code and what you wish it was.
- **"Clever" as a diagnostic**: "It's programming if 'clever' is a compliment, but it's software engineering if 'clever' is an accusation."
- **Scalable (informal)**: sublinear scaling with regard to human interactions as org/codebase grows.
- **Boiled-frog problem**: slow-worsening process costs (build times, repo pulls) that never present a single crisis moment, so nobody reacts.
- **Jevons Paradox**: consumption of a resource may increase in response to greater efficiency in its use (e.g., distributed builds breeding build-graph bloat).
- **Cost**: not just money — financial, resource, personnel, transaction, opportunity, and societal costs all count; in software, personnel cost usually dominates.
- **Codebase flexibility factors**: expertise, stability, conformity, familiarity, and policy — the five factors that make repeated upgrades cheap.

## Mental Models
- Think of Hyrum's Law as entropy: you can't repeal it, but every change discussion must account for it.
- Use the "10x/100x org" thought experiment when assessing any policy: if per-engineer work grows with org size, the policy is a scaling time bomb.
- Think of the first big upgrade as the most expensive one ever: hidden assumptions, no experience, years of change at once. Doing upgrades more frequently makes each one cheaper — code that survives several upgrades stops depending on implementation nuances and depends on the real abstraction.
- Use the fork-vs-depend test when time and scale conflict: short life span and provably limited scope favor forking; anything crossing time or project boundaries (data structures, serialization formats, network protocols) favors shared dependencies, because a security patch to N forks costs N investigations.

## Anti-patterns
- **"Never again" upgrades**: after one painful upgrade, freezing on old versions or rewriting from scratch — stagnation compounds cost (Google estimated ~25% wasted compute and unpatched security exposure from a hypothetical decade-old compiler).
- **Deadline-driven deprecation ("we delete old Widget on August 15th")**: pushes migration work onto every customer team; fails as the dependency graph deepens.
- **Per-team dev branches to "control" merges**: overhead grows with branch count; works at 5–10 branches, collapses at organizational scale.
- **"Because I said so" decisions**: decisions need a reason — legal/customer necessity or best current evidence; aim for consensus, not unanimity, with clear deciders and escalation paths.
- **Assuming nothing will change**: unless you're pure C against POSIX, dependencies, security disclosures (Heartbleed, Meltdown/Spectre), and hardware-efficiency shifts will force change eventually.

## Worked Example
**The 2006 compiler upgrade.** Google had several thousand engineers and hadn't upgraded compilers in about five years; most code had only ever seen one compiler version. A mostly-volunteer team attempted the upgrade and found the codebase riddled with Hyrum's Law dependencies on that specific compiler's quirks (e.g., std-namespace issues, a std::string optimization change that pessimized Google's usage). With no CI system and no Beyoncé Rule, they couldn't gauge impact ahead of time and risked blame for regressions. The upgrade was extremely painful — but instead of concluding "never again," Google invested in automation (one human does more), consolidation/consistency (low-level changes have limited scope), and expertise (few humans do more). Result: compiler upgrades that once took years of pain now ship routinely — for some languages every week or two — with a constant number of engineers despite a much larger codebase.

## Key Takeaways
1. Ask "how long will this code live?" before choosing practices — a factor of 100,000 separates the ends of the spectrum, and no practice set fits both.
2. Sustainability means capability to change, not obligation to change; losing the capability is a high-risk bet that change never becomes critical.
3. Plan around Hyrum's Law: every observable behavior of a widely used API will be depended on, whatever the contract says.
4. Make every repeated task scale sublinearly in human effort; policies (Churn Rule, Beyoncé Rule) are your main tool for that.
5. Upgrade often — frequency makes each upgrade cheaper, and expertise plus economies of scale beat distributed suffering.
6. Watch for boiled frogs: slowly degrading build/VCS/process costs never announce a crisis; monitor them deliberately.
7. Decide from evidence, admit mistakes, and revisit decisions as data changes — leaders who admit mistakes are more respected, not less.

## Connects To
- **Ch 3 (Knowledge Sharing)**: expertise and shared forums as scaling mechanisms ("knowledge is viral, experts are carriers").
- **Ch 4 (Engineering for Equity)**: societal costs as a first-class cost category at billion-user scale.
- **Ch 15/16/21 (Deprecation, Version Control, Dependency Management)**: the Churn Rule, trunk-based development, and SemVer concerns introduced here are developed there.
- **The Mythical Man-Month (Brooks)**: the original treatment of human-scaling problems in software organizations.
- **SRE's "toil" concept**: familiarity-driven automation of upgrades mirrors SRE's elimination of toil.
