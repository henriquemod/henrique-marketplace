# Chapter 3: The Surgical Team

## Core Idea
The best programmers are ~10× more productive than the worst, so everyone wants a small sharp team — but a 10-person team is too slow for 5000 man-year systems. Mills's surgical team resolves the dilemma: one mind cuts, many hands support, so you get conceptual integrity *and* manpower.

## Frameworks Introduced
- **The 10:1 productivity spread** (Sackman, Erikson, and Grant): among *experienced* programmers, best:worst averaged about **10:1 on productivity** and **5:1 on speed/space** of the programs; no correlation between experience and performance.
  - When to use: staffing arguments, hiring, and any "just add bodies" plan.
- **The small-sharp-team dilemma**: by consensus a sharp team shouldn't exceed 10 people — but at even 7×7 = 49-fold advantage over the brute-force horde, a 10-man team needs **10 years** for a 5000 man-year job. "Too slow for really big systems."
- **Mills's surgical team** (chief-programmer team): organize each segment's team like a surgical team, not a hog-butchering team — *one does the cutting; the others give every support that enhances his effectiveness*.
  - How (the 10 roles): **surgeon** (chief programmer: specs, designs, codes, tests, documents; great talent, 10 years' experience); **copilot** (alter ego, knows all the code, researches alternatives, insurance against disaster; may write code but is responsible for none); **administrator** (money, people, space, machines; one can serve two teams); **editor** (reworks the surgeon's documentation drafts); **two secretaries**; **program clerk** (logs all runs, keeps the programming-product library — makes programming "from private art to public practice"); **toolsmith** (builds and guarantees the team's tools and services); **tester** (adversary devising system test cases from the specs, assistant devising day-to-day test data); **language lawyer** (master of the language's intricacies; one serves 2–3 surgeons).

## Key Concepts
- **Uno animo**: the system is the product of one mind — or at most two, acting in unison.
- **Conventional 2-person team vs. surgeon–copilot**: conventional partners divide work and are equals (differences of judgment must be compromised, compounded by differences of interest); in the surgical team nothing is divided and the surgeon settles judgments unilaterally.
- **Specialization of function**: the key to the team's efficiency — it radically simplifies the communication pattern.

## Mental Models
- **"Fire the 175 troops"** is tempting but wrong: a 200-person project with 25 manager-grade programmers still can't be replaced by a 25-person team for really large systems — do the arithmetic against the man-years before believing in the small team.
- **Divide minds, not just work.** Scaling works because the number of minds *determining design* is divided by ~7: 200 people on a problem becomes a coordination problem among only 20 surgeons.
- **Public practice over private art**: all runs, programs, and data are team property, visible to all — the clerk's library enforces it.

## Anti-patterns
- **The brute-force horde**: costly, slow, inefficient, conceptually disintegrated systems (OS/360, Exec 8, Scope 6600, Multics, TSS, SAGE — "the list goes on and on").
- **The egalitarian pair on one component**: divided work + equal authority = interface compromises and no conceptual integrity.
- **Skipping the support roles**: making the sharp people do their own clerical work, tooling, and administration burns the scarcest resource.

## Key Takeaways
1. Individual variation dwarfs methodology: who designs matters ~10× more than how many.
2. Want few minds designing and many hands building — the surgical team delivers both.
3. Give the surgeon unilateral technical authority within the segment; support roles absorb everything else.
4. Scale by coordinating surgeons (20 minds), not everyone (200) — but the whole system then needs its own architect and top-down architecture (Ch 4).
5. Baker's field test of the concept worked "with phenomenally good results" — it is practice, not theory.

## Connects To
- **Ch 4**: coordinating the surgeons requires a system architect and the architecture/implementation split.
- **Ch 7**: producer vs. technical director — the director-as-boss arrangement fits surgical teams.
- **Ch 11**: surgical teams are the long-run answer to organizing for change.
