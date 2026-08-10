# Cheatsheet — Refactoring UI

## Thresholds & defaults the authors commit to

| Thing | Value |
|---|---|
| Spacing scale base | 16px; adjacent values ≥25% apart |
| Type scale (example) | 12, 14, 16, 18, 20, 24, 30, 36, 48px — px/rem only, never em |
| Text colors | 3: dark (primary), grey (secondary), lighter grey (tertiary) |
| Font weights | 2: 400–500 normal, 600–700 emphasis; never <400 in UI |
| Font shortlist filter | ≥5 weights (10+ styles w/ italics); sort by popularity |
| Line length | 45–75 chars (20–35em) |
| Line-height | ~1.5 narrow text → up to 2 wide text; down to 1 for big headlines |
| Greys | 8–10 shades, no true black |
| Primary/accent shades | 5–10 each (9 ideal: 100–900, base 500) |
| Hue rotation limit | ≤20–30° or it reads as a different color |
| Bright hues / dark hues | 60°, 180°, 300° / 0°, 120°, 240° |
| WCAG contrast | 4.5:1 normal text; 3:1 large (≥~18px) |
| Elevation shadows | ~5 fixed levels, small→large |
| Gradient hues | ≤30° apart |
| Icon intended size | 16–24px; never blow up 3–4× |
| Centered text | ≤2–3 lines; longer → left-align or rewrite shorter |

## Decision rules

- **Starting a design?** → one feature, not the shell; grayscale before color; smallest shippable version — never imply features you won't build now.
- **Agonizing between two close values?** → your system is missing or too dense; pick from the scale via neighbor-comparison elimination.
- **Something needs emphasis?** → before making it bigger: try bolder weight or darker color. Still flat? De-emphasize its neighbors instead.
- **Text on a colored background?** → same hue, adjust saturation/lightness by hand. Never grey, never white-at-opacity.
- **Data display?** → drop the label if format/context tells (email, price, "3 bedrooms"); else fold label into value; else small low-contrast label.
- **Heading looks too big?** → style for hierarchy, not for the h-tag; app section titles are labels — small, sometimes visually hidden.
- **Icon next to text feels loud?** → icons are heavy: soften with lower contrast. Border too subtle but darker looks harsh? → thicker, not darker.
- **Multiple buttons?** → rank: 1 solid primary, outline secondaries, link tertiaries. Destructive gets red-bold only in the confirmation dialog where it's primary.
- **Layout feels cramped?** → you added space until "not bad"; restart from too much and trim. Dense is allowed only as a deliberate choice (dashboards).
- **Sidebar/panel width?** → fixed, content-optimized; only the main area flexes. Component width → max-width, shrink only below it.
- **Mobile sizing?** → big things shrink fast, small things barely; kill em-proportions; button padding scales disproportionately.
- **Group unclear?** → space around group > space within it. Always.
- **Shade looks washed out?** → raise saturation (lightness far from 50%), or rotate hue toward the nearer bright/dark hue.
- **White-on-color fails contrast?** → flip: dark same-hue text on light tint. Colored-on-dark secondary text? → rotate toward cyan/magenta/yellow.
- **Color = meaning?** → add icons or light/dark contrast; colorblind users can't see hue semantics.
- **Raised or inset?** → light comes from above: light top edge + shadow below = raised; shadowed top + light bottom edge = inset.
- **Which shadow?** → ask "how far off the page?": button < dropdown < modal. Drag = grow shadow; press = shrink it.
- **Hero text unreadable?** → fix the image: overlay / lower contrast / multiply-colorize / no-offset glow shadow.
- **Screenshot too big for the slot?** → shoot tablet viewport, crop partial, or draw simplified UI. Never shrink 70%.
- **User uploads?** → fixed container + cover-crop; inner shadow (not border) against bleed.
- **Design feels bland?** → supercharge existing elements (icon bullets, custom checkboxes, accent borders, background tint/pattern) before adding anything.
- **Border for separation?** → try spacing → background color → box shadow, in that order; delete redundant borders.
- **Shipping a UGC feature?** → design the empty state first: illustration, big CTA, hide dead filters/tabs.

## Tells & smells

- Every pixel size 10–24px appears somewhere → no type scale.
- 35 near-identical blues in the CSS → lighten()/darken() abuse; define shades up front.
- Text looks "disabled" on a colored panel → translucent white text.
- Login card wider on medium screens than large → fluid-grid sizing; use max-width.
- Big blurry shadow hugging a floating modal → contact shadow should fade with elevation.
- Chunky unprofessional icons → 16px icons scaled up; enclose in shapes instead.
- Favicon is mush → redraw at 16px, don't let the browser shrink.
