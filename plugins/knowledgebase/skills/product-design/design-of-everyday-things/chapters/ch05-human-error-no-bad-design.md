# Chapter 5: Human Error? No, Bad Design

## Core Idea
When 75–95% of industrial accidents are blamed on "human error," the label itself is the error: people aren't that incompetent — systems are designed for machines' needs, not human ones. Treat every human error like a broken part: keep asking why, then redesign so it can't recur.

## Frameworks Introduced
- **Slips vs. Mistakes** (Norman & Reason's classification — the chapter's spine):
  - **Slip**: right goal, wrong execution. Two classes — **action-based** (right action, wrong object: milk in coffee, cup in fridge) and **memory-lapse** (intended action never performed: burner left on). Slips arise in the *lower* stages of the action cycle; paradoxically they hit **experts more than novices**, because expert action is automatic and unattended.
  - **Mistake**: wrong goal or wrong plan — the actions may execute perfectly and still be part of the error. Three classes: **rule-based** (right diagnosis, wrong rule — or right rule, faulty content, or wrong evaluation), **knowledge-based** (novel situation misdiagnosed; conscious, reflective problem-solving with no applicable rule), **memory-lapse** (the goal/plan/evaluation itself is forgotten). Mistakes arise in the *higher* stages.
  - Diagnostic value: slips are cured with better feedback, distinct controls, and forcing functions; mistakes need better system-state information and conceptual models.
- **Three slip mechanisms designers must know**:
  - **Capture slip**: a more frequent/recent action sequence captures one that shares its opening steps (counting "…9, 10, Jack, Queen, King"). Cure: make sequences diverge from the very first step.
  - **Description-similarity slip**: right action, wrong but similar-looking object (sweaty shirt into the toilet instead of the hamper). Cure: make controls for different functions look and feel different — cockpit shape-coding (flap lever shaped like a flap, gear lever like a wheel).
  - **Mode error**: same control means different things in different states (alarm set to 7 p.m. not 7 a.m.; Airbus vertical-speed vs. flight-path-angle mode: "−3.3" meant −3,300 ft/min instead of −3.3°, fatally). Cure: eliminate modes, or make the active mode unmistakably visible. "Mode error is really design error."
- **Rasmussen's three behavior levels**: skill-based (routine, errors are slips), rule-based (known situation, prescribed if-then), knowledge-based (novel situation, reasoning from conceptual models). Worst mistakes in both rule- and knowledge-based behavior come from *misdiagnosing the situation* — and misdiagnoses are reasonable, evidence-backed, and therefore hard to detect.
- **The Five Whys** (Toyoda/Toyota): on finding a cause, keep asking why — especially past the point where a human error appears. Root cause analysis whose work "has just begun" when it finds a person. (F-22 crash: "pilot failed to recover" — why? — probably unconscious from hypoxia.)
- **Reason's Swiss Cheese Model**: accidents need multiple holes to line up; no single cause exists. Reduce accidents by adding slices (layers of defense, checklists), shrinking/removing holes (better design), and alerting when holes line up. "Design redundancy and layers of defense" is how commercial aviation got safe. Beware "if only" statements — each names one hole, none is *the* cause.
- **Designing for error** — treat person–machine interaction like human conversation (misstatements are approximations, clarified in dialogue, not beeped at):
  1. Understand error causes; design to minimize them.
  2. **Sensibility checks** (would this order really be a million dollars? a 1000× radiation dose?).
  3. Make actions **reversible (undo)**; make irreversible actions hard.
  4. Make errors **easy to discover and correct**.
  5. Treat the action as an *approximation* of what's wanted — help complete it, don't scold.
- **Checklists** — proven against slips and lapses; best done collaboratively (one reads, one executes). Paradox of group checks: more checkers → each checks less. Don't force sequential order where the task doesn't require it (skipped fuel check = lapse waiting to happen; electronic checklists track skipped items). Resistance ("insults my competence") mirrors aviation's decades-long adoption curve, now repeating in medicine.
- **Error reporting culture** — errors can't be reduced without data. **Jidoka** (Toyota: workers stop the line via the andon cord; failing to report is what's punished). **Poka-yoke** (Shingo: error-proofing jigs, asymmetric screw holes, Norman's green key-turn dots — cheap signifiers and constraints). **NASA ASRS**: semi-anonymous pilot self-reports with immunity for minor infractions — a neutral body with no enforcement power made honesty safe.
- **Deliberate violations** — routine and situational noncompliance, driven by rules written for legal compliance rather than the actual work; organizations unwittingly reward violation when it gets the job done. Organizational error, distinct from unintentional human error.
- **Resilience engineering** (Hollnagel, Woods, Leveson) — safety as continuous anticipation, not error counting; test live systems by deliberately injecting failure; "safety shows itself only by the events that do not happen."
- **The Paradox of Automation** — automation handles the dull tasks well and gives up on the complex ones — exactly when help is needed most; failures come without warning to a human who is out of the loop. Rare-but-huge failure profile (power grids, future self-driving cars). *Royal Majesty* grounding: GPS antenna cable came loose, navigation silently fell back to dead reckoning ("dr" in tiny letters), trust in years of flawless automation meant nobody checked — a colossal mode error.

## Key Concepts
- **Hindsight bias** (Fischhoff): outcomes look obvious only after they're known; during the incident there is too much information, most of it irrelevant, and no way to tell which is which. Distrust instant accident punditry; wait for the NTSB-grade report.
- **Explaining away**: most anomalies are innocent, so people rationally discount the warning signs that precede major accidents (Norman's family explained away two hours of Las Vegas billboards on the wrong highway).
- **Social/institutional pressure**: time + economics + hierarchy kill (Tenerife: 583 dead — junior officer's doubts overridden; Air Florida: four "something's not right" warnings ignored). Counter-design: the scuba instructor who *praised and reimbursed* anyone who dropped their weights for safety.
- **Interruptions & multitasking**: a top cause of lapses; resumption cost exceeds interruption cost. FAA "sterile cockpit" bans non-flight talk during takeoff/landing. Multitasking degrades everything (the unnoticed unicycling clown study).
- **Alarm cacophony**: uncoordinated beeps that all sound alike, all at once, get disabled — then the disabling is forgotten.
- **When people really are at fault**: impairment (alcohol, sleep deprivation), missing training/licensure, deliberate risk-taking. Real, but the minority — and one-in-a-million risks happen nine times a year at 9M flights.

## Mental Models
- "If the system lets you make the error, it is badly designed. If it induces the error, it is really badly designed."
- The blame is self-sealing: erring people say "I knew better," which feels like analysis but prevents it. When many people make the same error, hunt the design.
- People + machines should be designed as *collaborative systems* — not "automate what machines can do, dump the rest on humans," which assigns people exactly the vigilance and precision tasks they're biologically worst at.
- Confirmation dialogs catch slips (surprise alerts you) but not mistakes (the dialog is expected, so it's dismissed unread). Make the *object* of the action salient, not just the action; and make even "Don't Save" secretly recoverable.

## Anti-patterns
- **Blame-and-train / blame-and-punish**: feels like closure, fixes nothing; the error recurs with the next person.
- **Stopping root cause analysis at the first human**: a machine analysis wouldn't stop at "part broke."
- **Rows of identical controls, invisible modes, sequence-mandating procedures, vanished state after interruptions** — "common engineering practice seems deliberately designed to cause slips."
- **Rules that make work impossible**, then rewarding those who break them successfully.
- **Ill-timed confirmations** ("Are you certain?" — Yes! — wrong file gone) as a substitute for undo and sensibility checks.

## Worked Example
**Diagnosing one everyday incident with the full taxonomy.** Norman closes a scratch-notes window without saving — and loses real work. Walkthrough: he reviewed the temporary window, decided to close it, and issued Cmd+W — but the *active* window (where the computer routes commands) was his manuscript. That's a **memory-lapse slip** (forgot which window was active). The expected confirmation dialog appeared; because it was expected, he accepted it unread and chose Don't Save — a **mistake** (wrong evaluation, wrong plan), stacked on the slip. Design fixes, per the taxonomy: make the object acted upon prominent (highlight the window being closed, not just ask "close?"); make the operation reversible (save the contents secretly even on Don't Save, offer restoration next open). Contrast with the pure slip case — mistyping Cmd+W for Shift+W — where the same dialog *works*, because surprise triggers inspection. One dialog, two error types, opposite effectiveness: why designers must classify errors before "fixing" them.

## Key Takeaways
1. Classify before fixing: slip (execution) vs. mistake (goal/plan/evaluation) — the cures differ.
2. Keep asking why past the human; redesign the system, or the error repeats with the next person.
3. Assume interruptions: preserve state, show what's done and what remains, make resumption cheap.
4. Prevent slips with distinct-looking/feeling controls, divergent first steps, visible modes, forcing functions and poka-yoke.
5. Prevent mistake damage with sensibility checks, undo, and salient system state.
6. Build layers of defense (Swiss cheese) — and never search for "the" single cause.
7. Make error reporting safe and rewarded (Jidoka, ASRS); without data, nothing improves.
8. Design against social pressure: reward the safe abort, mandate sterile phases, empower the junior voice.
9. Automation demands design for its failure modes: keep humans in the loop or give them time and visibility to re-enter it.

## Connects To
- **Ch 1**: Three Mile Island — the founding "human error is design error" case.
- **Ch 2**: errors mapped onto the seven stages; the error credo; levels of processing (skill = behavioral, knowledge-based = reflective).
- **Ch 3**: description-similarity slips are partial-description failures; memory limits behind lapses.
- **Ch 4**: forcing functions (ATM card-before-cash), constraints as error blockers.
- **Ch 6**: root cause analysis becomes the designer's "solve the right problem."
- **External**: James Reason (Swiss cheese), Rasmussen's SRK framework, Fischhoff's hindsight studies, Toyota Production System (Jidoka, poka-yoke, Five Whys), NASA ASRS, resilience engineering literature, NTSB reports.
