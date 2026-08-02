# Techniques & Patterns — Design Systems (Alla Kholmatova)

## Purpose-Directed Inventory (functional patterns)
**When to use**: systemizing an interface; recurring duplication of modules.
**How**: (1) Identify key behaviors per journey segment, break into actions. (2) Cut elements from screen printouts and group by the behavior they support, at one level of granularity. (3) Per group: merge, split, or create variants. Prep: 4–8 people across disciplines, ~10–12 essential screens, two printout sets, run only after foundational UX work is settled.
**Trade-offs**: slower than a visual inventory but yields shared understanding, not just visual cleanup. Repeat regularly — "it's like gardening."

## Specificity Scale Decision
**When to use**: deciding whether to unify similar elements (events vs exhibitions) or keep them separate.
**How**: ask — should users perceive them differently? Do their designs conflict? More specific = more distinct, less reusable; more generic = consistent but blander. Name to match position ("Course tabs" → "Page tabs" when generalized); when in doubt start specific.
**Trade-offs**: too many specific parts → maintenance burden; too many generic modules → generic design.

## Content Structure Mapping
**When to use**: designing/refactoring a module; testing whether elements can merge.
**How**: list core content slots (mark optional), determine hierarchy and grouping, sketch. Merge only elements sharing an underlying structure; shared structure + different context = variant. Test: "if I change this module, do I want the others to change the same way?"
**Trade-offs**: takes a cross-discipline session; pays back in markup that mirrors design and prevents fragile modules.

## Patterns as Actions (verb naming)
**When to use**: defining or naming any functional pattern.
**How**: describe what the pattern *does* ("Promote a course"), not what it looks like ("Image header"); derive an action-focused name ("Billboard").
**Trade-offs**: none meaningful — presentational names actively cause duplication.

## Content as Hypothesis
**When to use**: modules must be content-first yet fit any content.
**How**: define the module's purpose and expected content shape; test real content against it. Persistent misfit means: wrong purpose, wrong design, or wrong pattern for the content.
**Trade-offs**: requires restraint not to patch symptoms (e.g. shrinking a heading to save overflowing tabs).

## Four-Step Style Systemizing (perceptual patterns)
**When to use**: color, typography, spacing, animation, voice/tone — one style at a time.
**How**: (1) list the *roles* the style plays, specifically; (2) audit instances into role categories (type, screenshot, value, feel); (3) define usage patterns first, values second; reduce building blocks to base + increments, prune with accessibility contrast checks; (4) agree guiding principles that explain how.
**Trade-offs**: one inventory (plus integration sprint) per style; overlaps between styles are a feature, not rework.

## Signature Patterns Exercise
**When to use**: before changing styles; onboarding a team to perceptual thinking.
**How**: each person lists the product's most distinct perceptual treatments — combinations, proportions, meanings ("primarily white with pink accents"), plus off-brand markers. Compare, discuss, keep as guardrails.
**Trade-offs**: qualitative and initially vague; still prevents accidentally changing what makes the brand recognizable.

## Vague → Practical Principle Rewriting
**When to use**: design principles nobody uses or remembers.
**How**: ground each interpretable quality in product context and action: "Make it simple" → "No needless parts — if you can't explain what an element is for, it shouldn't be there." Pair each principle with a live interface example. Keep 3–5, ranked or trade-off-stating.
**Trade-offs**: takes iterations; test by recall ("can colleagues recite them?") and by use in critiques.

## Collaborative Naming
**When to use**: any new reusable pattern.
**How**: share the module and its purpose in a dedicated channel; gather cross-discipline suggestions; final call by the designer–developer pair who built it. Prefer metaphor ("Brackets"), personality ("Minion"/"Boss"), or purpose in the name. Can't name it? The purpose is unclear — that's a design smell.
**Trade-offs**: mild overhead; endless debate if no decision owner.

## Immersion Rituals
**When to use**: making the shared language stick.
**How**: pattern wall of labeled key screens; always use agreed names (in talk, files, code); design-system chapter in induction; 30-min catch-ups (weekly → fortnightly, ≤20 people); pair fluent members with less-immersed ones; keep a glossary; component-a-day printouts in shared spaces.
**Trade-offs**: cultural discipline more than time; payoff compounds.

## Business Case via Cost of Inefficiency
**When to use**: winning stakeholder support for system investment.
**How**: quantify — hours per custom component vs reuse (~2× to build modularly, ~free thereafter); code touched per site-wide change; launch speed (library pages in days vs weeks; Sipgate: 10–20× faster). Pitch "modular interface" if "design system" sounds abstract; prove on a small test project first.
**Trade-offs**: consistency screenshots alone rarely move executives.

## 80%-Then-Refine Rollout
**When to use**: standing up a system without stalling product work.
**How**: 2–3 people run spikes pushing many patterns to 80%, then refine in small follow-ups. Sequence for earliest value: publish the full library as screenshots immediately, replace with living code gradually.
**Trade-offs**: tolerating known imperfection; beats a year of invisible refactoring.

## Pattern Library Admission Workflow
**When to use**: keeping a library lean and duplicate-free.
**How**: choose criteria — (a) everything enters, with strict duplicate-checking review; (b) enters on second/third use, with a log of undocumented patterns; or (c) generic purpose → library, specific purpose → shared one-off. Standard submission: name, description (What is it? What for? How does it achieve it?), author, date; review on a regular cadence. Pick a curation model: curator (coach contributors; loose/distributed) or producer (create centrally; strict/centralized) — partners, not police.
**Trade-offs**: each criterion fails without its compensating process.

## CTA / Link Classification
**When to use**: auditing buttons and links.
**How**: classify as calls to action vs links, not buttons vs links. Action on current page → CTA button; navigates away → CTA link (may look like a button); embedded optional pathways → standard links. Encode importance rules (e.g. one primary per screen; flat = mandatory, ghost = optional).
**Trade-offs**: your definitions may differ (Carbon vs Polaris disagree); consistency of expressed purpose is what matters.
