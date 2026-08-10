# Chapter 4: Designing Text

## Core Idea
Typography quality comes from a hand-crafted type scale, proven fonts, and matching line length, line-height, alignment, and letter-spacing to how text is actually read.

## Frameworks Introduced
- **Establish a type scale (hand-crafted, not modular)**: Pre-define every font size in the UI.
  - Why not modular scales (16px × 4:5 ratio etc.): they produce fractional values (31.25px, 39.063px — browsers round subpixels inconsistently) and too few sizes for UI work (you'll want sizes between 12–16 and 16–21).
  - How: Hand-pick a scale — the book's example: **12, 14, 16, 18, 20, 24, 30, 36, 48px** — constrained enough to speed decisions, rich enough to never feel limiting; aligns with the Ch 3 spacing scale.
  - Rule: Define sizes in **px or rem, never em** — nested em sizes compound (1.25em containing .875em computes to 17.5px, off-scale).
- **Use good fonts**: Heuristics that substitute for years of typographic taste:
  1. Play it safe: neutral sans-serif, or the system font stack (`-apple-system, Segoe UI, Roboto, Noto Sans, Ubuntu, Cantarell, Helvetica Neue`).
  2. Ignore typefaces with fewer than five weights (10+ styles counting italics on Google Fonts filters out 85% of options) — more weights correlates with more crafting care.
  3. Optimize for legibility: avoid condensed, short-x-height headline faces for body/UI text.
  4. Trust the crowd: sort directories by popularity.
  5. Steal from sites whose design teams care; inspect what they use.
- **Keep your line length in check**: 45–75 characters per line for reading comfort.
  - How: 20–35em paragraph width. Keep paragraphs at this measure even when the surrounding content area is wider for images/components — mixed widths look more polished, not less.
- **Baseline, not center**: Align mixed font sizes on one line by their baseline, not vertical centers — the eye already reads the baseline as the reference; centering offsets it awkwardly, worst when sizes sit close together.
- **Line-height is proportional**: One value (like 1.5) is not universal.
  - Line length: taller line-height for wider content (up to ~2), ~1.5 for narrow — the further the eye travels back, the more help it needs finding the next line.
  - Font size: **inversely proportional** — small text needs generous line spacing; large headlines can go as tight as 1.
- **Not every link needs a color**: In link-dense UIs, loud paragraph-style link treatment is overbearing.
  - How: emphasize most links with just heavier weight or darker color; truly ancillary links can reveal underline/color only on hover.
- **Align with readability in mind**:
  - Left-align by default (match the language's direction).
  - Center only headlines and blocks of 2–3 lines max; if a to-be-centered block runs long, rewrite it shorter.
  - **Right-align numbers in tables** — aligned decimals make values comparable at a glance.
  - Justify only for print-like looks, and always with hyphenation on to avoid word gaps.
- **Use letter-spacing effectively**: Default rule — trust the typeface designer and leave it alone. Two exceptions:
  1. Tighten headlines set in a legibility-optimized family (e.g. Open Sans) to mimic purpose-built headline faces — but never the reverse (headline fonts spaced out don't work small).
  2. Widen all-caps text — uniform letter heights remove distinguishing features, and extra tracking restores readability.

## Key Concepts
- **Type scale**: Pre-defined set of allowed font sizes (hand-picked, px/rem).
- **Modular scale**: Ratio-derived scale (4:5, golden ratio) — mathematically pure, practically flawed for UI.
- **Measure (line length)**: Characters per line; 45–75 is the safe zone.
- **Baseline**: The invisible line letters rest on; the natural alignment reference.
- **x-height**: Height of lowercase letters; short-x-height fonts belong in headlines only.
- **Tracking (letter-spacing)**: Space between letters; tighten for big headlines, widen for all-caps.

## Mental Models
- Choose fonts by proxy signals (weights, popularity, who else uses them) until your eye develops.
- Think of line-height and font size as a see-saw: as one goes up, the other comes down.
- Think of line-height and line length rising together: wider text, taller lines.
- Every alignment decision starts from "how will this be read?", not "what looks balanced?".

## Anti-patterns
- **Every pixel value from 10–24px in one UI**: The no-system symptom — inconsistent and slow.
- **em-based type scales**: Compounding computed sizes that fall off-scale.
- **Fitting text to layout**: 90-character lines because the container was wide.
- **Vertically centering mixed font sizes**: Awkward offsets the eye catches immediately.
- **Uniform 1.5 line-height everywhere**: Too tight for wide/small text, too loose for headlines.
- **Loud styling on every link** in interfaces where nearly everything is a link.
- **Centered long-form text**: Anything past three lines belongs left-aligned.
- **Justified text without hyphenation**: Rivers of awkward gaps.

## Worked Example
Why em-based type scales betray you — the book's compounding case:
1. You define a scale in ems: 1em = 16px, 1.25em = 20px, .875em = 14px...
2. A card title gets `font-size: 1.25em` → computes to 20px. Fine so far.
3. Inside that title's element, a badge gets `.875em`. Expected: 14px, from your scale.
4. Actual: .875 × 20px = **17.5px** — a fractional size that exists nowhere in your scale, rendered differently across browsers by subpixel rounding.
The fix is mechanical: define the scale in px or rem (rem resolves against the root, never the parent), and the computed size always lands on-scale.

## Key Takeaways
1. Hand-craft a px/rem type scale (12–48px range); skip modular-scale math.
2. Pick fonts by weight count (5+), popularity, and imitation of design-led sites; system stack when unsure.
3. 45–75 characters per line (20–35em), even inside wider content areas.
4. Baseline-align mixed sizes; right-align table numbers; center only short blocks.
5. Line-height scales up with line length and down with font size.
6. Letter-spacing: tighten legibility fonts used as headlines, widen all-caps, otherwise hands off.

## Connects To
- **Ch 1**: The type scale is another pre-defined system limiting your choices.
- **Ch 2**: Weights and colors from the hierarchy chapter combine with these sizes.
- **Ch 3**: The type scale is designed to align with the spacing/sizing scale; em pitfalls echo "relative sizing doesn't scale".
