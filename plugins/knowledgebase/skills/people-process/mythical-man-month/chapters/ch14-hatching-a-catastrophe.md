# Chapter 14: Hatching a Catastrophe

## Core Idea
"How does a project get to be a year late? … One day at a time." Disasters come from termites, not tornadoes: imperceptible daily slippage. The defenses are knife-edge milestones, critical-path schedules, hustle, and reporting structures that get true status past the first-line manager's rug.

## Frameworks Introduced
- **Concrete milestones (100-percent events)**: milestones must be *concrete, specific, measurable events, defined with knife-edge sharpness*. Counterexamples: coding is "90 percent finished" for half of the total coding time; debugging is "99 percent complete" most of the time; "planning complete" can be proclaimed at will. Real ones: "specifications signed by architects and implementers," "source coding 100 percent complete, keypunched, entered into disk library," "debugged version passes all test cases."
  - Sharpness beats verifiability: a man rarely lies about milestone progress *if the milestone is so sharp he can't deceive himself*. The fuzzy milestone is "a millstone that grinds down morale, for it deceives one about lost time until it is irremediable."
- **Estimating behavior under way** (two government-contractor studies): (1) estimates made before an activity starts don't significantly change as the start nears, however wrong; (2) *over*estimates of duration come steadily down during the activity; (3) *under*estimates don't change until about **three weeks before scheduled completion**. Implication: you will not be warned by revised estimates — you need sharp milestones.
- **Hustle**: great teams, like great ballplayers, run faster than necessary, move sooner than necessary, try harder than necessary — the cushion that absorbs routine mishaps. "One must get excited about a one-day slip," because a year is lost one day at a time.
- **The PERT / critical-path chart**: shows who waits for what, who is on the critical path (where any slip moves the end date), and how much an activity can slip before joining it. *The preparation is the most valuable part of its use* — laying out the network forces very specific planning very early; "the first chart is always terrible, and one invents and invents in making the second one." It also answers the demoralizing excuse "the other piece is late anyhow."
- **Under the rug** (getting true status): the first-line manager rationally hides solvable problems; the boss needs both *action* information (exceptions requiring his action) and *status* information (education). Two techniques, both required:
  1. **Reduce role conflict**: distinguish action from status; discipline yourself never to act on problems your managers can solve, and *never* while explicitly reviewing status (the boss who phones orders mid-report "squelches full disclosure"). Label meetings **status-review** vs **problem-action** and behave accordingly.
  2. **Yank the rug off**: scheduled milestone-vs-actual reports reviewed in meetings (part of the project each week, full rounds monthly); overdue items become the agenda; the component manager explains, forecasts, and asks for help.
- **Scheduled vs. estimated dates** (Vyssotsky): carry both in the milestone report. *Scheduled* dates belong to the project manager (a consistent, a priori reasonable plan); *estimated* dates belong to the lowest-level manager with cognizance. The PM "has to keep his fingers off the estimated dates" — the emphasis is accurate, unbiased estimates, neither palatably optimistic nor self-protectively conservative. Then he "can see quite a ways into the future where he is going to be in trouble."
- **Plans and Controls team**: a small (1–3 person) staff extension of the boss that handles all milestone paperwork, asks line managers for dates and completions, and renders imperceptible delays visible. "The early warning system against losing a year, one day at a time" — worth far more than the same people writing product code. (OS/360's, under Pietrasanta, was respected despite an inherently irritant role.)

## Key Concepts
- **Termites, not tornadoes**: major calamities mobilize the team; day-by-day slips (a sick key man, a lightning strike, a late disk) are harder to recognize, prevent, and make up.
- **Status vs. action information**: mixing them teaches managers to hide.
- **The calculated wet blanket**: measured responses dampen hustle — yet some calculation is needed to know *which* one-day slips matter; that's what the network schedule is for.

## Mental Models
- **If nobody can deceive himself, nobody deceives the boss.** Design milestones for self-honesty first.
- **Review the chart, not the vibes**: the milestone report is the meeting agenda; everyone already knows the questions.

## Anti-patterns
- **Percent-complete reporting** ("90% coded", "99% debugged").
- **Boss-grabs-the-ball**: acting on status reports, guaranteeing sanitized future reports.
- **PM nudging estimates**: pressuring lowest-level estimates toward the plan, destroying the early-warning signal.
- **"We can make it up later"**: uncalibrated tolerance of one-day slips off and on the critical path alike.

## Key Takeaways
1. Define every milestone as a knife-edge, 100-percent event.
2. Expect underestimates to stand until ~3 weeks before the date; don't wait for revised estimates to warn you.
3. Build the PERT chart for the planning it forces; use it to kill "the other piece is late anyway."
4. Split status meetings from action meetings and keep your hands off solvable problems — then yank the rug with scheduled milestone reviews.
5. Keep scheduled and estimated dates separate, and staff a small Plans and Controls group as your early-warning system.

## Connects To
- **Ch 2**: gutless estimating creates the schedules these techniques must then defend.
- **Ch 10**: the milestone report is the "when" document under management.
- **Ch 6**: conferences and courts are the architectural sibling of status/action meeting discipline.
