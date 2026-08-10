# Patterns — Refactoring UI

## Feature-First Design
**When to use**: Starting any new app or major feature.
**How**: Skip the shell (nav, containers, logo). Pick one real feature, list its required elements, design only that in low fidelity (Sharpie/grayscale). Cycle: design simple version → build → fix in the working UI → next feature.
**Trade-offs**: Shell decisions arrive late — by design; they need feature information anyway.

## Process of Elimination
**When to use**: Choosing any value from a pre-defined scale (sizes, spacing, shadows).
**How**: Guess the best value, try both neighbors, discard the obviously bad; if an outer value wins, re-run with it as the middle.
**Trade-offs**: Requires the scale to exist and have ≥25% jumps between values.

## Spacing/Sizing Scale
**When to use**: Every margin, padding, width, height decision.
**How**: Base 16px; factors/multiples packed at the small end, spread at the large end; adjacent values ≥25% apart (e.g. 4, 8, 12, 16, 24, 32, 48, 64, 96, 128...).
**Trade-offs**: Up-front effort; occasional off-scale needs — resist adding values casually.

## Hand-Crafted Type Scale
**When to use**: Defining every font size in a product.
**How**: Hand-pick ~9 sizes (12, 14, 16, 18, 20, 24, 30, 36, 48px) in px/rem — never em (nested compounding).
**Trade-offs**: Less "principled" than modular scales, but no fractional pixels and no missing middle sizes.

## Three-Colors-Two-Weights Text Hierarchy
**When to use**: All UI text.
**How**: Dark for primary, grey for secondary, lighter grey for tertiary; weight 400–500 normal, 600–700 emphasis. Never <400. On colored backgrounds, hand-pick same-hue/lower-contrast colors — no grey, no translucent white.
**Trade-offs**: Occasionally needs a fourth color for special contexts; keep exceptions rare.

## Emphasize by De-emphasizing
**When to use**: Main element won't stand out and nothing can be added to it.
**How**: Soften competitors — mute inactive nav items, strip a sidebar's background.
**Trade-offs**: None; it's the escape hatch when addition fails.

## Label Elimination
**When to use**: Displaying data (especially database fields).
**How**: Prefer, in order: no label (format/context speaks), label folded into value ("12 left in stock"), small low-contrast label (dashboards), emphasized label (spec sheets users scan by label).
**Trade-offs**: Requires judging what users already infer; test with real data.

## Action Pyramid
**When to use**: Any page with multiple buttons/actions.
**How**: One primary (solid, high contrast), secondary (outline/low contrast), tertiary (link-style). Destructive ≠ big red unless it's the page's primary action — save red-bold for the confirmation step.
**Trade-offs**: Demands ranking honesty; two "primaries" means the pattern failed.

## Shade Scale Construction (100–900)
**When to use**: Building any color palette (primary, accents, greys).
**How**: Base 500 = button-worthy shade. Edges: 900 from darkest-text use, 100 from tinted-background use. Fill 700/300 as compromises, then 800/600/400/200. Greys: 8–10 shades, near-black to off-white, no true black.
**Trade-offs**: ~9 shades × up to 10 colors is real up-front work; pays off in every later decision.

## Saturation Compensation + Hue Rotation
**When to use**: Light/dark shades looking washed out; lightening/darkening vivid colors.
**How**: Raise saturation as lightness leaves 50%. Rotate hue ≤20–30° toward 60°/180°/300° to lighten, toward 0°/120°/240° to darken (e.g. yellow→orange as it darkens).
**Trade-offs**: Beyond 30° the color changes identity.

## Contrast Flip (Accessibility)
**When to use**: White-on-color fails WCAG 4.5:1 or dominates the page.
**How**: Invert to dark colored text on light tinted background of the same hue. For colored-on-colored, rotate hue toward a brighter hue (cyan/magenta/yellow) instead of approaching white.
**Trade-offs**: Changes the visual weight of the element — often an improvement.

## Redundant Signal (Colorblind Safety)
**When to use**: Color conveys meaning (trends, graph lines, states).
**How**: Pair color with icons (up/down arrows) or rely on light-vs-dark contrast differences rather than hue differences.
**Trade-offs**: Slightly more visual elements; non-negotiable for accessibility.

## Light-Source Simulation
**When to use**: Making elements feel raised or inset.
**How**: Raised: hand-picked lighter top edge + small sharp dark shadow below. Inset: lighter bottom edge + small dark inset shadow at top. Never semi-transparent white highlights (desaturates).
**Trade-offs**: Stop before photorealism — busy and unclear.

## Elevation Shadow System
**When to use**: Any shadow decision; interactive feedback.
**How**: Define ~5 shadows small→large. Buttons small, dropdowns medium, modals large. Grab = shadow grows; press = shadow shrinks/disappears. Nice shadows = two parts: soft cast + tight contact, contact fading with height.
**Trade-offs**: A flat aesthetic swaps this for solid no-blur shadows and lighter/darker color depth.

## Image Contrast Repair
**When to use**: Text over photos is unreadable somewhere.
**How**: Overlay (black for light text, white for dark), lower image contrast (+brightness compensation), colorize (contrast↓ → desaturate → multiply fill), or no-offset large-blur text shadow. Combine as needed.
**Trade-offs**: All mute the photo; pick the least destructive mix.

## Intended-Size Respect
**When to use**: Placing icons, screenshots, logos at sizes other than drawn.
**How**: Small icons in large slots → enclose in colored shapes. Screenshots → capture at smaller viewports, partial crops, or simplified illustrations. Favicons → redraw at 16px.
**Trade-offs**: Redrawing costs time; browser scaling costs quality.

## User-Content Containment
**When to use**: Layouts displaying user-uploaded images.
**How**: Fixed containers + `background-size: cover` cropping; inner box shadow (not border) against background bleed.
**Trade-offs**: Cropping loses image edges — center-weight assumption.

## Border Replacement
**When to use**: Any border used for separation.
**How**: Try instead, in order: extra spacing, different background colors, box shadow. Delete borders that coexist with either.
**Trade-offs**: Shadows need element/background color difference to read.

## Empty-State-First
**When to use**: Features dependent on user-generated content.
**How**: Illustration + emphasized CTA; hide tabs/filters that are dead until content exists.
**Trade-offs**: Extra design work for a transient state — but it's every user's first screen.

## Decision Mining (Leveling Up)
**When to use**: Ongoing skill development.
**How**: In admired designs, catalogue decisions you wouldn't have made; rebuild favorite UIs without dev tools and study the differences.
**Trade-offs**: Slow, deliberate practice — the point.
