# Chapter 7: Planning And Practicalities

## Core Idea
A design system needs a business case, explicit goals, transparent progress and knowledge-sharing culture — grassroots side-project energy alone stalls without senior-stakeholder support and a plan that delivers visible value early.

## Frameworks Introduced
- **The business case: quantify the cost of inefficiency** (the winning argument class):
  1. *Time saved designing/building* — FutureLearn: a simple custom component ≈ 3 hours; the same component built modularly (structure, flexibility, naming, library entry) ≈ twice that — but reuse is "almost free." Nathan Curtis's button story: "If your enterprise has 25 teams each making buttons, then it costs your enterprise $1,000,000 to have good buttons."
  2. *Time saved on site-wide changes* — Etsy's button-restyle diff touched absurd amounts of code (Marco Suarez, "Designed for Growth"); a reusable pattern updates everywhere at once.
  3. *Faster product launch* — FutureLearn: a page from library patterns takes days, a new design weeks; Sipgate: "a pattern library allows us to build pages 10–20 times faster than for product sites not connected to the library" (Tobias Ritterbach). Use existing modules to pilot features imperfectly-but-quickly.
  - Softer benefits for receptive orgs: brand unity at scale; visual consistency ("small promises throughout the interface" — a pink button is always an action — consistency builds trust); teamwork (Airbnb saw "huge leaps in productivity" within two weeks of just collecting components in a master Sketch file — Karri Saarinen).
- **Pitch translation**: if "comprehensive design system" sounds abstract, sell "a modular interface"; if formal backing is unavailable, run a small test project or one sprint with two dedicated people and use its success to win more support (Laura Elizabeth).
- **Two-goal structure for the work**:
  1. *Systematize the interface*: define principles; define/standardize reusable patterns; establish a pattern library; set up master design files; refactor front-end architecture for modularity.
  2. *Establish shared processes and governance*: knowledge-sharing (conversations, pairing, training); promote the library company-wide; promote shared language across disciplines; add the system to induction.
  - Break objectives into stories, keep a roadmap (even sticky notes), and integrate system stories into the main product roadmap so the work is visible and balanced against other priorities.
- **80%-then-refine cadence** (Atlassian): design spikes by 2–3 people push many patterns to 80% quickly; small follow-up efforts polish guidelines and code — momentum beats completionism.
- **Most-value-first sequencing** (FutureLearn's screenshot pivot): refactoring every module into living code before publishing was painfully slow and demoralizing; instead they shipped the whole library as *screenshots* immediately — usable for reference at once — then swapped in living modules gradually. Saved roughly a year of unusable-in-progress state.

## Key Concepts
- **Long-term investment framing**: value increases gradually; set expectations of steady rather than dramatic improvement.
- **Transparency as accelerant**: teams that publish progress move faster. Eurostar made its style guide public before it was perfect — "Other people may be looking at it… It makes us feel that we have to keep up" (Dan Jackson). Honest posts about mistakes teach and motivate.
- **Problem–solution presentations**: FutureLearn's most effective format — walk through current pain (typography too small here, too large there, too many styles) before showing how the new system fixes it.
- **Component-a-day guerilla tactic** (Vitaly Friedman): carousel day, lightbox day — printouts of the component, variants, code and styles posted by the kitchen sink and bathroom; "a month later, everybody remembers the naming of all the components, including the cleaning personnel."

## Mental Models
- Sell time and money, not consistency screenshots: an image of mismatched buttons rarely moves a CEO; a quantified inefficiency does.
- Morale is a resource to plan for: rewards are delayed ("the reward comes when you see other people using the module you created" — Jusna Begum), so design the rollout to produce early wins.
- Groundwork by a small group, ownership by everyone: a designer–developer pair can figure out how the system should work in a sprint, then rope others in.

## Anti-patterns
- **Design system as perpetual side project**: first initiatives teach lessons but plateau without stakeholder support.
- **All-or-nothing "living components" purism**: blocking library availability on full refactoring drains motivation; ship reference value first.
- **Chipping at an endless task list**: bulk the initial work, then fold the remainder into ongoing work.
- **Secrecy**: keeping the system under wraps forfeits the motivation and accountability of an audience.

## Worked Example
FutureLearn's first modularity experiment — and why it failed: a visual designer created "modular slices"; a workshop assembled them into three full comps that became working prototypes. It wasn't actually modular: modules had no clear purpose (differences were presentational), weren't defined or named, reuse wasn't considered, and their role in the system was unclear. The prototypes never shipped — but the failure taught the team that modular design is more than cutting up an interface and reassembling pieces, and led to the structured systemizing exercise of chapters 8–9: **(1) identify key behaviors or aesthetic qualities, (2) audit existing elements, (3) define patterns** — big picture first, then deconstruct; order (functional vs perceptual first, or parallel) doesn't matter much.

## Key Takeaways
1. Build the pitch on quantified inefficiency: hours per component, cost of site-wide changes, launch-speed multiples.
2. Set dual goals — systematize the interface *and* install processes/governance — with a roadmap merged into the product roadmap.
3. Get to 80% fast with a small dedicated group, then refine; sequence for earliest usable value (screenshots before living code).
4. Publish progress, including failures; transparency compounds motivation inside and outside the team.
5. Practice systems thinking on small experiments before betting the product on it — expect the first attempt to be superficially modular.

## Connects To
- **Ch 5**: the knowledge-sharing practices reused here as governance tools.
- **Ch 6**: parameter choices (Sipgate's library-without-collaboration failure) motivating the process goals.
- **Ch 8 / Ch 9**: the three-step systemizing exercise executed for functional then perceptual patterns.
- **External**: Nathan Curtis (*Modular Web Design*, system roadmaps); Karri Saarinen, "Creating the Airbnb Design System"; Matt Bond, "How we made the Atlassian Design Guidelines."
