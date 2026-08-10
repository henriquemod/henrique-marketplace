# Chapter 1: Starting from Scratch

## Core Idea
Don't "design the app" — design one feature at a time in low fidelity, with pre-defined systems that eliminate decision fatigue.

## Frameworks Introduced
- **Start with a feature, not a layout**: An app is a collection of features, and you can't make shell decisions (nav placement, containers, logo) until features exist.
  - When to use: Any new app or major redesign.
  - How: Pick one piece of real functionality (e.g. "search for a flight"), list only the elements it needs (fields + button), and design just that. The shell emerges later from what the features demand.
- **Detail comes later (low-fidelity first)**: Postpone typefaces, shadows, icons, and color during early exploration.
  - How: Sketch with a thick Sharpie on paper (Jason Fried's trick — obsessing over detail is physically impossible), then refine in grayscale so spacing, contrast, and size do all the hierarchy work. Add color last.
  - Why it works: Grayscale forces a strong hierarchy that survives any color scheme; sketches are disposable, so you explore faster and leave them behind once decided.
- **Work in cycles**: Design a simple version of one feature → build it for real → fix problems in the working UI → return to design mode for the next feature.
  - Why: It's far easier to fix design problems in an interface you can use than to imagine every edge case (2000 contacts, double-booked calendar slots) in the abstract.
- **Be a pessimist**: Never imply functionality in a design you aren't ready to build.
  - How: Design the smallest useful version you can ship; treat every feature as harder to build than it looks. "Nice-to-haves" get designed later.
- **Choose a personality**: A design's feel is determined by concrete factors, not vibes.
  - How: pick deliberately across font (serif = elegant/classic, rounded sans = playful, neutral sans = plain), color (blue = safe/familiar, gold = expensive/sophisticated, pink = fun), border radius (none = serious/formal, small = neutral, large = playful), and language (formal = official, casual = friendly). Stay consistent — never mix square and rounded corners.
- **Limit your choices (design with systems)**: Pre-define constrained scales for every low-level value so you never hand-pick from an infinite pool.
  - How: 8–10 pre-chosen color shades instead of the color picker; a restrictive type scale instead of pixel-nudging. Define systems for font size/weight, line height, color, margin, padding, width, height, shadows, border radius, border width, opacity.

## Key Concepts
- **The shell**: The app's chrome (nav, containers, logo placement) — the wrong place to start.
- **Low-fidelity design**: Sharpie sketches and grayscale mockups used to explore fast and stay out of the details.
- **Decision fatigue**: The paralysis of choosing between near-identical values (12px vs 13px); cured by constrained systems.
- **Process of elimination**: Picking values from a scale by comparing neighbors instead of judging in isolation.
- **Personality**: The emotional register of a design (secure/professional vs fun/playful), set by font, color, radius, and language.

## Mental Models
- Think of an app as a bag of features, not a shell to fill.
- Treat static mockups as disposable — users can't do anything with them.
- Think of systems as paying the decision cost once instead of on every screen.
- When choosing an audience personality, look at the other sites your users already use — match their register, but don't clone direct competitors.

## Anti-patterns
- **Designing the shell first**: You lack the information to decide navigation before features exist — guaranteed frustration.
- **High-fidelity too early**: Fonts and shadows at the sketch stage slow exploration and hide hierarchy problems.
- **Designing every screen up front**: Edge cases are near-impossible to solve in the abstract; build early instead.
- **Implying unbuilt features**: A comment box designed with attachments blocks shipping the comment box at all.
- **Unlimited choice**: Millions of colors and thousands of fonts are a paralyzing curse, not freedom.

## Worked Example
Picking an icon size by elimination, using a pre-defined scale of 12 / 16 / 24 / 32px:
1. Guess the best fit — say 16px.
2. Try the neighbors on either side: 12px and 24px.
3. If both outer options look obviously wrong, 16px wins — done.
4. If an outer option (say 24px) looks best, repeat with 24px as the middle value (compare 16px and 32px) to confirm nothing beats it.

Because every value on the scale is noticeably different, two of three candidates are always obviously bad, and the decision takes seconds. The same elimination works for spacing, font sizes, shadows — anything with a defined scale.

## Key Takeaways
1. Start every project with one real feature; the shell comes later.
2. Explore in Sharpie/grayscale; hold color until hierarchy works without it.
3. Design → build → iterate in short cycles; never design the whole app up front.
4. Ship the smallest useful version; design nice-to-haves only when you're ready to build them.
5. Personality = font + color + border radius + language, applied consistently.
6. Pre-define scales for every recurring value and pick by process of elimination.

## Connects To
- **Ch 3**: The spacing and sizing system is the flagship example of "limit your choices".
- **Ch 4**: The type scale extends the same system thinking to text.
- **Ch 5**: "Define your shades up front" is the color instance of designing systems in advance.
