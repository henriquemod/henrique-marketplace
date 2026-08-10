# Chapter 3: Layout and Spacing

## Core Idea
Generous white space, a non-linear spacing scale, and content-driven (not grid-driven) sizing are what make layouts feel clean and deliberate.

## Frameworks Introduced
- **Start with too much white space**: White space should be *removed* until satisfied, not added until tolerable.
  - Why it works: adding space stops at "not actively bad"; starting oversized and trimming lands at "actually great". What feels like too much around one element reads as just enough in a full UI.
  - Exception: dense UIs (dashboards where lots of data must be visible at once) are fine — as a deliberate decision, never a default.
- **Establish a spacing and sizing system**: A constrained, pre-defined scale for all spacing/sizing decisions.
  - How: Start from a base of 16px (divides cleanly; browser default font size). Build the scale with factors and multiples, packed tightly at the small end and progressively further apart going up.
  - Threshold: **no two adjacent values closer than ~25%** — 12px→16px is a 33% jump (meaningful), 500px→520px is 4% (imperceptible noise). "Multiples of 4px" alone fails this test.
- **You don't have to fill the whole screen**: Give each element the space it needs — a 600px interface on a 1400px canvas is fine.
  - Tools: shrink the canvas (~400px, mobile-first) when designing small things on big screens, then scale up and fix compromises; split narrow content into columns (e.g. form + supporting-text column) rather than widening it.
- **Grids are overrated**: Fluid percentage-based grids force compromises; many elements want fixed widths.
  - How: Give a sidebar a fixed width optimized for its content and let the main area flex; use max-width and only shrink when the screen is smaller than that; don't size components in percentages unless you actually want them to scale.
- **Relative sizing doesn't scale**: Ratios between elements don't survive context changes.
  - Evidence: 18px body / 45px headline (2.5em) on desktop; on mobile with 14px body the right headline is 20–24px — 1.5–1.7×, a different relationship entirely. Rule: large elements shrink faster than small ones; extremes converge on small screens. Same for components: button padding should get disproportionately generous at large sizes and tighter at small — proportional scaling just looks like zoom.
- **Avoid ambiguous spacing**: Groups connected by spacing need more space *around* the group than *within* it.
  - Where it bites: form label/input stacks (label must sit closer to its own input than to the previous field), space above section headings, bullet-list spacing vs line-height, and horizontally laid-out components.

## Key Concepts
- **White space**: Breathing room between elements; the cheapest cleanup tool that exists.
- **Spacing scale**: The pre-defined set of spacing/sizing values (16px-based, ≥25% steps).
- **Fixed vs fluid width**: Content-optimized constant size vs percentage-of-parent size.
- **Max-width + shrink-when-needed**: Sizing that never makes an element smaller than optimal while space exists.
- **Ambiguous spacing**: Equal spacing inside and outside a group, hiding which elements belong together.

## Mental Models
- Treat white space like sculpting: carve away from a generous block.
- Ask of every element: "does this actually need to scale with the screen?" If not, fix its width.
- Grouping is proximity: elements closer together read as related — always.
- On smaller screens, big things shrink fast, small things barely shrink.

## Anti-patterns
- **Adding margin until it stops looking bad**: Guarantees cramped designs.
- **Linear scales / "everything a multiple of 4"**: Doesn't remove decisions between near-identical big values.
- **Full-width everything**: Spreading content out because the screen is big makes it harder to interpret.
- **Grid religion**: 25% sidebars that grow with the window and crush on narrow screens.
- **em-defined component proportions**: Buttons that "scale" like a zoomed screenshot.
- **Fluid-grid card sizing**: A 6-column login card that's wider at medium breakpoints than large ones; use max-width instead.

## Worked Example
Building the spacing scale, end to end:
1. Base: 16px.
2. Small end, tightly packed: 4, 8, 12, 16, 24, 32 — each jump ≥25%, because at icon/padding size a few pixels matter (12→16 is 33%).
3. Large end, spread out: 48, 64, 96, 128, 192, 256... — jumps grow because at card/hero scale only big differences are perceivable.
4. Usage: need space under an element? Grab a value; not enough? The next value up is probably perfect. No more agonizing between 120px and 125px — 125px isn't on the scale.
Payoff: faster decisions (especially designing in the browser, typing numbers) plus a subtle consistency across every screen.

## Key Takeaways
1. Start with too much white space and remove; dense is a decision, not a default.
2. Build a 16px-based scale with ≥25% between adjacent values; use it for everything.
3. Use only the width the content needs; design mobile-first on a small canvas.
4. Fixed widths for content-shaped elements, max-width for the rest; grids only where fluidity is truly wanted.
5. Abandon proportional/em scaling across screen sizes and component sizes.
6. More space around groups than within them — always.

## Connects To
- **Ch 1**: This chapter is "limit your choices" applied to space.
- **Ch 4**: The type scale mirrors this scale's non-linear construction and aligns with it.
- **Ch 8**: "Use fewer borders" leans on spacing as a separator.
