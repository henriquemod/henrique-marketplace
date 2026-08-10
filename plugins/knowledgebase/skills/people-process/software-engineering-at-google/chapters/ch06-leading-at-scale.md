# Chapter 6: Leading at Scale

## Core Idea
Leading a team of teams means going "broad" instead of "deep": your effectiveness stops coming from technical detail and starts coming from three disciplines — the "three Alwayses of leadership": Always Be Deciding, Always Be Leaving, Always Be Scaling.

## Frameworks Introduced
- **The Three Always of Leadership**: Always Be Deciding, Always Be Leaving, Always Be Scaling.
  - When to use: any time your scope grows past a single team and you can no longer own the technical details.
  - How: treat each as a continuous discipline, not a one-time act — keep making trade-off decisions, keep engineering yourself out of the critical path, keep compressing your work to absorb new responsibility.
  - Why it works / failure mode: it replaces "do everything yourself, perfectly" with iterative, self-propagating leadership; the failure mode is slipping into reactive firefighting and becoming a single point of failure.
- **Always Be Deciding (Identify Blinders → Identify Trade-offs → Decide, Then Iterate)**: the three-step loop for ambiguous problems.
  - When to use: important problems with no "silver bullet" answer.
  - How: (1) Use fresh eyes to spot the assumptions ("blinders") the incumbents can no longer see; (2) name every trade-off explicitly and explain it to everyone; (3) pick the best balance *for this month*, then rebalance next month. Lower the stakes by framing decisions as reversible experiments to avoid analysis paralysis.
- **Always Be Leaving / the Self-Driving Team**: build an organization that solves the problem without you (Bharat Mediratta's dictum).
  - When to use: whenever the vacation test fails — you check work email on vacation because things would fall apart otherwise.
  - How: (1) divide the problem space into subproblems with loose, adaptable team boundaries; (2) delegate subproblems to grow self-sufficient leaders — ask "Am I really the only one who can do this?" before doing any task yourself; (3) then iterate with minimal, precise adjustments ("chalk-mark" macromanagement: 95% observation and listening, 5% critical taps).
- **Always Be Scaling (the Cycle of Success)**: Analysis → Struggle → Traction → Reward — where the reward for success is *more* work, forcing a **compression stage** (do the old problem with half the people in half the time).
  - When to use: every time success brings a new adjacent problem without new headcount.
  - How: expect the spiral; deliberately compress solved problems, protect your time/attention/energy, and treat scaling yourself as part of the job.
- **The 20/60/20 rule (Marie Kondo applied to tasks)**: identify the top 20% of balls only you can catch, focus strictly on those, and deliberately drop the other 80%.
  - When to use: when your inbox and escalations feel like a denial-of-service attack on your attention.
  - How: bottom 20% = ignore/delete; middle 60% = let subleaders pick them up (truly critical items migrate back up to you anyway); top 20% = the only things you work on.

## Key Concepts
- **Ambiguous problem**: a problem with no obvious (perhaps no) solution that must be explored, navigated, and wrestled under control — the core object of senior leadership.
- **Blinders**: unexamined assumptions held by people steeped in a problem for years ("this is how we've always done it").
- **Single point of failure (SPOF) / bus factor**: the number of people who'd have to disappear before the project is doomed; a leader must not be the "1".
- **Servant leadership at scale**: same posture as Chapter 5, just serving a larger group at a higher level of abstraction.
- **Compression stage**: the phase after success when existing work must shrink to make room for the new problem.
- **Important vs. urgent (Eisenhower)**: "The urgent are not important, and the important are never urgent" — reactive mode eats important strategy work.
- **Macromanagement**: iterative, thoughtful, minimal course correction — the opposite of micromanaging your now self-driving org.
- **Problem-anchored team identity**: teams should own an evergreen problem ("we provide version control"), never a specific solution/product ("we run the Git repos").

## Mental Models
- Think of leadership as "seeing the forest through the trees": engineers chop trees (write code); you map the path through the forest and assign the tree-cutting.
- Think of your org as a blimp: watch and listen most of the week, then make one small chalk-mark tap to adjust course ($1 for the chalk, $9,999 for knowing where to put it).
- Use the vacation test when auditing yourself for SPOF-ness: if a week fully disconnected would break things, you have organization-building to do.
- Think of "Good, Fast, Cheap — pick two" as a general trade-off triangle: naming the hidden third axis (as with Search latency) is often the leadership breakthrough.
- Fight impostor syndrome by pretending you're temporarily subbing for an expert on vacation — it removes personal stakes and grants permission to fail and learn.

## Anti-patterns
- **Doing tasks because you're fastest at them**: efficient today, but it starves your leaders of training and keeps you in the critical path.
- **Micromanaging a self-driving org**: continuous course corrections re-create the SPOF you just escaped.
- **Anchoring team identity to a product/solution**: the team digs in and defends its solution against better ones because it has become their self-worth.
- **Pure reactive mode**: 100% urgent, 0% important; the meta-strategy that only you can build never gets written.
- **Recurring "code yellow" heroics**: emergency pushes treat symptoms; gains evaporate in months unless the underlying trade-off is made a first-class goal.
- **Skipping energy management**: bad-mood leadership does active damage — better to take the mental-health day than send the email you'll regret.

## Worked Example
Web Search latency. For a decade, thousands of quality improvements (richer results, images, interactive elements) slowly poisoned the commons: page latency crept up until it canceled out the engagement gains from quality itself. The incumbent blinder: "the only fix is a periodic latency code yellow" — which worked for a month or two before latency crept back. Leadership stepped back and re-drew the trade-off space as a triangle: Good (Quality), Fast (Latency), Cheap (Serving Capacity) — pick two. Latency had never been a full citizen in the calculus. Once promoted to a first-class goal, data scientists built a metric pitting quality-driven short-term engagement gains against latency-driven long-term engagement damage, enabling quantitative launch/no-launch decisions — rebalanced monthly (Always Be Deciding). The problem was then subdivided: some teams attacked latency *symptoms* (optimize the codebase), others attacked *causes* (metrics gaps, analysis tools, developer education) — and teams owned the problems, not specific solutions (Always Be Leaving).

## Key Takeaways
1. Treat every big decision as this month's best trade-off balance, not a permanent answer — and tell your teams the decision is reversible to keep them iterating.
2. Before doing any task yourself, ask "Am I really the only one who can do this?" — if not, delegate it even though you'd be faster.
3. Each day, ask "What can I do that nobody else on my team can do?" — usually: strategy, air cover from politics, culture, and managing up.
4. Assign teams evergreen problems, not products; solutions die, well-chosen problems don't.
5. Deliberately drop the bottom 80% of your task pile; trust that middle-60% items that truly matter will boomerang back into your top 20%.
6. Schedule protected blocks for important-but-not-urgent work, delegate the urgent, and pick a tracking system that actually sticks.
7. Guard energy like time: real (disconnected) vacations and weekends, 90-minute-cycle breaks, and mental-health days when your mood would poison the room.

## Connects To
- **Ch 5 (How to Lead a Team)**: extends servant leadership from one team to a team of teams; the "leader of leaders" role.
- **Ch 7 (Measuring Engineering Productivity)**: the Search latency metric work shows the data-driven decision-making Ch 7 systematizes.
- **Eisenhower Matrix / Covey**: the important-vs-urgent distinction underpinning the time-management techniques.
- **Getting Things Done (David Allen) & Kondo's tidying method**: external systems the authors adapt for leader task triage.
- **Debugging Teams (Fitzpatrick & Collins-Sussman)**: source of the chalk-mark/blimp macromanagement parable.
