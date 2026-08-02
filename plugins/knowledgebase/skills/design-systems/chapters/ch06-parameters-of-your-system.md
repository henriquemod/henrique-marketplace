# Chapter 6: Parameters Of Your System

## Core Idea
Every design system sits on three continuums — strict↔loose rules, modular↔integrated parts, centralized↔distributed organization — and no position is "correct": the right system is the one whose downsides you can manage, powered by shared design knowledge rather than tools.

## Frameworks Introduced
- **The Three Parameters** (the book's central diagnostic):
  1. *Rules: strict ↔ loose* — how precisely patterns are specified and enforced.
  2. *Parts: modular ↔ integrated* — whether parts are interchangeable and recombinable, or connected for one purpose.
  3. *Organization: centralized ↔ distributed* — whether one group or everyone maintains and evolves the system.
- **Strict archetype — Airbnb DLS**: ~60 product designers; a dedicated 6-designer DLS team plus engineering partners. Precisely specified modules (8px spacing grid, strict typography, documented interactions); design fully synchronized with engineering (Sketch modules have exact code equivalents, matching names, cross-platform iOS/Android/React Native/web parity, custom Sketch plugins); a strict new-pattern process (proposal via Sketch template → product support triage in Jira, which often finds an existing module → DLS team decides/adapts); ~90% reuse target; auto-generated always-in-sync documentation.
- **Loose archetype — TED**: 5–6 key people. "Design what's right, not what's most consistent" (Michael McWatters). Whiteboard sketches over specs; a modest "swatches" collection instead of a full pattern library — not for lack of resources, but lack of need. Works because shared knowledge (purpose, principles like "Timeless, not cutting edge") is deeply cultural.
- **Modularity fit criteria** — choose modular when the product: needs to scale and evolve; must adapt to different user needs; has many repeating parts; has multiple concurrent independent teams (e-commerce, news, e-learning, government). Choose integrated when: single specific purpose; no need to scale/change; art direction outside system bounds; few repeating parts; one-offs (conference sites, campaigns, portfolios). Spotify builds event campaigns outside its consumer modular system on purpose.
- **Centralized vs distributed org**: centralized = one group defines patterns, holds veto, manages the library → ownership, curation, focused creative direction (Apple, Airbnb), but bottleneck risk (adding an Airbnb module can take two weeks). Distributed = users of the system maintain it → autonomy, agility, resilience (TED, FutureLearn, BBC GEL), but risks stall without ownership. Hybrid: Atlassian — a curating team plus open-source contributions ("not just consent to the design language but embrace it and move it forward").

## Key Concepts
- **Modularity**: parts that are interchangeable and assemblable in various ways — agile, cost-effective, maintainable, adaptable, generative.
- **Integrated design**: parts connected for one purpose — context-specific, more coherent, faster as one-offs, easier to coordinate.
- **Consistency ≠ coherence**: modules can be perfectly consistent while combinations feel incoherent; design the connections (relative loudness, hierarchy, journey role), not just the parts.
- **Conway's law**: organizations produce designs copying their communication structures — your system will mirror your org whether you plan it or not.
- **BBC GEL model**: central "platonic ideal" patterns, per-department implementations.

## Mental Models
- Strictness, modularity and centralization are *independent of company size*: a small team with an authoritarian creative director is a small strict system; the 2,000-person BBC runs distributed.
- Systems move along the scales over time: FutureLearn started centralized/integrated and drifted distributed/modular/stricter; a system can also loosen (FutureLearn added custom marketing sections when reusable patterns felt limiting).
- Aspiring to "be like Airbnb" imports Airbnb's downsides without Airbnb's culture — pick the position whose failure modes your team can absorb.

## Anti-patterns
- **Documentation without findability — the Sipgate lesson (opening story)**: enthusiastic teams documented everything; a year later there were so many modules people couldn't find or choose one, so they kept adding new ones — duplicated patterns, now thoroughly documented. A pattern library neither starts nor ends a design system.
- **Strictness without escape valves**: rigid systems force UX compromises for consistency's sake; provide sanctioned space outside the system (experiments, side projects) and documentation compelling enough that rules are understood, not just imposed.
- **Forced reuse**: FutureLearn occasionally sacrificed a page's potential impact for reusability; balance technical efficiency against user-experience benefit.
- **Distributed by default**: Eurostar's small team expected everyone to contribute a little; instead "a couple of people contributed a lot" (Dan Jackson) — they progressed only after centralizing.
- **Generic-module blandness**: modules generic enough for all cases produce predictable design; compensate with distinct content, voice, or strong perceptual patterns.

## Worked Example
Placing real teams on the three scales:
- **Airbnb**: strict + modular + centralized → certainty and consistency, at the price of process weight.
- **TED**: loose + (selectively modular) + distributed → experimentation, fine-tuning, sensitivity to context, resting on deep shared culture.
- **FutureLearn**: mid-scale, and moving — centralized/integrated → distributed/modular, with rules tightening as consistency became a priority.
- **Sipgate's pivot**: switching distributed → centralized only worked *after* the autonomous culture saw what full autonomy produced (fragmentation); the fix was less about documentation efficiency and more a cultural shift toward shared methodology.

## Key Takeaways
1. Diagnose your system on all three scales before prescribing tools; most system pain is a parameter mismatch, not a missing library.
2. Every parameter choice trades something; choose by which downsides you can actively manage.
3. Loose systems still need solid foundations — total alignment on purpose and design approach is the price of skipping process.
4. Modularity is a spectrum and a per-area decision; keep campaign/marketing surfaces free to leave the system.
5. The heart of an effective system is shared design knowledge about what good design means for *your* product — "if that knowledge is clear, everything else will follow."

## Connects To
- **Ch 2**: principles ("Timeless, not cutting edge") as the cultural backbone that lets TED stay loose.
- **Ch 5**: shared language is what distributed systems run on (Alexander's pattern language).
- **Ch 7**: planning and practicalities of standing up the system you chose.
- **External**: Conway's law; Airbnb DLS; BBC GEL; Atlassian Design Guidelines.
