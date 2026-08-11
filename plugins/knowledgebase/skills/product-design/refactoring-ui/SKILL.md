---
name: refactoring-ui
description: "Knowledge base from \"Refactoring UI\" by Adam Wathan & Steve Schoger. Use when applying their frameworks for visual hierarchy, spacing systems, typography, color palettes, shadows/depth, or UI polish; studying the book; or referencing its concepts."
disable-model-invocation: true
---

<!-- argument-hint: [topic, framework name, or chapter number] -->

# Refactoring UI
**Authors**: Adam Wathan & Steve Schoger | **Pages**: ~252 | **Chapters**: 9 | **Generated**: 2026-08-09

## How to Use This Skill

- **Without arguments** — load core frameworks for reference
- **With a topic** — ask about `hierarchy`, `shadows`, or another indexed topic; I find and read the relevant chapter
- **With chapter** — ask for `ch05`; I load that specific chapter
- **Browse** — ask "what chapters do you have?" to see the full index

When you ask about a topic not covered in Core Frameworks below, I will read the relevant chapter file before answering.

---

## Core Frameworks & Mental Models

**Start with a feature, not a layout.** An app is a collection of features; you can't design the shell (nav, containers) before features exist. Design one real feature in low fidelity (Sharpie, then grayscale — hold color until hierarchy works without it), build it, iterate, repeat. Ship the smallest useful version; never imply functionality you won't build now.

**Limit your choices — design with systems.** Pre-define constrained scales for every recurring value (font size/weight, line height, color, spacing, sizing, shadows, radius, opacity) and pick by process of elimination: guess, compare neighbors, keep the obvious winner. Systems pay the decision cost once instead of on every screen.

**Hierarchy is everything.** Visual hierarchy — not styling — makes designs feel "designed". Use three text colors (dark/grey/lighter grey) and two weights (400–500, 600–700; never <400 in UI) so font size doesn't carry all the work. On colored backgrounds, hand-pick same-hue lower-contrast text — never grey, never white-at-opacity. When something won't stand out, de-emphasize its competitors. Kill `label: value` displays when format or context speaks ("$19.99", "3 bedrooms"). Pick HTML elements for semantics, style for hierarchy. Rank actions in a pyramid: one solid primary, outline secondaries, link tertiaries; destructive actions get red-bold only in the confirmation dialog where they're primary. Weight and contrast are counterweights: soften heavy icons with color, thicken too-subtle borders instead of darkening.

**White space is removed, not added.** Start with too much and trim; adding until "not bad" guarantees cramped. Dense UIs are a deliberate choice, never a default. Spacing scale: base 16px, adjacent values ≥25% apart. Give elements only the width they need (max-width + shrink-when-needed beats fluid grids; sidebars get fixed content-optimized widths). Proportions don't survive screen changes — big elements shrink faster than small ones; drop em-based scaling. Groups need more space around than within.

**Type is a hand-crafted system.** Pick ~9 sizes by hand (12–48px) in px/rem, never em (nested compounding) and skip modular-scale math (fractional pixels, missing middle sizes). Fonts: neutral sans or system stack; filter to ≥5 weights, sort by popularity, steal from design-led sites. Line length 45–75 chars (20–35em). Line-height rises with line length, falls with font size (1 for headlines, up to 2 for wide small text). Baseline-align mixed sizes; right-align table numbers; center only short blocks. Letter-spacing: tighten legibility fonts used as headlines, widen all-caps, otherwise leave alone.

**Color is a big pre-defined palette in HSL.** Five-hex generators can't build products: you need 8–10 greys (no true black), 5–10 shades of one or two primaries, plus accent colors with shades. Build each scale up front (base 500 = button-worthy; 900 = text; 100 = tinted background; fill gaps by eye) — never lighten()/darken() on the fly. Raise saturation as lightness leaves 50% or shades wash out; lighten/darken without dulling by rotating hue ≤20–30° toward bright (60°/180°/300°) or dark (0°/120°/240°) hues. Saturate greys for temperature. Accessibility (4.5:1) without ugliness: flip to dark-text-on-light-tint instead of darkening backgrounds. Never let color carry meaning alone — add icons or light/dark contrast for colorblind users.

**Depth = light comes from above.** Raised: hand-picked lighter top edge + small sharp shadow below. Inset: shadowed top + lighter bottom edge. Define ~5 shadows as an elevation scale and assign by z-position (button < dropdown < modal); grow shadows on grab, shrink on press. Best shadows have two parts: soft cast + tight contact, the contact fading with elevation. Flat designs keep depth via lighter-feels-closer color and solid no-blur shadows; overlap elements across boundaries for layers.

**Images have rules.** Use professional/stock photos — never placeholders you'll "replace with phone photos". Unreadable text over photos is the image's fault: overlay, lower contrast, multiply-colorize, or no-offset glow shadow. Everything has an intended size: don't blow up 16px icons (enclose in colored shapes), don't shrink full screenshots (shoot smaller viewports or simplify), redraw favicons at 16px. Crop user uploads in fixed containers (`background-size: cover`); contain background bleed with inner shadows, not borders.

**Polish is cheap details.** Supercharge existing elements: icon bullets, promoted quotes, custom checkboxes, fancy link underlines, accent borders (card tops, nav, alerts — zero talent required), background tints/gradients (hues ≤30° apart)/low-contrast patterns. Replace borders with spacing, background shifts, or shadows. Empty states are first impressions: illustration + emphasized CTA + hidden dead controls. Components have no required shape — dropdowns with columns, tables with merged cells, radios as selectable cards.

**Keep leveling up.** Catalogue decisions you wouldn't have made in designs you admire; rebuild favorite UIs without dev tools and mine the differences.

---

## Chapter Index

| # | Title | Key Frameworks |
|---|-------|----------------|
| [ch01](chapters/ch01-starting-from-scratch.md) | Starting from Scratch | feature-first, low-fidelity, personality, limit your choices |
| [ch02](chapters/ch02-hierarchy-is-everything.md) | Hierarchy is Everything | visual hierarchy, emphasize by de-emphasizing, labels last resort, action pyramid |
| [ch03](chapters/ch03-layout-and-spacing.md) | Layout and Spacing | white-space-first, spacing scale, grids overrated, ambiguous spacing |
| [ch04](chapters/ch04-designing-text.md) | Designing Text | hand-crafted type scale, font heuristics, line length/height, baseline alignment |
| [ch05](chapters/ch05-working-with-color.md) | Working with Color | HSL, shade scales 100–900, hue rotation, accessible contrast, colorblind safety |
| [ch06](chapters/ch06-creating-depth.md) | Creating Depth | light-from-above, elevation system, two-part shadows, flat depth, overlap |
| [ch07](chapters/ch07-working-with-images.md) | Working with Images | text-on-image contrast, intended size, user-content containment |
| [ch08](chapters/ch08-finishing-touches.md) | Finishing Touches | supercharged defaults, accent borders, empty states, fewer borders |
| [ch09](chapters/ch09-leveling-up.md) | Leveling Up | decision mining, blind rebuilds |

## Topic Index

- **Accent borders/colors** → ch08, ch05
- **Accessibility (contrast, colorblind)** → ch05
- **Actions/buttons (hierarchy, destructive)** → ch02
- **Alignment (text, baseline, numbers)** → ch04
- **Backgrounds (decoration, gradients, patterns)** → ch08
- **Borders (fewer, replacements)** → ch08
- **Border radius (personality)** → ch01
- **Color palettes/shades** → ch05
- **Depth/elevation** → ch06
- **Empty states** → ch08
- **Fonts (choosing)** → ch04
- **Forms (labels, custom controls)** → ch02, ch08
- **Greys (shades, temperature)** → ch05
- **Grids/layout widths** → ch03
- **Hierarchy (visual)** → ch02
- **HSL / hue rotation** → ch05
- **Icons (weight, sizing)** → ch02, ch07
- **Images/photos/screenshots** → ch07
- **Labels (data display)** → ch02
- **Learning/practice** → ch09
- **Letter-spacing** → ch04
- **Line length / line-height** → ch04
- **Links (styling)** → ch04
- **Low-fidelity / process** → ch01
- **Personality (font, color, radius, language)** → ch01
- **Responsive sizing** → ch03
- **Shadows** → ch06
- **Spacing system / white space** → ch03
- **Systems / limiting choices** → ch01, ch03, ch04, ch05
- **Tables (numbers, creative)** → ch04, ch08
- **Type scale** → ch04
- **User-uploaded content** → ch07

## Supporting Files

- [glossary.md](glossary.md) — all key terms with definitions
- [patterns.md](patterns.md) — all techniques and design patterns
- [cheatsheet.md](cheatsheet.md) — thresholds, decision rules, and smells

---

## Scope & Limits

This skill covers the book content only. For hands-on implementation in your codebase, combine with project-specific tools. For topics beyond this book, check related skills (atomic-design, design-systems, design-of-everyday-things) or ask the agent directly.
