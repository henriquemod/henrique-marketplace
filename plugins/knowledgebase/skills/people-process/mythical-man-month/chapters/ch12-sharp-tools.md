# Chapter 12: Sharp Tools

## Core Idea
Projects run like machine shops — each master hoarding personal tools — are foolish: the manager must fund common tools *and* give each team its toolsmith, plan target and vehicle machines deliberately, run a controlled program library, and adopt the two most powerful tools of all: high-level language and interactive programming.

## Frameworks Introduced
- **Common tools + a toolsmith per team**: individualized tools hamper communication, technology change makes tool lifetime short, and common development is more efficient — but specialized needs and personal preferences also demand per-team tools. Resist the temptation to centralize *all* toolmakers: the team toolsmith exists to serve *his* surgeon "without regard to any other team's needs."
- **Target vs. vehicle machines**: the target machine is what software is written *for*; vehicle machines provide the services used in *building* it. Budget both.
  - Target time scheduling: expect an S-curve (OS/360's early S/360s "sat idle, month after month; then all at once all 16 systems were fully loaded"). After trying centralized batch scheduling with 4-hour turnaround, **allocating machine time in substantial blocks** (a 15-man sort team given the system for a 4–6 hour block, subscheduling themselves) proved far better: "ten shots in a six-hour block are far more productive than ten shots spaced three hours apart, because sustained concentration reduces thinking time."
- **The dependable simulator**: *dependable is not the same as accurate*. A logical simulator gives a debugging vehicle before real hardware exists — and remains valuable after, because new hardware "does not work as defined, does not work reliably, and does not stay the same from day to day," and uncertainty "robs one of incentive to dig diligently in his code for a bug — it may not be there at all."
- **The controlled program library** (Crowley's OS/360 system — "one of the best-done things in the OS/360 effort"): three sublibraries with formal promotion:
  1. **Playpen**: each programmer's own area — no restrictions.
  2. **System integration sublibrary**: on submission, the copy belongs to the integration manager; the original programmer can no longer change it without permission.
  3. **Current version sublibrary**: promoted when ready for wide use; "sacrosanct, touched only to fix crippling bugs."
  - The two important notions: **control** (copies belong to managers who alone authorize change) and **formal separation and progression** — applicable to documentation as well as programs. "An indispensable technology."
- **High-level language + interactive programming** — "the most important two tools for system programming today"; "only inertia and sloth prevent universal adoption." HLL: productivity (integral factors — Ch 8's ~5×) and debugging speed (fewer bugs — a whole level of error exposure removed; easier to find — compiler diagnostics, easy snapshots). Classical objections (can't do what I want; object code too big; too slow) all fail on the evidence; hand-replace the hot 1–5% after debugging if needed. Interactive: Harr's Bell Labs data shows conversational programming roughly **doubles** productivity (e.g. 8,000 vs ~4,000 instructions/man-year on comparable ESS support work).

## Key Concepts
- **The debug machine spec** (1975 flavor, the principle endures): not fast, but big memory, big online storage, fast terminals — and *instrumented*, so counts and measurements of program parameters are automatic (memory-use patterns diagnose weird behavior).
- **Compiler/assembler on the vehicle**: compile on the dependable machine, test object code there first, then move to simulator and target.
- **Documentation system**: "among all tools, the one that saves the most labor may well be a computerized text-editing system."
- **Performance simulator**: "Better have one. Build it outside-in… Start it very early. Listen to it when it speaks." (It caught OS/360's five-statements-per-minute disaster — Ch 9.)
- **Graveyard-shift truth**: block-time debugging "has always been so in practice, though never in theory" — predawn productivity endures because it is sustained-concentration scheduling.

## Mental Models
- **Tools are a management line item**: adopt a philosophy, set aside resources, and plan the facility — don't let tooling emerge from hoarding.
- **Batch the machine, not the man**: schedule people onto sustained blocks; utilization may dip, productivity rises.

## Anti-patterns
- **The locked toolbox**: personal editors, sorts, dumps, and utilities as "visible evidences of personal skills."
- **Centralizing team toolsmiths** for "efficiency."
- **Debugging on the shifting base**: chasing possible-hardware bugs on early machines instead of the dependable simulator.
- **Uncontrolled program copies**: anyone able to change anything at any stage of integration.

## Key Takeaways
1. Fund common tools centrally AND keep a toolsmith on each team.
2. Plan target-machine demand for the S-curve; allocate debugging time in big blocks.
3. Keep a dependable (not necessarily accurate) simulator and vehicle machines; distrust early hardware.
4. Run playpen → integration → current-version library promotion with single-owner change control.
5. Use the highest-level language available and interactive debugging: ~5× and ~2× levers respectively.

## Connects To
- **Ch 3**: the toolsmith role on the surgical team.
- **Ch 8**: the productivity data behind the HLL and interactive claims.
- **Ch 13**: the library's control notions reappear as change control during system debugging.
