# Chapter 8: Before the Project

## Core Idea
Projects fail before they begin when teams treat requirements as facts to collect, hard problems as truly impossible, collaboration as meetings, and "agile" as a product to buy — the antidote to all four is the same: work in tight feedback loops with real people, starting now.

## Frameworks Introduced

- **Requirements Are Learned in a Feedback Loop (Tip 77)**: no one knows exactly what they want (Tip 75); programmers help people understand what they want (Tip 76). Requirements aren't gathered — they're learned.
  - When to use: every time a client hands you a "statement of need," however precise it sounds. Treat it as an invitation to explore, not an absolute requirement to implement.
  - How:
    1. Take the stated need and immediately probe edge cases (tax included? existing charges? international? how often will the number change?). Many answers the client already assumed; asking flushes them out.
    2. Feed back consequences — "a customer could game that rule like this…" — then stop. Deliver facts; let the client make the decisions.
    3. When words aren't enough or you don't know the domain, use the "is this what you meant?" school: cheap mockups and prototypes the client can play with, flexible enough to answer "that isn't what I meant" with "so more like this?"
    4. Treat the *entire project* as requirements gathering: even at the end you're still interpreting what clients (now including QA, ops, marketing) want. Prefer short iterations that end with direct client feedback so a wrong direction costs little.
    5. Walk in your client's shoes (Tip 78 — Work with a User to Think Like a User): become a user for a week — staff the help desk, work the warehouse. It reveals how the system is really used and builds trust; the floor reality always differs from management's description.
  - Why it works / failure mode: real requirements are buried under assumptions, misconceptions, and politics — often they don't exist yet, so only feedback can create them. The failure mode is the requirements myth: assuming the world is knowable up front (a relic of the era when machines cost more than people), expanding a two-minute explanation into an inch-thick spec, and building a complex castle on quicksand.

- **Find the Box (Tip 81 — Don't Think Outside the Box — Find the Box)**: the method for "impossible" puzzles, from the Gordian Knot on.
  - When to use: any engineering problem you can't get a handle on, or code turning out far harder than it should be.
  - How:
    1. Identify the *real* (not imagined) constraints. Some constraints are absolute — honor them however distasteful; others are merely preconceived notions.
    2. The "box" is the boundary of constraints; the trick isn't thinking outside it but *finding* it — it may be far larger than you think. Your solution lives in your degrees of freedom, which you likely dismissed too readily.
    3. Enumerate every possible avenue, however stupid it sounds. For each dismissed path, explain why it can't be taken. Are you sure? Can you prove it? ("Through the front door" was surely dismissed before the Trojan horse.)
    4. Categorize and prioritize constraints like a woodworker cutting the longest pieces first: satisfy the most restrictive constraints, then fit the rest within them.
    5. If you're stuck and desperate — get out of your own way. Do something else; walk the dog; sleep on it. Your nonconscious associative brain solves what conscious grinding can't (distracted subjects outperform effortful ones on complex problem-solving). Next best: explain it to someone — rubber ducking with questions like "Why are you solving this? What's the benefit? Are the problems edge cases you could eliminate? Is there a simpler related problem?"
    6. Fortune favors the prepared mind: feed your brain raw material by recording what works and what doesn't (Engineering Daybook). And DON'T PANIC.
  - Why it works / failure mode: puzzles defeat people because the obvious solution can't work yet they retry it endlessly; relocating the boundary converts "impossible" into "unexplored." Failure mode: treating inherited constraints as permanent — ask whether they're still applicable and whether your interpretation is still valid.

- **The Agile Recipe (Tip 83 — Agile Is Not a Noun; Agile Is How You Do Things)**: there can never be an "agile process" — by definition, since agility is responding to change and unknowns after you set out. The values tell you what to look for when you decide for yourself what to do.
  - When to use: any decision under uncertainty, at every level, recursively.
  - How: (1) Work out where you are. (2) Make the smallest meaningful step toward where you want to be. (3) Evaluate where you end up, and fix anything you broke. Repeat until done; apply recursively — from naming a variable to whole-project direction to the team's own process. A team that doesn't continuously experiment with its process is not an agile team.
  - Why it works: three of the four manifesto values are about gathering and responding to feedback; no static plan survives the number of contextual factors in play. It also *drives design*: step 3 requires that fixing breakage be painless, and good design is what's easy to change — which is why ease-of-change is the measure of design. Failure mode: Agile-in-a-Box — buying processes, layers of management, and clipboard-and-stopwatch job titles; anyone saying "do this and you'll be agile" is wrong by definition.

- **Working Together — Pair and Mob Programming (Tip 82 — Don't Go into the Code Alone)**: solving problems together *while coding*, not via massive documents, cc'd emails, or endless meetings.
  - When to use: everything, but especially "impossible" projects — the authors' first one succeeded because the domain expert sat across the hall, continuously available for questions, decisions, and demos.
  - How: pairing — one at the keyboard handling low-level syntax detail, the other free for higher-level issues and scope; swap as needed. Mobbing — one typist, many diverse contributors, including non-developers: users, sponsors, testers (rotate the typist every 5–10 minutes). Trying it: give pairing a minimum of two weeks, a few hours at a time; start mobs small (4–5 people, short sessions). Ground rules: build the code, not your ego; criticize the code, not the person; listen — different isn't wrong; hold frequent retrospectives. Research the style before betting production code on it.
  - Why it works: a second full brain applied while the typist burns bandwidth on syntax; peer presence suppresses embarrassing shortcuts and `foo`-naming.

- **Requirements vs. Policy (Tip 79 — Policy Is Metadata)**: "only supervisors and personnel may view records" embeds today's business policy in an absolute statement.
  - How: state the requirement as the general case ("only authorized users may access a record") and treat the policy detail as an example the system must support — you'll build access control driven by metadata, so when policy changes (it will), only metadata changes. General rule: implement the general case, with the policy information as an example of the type of thing the system needs to support.

## Key Concepts

- **The requirements myth**: the belief that requirements pre-exist and need only be "gathered"; a leftover from when computers cost more than the people using them.
- **Statement of need**: what the client actually brings you — an invitation to explore, not a requirement.
- **User story**: a requirement short enough for an index card, describing what a small piece of the application does from a user's perspective — deliberately too small to be complete, so developers must ask questions.
- **Project glossary (Tip 80 — Use a Project Glossary)**: one widely accessible place defining every domain term, so users and developers never call the same thing by different names or different things by the same name.
- **Requirements creep**: scope growth by wafer-thin mints — the boiled-frog syndrome applied to features; iteration feedback makes the client feel each "just one more" as a card displacing another card.
- **Overspecification**: requirements are need — not architecture, not design, not UI; capture the underlying semantic invariants, document current work practice as policy.
- **Conway's Law**: organizations produce designs that copy their communication structures — silence yields silos, a two-way split yields frontend/backend; the reverse also works, so structure the team the way you want the code to look, and include users if you want the software to reflect users.
- **Absolute constraint vs. preconceived notion**: the two kinds of constraint; only the first must be honored.
- **Degrees of freedom**: the unexamined solution space inside the real box; where solutions actually live.
- **Agile-in-a-Box**: any off-the-shelf "agile" product or process; a contradiction in terms.

## Mental Models

- **Treat every stated requirement as the opening move of a negotiation with reality**: your feedback of consequences begins an exploration that produces a solution better than either party would reach alone.
- **Think of the whole project as one long requirements-gathering exercise**: the code you ship is the best requirements document; working software is feedback.
- **When a problem seems impossible, don't push harder — find the box**: enumerate constraints, prove which are real, and search the degrees of freedom you dismissed.
- **Use the three-step loop (locate, smallest step, evaluate-and-fix) as your definition of agility** — apply it to a variable name and to a company process alike; agility is a style of moving, not a thing you have.

## Anti-patterns

- **Implementing the initial statement of need verbatim**: the classic new-developer mistake; the client hasn't finished thinking, and you'll build the wrong thing precisely.
- **The heavyweight requirements document as client deliverable**: clients never read them (they heft them, skim the management summary, stop at a neat diagram) — it's the Iliad in Homeric Greek to them; and it's a legal-grade elaboration of guesses. Write requirements down only as planning mileposts for the team.
- **Deciding for the client**: after showing an exploit or consequence, the experienced developer stops — deliver facts, let the client decide.
- **Hardcoding policy as requirements**: an explicit permission test at every access point instead of a metadata-driven general mechanism; every policy change becomes a code change.
- **Grinding on an "impossible" problem**: conscious effort past the point of despair is worse than distraction; stepping away is the technique, not the failure.
- **Ignoring Conway's Law**: teams that don't talk build stovepipe systems; teams without users build software that shows it.
- **Buying agility**: more process, more reporting, more titles — increasing the right-hand side of the manifesto's values over the left is definitionally not agile.
- **Coding alone by default**: forfeits the second brain, the peer pressure, and the on-tap domain expert that turn impossible projects into successes.

## Worked Example

**The free-shipping requirement, end to end.** The client (a book publisher) states: shipping is free on all orders of $50 or more. A new developer implements it. A Pragmatic Programmer instead asks: does $50 include tax? current shipping charges? do ebooks count? which shipping tiers? international? how often will the threshold change? Some answers the client had silently assumed; the questions flush them out. Then comes the consequence nobody considered — you ask whether the $50 includes normal shipping charges; the client says of course, it's the total paid. You note that a customer could buy a $25 book, pick $30 overnight shipping to cross the $55 total, and get free overnight delivery on a $25 order — then you stop talking. The client winces ("we'd lose money"), asks for options, and the exploration begins: the developer interprets, feeds back implications, and the pair converge on a rule better than either would have produced alone. The generalization: this loop — state, probe, feed back consequences, let the client decide, iterate — *is* requirements work, and when words fail, mockups and prototypes carry the same loop ("is this what you meant?" → "so more like this?").

## Key Takeaways

1. Nobody knows exactly what they want (Tip 75); your most valuable skill is helping them find out (Tip 76) — so probe edge cases on every stated need, diplomatically.
2. Requirements are learned in a feedback loop (Tip 77): short iterations ending in direct client feedback, mockups when words fail, working code as the only real requirements documentation.
3. Work with a user to think like a user (Tip 78) — sit with them for a week; it buys insight and trust simultaneously.
4. State requirements as abstract need; push specifics into policy metadata (Tip 79) and keep a project glossary (Tip 80) so everyone speaks one language.
5. Facing the impossible, find the box (Tip 81): list all avenues, prove which constraints are absolute, satisfy the most restrictive first — and when stuck, step away or explain it aloud.
6. Don't go into the code alone (Tip 82): pair or mob, include users and testers, criticize code not people, and remember Conway's Law cuts both ways.
7. Agile is how you do things, not a thing you buy (Tip 83): work out where you are, take the smallest meaningful step, evaluate and fix what broke — recursively, forever; good design matters because it makes step three painless.

## Connects To

- **Ch1 (Topic 4 Stone Soup and Boiled Frogs)**: requirements creep is the boiled frog — gradual scope growth nobody notices without feedback.
- **Ch1 (Topic 5 Good-Enough Software)**: the simplest statement that reflects the need beats gold-plated specification; scope is negotiated, not maximized.
- **Ch1 (Topic 7 Communicate!)**: the feedback conversations, diplomacy, and glossary discipline here are that topic applied to clients.
- **Ch1 (Topic 3 Software Entropy)**: unfixed breakage tempts you to shrug and move on — why the agile loop demands painless fixes.
- **Ch2 (Topic 8 The Essence of Good Design / Topic 11 Reversibility)**: ease of change is what makes the evaluate-and-fix step of agility cheap; reversible decisions keep the loop turning.
- **Ch2 (Topic 13 Prototypes and Post-it Notes)**: the mockup/prototype machinery behind "is this what you meant?" feedback.
- **Ch2 (Topic 22 Engineering Daybooks)**: the raw material that prepares the mind for eureka moments on hard puzzles.
- **Ch4 (Topic 23 Design by Contract)**: semantic invariants captured as requirements become enforceable contracts.
- **Ch4 (Topic 27 Don't Outrun Your Headlights)**: the smallest-meaningful-step rule is the same headlight discipline at project scale.
- **Ch7 (Topic 37 Listen to Your Lizard Brain)**: the nonconscious problem-solving that "get out of your own way" relies on.
- **Ch7 (Topic 40 Refactoring)**: the low-level agile loop (rename → reconsider → redesign) is refactoring as feedback.
- **Ch7 (Topics 43 Stay Safe Out There, 44 Naming Things)**: gaming-the-system analysis is security thinking applied to requirements; the glossary is naming discipline at project scope.
- **Ch9 (Topic 50 Coconuts Don't Cut It)**: cargo-culting an "agile process" is the coconut-headset version of agility.
- **Ch9 (Topic 52 Delight Your Users)**: requirements feedback is where rapport with users — and knowledge of their real expectations — begins.
