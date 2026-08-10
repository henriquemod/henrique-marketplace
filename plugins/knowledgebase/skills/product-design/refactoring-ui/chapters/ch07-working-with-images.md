# Chapter 7: Working with Images

## Core Idea
Photos and graphics must be high quality, given consistent contrast under text, used at their intended size, and constrained when user-uploaded — or they'll undermine an otherwise great design.

## Frameworks Introduced
- **Use good photos**: Bad photos ruin good designs. Two options: hire a professional (great photography is lighting/composition/color skill, not camera hardware) or use quality stock (Unsplash is free).
  - Rule: Never design around placeholders expecting to swap in smartphone photos later — "it never works."
- **Text needs consistent contrast**: Unreadable hero text is the image's fault — dynamic photos have both light and dark regions, so no single text color survives. Four fixes, combinable:
  1. **Overlay**: semi-transparent black (helps light text) or white (helps dark text) over the whole image.
  2. **Lower image contrast**: more surgical than an overlay; compensate by adjusting brightness.
  3. **Colorize**: lower contrast → desaturate → solid fill with *multiply* blend mode. Bonus: ties photos to brand colors.
  4. **Text shadow**: a subtle glow — large blur radius, **no offset** — adding contrast only where needed; pair with a milder overall contrast reduction.
- **Everything has an intended size**: Scaling breaks design even when resolution survives.
  - **Don't scale up icons**: 16–24px SVG icons blown to 3–4× look chunky and detail-starved despite being vectors. Fix: keep the icon near its drawn size inside a colored background shape that fills the large slot.
  - **Don't scale down screenshots**: A full-desktop screenshot shrunk 70% renders app text at ~4px. Fixes: screenshot at a smaller viewport (tablet layout), take partial screenshots, or draw a simplified UI illustration (lines for text) that communicates the big picture without illegible detail.
  - **Don't scale down icons/logos either**: A 128px logo squeezed into a 16px favicon turns to mush; redraw a simplified version at the target size so *you* control the compromises, not the browser.
- **Beware user-uploaded content**: You can't art-direct users' images, but you can contain them.
  - **Control shape and size**: never let intrinsic aspect ratios drive layout; center images in fixed containers and crop the overflow (CSS `background-size: cover`).
  - **Prevent background bleed**: when a user's image background matches your UI background, the image loses its shape. Fix with a subtle *inner* box shadow — borders clash with image colors, while shadows go unnoticed. A semi-transparent inner border also works if the inset look bothers you.

## Key Concepts
- **Dynamic range (of a photo)**: Coexisting very light and very dark regions — the enemy of text overlays.
- **Multiply blend colorize**: The three-step tint that unifies photos with brand color.
- **Intended size**: The size an asset was drawn/captured for; deviation in either direction degrades it.
- **Background bleed**: User image edges dissolving into a same-colored UI background.
- **`background-size: cover`**: The CSS crop-to-fill technique for fixed image containers.

## Mental Models
- Treat photography as a professional discipline you buy, not a gap you fill later.
- When text fights an image, fix the image.
- Ask of every asset: "what size was this made for?" — respect it or redraw it.
- Design defensively around user content: fix the frame, soften the edges.

## Anti-patterns
- **Placeholder-then-smartphone-photo workflow**: Guaranteed downgrade at launch.
- **Raw text on dynamic hero images**: No color works over both light and dark zones.
- **Blown-up small icons**: Chunky, unprofessional, despite vector "safety".
- **Shrunken full-app screenshots**: Squint-inducing 4px text.
- **Browser-shrunk favicons**: Mush instead of mark — redraw at 16px.
- **Intrinsic-ratio user images in layout**: One tall upload wrecks the grid.
- **Borders to contain user images**: They clash; inner shadows don't.

## Worked Example
Making hero-image headline text readable, escalating through the toolkit:
1. Start: white headline over a bright-sky travel photo — invisible in the sky region.
2. Add a 40%-opacity black overlay: readable now, but the whole photo went moody.
3. Alternative: pull the image's contrast down and nudge brightness up — the photo keeps more character, text reads consistently.
4. Brand-alignment option: desaturate, drop contrast, then multiply-fill with the brand's dark blue — photo and palette now match, and white text reads everywhere.
5. Finishing touch: a no-offset, large-blur text shadow ("glow") on the headline lets you back off the overlay/contrast changes while protecting the text where it crosses busy areas.

## Key Takeaways
1. Hire a photographer or use quality stock; never count on swapping placeholders later.
2. Fix text-on-image contrast by treating the image: overlay, contrast reduction, colorize, or glow shadow.
3. Icons up nor screenshots down don't scale — enclose small icons in shapes, screenshot small viewports, redraw favicons.
4. Crop user uploads into fixed containers with `background-size: cover`.
5. Contain background bleed with inner shadows, not borders.

## Connects To
- **Ch 2**: Text-over-image is a contrast/hierarchy problem in disguise.
- **Ch 5**: Colorizing photos extends the palette system to imagery.
- **Ch 8**: Enclosing icons in colored shapes doubles as a finishing touch.
