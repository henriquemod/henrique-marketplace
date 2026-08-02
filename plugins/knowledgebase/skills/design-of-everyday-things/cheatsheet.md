# Cheatsheet — Norman's Judgment Rules

## Diagnosis: which gulf, which error?
| Symptom | Diagnosis | Fix |
|---|---|---|
| User can't tell what to do | Gulf of Execution | signifiers, constraints, mappings, conceptual model (feedforward) |
| User can't tell what happened | Gulf of Evaluation | immediate, informative feedback + conceptual model |
| Right goal, wrong action/object | Slip | distinct controls, divergent first steps, feedback, undo |
| Action never performed | Memory-lapse slip | forcing function tied to the goal (ATM: card before cash) |
| Wrong goal/plan, executed perfectly | Mistake | better system-state display, sensibility checks, conceptual model |
| Same control did the wrong thing | Mode error | remove modes, or make active mode unmistakably visible |
| User blames self for a "simple" device | Hidden design failure | observe users; don't wait for complaints (conspiracy of silence) |

## Decision rules
- If a device needs a sign (PUSH), the design failed → build the signifier into the hardware.
- If users must be taught an arbitrary mapping, redesign; if you can't put knowledge in the world, **standardize** — and standardize the *conceptual model*, not the mechanics (blade handles: both pull-to-increase).
- If an error is possible, it will happen → make it reversible; if irreversible, make it hard (forcing function) and confirm by showing the **object**, not just the action.
- If root cause analysis finds a human, keep asking why — the analysis has just begun.
- If many people make the same error, the system is at fault, always.
- If a rule must be broken to get work done, fix the rule before it trains violation.
- If the brief states a problem, treat it as a symptom → double diamond before solving.
- If asked what users need, watch them instead — self-report is wrong; every workflow is "special cases."
- If a feature exists only to match a competitor, cut it; invest where you're strongest (Moon).
- If a new convention is only slightly better, keep the old one; if vastly better, switch *everything* at once — mixed systems hurt everyone.
- If the technology just left the lab, budget ~20 years to product + a decade to adoption; being first ≠ winning.
- When designing sound/alarms: alert + orient + don't annoy; silence where feedback is expected can kill.
- Interruptions are the default → preserve state, show what's done/remaining, never flash-and-erase critical info.

## Thresholds & defaults
- Working memory: design for **3–5 items**, wiped by any distraction.
- Feedback latency: **≤ 0.1 s** or users repeat the action (harder).
- Usability testing: **5 users per iteration**, then fix and re-test — never 50 at once.
- Duration estimates shown to users: display the **slow end** — beaten expectations feel good.
- Anthropometry: even 99th-percentile design excludes ~70M people worldwide → prefer adjustability/flexibility.
- Reading ~300 wpm vs. listening ~60 wpm → convert speech to text for consumption.

## Tells & smells
- Hand-lettered sign taped to a device → design failure at that exact spot.
- Row of identical switches/controls → description-similarity errors incoming.
- Beautiful but signifier-free surface (invisible cabinet openings, sleek faucet) → aesthetics ate usability.
- "Are you sure?" dialogs everywhere → missing undo and sensibility checks.
- Users say "I'm just bad with technology" → learned helplessness; your design taught it.
- Everyone praised for heroically bypassing procedure → violations are being rewarded; accident pending.
- Feature list grows every release, none removed → featuritis; coherence is dying.
- Alarm chorus during incidents → alarms will be disabled; redesign prioritization.
- "The pilot/operator failed to…" in a postmortem → analysis stopped too soon (Swiss cheese: no single cause).
- New product explained by pointing at the old one it copies → skeuomorphism (fine early, shed it later).

## Levels lens (design every product three times)
| Level | Question | Lever |
|---|---|---|
| Visceral | Does it attract or repel at a glance? | form, sound, feel |
| Behavioral | Do expectations resolve into control? | feedback, mappings, flow |
| Reflective | What story does the owner tell later? | meaning, pride, brand — drives recommendations |
Memory of use outlasts use: reflective wins ties ("attractive things work better").
