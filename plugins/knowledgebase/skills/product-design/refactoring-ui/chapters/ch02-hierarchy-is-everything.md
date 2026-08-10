# Chapter 2: Hierarchy is Everything

## Core Idea
Visual hierarchy — making important elements look important and secondary ones recede — is the single biggest factor in making a design feel "designed", independent of color scheme, font, or layout.

## Frameworks Introduced
- **Not all elements are equal**: Deliberately de-emphasize secondary/tertiary content and highlight what matters; when everything competes for attention, the UI reads as a noisy wall.
- **Size isn't everything**: Use font weight and color for hierarchy, not just font size.
  - How: Stick to two or three text colors — dark for primary content, grey for secondary, lighter grey for tertiary — and two font weights: normal (400–500) for most text, heavier (600–700) for emphasis.
  - Rule: Never use weights under 400 for UI text; to de-emphasize, use lighter color or smaller size instead of a thin weight.
- **Don't use grey text on colored backgrounds**: Grey-on-white works because of reduced contrast, not greyness.
  - How: Hand-pick a new color with the same hue as the background, adjusting saturation and lightness. Avoid white-at-reduced-opacity — it looks washed out/disabled and lets background images bleed through.
- **Emphasize by de-emphasizing**: When the main element won't stand out and there's nothing left to add to it, soften its competitors instead.
  - Example moves: give inactive nav items a softer color; remove a sidebar's background so content sits directly on the page.
- **Labels are a last resort**: `label: value` formats give every datum equal emphasis and kill hierarchy.
  - How, in order of preference: (1) drop the label when format or context is self-evident (janedoe@example.com, $19.99, a job title under a name); (2) fold the label into the value ("In stock: 12" → "12 left in stock", "Bedrooms: 3" → "3 bedrooms"); (3) when scannability demands a label (dashboards), keep it but style it as small, low-contrast supporting text; (4) emphasize the label over the data only on spec-sheet pages where users scan for the label ("depth"), and even then only slightly.
- **Separate visual hierarchy from document hierarchy**: Pick HTML elements for semantics, style them for hierarchy.
  - Why: Browsers make h1 large by default, but app section titles usually act as labels — supportive content that should often be small, or even visually hidden while kept for accessibility.
- **Balance weight and contrast**: Bold feels emphasized because it covers more surface area. Icons are "heavy" like bold text.
  - How: De-emphasize a heavy element (icon beside text) by lowering its contrast with a softer color; emphasize a low-contrast element (a too-subtle 1px border) by increasing its weight (thicker) rather than darkening it into harshness.
- **Semantics are secondary (action hierarchy)**: Buttons need a place in the importance pyramid before they need semantic styling.
  - How: Primary actions → solid, high-contrast backgrounds. Secondary → outline or lower-contrast background. Tertiary → styled like links. One true primary action per page.

## Key Concepts
- **Visual hierarchy**: How important elements appear relative to one another; the top tool for "designed" feel.
- **Surface area (weight)**: Pixels of ink an element occupies; more area = more perceived emphasis.
- **Contrast**: Distance from the background color; the counterbalance to weight.
- **Pyramid of importance**: One primary action, a few secondary, seldom-used tertiary actions per page.
- **Document hierarchy**: The semantic h1–h6 structure — deliberately decoupled from visual size.

## Mental Models
- Use color and weight as a second and third axis of hierarchy, so size can stay reasonable.
- Think of contrast and weight as counterweights: lower one to compensate for the other.
- When something won't pop, look at its neighbors, not at it.
- Treat every screen's actions as a pyramid; if two things scream "primary", neither is.

## Anti-patterns
- **Size-only hierarchy**: Giant headlines and microscopic secondary text.
- **Grey text on colored backgrounds / white at low opacity**: Washed-out, disabled-looking text.
- **Naive `label: value` dumps**: Database fields rendered with equal emphasis.
- **h1-must-be-big thinking**: Letting the tag choose the font size.
- **Big red bold for every destructive action**: If delete isn't the page's primary action, give it secondary/tertiary treatment and save the bold red for the confirmation step, where it *is* primary.

## Worked Example
Redesigning actions on a page that has Publish, Save Draft, and Delete, all rendered as equal solid buttons:
1. Rank them: Publish is the one true primary action; Save Draft is secondary; Delete is tertiary and destructive.
2. Publish gets a solid, high-contrast background. Save Draft becomes an outline button. Delete becomes a link-style button — discoverable, unobtrusive, not red-alarm styling.
3. Clicking Delete opens a confirmation dialog. There, deletion *is* the primary action, so the big, red, solid treatment finally applies.
Result: a calmer page that steers users to the right action, while the destructive path still gets its warning at the moment it matters.

## Key Takeaways
1. Hierarchy, not styling, is what makes interfaces look designed.
2. Three text colors + two font weights cover almost all UI text hierarchy.
3. On colored backgrounds, hand-pick same-hue text colors; never grey or translucent white.
4. Can't emphasize further? De-emphasize the competition.
5. Kill labels where format/context speaks; otherwise demote them to supporting text.
6. Semantics choose the element; hierarchy chooses the style — for headings and buttons alike.

## Connects To
- **Ch 1**: Grayscale-first design forces you to build hierarchy before color can fake it.
- **Ch 4**: Type scale and weights supply the raw materials for text hierarchy.
- **Ch 5**: Hand-picking same-hue colors previews the HSL manipulation techniques.
- **Ch 6**: Shadows extend hierarchy to the z-axis — closer means more attention.
