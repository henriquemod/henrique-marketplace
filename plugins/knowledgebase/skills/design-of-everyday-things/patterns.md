# Patterns & Techniques — The Design of Everyday Things

## Seven-Stage Design Checklist
**When to use**: auditing any interface or diagnosing a usability failure.
**How**: verify the user can answer all seven: What do I want to accomplish? What are the alternatives? What can I do now? How do I do it? What happened? What does it mean? Have I reached my goal? Feedforward answers 1–4; feedback answers 5–7.
**Trade-offs**: a checklist, not a generator — pair with observation to find which stage actually fails.

## Natural Mapping
**When to use**: any controls-to-effects layout (switches, burners, windows, sliders).
**How**: best → controls on the item; next → adjacent to it; last → controls arranged in the same spatial configuration (Norman's floor-plan light panel). Respect the culture's metaphor (moving-text vs. moving-window).
**Trade-offs**: spatial mapping needs space and nonstandard parts; when impossible, standardize instead.

## The Four Constraints (Lego-motorcycle analysis)
**When to use**: making a novel object self-explanatory.
**How**: layer physical (only fits one way — visible in advance), cultural (conventions), semantic (meaning of the situation), and logical (one piece left, one place left) constraints until only correct actions remain.
**Trade-offs**: cultural/semantic constraints drift over time; physical constraints that can't be perceived become puzzles.

## Forcing Functions (interlock / lock-in / lockout)
**When to use**: errors with serious cost — safety, data loss, irreversibility.
**How**: interlock forces sequence (microwave door); lock-in prevents premature exit (save prompt); lockout blocks dangerous entry (stair gate, extinguisher pin). ATM returns card *before* cash — people never forget the goal, so bind the forgettable step to it.
**Trade-offs**: nuisance in normal use → users disable them; tune friction to just enough.

## Poka-Yoke (error proofing)
**When to use**: recurring small errors in physical or procedural work.
**How**: add jigs, asymmetric fits, color/shape coding, stick-on signifiers (green dot showing key-turn direction); differentiate fluid-filler openings by size/shape/location.
**Trade-offs**: cheap and fast; per-error, so hunt errors systematically (report them first).

## Slip-Proofing (by mechanism)
**When to use**: expert users performing automatic sequences.
**How**: capture slips → make procedures diverge at the first step; description-similarity slips → make controls look/feel different (cockpit shape coding); memory lapses → minimize steps, force with the goal, preserve state across interruptions; mode errors → eliminate modes or make the active mode loudly visible.
**Trade-offs**: distinctiveness fights aesthetic uniformity — fight for it anyway.

## Designing for Error (conversation model)
**When to use**: any system accepting human input.
**How**: treat input as an approximation of intent; sensibility-check magnitudes; provide multi-level undo; make errors visible and cheap to fix; help complete the action instead of erroring out; never make people start over.
**Trade-offs**: undo costs implementation effort; confirmations catch slips but not mistakes — make the *object* salient, keep "Don't Save" recoverable.

## Five Whys / Root Cause Analysis
**When to use**: any incident, bug, or "human error" report — and any design brief (Ch 6: the stated problem is a symptom).
**How**: keep asking why past the first cause found, *especially* past the first human; fix the system so recurrence is impossible or cheap.
**Trade-offs**: "why" is ambiguous; beware stopping at your understanding's limit and beware single-cause thinking (see Swiss cheese).

## Swiss Cheese Defense
**When to use**: safety-critical systems; postmortems.
**How**: add independent layers of defense; reduce hole count/size (better design); make aligned holes visible (alerts); design layers with *different* mechanisms so holes can't line up.
**Trade-offs**: layers add cost and process; the paradox of group checks — more checkers, each checks less; use collaborative checklists (one reads, one executes).

## Collaborative Checklist
**When to use**: multi-step, interruption-prone, safety-critical procedures.
**How**: two people, one reads and one executes; electronic lists that track skipped items; never force sequence the task doesn't require.
**Trade-offs**: cultural resistance ("insults competence", junior checking senior); iterate the list's design like any product.

## Error-Reporting System (NASA ASRS model)
**When to use**: organizations that need error data but punish error.
**How**: neutral collector without enforcement power; semi-anonymity; immunity for self-reported minor infractions; publish aggregated lessons so reporters see value.
**Trade-offs**: requires an institution people trust; medicine still struggles where liability blocks candor.

## Knowledge in the World
**When to use**: reducing learning and memory burden.
**How**: labels where needed, but prefer structure: visible state, mapped layout, constraints; "the most effective way of helping people remember is to make it unnecessary." Reminders need signal + message at the right time and place.
**Trade-offs**: world knowledge is slower and can clutter; expert efficiency needs head knowledge — support both (menus + shortcuts).

## Approximate Models
**When to use**: teaching users or simplifying decisions.
**How**: choose the simplest model that produces correct behavior (°C ≈ (°F−30)/2; "STM = 5 slots"; Sayeki's handlebar model) even if technically wrong.
**Trade-offs**: models fail outside their domain — know the boundary.

## Wizard of Oz Prototyping
**When to use**: testing systems too expensive or too smart to build yet.
**How**: human secretly plays the system behind the interface; observe real users' language and expectations (PARC airline-reservation study: users needed problem-solving, not just language parsing).
**Trade-offs**: doesn't test performance/scale; the wizard may be smarter than any buildable system.

## Iterative HCD Cycle
**When to use**: any product development.
**How**: observe (applied ethnography) → ideate (many ideas, defer criticism, ask "stupid" questions) → prototype cheap → test 5 users → repeat; iterate inside stage-gates for large projects.
**Trade-offs**: looks like non-progress to managers; deadlines force convergence — use them.

## Double Diamond
**When to use**: before committing to any brief.
**How**: diverge on the problem (discover) → converge (define) → diverge on solutions (develop) → converge (deliver). Never solve the stated problem first — find the root problem.
**Trade-offs**: time-boxed divergence or it never ends; may reveal the brief was wrong late — still cheaper than shipping the wrong solution.

## Activity-Centered Design
**When to use**: one product for diverse global populations.
**How**: model the activity (activity → tasks → operations); support the *whole* activity seamlessly (iPod: discover→buy→load→listen); let required complexity live where it feels essential to the task.
**Trade-offs**: needs real task analysis; keep manual exceptions available without cancelling the activity.

## Strength-Focused Competition (Moon)
**When to use**: roadmap and feature-prioritization decisions.
**How**: identify where you're strongest; invest and market there; let irrelevant weaknesses stay "good enough"; refuse feature-parity checklists.
**Trade-offs**: requires leadership to resist marketing pressure; strengths must be real and valued by customers.

## Deliberate Difficulty (inverted design)
**When to use**: things that *should* be hard (child safety, security, dangerous operations, games).
**How**: invert the principles — hide critical components, unnatural mappings, require force/precision/timing/two simultaneous operators, withhold feedback — but only at the gate; the rest stays well designed.
**Trade-offs**: safety features can create secondary dangers; usability for authorized users still matters.
