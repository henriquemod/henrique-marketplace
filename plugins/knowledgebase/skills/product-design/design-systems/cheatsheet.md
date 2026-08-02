# Cheatsheet — Design Systems (Alla Kholmatova)

## Decision rules
- **When someone says "our design system" meaning the component library** → correct the frame: system = patterns + practices; the library is a tool and "no pattern library will fix bad design."
- **When defining any new module** → start from the behavior it encourages, name it by action/purpose, sketch its content structure *before* visual design.
- **When two elements look similar** → merge only if they share purpose *and* content structure; same structure but different context → variant; else keep separate. Test: "if I change one, should the other change too?"
- **When you can't name a pattern** → stop wordsmithing; the purpose is unclear or overlaps another pattern. Fix the design question first.
- **When a principle can't settle an argument** → it lacks a point of view; rank your principles (Salesforce: Clarity > Efficiency > Consistency > Beauty) or state the trade ("Direction over Choice").
- **When content keeps breaking a module** → diagnose: wrong purpose, wrong design, or wrong pattern for that content — never patch with one-off style tweaks.
- **When tempted to change a style "improvement"** → check it against signature patterns first; swapping squares for circles can change the whole brand feel.
- **When a business request lands as "just styling"** → treat it as a perceptual pattern decision; off-brand exceptions compound (yellow-banner effect).
- **When adding color/type/spacing/animation options** → need, not variety, justifies options; define base + increments; prune with contrast checks.
- **When the library grows unfindable** → reorganize by purpose or users' mental models; findability failure is why people build duplicates.
- **When pitching the system** → quantify inefficiency (hours per component, 10–20× page-build speed), don't show inconsistency screenshots.

## Choosing your system's position (ch 6)
| Parameter | Go this way when… | Watch out for |
|---|---|---|
| Strict rules | Many teams/platforms; consistency is paramount | Rigidity, UX-for-consistency trades; keep escape valves |
| Loose rules | Deep shared culture; context-sensitivity valued | Fragmentation without total alignment on purpose |
| Modular | Scale, reuse, parallel teams, adaptation | Generic blandness; forced reuse; design the connections |
| Integrated | One-offs, campaigns, art direction | Doesn't scale or adapt |
| Centralized | Need ownership, curated direction | Bottlenecks (2 weeks per module at Airbnb) |
| Distributed | Autonomous culture, no spare headcount | "A couple of people contributing a lot" → stall |

The right system is the one whose downsides you can manage — not someone else's system.

## Thresholds & defaults
- Design principles: **3–5**, recallable from memory, each paired with a live interface example.
- Inventory workshop: **4–8 people**, cross-discipline; **10–12 key screens**; after foundational UX work, not before a redesign.
- Interface inventories: first one comprehensive, then focused ones **every few months** (~2h each).
- Design-system catch-ups: **~30 min**, weekly → fortnightly, ≤16–20 people.
- Modular build cost: **~2× a one-off**; reuse ≈ free. Library pages: **days vs weeks** for new design.
- Primary button: **once per screen**. Persona traits: **5–7, with limits** ("fun, but not childish").
- Rollout: patterns to **80%** in spikes, refine after; screenshots now, living code later.

## Tells & smells
- Several versions of the same module, many shades of one color, tiny changes taking hours → language isn't shared; run a purpose-directed inventory.
- Everyone documents diligently but duplicates persist → findability/organization problem, not discipline problem (Sipgate).
- Vocabulary shared but interpretations differ ("Scenario" means three things) → shared words ≠ shared use.
- Red heading nobody can click while red means interactive → purpose-inconsistent color; recolor or make it interactive.
- Consistent values, inconsistent feel → you standardized properties, not relationships (proportions, type↔spacing, timing that *feels* even).
- Perfectly consistent but increasingly generic → consistency ≠ coherence; give experimentation a sanctioned space and fold-in path.
- "It'll be in sync eventually" anxiety → "It's always slightly off-sync. If it's too perfect, it's not going to work" (Atlassian); sync tolerance scales with looseness.

## The stack (Part I in one line each)
Purpose → Principles → Functional + Perceptual patterns → Shared language. Everything optimizes toward the product's purpose; patterns render intent; language makes it collective.
