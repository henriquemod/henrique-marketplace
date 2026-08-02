# Chapter 2: The Psychology of Everyday Actions

## Core Idea
Every interaction crosses two gulfs — figuring out how to operate a thing (execution) and figuring out what happened (evaluation). Design bridges both; when it doesn't, people wrongly blame themselves.

## Frameworks Introduced
- **The Gulfs of Execution and Evaluation**
  - *Gulf of Execution*: the gap between the user's goal and knowing what actions to take. Bridge with **signifiers, constraints, mappings, and a conceptual model**.
  - *Gulf of Evaluation*: the effort needed to interpret the device's state and judge whether the goal was met. Bridge with **feedback and a conceptual model**.
  - When to use: any usability failure — locate which gulf the user fell into before proposing a fix.
- **The Seven Stages of Action** — 1 goal + 3 execution + 3 evaluation:
  1. **Goal** (form the goal) → 2. **Plan** (the action) → 3. **Specify** (an action sequence) → 4. **Perform** (the sequence) → 5. **Perceive** (the state of the world) → 6. **Interpret** (the perception) → 7. **Compare** (outcome with goal).
  - The cycle can start top-down (**goal-driven**) or bottom-up from an event in the world (**event-/data-driven**); much everyday behavior is **opportunistic** rather than planned. Goals nest: subgoals, subplans, feedback loops.
  - How to apply: as a design checklist — the user must be able to answer all seven questions ("What do I want to accomplish? … Have I accomplished my goal?"). Each unanswerable question marks a design gap.
- **Feedforward vs. Feedback** — feedforward (signifiers, constraints, mappings, conceptual model) answers the execution-side questions ("what can I do?"); feedback answers the evaluation side ("what happened?"). Both must match how people think about the goal.
- **Three Levels of Processing** (from *Emotional Design*):
  - **Visceral** — fast, automatic, subconscious immediate judgment (safe/dangerous, attractive/repulsive). Driven by appearance; no cause assigned. "Lizard brain."
  - **Behavioral** — home of learned skills and of *expectations*; every action carries hope/fear before, and satisfaction/frustration after, results resolve. Feedback resolves expectations — even bad news beats silence.
  - **Reflective** — conscious, slow cognition; assigns cause, blame, pride. Produces the *memories* of the experience, which outlast the experience itself and drive recommendations ("attractive things work better").
  - Design must address all three levels; emotion and cognition are inseparable — cognition assigns meaning, emotion assigns value.
- **Seven Stages × Three Levels** — visceral emotion colors approach/state-sensing; behavioral emotions ride execution expectations and feedback; reflective emotions judge outcomes and causes. **Flow** (Csikszentmihalyi) arises when challenge slightly exceeds skill at the behavioral level — too easy → boredom, too hard → anxiety.
- **Root cause analysis of goals** — keep asking "why is that the goal?" Levitt's "people want a quarter-inch hole, not a drill" stops too soon: they want shelves installed; maybe they want books stored — maybe e-books. Radical innovation comes from re-asking the real goal; incremental innovation comes from patching the gulfs.
- **The Seven Fundamental Design Principles**: 1. Discoverability, 2. Feedback, 3. Conceptual model, 4. Affordances, 5. Signifiers, 6. Mappings, 7. Constraints (physical, logical, semantic, cultural).
- **Norman's error credo**: eliminate the term "human error" — it is bad communication or interaction design. Treat person–machine interaction as *collaboration* in which the machine, not only the person, accommodates.

## Key Concepts
- **Subconscious vs. conscious cognition**: subconscious is fast, automatic, multi-resource, pattern-matching, runs skilled behavior; conscious is slow, controlled, limited, invoked for novelty, learning, danger. We rationalize *after* acting.
- **Declarative vs. procedural memory**: knowing facts vs. knowing how — the doorknob-side question is answered by imagining the *action*.
- **Folk theory / erroneous conceptual model**: e.g. thermostat-as-valve. Most home thermostats are on/off switches; cranking to max heats no faster, only overshoots.
- **Learned helplessness / taught helplessness**: repeated failure → "I can't do this" → stop trying → self-fulfilling prophecy. Everyday design (and math curricula) practically teach it.
- **Attribution asymmetry**: we blame our own troubles on the environment and others' troubles on their personality — *except* with "simple" everyday things, where we falsely blame ourselves, producing a **conspiracy of silence** that hides design faults.
- **Positive psychology of failure**: replace "failure" with "learning experience"; IDEO's creed "fail often, fail fast."

## Mental Models
- When feedback is absent or delayed, people **repeat the action, harder** — the deadly push-the-exit-door pattern. Design for it (panic bars: affordance + signifier aligned with panic behavior).
- Underpromise durations: show the slow end of the estimate so reality beats expectations (the emotional system responds to *changes* in state).
- People are storytellers: they will always construct a causal model from whatever fragments the design provides. If you don't supply the story, they invent one — often wrong.
- Users blaming themselves is a *signal of bad design being hidden from you*: the Return/Enter key study — everyone made the error, nobody reported it, because each thought it was their own fault.

## Anti-patterns
- **Error messages that scold and halt**: eliminate them; provide help and guidance, treat input as partially correct, let people continue — never make them start over.
- **Rigid input formats** (dates, phone numbers) that serve programmer laziness, not machine necessity — accept every intelligible format.
- **Blame-the-operator accident inquiry**: "human error" verdicts that leave the systemic cause in place, guaranteeing recurrence.
- **Designing only for the smooth path**: the hard, necessary part of design is when things do *not* go as planned.

## Worked Example
**The jammed filing cabinet, staged.** Norman's landlady couldn't open a drawer and concluded "I'm so bad at mechanical things." Norman's run through the stages: goal (open drawer) → conceptual model (catch mechanism probably misaligned) → plan: wiggle drawer → feedback: no movement → revise plan: twist panel forcefully → feedback: slight movement, still shut → revise again: bang on it → drawer opens → interpretation (invented, evidence-free): "my hit jarred the mechanism." Two lessons: (1) a conceptual model is what lets you generate *next* actions when the first plan fails — the landlady had none, so she was stuck; (2) she blamed herself when the mechanism was at fault — "it is the mechanical thing that should be apologizing." Contrast with the **Nest thermostat**, which closes both gulfs: screen shows current temp, target temp, heating/cooling state by color, and a prediction ("Now 75°, will be 72° in 20 minutes") — the device narrates its own conceptual model.

## Key Takeaways
1. Diagnose usability problems by gulf: can't figure out what to do = execution; can't tell what happened = evaluation.
2. Run the seven-question checklist; every stage the design leaves unanswered is a defect.
3. Provide feedforward (what can I do?) as deliberately as feedback (what happened?).
4. Design for all three levels — visceral appeal, behavioral expectations + feedback, reflective memory. The reflective memory is what gets your product recommended.
5. Keep asking "why is that the goal?" — root cause analysis of goals is where new product categories come from.
6. Self-blaming users are hiding your design faults; observe behavior, don't wait for complaints.
7. Errors are design errors: guide with signifiers/constraints/mappings up front, and make errors discoverable, cheap, and recoverable after.

## Connects To
- **Ch 1**: applies the six principles to the action cycle; formalizes them as the seven design principles.
- **Ch 3**: memory (declarative/procedural) and knowledge in the head vs. world.
- **Ch 4**: constraints — the seventh principle — in depth.
- **Ch 5**: human error taxonomy (slips vs. mistakes) mapped onto the seven stages.
- **External**: Csikszentmihalyi's flow; Kahneman-style dual-process cognition; control theory (feedforward/feedback); attribution theory.
