# Chapter 3: Knowledge in the Head and in the World

## Core Idea
Precise behavior does not require precise knowledge: people combine incomplete knowledge in the head with knowledge embedded in the world. Designers can exploit this — put the knowledge users need into the design itself, and make memory unnecessary.

## Frameworks Introduced
- **Precise behavior from imprecise knowledge** — possible for four reasons:
  1. Knowledge lives both in the head and in the world.
  2. Great precision is not required — only enough to *distinguish the appropriate choice from the alternatives* (people can't draw a penny, yet use money flawlessly).
  3. Natural physical constraints in the world limit what's possible (parts only fit one way).
  4. Cultural constraints and conventions in the head prune the remaining options.
- **Partial descriptions** — memory stores only descriptions precise enough to discriminate among the *current* set of alternatives. Change the set (introduce a new coin similar to an old one) and confusion follows; newcomers, forming fresh descriptions, aren't confused. Discrimination features are learned per category (Americans use size for coins, ignore it for bills).
- **Knowledge of vs. knowledge how** — declarative knowledge (facts and rules; easy to write and teach; not necessarily true or obeyed) vs. procedural knowledge (skills; subconscious, behavioral-level; taught by demonstration, learned by practice).
- **Structure of memory**:
  - **Short-term/working memory (STM)**: automatic retention of the just-present; fragile — distraction wipes it. Traditional capacity five to seven items; **design as if it holds 3–5**. Capacity is measured in items (likely pointers to LTM), so *meaningful chunks* stretch it.
  - **Long-term memory (LTM)**: effectively unlimited capacity, but slow to write and retrieve; retrieval is *reconstruction*, not playback — subject to distortion and false memories (hence unreliable eyewitnesses). Material stored under one interpretation can't be found under another; sleep rehearsal strengthens (and can falsify) traces.
  - **Memory for arbitrary vs. meaningful things**: rote learning is slow and gives no ability to recover from problems; meaningful structure (a conceptual model) turns arbitrary mappings into derivable ones.
- **Approximate models** — practice needs "good enough," not truth: °C ≈ (°F−30)/2; "STM has five slots"; estimate arithmetic by rounding then correcting. A conceptual model need not be accurate as long as it produces correct behavior (Sayeki's motorcycle-signal model, below).
- **Prospective memory & reminders** — remembering to act in the future. Every reminder has two parts: the **signal** (that something must be remembered — string on finger) and the **message** (what it is — the written note). An effective reminder delivers *both*, at the right time and place.
- **Tradeoff: knowledge in the world vs. in the head** —
  | Knowledge in the World | Knowledge in the Head |
  |---|---|
  | Available whenever perceivable; self-reminding | Requires learning and retrieval effort |
  | Interpretation substitutes for learning | Learning eased by meaning/structure/conceptual model |
  | Slowed by need to find and interpret | Efficient once automated |
  | Easy at first encounter | Hard at first encounter |
  | Can clutter; needs graphic/industrial design skill | Nothing visible → cleaner appearance, at cost of learnability |
- **Transactive memory / cybermind** (Wegner) — memory distributed across other people and devices. "It is things that make us smart": person + artifact is the intelligent unit; remove the technology and performance collapses. Judge the quality of the combined result, not where the knowledge resides.
- **Three levels of natural mapping** (best → third-best):
  1. Controls mounted **on** the item controlled.
  2. Controls **as close as possible** to the item.
  3. Controls arranged in the **same spatial configuration** as the items.
- **Natural mappings vary with culture** — "natural" depends on the chosen metaphor and point of view: moving-text vs. moving-window scrolling; inside-out vs. outside-in attitude indicators; cultures where the future is behind you (Aymara) or laid east–west (Australian Aboriginal groups). Switching metaphors mid-population causes dangerous confusion.

## Key Concepts
- **Constraints simplify memory**: epic singers "recite" 9,000-line poems by re-creating them within rhyme/rhythm/theme constraints (Lord's *Singer of Tales*); joint constraints (meaning + rhyme) can reduce candidates to one ("ghost, steel, year"). Reassembly of a 10-part device isn't 10! choices — physical and cultural constraints prune it to a few.
- **Security vs. memory**: the more complex the password rules, the *less* secure the system — people write passwords down and prop secure doors open with bricks. Best current answer: multi-factor — "something you have" + "something you know."
- **Chunking/mnemonics**: transform arbitrary digits into meaningful items; don't design systems that require such expertise.
- **Modality separation**: interfering tasks hurt STM less across senses — pair visual driving with auditory instructions and haptic lane warnings.

## Mental Models
- Before demanding the user learn something, ask: can the design carry the knowledge instead? "The most effective way of helping people remember is to make it unnecessary."
- Design for descriptions, not photographs: users store just enough to discriminate — so make new things *discriminably different* from their neighbors in the features users already attend to.
- Pilots handle rapid-fire air-traffic instructions by immediately converting head-knowledge to world-knowledge: write it down or dial it into the equipment as it's heard. Design implication: the easier the transfer into the device, the fewer memory errors.
- Out of sight, out of mind: as paper artifacts move onto screens, previously visible knowledge-in-the-world disappears — the design must re-display it at the right moment.

## Anti-patterns
- **One-dimensional control row for a two-dimensional burner layout**: four possible mappings, all in commercial use, even from the same manufacturer — guarantees errors. Known solution (spatial correspondence) has been in textbooks for decades.
- **Critical info in a vanishing message**: the error dialog disappears exactly when the user needs to act on it.
- **Auto-logout amid interruptions**: nurses copying medical data onto their hands because the privacy timeout kept erasing their working context.
- **Gesture faucets/dispensers without signifiers**: right mapping, zero discoverability — you wave at a broken or mechanical device in vain.
- **Arbitrary codes serving machines** (postal codes, rigid password rules): burden shifted to human memory for the machine's convenience.

## Worked Example
**Professor Sayeki's turn-signal fix — a deliberately "wrong" model that works.** His motorcycle's turn-signal switch sat on the left handlebar and moved forward/backward; he kept forgetting which direction meant which. The unusable mapping: "push left switch forward = turn left" (wrong). His reinterpretation: in a left turn, the *left handlebar end moves backward*; in a right turn it moves forward — so map the switch to the *handlebar's* motion, and switch motion mimics handlebar motion: a natural mapping, instantly memorable. The kicker: physically, motorcycles countersteer (to turn left you first steer right), so his model contradicts the real dynamics — and he knew it. It's still the right model, because conceptual models don't have to be true; they have to produce correct behavior in the target situation. Design lesson: if a mapping feels arbitrary, invent (or supply) a meaningful structure that makes it derivable — or better, redesign so the knowledge is in the world.

## Key Takeaways
1. Put required knowledge in the world; reserve knowledge-in-the-head demands for what users do so often it automates.
2. Design decisions only need to make the correct choice *unambiguous* — full precision is wasted effort.
3. Assume working memory holds 3–5 items and evaporates on distraction; never flash critical information and take it away.
4. Retrieval from LTM is reconstruction: structure and meaning determine what can be recalled — give users a conceptual model, not rote sequences.
5. Reminders need signal + message, at the right time and place.
6. Use natural mapping: on the device > next to it > spatially congruent layout. Standardize when spatial mapping is impossible.
7. "Natural" is cultural: identify which metaphor (what moves?) your users hold before choosing a mapping.
8. Security that ignores human memory limits makes systems less secure.

## Connects To
- **Ch 1**: mappings and conceptual models introduced; here grounded in memory.
- **Ch 2**: declarative/procedural memory; behavioral level runs procedural skill.
- **Ch 4**: constraints as designed knowledge-in-the-world (forcing functions).
- **Ch 6**: testing products before purchase; observation of real use.
- **External**: Nickerson & Adams penny study; Lord's oral-tradition research; Wegner's transactive memory; Whitehead — "civilization advances by extending the number of operations we can perform without thinking."
