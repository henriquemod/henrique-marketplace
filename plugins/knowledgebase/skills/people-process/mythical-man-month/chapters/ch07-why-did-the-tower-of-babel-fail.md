# Chapter 7: Why Did the Tower of Babel Fail?

## Core Idea
Babel had a clear mission, manpower, materials, time, and technology — and failed anyway, for lack of **communication** and its consequent, **organization**. Teams must communicate in as many ways as possible (informally, meetings, a project workbook), and organization exists precisely to *reduce* the amount of communication required.

## Frameworks Introduced
- **The management audit checklist** (run any project through Babel's prerequisites): clear mission? manpower? materials? time? technology? — if all yes and it still fails, look at communication and organization.
- **Three channels, all at once**: (1) **informally** — good telephone service and clearly defined intergroup dependencies to encourage the hundreds of calls that keep written documents commonly interpreted; (2) **meetings** — regular project meetings with team technical briefings ("hundreds of minor misunderstandings get smoked out"); (3) **the project workbook**.
- **The Project Workbook**: not a separate document — *a structure imposed on all the documents the project produces anyway* (objectives, external and interface specs, technical standards, internal specs, administrative memos).
  - Why: technical prose is almost immortal — today's memos grow into tomorrow's manuals, so get the documentation structure right from the start; and it controls information distribution (the problem is not restricting information but getting relevant information to everyone who needs it).
  - Mechanics scale nonlinearly: 10 people → numbered documents; 100 → several linear sequences; 1000 → structured tree with subtree distribution lists. Timely updating is critical; mark changed text with change bars and attach a change summary. (OS/360: the paper workbook hit five feet thick with 150 changed pages/day; switching to microfiche saved a million dollars. Today: keep it on a direct-access file with change bars, revision dates, and a LIFO daily change summary at a fixed access point.)
- **Organization as reduced communication**: with n workers there are **n(n−1)/2** potential interfaces and nearly **2ⁿ** potential teams to coordinate. Division of labor and specialization of function are how organization *obviates* communication. The tree is the authority structure (no man can serve two masters); the real communication structure is a network, patched by staff groups, task forces, committees, and matrix organizations.
- **Producer vs. technical director** — the essentials of any effective subtree: a mission, a producer, a technical director/architect, a schedule, a division of labor, and interface definitions. The two roles are distinct: the **producer** assembles the team, divides work, sets the schedule, acquires resources, communicates outward and upward; the **technical director** conceives the design, identifies subparts, invents solutions, serves as the limit on system complexity, communicates inward ("inside-man at the skunk works"). Three workable relationships:
  1. **Same person** — only on tiny teams (3–6 programmers); "thinkers are rare; doers are rarer; and thinker-doers are rarest," and each role is a full-time job at scale.
  2. **Producer as boss, director as right hand** — best for large subtrees; the producer must proclaim and back the director's technical authority and use even status symbols to signal it. ("The job done least well by project managers is to utilize the technical genius who is not strong on management talent.")
  3. **Director as boss, producer as right hand** — best for small teams (cf. the surgical team).

## Key Concepts
- **Communication failure mode**: as work proceeds, teams change the function, size, and speed of their pieces and silently change assumptions about inputs and outputs — schedule disaster, functional misfits, and system bugs all trace to "the left hand not knowing what the right is doing."
- **Interacted documents beat convenient ones**: the awkward interfiling of paper pages *ensured the changes were read* — pure convenience can defeat the workbook's purpose.
- **Parnas's information hiding (Brooks's 1975 verdict)**: shielding programmers from other parts' construction details presupposes perfectly defined interfaces; "dependence upon its perfect accomplishment is a recipe for disaster" — a good information system exposes interface errors and stimulates correction. (Note: later editions famously recant this; the 1975 text argues visibility.)

## Mental Models
- **Design the org around the people available**, not people into pure-theory organizations.
- **Every speed/function change is a spec change** — proclaim it abroad and weigh it from a system point of view.

## Anti-patterns
- **Assuming goodwill substitutes for structure**: communication doesn't happen because people are colocated and friendly; it needs channels, documents, and cadence.
- **Thinker-doer romanticism**: assuming your project has the rare person who can produce *and* direct at scale.
- **Restricting information flow** as the default posture, instead of engineering relevant information to reach everyone who needs it.

## Worked Example
Brooks quotes Heinlein's *The Man Who Sold the Moon* at length as the picture of arrangement 3: chief engineer Coster is drowning — "every time I try to tackle a technical problem some bloody fool wants me to make a decision about trucks — or telephones." Harriman installs Jock Berkeley as "Lord High Everything Else": Coster remains top, undisputed boss and runs the technical show; Berkeley absorbs everything non-technical ("flip a switch and whistle; it'll get done"), asking only that decisions be recorded. Coster looks younger within hours. The producer-as-protector pattern, drawn in fiction.

## Key Takeaways
1. Audit failing projects for communication and organization before blaming mission, staff, time, or technology.
2. Use all three channels — phone calls, briefings, workbook — redundantly.
3. Impose the workbook structure on day one; retrofit is impossible once memos have multiplied.
4. Organization's purpose is to make communication unnecessary, via division of labor and specialization.
5. Separate producer from technical director at any scale beyond a handful of people, and choose deliberately who is boss.

## Connects To
- **Ch 2**: organization is the attack on the n(n−1)/2 communication tax.
- **Ch 3**: director-as-boss is the surgical team writ small.
- **Ch 6**: the workbook is the distribution fabric for the manual, logs, and decisions.
