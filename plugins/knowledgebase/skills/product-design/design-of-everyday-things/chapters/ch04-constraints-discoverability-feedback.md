# Chapter 4: Knowing What to Do — Constraints, Discoverability, and Feedback

## Core Idea
Faced with a device they've never seen, people work out what to do by reading constraints — physical, cultural, semantic, and logical — from the world. Deploy constraints deliberately and even a novel object explains itself; ignore them and even a door defeats people.

## Frameworks Introduced
- **The Four Classes of Constraints** (universal; demonstrated by assembling a 15-piece Lego motorcycle with no instructions):
  - **Physical**: what the world's structure allows — a large peg can't fit a small hole. Most effective when *visible in advance*, so wrong actions are ruled out before being tried, not after.
  - **Cultural**: learned conventions for social situations (schemas, Schank & Abelson's *scripts*, Goffman's *frames*): red light = brake = rear. Change with time.
  - **Semantic**: meaning of the situation bounds the options — the rider must face forward; the windshield protects the face. New technology redefines meanings (what does a brake light mean when cars drive themselves?).
  - **Logical**: what's left over — one piece remains, one spot remains; a part left over after reassembly signals an error. Natural mappings work by logical spatial correspondence.
- **Forcing functions** — physical constraints where failure at one stage prevents the next (car won't start without the key/token). Three safety-engineering forms:
  - **Interlock**: forces correct sequence (microwave power cuts when the door opens; can't leave Park without foot on brake; dead-man's switch).
  - **Lock-in**: keeps an operation active, prevents premature stopping ("Save changes before exiting?" — so reliable Norman exits *without* saving as a shortcut).
  - **Lockout**: prevents entering a dangerous space or triggering an event (ground-floor stair gate stops fire-fleers from continuing into the basement; fire-extinguisher pin; outlet covers).
  - Design tension: forcing functions annoy in normal use → people disable them. Minimize the nuisance while retaining the safety (the stair gate slows you without inviting a prop-open).
- **Activity-centered vs. device-centered controls** — group controls around the *activity* ("lecture," "video": lights + sound + projector together), not around devices (separate screens per device = cognitive interruption). Requires careful task analysis; always keep manual overrides that do *not* cancel the current activity (Norman raised the lights mid-talk and the system shut down his projector).
- **Convention as the interpreter of affordances** — a doorknob's graspability is perceivable, but *that knobs open doors* is learned convention. Conventions are cultural constraints; violating them marks you as an outsider and disrupts interaction (headlight-flash meaning "I'm going first" in Mexico vs. "please go first" in England).
- **Managing convention change** — people object to any new convention regardless of merit (destination-control elevators; the metric system in the US). Rules: be consistent unless the new way is *vastly* superior; if you change, change everything — mixed systems hurt everyone; expect a confusion period and don't mistake "different" for "bad."
- **The principle of desperation: if all else fails, standardize.** When knowledge can't be put in the world, standardize what must be kept in the head — and standardize the *psychological conceptual model*, not the physical mechanics (blade handles should both pull-to-increase even though that rotates the two faucets opposite ways).
- **Sound as signifier** — sound conveys what can't be seen, while eyes are busy: the bolt's click, the kettle's whistle, the pitch rise of a clogged vacuum. Natural sounds carry information about materials and interactions; bare beeps say only "something happened." Electric-vehicle sound design criteria: **alerting, orientation, non-annoyance, standardization vs. individualization**.
- **Skeuomorphism** — carrying old forms into new technology (horseless carriage, computer folders). Purists scoff, but it eases transition: existing conceptual models get modified, not replaced.

## Key Concepts
- **Legacy problem**: inelegant designs persist because ecosystems depend on the standard (symmetric cylindrical batteries; Microsoft's orientation-free InstaLoad contacts got zero adoption, even by Microsoft).
- **Solve the root need**: don't redesign key shapes — make keys irrelevant (proximity badges, biometrics). Ask what the lock is *for*.
- **Task analysis**: usable design starts with observing how tasks are actually performed; most bad multi-switch installations trace to nobody doing it.
- **Feedback delay compounds mapping errors**: a 5-second lag between shower control and water temperature turns a wrong-direction guess into scalding-or-freezing oscillation.

## Mental Models
- Treat every "needs a sign" object as a failed design: if a door must say PUSH, the hardware is wrong — a flat plate *is* the sign.
- Before shipping a control panel, run the discoverability test: could a stranger determine what type of thing each control operates and which instance it maps to? (NTSB report: pilots retracting landing gear instead of flaps — identical adjacent switches; the design principles to prevent it were 50 years old.)
- When a physical constraint can't be perceived (key orientation, USB plug), you haven't constrained anything — you've made a puzzle.
- Faucet design decision: identify the *psychological* variables users care about (temperature, flow) vs. the physical ones plumbing provides (hot pipe, cold pipe); good design controls the psychological variables — but only wins if mapping is standardized.

## Anti-patterns
- **Rows of identical switches** (Norman's Del Mar house: six identical switches in a vertical column for a 2-D light layout) — see Worked Example.
- **Aesthetics erasing signifiers**: cabinet doors with invisible openings; push-to-open cabinets whose glass shows there's no room to push inward; sleek one-piece faucets whose controls can't even be found.
- **Mirror-image faucet rotation** ("the body is symmetric, so handles should counter-rotate"): private designer logic that fails the one-handed soap-in-eyes shower test.
- **Business lock-in as user hostility**: proprietary ecosystems that trap customers via deliberate incompatibility — everyone loses except the dominant vendor.
- **Skipping the exception path in activity-centered control**: no manual adjustment without cancelling the whole activity.

## Worked Example
**Natural mapping for light switches — Norman's floor-plan panel.** Problem: six identical switches in a vertical strip on the wall, controlling lights scattered across a horizontal 2-D ceiling. No 1-D array can map naturally to a 2-D layout; years of living there didn't teach the mapping. Fix: mount a *floor plan of the room* on a plate, place a small toggle switch **at the location of each light it controls**, orient the plan to match the room, and tilt the plate slightly from horizontal — the tilt disambiguates the mapping (a vertical plate would reintroduce the ambiguity) and doubles as an **anti-affordance** stopping people from resting coffee cups on it. The leftover sixth switch was relocated to stand alone, where an unmapped switch is unambiguous. Cost of the fix: custom fabrication, because standard electrical boxes only support linear switch strips — a legacy-problem coda: decades after the first edition popularized this idea, no manufacturer sells the parts.

## Key Takeaways
1. Exploit all four constraint classes so the design itself prunes wrong actions — ideally *before* they're attempted.
2. Use forcing functions (interlock / lock-in / lockout) where errors are costly; tune their nuisance level or users will defeat them.
3. Structure controls around activities, verified by task analysis, with non-destructive manual overrides.
4. Perceived affordances only work through convention — respect existing conventions, and when you must break one, break it decisively and everywhere.
5. If knowledge can't go in the world, standardize the conceptual model (not the mechanism) so it's learned once.
6. Use sound to signify what vision can't reach — informative, orienting, non-annoying; silence is a feedback failure that can kill (quiet electric cars vs. blind pedestrians).
7. Solve the root need, not the artifact: keys → access control.

## Connects To
- **Ch 1**: affordances/signifiers — here connected to conventions; the door and faucet stories completed.
- **Ch 2**: seventh design principle (constraints) elaborated; feedback timing.
- **Ch 3**: natural mappings and knowledge-in-the-world; standardization as cultural constraint.
- **Ch 5**: forcing functions reappear as error-prevention tools (paired with checklists).
- **Ch 6**: task analysis and HCD process; standards politics.
- **External**: Schank & Abelson scripts; Goffman frames; NHTSA electric-vehicle sound standard; safety engineering practice.
