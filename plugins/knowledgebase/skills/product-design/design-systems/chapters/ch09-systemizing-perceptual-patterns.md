# Chapter 9: Systemizing Perceptual Patterns

## Core Idea
Treat each style — color, typography, animation, voice — as a system in its own right: start from aesthetic qualities and the *roles* a style plays (not its property values), audit existing instances, define usage patterns and building blocks, then bind everything with guiding principles.

## Frameworks Introduced
- **The four-step style-systemizing process** (applied per style, one inventory each):
  1. *Start with the purpose* — list the specific roles the style plays.
  2. *Collect and group existing elements* — audit instances into role categories (a Google doc/Keynote/Sketch works better than paper here). Per entry: type of object, screenshot example, value, and *feel* if the style carries a mood.
  3. *Define patterns and building blocks* — agree usage rules first, exact values second; reduce variables to what's needed.
  4. *Agree on guiding principles* — specific, brand-grounded rules to consult when something doesn't work.
- **Shared use over shared values**: "twenty shades of blue isn't an issue, if blue has a consistent meaning throughout the interface" — but blue links plus unclickable blue headings is a usability problem. Same for typography: FutureLearn's unified type scale still left people unsure which size to pick until usage guidelines existed.
- **Base + increments for building blocks**: specify a base value and meaningful steps (20% lighter/darker; base font size; base spacing unit; base animation duration). Sarah Drasner's animation-timing-as-typography idea: base 0.5s, small short-travel elements below base, menus above, full-screen transitions one or two increments up — because *felt* consistency matters more than identical values (same speed feels different across sizes and distances).
- **Animation systemizing** (FutureLearn example): roles — soften state transitions, add emphasis/nudge, hide-and-reveal. Feel matters: quick soft bouncy = lively; steady ease-in-outs = certain and decisive (Val Head, *Designing Interface Animation*). FutureLearn found emphasis animations playful and state changes subtle/calm — then aligned the rest to those tones. Building blocks: timing, easing, animated properties.
- **Voice and tone systemizing**: audit creatively — Ellen de Vries "harvested" Clearleft's language from meetings, pitches and founder conversations, even mood-boarding language with imagery. Define patterns that shift tone with the user's emotional state (MailChimp Voice & Tone: playful "Fine piece of work" vs sober "We're expecting a problem at one of our data centers"); Salesforce maps use cases to copy patterns. Principles must explain *how* (Intuit Harmony explains how to "Lead the way," "Keep it simple," "Have fun").

## Key Concepts
- **Aesthetic qualities**: the perceptual analog of user behaviors — the starting point ("what makes your product feel timeless, utilitarian, warm, robust?").
- **Signature patterns exercise as kickoff** (from ch 4): team members list memorable style elements, proportions and relationships ("primarily white with pink and blue accents"), plus off-brand markers ("small subtle animations, not quick bouncy ones").
- **Color roles**: text hierarchy; links and actions; message differentiation (affirmation/warning); separation and emphasis; data differentiation.
- **Emotional color associations**: TED's black headers = cinematic; FutureLearn's full blue-to-yellow gradient = milestone celebration — using it in promos would dilute the association.
- **Accessibility as palette pruning**: contrast testing (WCAG 2.0; tools like Lea Verou's Contrast Ratio, Color Safe, Tanaguru) naturally selects defaults and trims variants — but adjust values within the overall aesthetic, since a darker blue can make the whole interface feel less vibrant.

## Mental Models
- The two accordions: identical functionality, both "aesthetically pleasing," yet one felt flimsy (subtle hover, slow transitions, weak contrast) and one sturdy — perception of quality comes from consistently applied perceptual detail, and even a "purely functional tool" should feel simple, safe and robust.
- Purpose-first sometimes changes design: if red means interactive, a red non-clickable heading must turn black or become clickable — and shifting link color from blue to red shifts the whole palette's proportions. Check changes against signature patterns before "improving" them.
- Overlaps between style inventories (color↔states, states↔animation, type↔spacing) are a feature: each audit builds on the previous one's definitions.

## Anti-patterns
- **Palette-as-list**: standardized color variables without role definitions leave "which green?" unanswered.
- **Value sprawl**: UXPin's color inventory found 62 shades of gray — most unnecessary complexity. Start with only what roles require (FutureLearn deliberately avoided shades/tints for a crisp palette; UXPin legitimately needs shades for light/dark modes — need, not variety, justifies options).
- **Vague purpose statements**: "use color for decorative purposes or to convey information" (Canada's Web Experience Toolkit) guides nothing.
- **Copy as afterthought**: interaction designers and copywriters working separately yields patchy voice — screen-reader users like Léonie Watson experience the product largely *through* the writing.
- **Redesigning mid-systemization**: if you intend to change the design, do it before the exercise, not during.

## Worked Example
Color for the public library site, all four steps: **Purpose** — specific roles (text hierarchy, links/CTAs, messages, backgrounds/borders, data). **Audit** — Google doc with role categories; each entry gets type, screenshot, hex value, feel; links and buttons collected across the site. **Define patterns** — when blue links vs gray; what red CTAs mean; black vs red headings; don't fix hex values yet, fix *use*; the red "Recommendations" heading that isn't clickable gets recolored or made interactive. **Building blocks** — three blues instead of a dozen because the roles demand three; a base value + increments; the light gray that passes WCAG becomes the default supporting-link color. **Principles** — Sky: "We allow our great content to be the color… We do not color code our sites"; Oxford: dark Oxford blue for page furniture (header/footer backgrounds), sparingly in small elements, never large areas elsewhere.

## Key Takeaways
1. Define every style by its roles in *your* product before touching values.
2. Consistent meaning beats consistent values; usage guidelines are the real deliverable.
3. Constrain building blocks to base + meaningful increments; prune with accessibility.
4. Give feel-carrying styles (celebration gradients, cinematic blacks) explicit protected purposes.
5. Coordinate design, brand, marketing and content on voice/tone — it's a perceptual pattern, not marketing collateral.

## Connects To
- **Ch 4**: signature patterns exercise and the meaning of shapes; the brand qualities being systemized here.
- **Ch 8**: the sibling process for functional patterns; specificity and structure thinking carries over.
- **Ch 2**: guiding principles per style follow the same authentic/practical/opinionated rules.
- **External**: Val Head's *Designing Interface Animation*; Sarah Drasner on animation in design systems; MailChimp Voice & Tone; Geri Coady's *Color Accessibility Workflows*; Material Design motion.
