# Chapter 2: The Mythical Man-Month

## Core Idea
More software projects have gone awry for lack of calendar time than for all other causes combined — because we estimate optimistically, confuse effort with progress (the man-month myth), defend estimates gutlessly, monitor progress poorly, and respond to slippage by adding people, which makes it worse.

## Frameworks Introduced
- **The Man-Month Myth**: cost varies as men × months; *progress does not*. The man-month as a unit of job size "is a dangerous and deceptive myth" — it implies men and months are interchangeable.
  - When to use: any time a schedule is derived by dividing effort by headcount.
  - How: classify the task first. (1) *Perfectly partitionable* (reaping wheat): men and months trade evenly. (2) *Unpartitionable/sequential* (bearing a child takes nine months no matter how many women are assigned): more effort has **no** schedule effect — debugging is mostly like this. (3) *Partitionable but needing communication*: add training (linear in workers) plus intercommunication (**n(n−1)/2** pairwise) to the work. (4) *Complex interrelationships*: communication effort can fully counteract partitioning — adding men *lengthens* the schedule.
- **Brooks's Law**: "**Adding manpower to a late software project makes it later.**" (Brooks flags it as an outrageous oversimplification, but it names the regenerative dynamic.)
- **Brooks's scheduling rule of thumb**: **1/3 planning, 1/6 coding, 1/4 component test and early system test, 1/4 system test with all components in hand.** Half the schedule goes to testing of completed code; coding — the easy part to estimate — gets only a sixth.

## Key Concepts
- **Optimism**: "all will go well / each task takes only as long as it ought to" — false for a chain of many tasks even if plausible for one, since the probability that *every* task goes well is vanishingly small.
- **Sayers's three stages of creation** (idea, implementation, interaction): our ideas are incomplete, which only shows during implementation; because our medium is tractable we expect few implementation difficulties — hence pervasive, unjustified optimism.
- **Gutless estimating**: false scheduling to match the patron's desired date; an omelette promised in two minutes either comes late or comes raw — turning up the heat burns it.
- **Regenerative schedule disaster**: adding people → training + repartitioning + more system test → later still → temptation to add more. "Therein lies madness."

## Mental Models
- **Sequential constraints set months; independent subtasks set maximum men.** From these two you can derive workable schedules with fewer men and more months — never with more men and fewer months.
- **Testing is the most mis-scheduled phase, and it fails at the worst time**: the slip surfaces at the end, when the project is fully staffed (max cost-per-day) and secondary costs (dependent business) are highest. Budget system test fully in the original schedule.
- **Take no small slips** (P. Fagg): when rescheduling, allow enough time that the work can be done thoroughly and rescheduling won't recur.

## Anti-patterns
- **Estimating by effort ÷ headcount** on communication-heavy work.
- **Dousing the fire with gasoline**: adding manpower to a late project as the reflexive first response.
- **Small-slip rescheduling**: repeated tiny extensions that guarantee another reschedule.
- **Silent trimming**: refusing to formally cut scope, then watching hasty design and incomplete testing cut it for you.

## Worked Example
A task is estimated at 12 man-months: 3 men × 4 months, with milestones A–D monthly. Milestone A actually takes two months. Options: (1) assume only the first part was misestimated → 9 man-months remain in 2 months → add 2 men; (2) assume the whole estimate was low → 18 man-months remain → add 6 men; (3) reschedule ("take no small slips"); (4) trim the task. Brooks traces option 1: the 2 new hires need a month of training *from* the experienced men (3 man-months of unplanned work), the 3-way partition must be redone 5 ways, work is lost, system test lengthens — the product is **just as late as if no one had been added**, and the team is now 7+, changing team dynamics in kind. Rescheduling with the original three, unaugmented, yields a better product sooner.

## Key Takeaways
1. Progress ≠ effort. Never treat men and months as interchangeable on systems work.
2. Schedule 1/3 planning, 1/6 coding, 1/2 testing — and defend the testing half.
3. An estimate backed by hunches still beats a wish-derived one; stiffen your backbone until estimating has a data basis.
4. When late: reschedule generously or trim formally. Adding people to the unaltered task is disastrous.
5. Communication cost grows as n(n−1)/2 — it quickly dominates the gains of partitioning.

## Connects To
- **Ch 3**: the surgical team attacks the n(n−1)/2 term by putting fewer minds on the design.
- **Ch 7**: organization exists to reduce the communication burden this chapter quantifies.
- **Ch 8**: data confirming that effort grows as a power of size (~size^1.5).
- **Ch 14**: how to see the slippage early enough to act.
