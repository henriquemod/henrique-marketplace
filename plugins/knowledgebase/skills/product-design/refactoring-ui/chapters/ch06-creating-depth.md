# Chapter 6: Creating Depth

## Core Idea
Depth comes from one rule — light comes from above — applied through edge highlights, a defined shadow/elevation system, and layering; even flat designs convey depth with color and overlap.

## Frameworks Introduced
- **Emulate a light source**: Raised vs inset reads entirely from how edges catch top-down light (door panels vs cabinet insets).
  - **Raised element** (e.g. button): lighten the top edge (top border or inset shadow with slight positive vertical offset — hand-pick the lighter color; overlaying transparent white sucks out saturation), and add a small dark drop shadow with slight vertical offset below (sharp — a couple px of blur; think wall-outlet shadows). Users look slightly down at screens, so show the top edge, hide the bottom.
  - **Inset element** (wells, text inputs, checkboxes): lighten the *bottom* edge (bottom border / inset shadow, negative offset) and add a small dark inset shadow at the top (positive offset) where the surface above blocks light.
  - Restraint: borrow cues from the real world; don't chase photorealism — it breeds busy, unclear UIs.
- **Use shadows to convey elevation**: Shadow size positions elements on a virtual z-axis; closer = more focus.
  - Mapping: small/tight shadow → slightly raised (buttons); medium → floating above the UI (dropdowns); large/soft → closest to the user (modals).
  - **Elevation system**: define ~5 fixed shadows, smallest and largest first, filling between roughly linearly. Choose by asking where the element sits on the z-axis, not what shadow looks nice.
  - Interaction cues: add a shadow to a grabbed/dragged item (pops forward); shrink or remove a button's shadow on click (pressed into the page).
- **Shadows can have two parts**: Professional shadows combine two with distinct jobs:
  1. Larger, softer: big vertical offset + large blur — the cast shadow from a direct light source.
  2. Tighter, darker: small offset + small blur — the ambient-light-starved area right under the object.
  - Elevation coupling: the tight dark shadow fades with height — distinct at low elevation, nearly/fully gone at the highest (objects far from a surface lose that contact shadow).
- **Even flat designs can have depth**:
  - Color: lighter-than-background feels raised; darker feels inset (works in non-flat designs too).
  - Solid shadows: short vertical offset, zero blur — off-the-page feel that keeps the flat aesthetic.
- **Overlap elements to create layers**: Offset cards across background transitions; make an element taller than its parent so it pokes out both sides; overlap carousel controls onto their content.
  - Overlapping images: give each an "invisible border" matching the page background so they never visually clash.

## Key Concepts
- **Light-from-above**: The single physical rule all depth cues derive from.
- **Elevation**: Virtual z-position, expressed through shadow size/softness.
- **Two-part shadow**: Cast shadow + contact shadow, each tuned separately.
- **Solid shadow**: Blur-less offset shadow for flat aesthetics.
- **Invisible border**: Background-colored gap letting overlapped images breathe.

## Mental Models
- Before styling an edge, ask: "which way does this surface face, and would the sky light it?"
- Think of shadow choice as answering "how far off the page is this?", never "what looks fancy?"
- The z-axis is an attention dial: raise what should draw focus.
- Flat design removes light effects, not depth — color and overlap take over.

## Anti-patterns
- **Semi-transparent white highlights**: Desaturated, washed-out edges — hand-pick instead.
- **Huge blur radii on edge shadows**: Contact shadows are sharp in the real world.
- **Photorealism tinkering**: Fun exercise, busy interface.
- **One shadow for everything**: No elevation hierarchy, no meaning.
- **Same contact shadow at all elevations**: High-floating elements keeping a dark hugging shadow break physics.

## Worked Example
Making a button feel pressable, full lifecycle:
1. Resting: hand-pick a slightly lighter tone of the button color for a 1px top highlight (inset shadow, +1px vertical offset), plus a two-part drop shadow — soft cast shadow (e.g. larger offset/blur) and a tight dark contact shadow just below the bottom edge.
2. Hover (optional): raise elevation one step from the 5-shadow system to invite the click.
3. Active/pressed: swap to a smaller shadow or remove it entirely — the button visually sinks into the page, confirming the press before any network response.
4. The same vocabulary powers drag-and-drop: on grab, jump the item to a higher-elevation shadow so it pops above siblings; on drop, return it to resting elevation.

## Key Takeaways
1. All depth reduces to simulating overhead light: light top edge = raised, shadowed top = inset.
2. Define ~5 shadows as an elevation scale; assign by z-position and attention priority.
3. Two shadows per element — soft cast + tight contact — with the contact shadow fading at height.
4. Shadows are interaction feedback: grow on grab, shrink on press.
5. Flat designs get depth from lighter/darker color and solid no-blur shadows.
6. Overlap layers (cards across section boundaries, controls over content) for structural depth.

## Connects To
- **Ch 2**: Elevation is hierarchy on the z-axis — closer elements demand attention.
- **Ch 5**: Light/dark shade manipulation supplies the edge-highlight colors.
- **Ch 8**: Box shadows replace borders as separators.
