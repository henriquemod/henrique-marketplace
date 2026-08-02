# Chapter 3: Working Code Isn't Enough (Strategic vs. Tactical Programming)

## Core Idea
Working code isn't enough: your primary goal must be a great design that also happens to work. The strategic approach — continually investing in design — is cheaper than the tactical approach over the long run.

## Frameworks Introduced
- **Strategic Programming (investment mindset)**: don't take the fastest path to finish the current task; invest time to improve the system's design, since most future code is written by extending the existing base.
  - When to use: every programming task — consistency is the point; tactical "exceptions" during crunches become permanent.
  - How: (proactive) explore a couple of alternative designs for each new class and pick the cleanest, imagine future changes and make sure they'll be easy, write good documentation; (reactive) when a design problem surfaces, don't ignore or patch around it — take a little extra time to fix it, making continuous small improvements.
  - Why it works / failure mode: works because complexity is incremental — small continuous investments prevent small problems compounding into big ones, and past investments soon pay for future ones. Failure mode: huge up-front investment (waterfall) — the ideal design emerges in bits and pieces with experience, so big-bang design doesn't work either.
- **The 10–20% Investment Rule**: spend about 10–20% of total development time on design investments, continually.
  - When to use: budgeting design work on any project, including under schedule pressure.
  - How: accept initial projects running 10–20% longer; benefits arrive within a few months, after which you develop at least 10–20% faster than the tactical path and the investment becomes free — past savings cover future investment costs.
- **Tactical vs. Strategic Progress Curves (Figure 3.1)**: tactical starts faster; complexity accumulates and drags its productivity below strategic, which wins for the rest of the system's lifetime.
  - When to use: arguing against "we'll clean it up later" and schedule-pressure shortcuts.
  - How: recognize the crossover comes quickly (months, not years); a badly degraded code base slows development by at least 20%, permanently.

## Key Concepts
- **Tactical programming**: mindset focused on getting something working as fast as possible, accepting small kludges and complexities to finish sooner — makes good design nearly impossible.
- **Strategic programming**: mindset where the primary goal is a great long-term design, which also happens to work.
- **Tactical tornado**: a prolific programmer who pumps out code faster than anyone in a totally tactical fashion; treated as a hero by management, but other engineers must clean up the wake of destruction, making the real heroes look slow.
- **Investment mindset**: slowing down slightly now (proactive design exploration, docs; reactive problem-fixing) to speed up permanently later.
- **Proactive investment**: design work done before problems appear — alternative designs, anticipating change, documentation.
- **Reactive investment**: fixing design mistakes when they become obvious instead of patching around them.
- **Spaghetti threshold**: once a code base turns to spaghetti it is nearly impossible to fix; you pay high development costs for the life of the product.

## Mental Models
- Think of your most important job as facilitating future extensions, not completing the current task — most code is written by extending existing code.
- Think of design investment as compounding interest: 10–20% paid now, repaid within months, then free forever.
- Use the "crunch test": if you're deferring cleanup until "after the crunch", you're on the slippery slope — there is always another crunch; invest today, not tomorrow.
- Think of code quality as a recruiting weapon: the best engineers care deeply about design; a wrecked code base drives them away, leaving mediocre engineers who degrade it further (a self-reinforcing spiral in either direction).

## Anti-patterns
- **Tactical programming**: each task adds "reasonable" bits of complexity; they accumulate, patches beget patches, and soon cleanup would take months no schedule tolerates.
- **The tactical tornado**: extreme tactical output mistaken for heroism; leaves messes others must clean.
- **"We'll fix it after we're successful" (startup rationalization)**: spaghetti is nearly impossible to fix later; the payoff for design comes so quickly that tactics probably won't even speed up the first release.
- **Deferring cleanups past the crunch**: delays become permanent, culture slips tactical, problems grow and get more intimidating, which invites further delay.

## Worked Example
The investment curves plus the startup case study. Figure 3.1: tactical progress leads early by 10–20%, but accumulated complexity bends its curve down; the strategic line overtakes it quickly and stays ahead for the system's lifetime (qualitative, not empirical). Ousterhout pairs this with Facebook — "Move fast and break things", engineers pushing to production in week one — whose code became unstable, under-commented, and painful, forcing the motto change to "Move fast with solid infrastructure". Contrast: Google and VMware, same era, strategic cultures with heavy emphasis on code quality; their technical reputations let them out-recruit everyone for top talent. Lesson: companies can succeed either way, but tactical debt is real, hard to reverse, and it's a lot more fun to work where design matters.

## Key Takeaways
1. Working code is not the goal; a great design that also works is the goal.
2. Invest 10–20% of development time in design, continuously — small and constant beats big and up-front.
3. Make both proactive investments (try alternative designs, anticipate change, document) and reactive ones (fix discovered design problems, never patch around them).
4. Expect the payback within months; degraded code bases cost you at least 20% forever.
5. Don't defer cleanup past the crunch — there's always another crunch, and delayed problems grow scarier.
6. Don't celebrate tactical tornadoes; measure the cleanup cost they externalize onto others.
7. Adopt zero tolerance for added complexity — consistency across every engineer and every change is what keeps the curve bending your way.

## Connects To
- **Ch 2**: complexity is incremental, which is exactly why continuous small investments (and zero tolerance) work.
- **Ch 1**: instantiates "design is a continuous process" as a daily working discipline.
- **Ch 4**: the design investments buy you deep modules and clean interfaces.
- External: technical debt (the curves are a debt-interest model); "boy scout rule"; contrast with waterfall-scale up-front design.
