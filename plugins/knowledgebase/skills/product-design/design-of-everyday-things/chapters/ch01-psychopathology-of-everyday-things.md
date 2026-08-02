# Chapter 1: The Psychopathology of Everyday Things

## Core Idea
When people struggle with an object — a door, a stove, a watch — the fault lies in the design, not the person. Good design makes possible actions discoverable and their meaning understandable without labels, manuals, or trial and error.

## Frameworks Introduced
- **Discoverability & Understanding** — the two defining characteristics of good design.
  - *Discoverability*: can the user figure out what actions are possible, and where/how to perform them?
  - *Understanding*: what does it all mean? How is the product supposed to be used?
- **The Six Fundamental Principles of Interaction**: affordances, signifiers, constraints, mappings, feedback, and — most important — the conceptual model. Discoverability results from applying the first five; understanding comes from the sixth.
- **Affordance** — a *relationship* (not a property) between the properties of an object and the capabilities of an agent, determining how the object could possibly be used. A chair affords sitting; glass affords seeing-through but blocks passage (an **anti-affordance**). If an agent can't do it, the affordance doesn't exist *for them*.
  - When to use: reasoning about what actions are physically possible for a given user.
  - How: ask "what does the object's structure allow *this* agent to do?" — never treat affordance as a fixed feature of the object alone.
- **Signifier** — any perceivable mark or sound that communicates *where* and *how* an action should take place. Affordances determine what actions are possible; signifiers communicate where the action should occur. Signifiers can be deliberate (a PUSH sign) or accidental (a trail through snow, a bookmark's position showing pages remaining). **In design, signifiers matter more than affordances**, because they do the communicating.
- **Mapping** — the relationship between controls and their effects. **Natural mapping** exploits spatial analogy (control layout mirrors light layout; move control up = thing moves up) and Gestalt grouping/proximity (related controls together, controls near the thing controlled).
- **Feedback** — communicating the results of an action. Must be **immediate** (even 0.1s delay is disconcerting), **informative** (a bare beep says something happened but not what), and **prioritized** (unimportant info unobtrusive, important signals attention-capturing). Poor feedback can be worse than none; too much feedback becomes a backseat driver people disable.
- **Conceptual model** — a simplified explanation of how something works; need not be accurate, only useful. Users' versions are **mental models**, built mostly from the device itself. A good model lets you *predict the effects of your actions* and recover when things go wrong.
- **System image** — the combined information available to the user: the physical product, documentation, ads, websites, prior experience. The designer's model reaches the user *only* through the system image — designer and user never talk. If the system image is incoherent or contradictory, the user builds the wrong mental model.
- **Human-Centered Design (HCD)** — a philosophy that puts human needs, capabilities, and behavior first, then designs to accommodate them. Because people are often unaware of their true needs, HCD relies on observation, and *avoids specifying the problem as long as possible*, iterating with rapid tests instead. HCD is a process that overlays any design focus area (industrial / interaction / experience design).
- **The Paradox of Technology** — the same technology that simplifies life by adding functions complicates it by making devices harder to learn and use. More features → more controls to discover, learn, remember.

## Key Concepts
- **Anti-affordance**: prevention of interaction (glass blocks passage); must be perceivable to work.
- **Perceived affordance**: an affordance that is visible; often acts as a signifier, but can mislead (fake doors, rubber pipes that cars can drive over).
- **Norman doors**: doors whose design makes you push when you should pull — the emblem of discoverability failure.
- **Industrial / interaction / experience design**: areas of focus (form & material / understandability & usability / emotional impact); HCD is the process applied across all of them.
- **Mental model**: the conceptual model in a user's head; different users (driver, mechanic, designer) hold different — sometimes conflicting — models of the same device.

## Mental Models
- Think of every user as a **detective searching for clues** — they will use any perceivable signal, intended or not. Design the clues deliberately or accept the ones that occur by accident.
- Use the **designer–system image–user triangle**: you never speak to users directly; the entire burden of communication is on the system image.
- Treat "human error" reports as design-failure reports: at Three Mile Island, operators were blamed, but the control room design made error inevitable.
- Engineers design for people as they wish them to be ("too logical"); design for people **as they are** — even experts push the wrong switch.

## Anti-patterns
- **Hand-lettered signs taped to a device** ("PUSH", "don't push!"): visible proof of design failure — the object needed an external signifier.
- **Aesthetic minimalism that erases signifiers**: the beautiful glass doors with invisible hinges that trapped Norman's friend.
- **False conceptual model via controls**: the two-control refrigerator (below).
- **Cheap feedback**: one light/beep pattern-coding many states — users can't learn or even tell which device is talking.
- **Feature creep into small form factors**: the five-button digital watch whose functions nobody can remember.

## Worked Example
**The refrigerator with the false model.** Norman's GE refrigerator had two compartments and two controls labeled "freezer" and "refrigerator". The system image implies model A: each control sets its own compartment's temperature via its own sensor and cooler. **Wrong.** There is one thermostat and one cooling unit: one control sets the thermostat; the other sets the *proportion* of cold air routed to each compartment — so the controls interact. Result: setting temperatures was nearly impossible, worsened by 24-hour feedback delay ("allow 24 hours to stabilize"). Even knowing the correct model B, Norman couldn't adjust it, because the design hid which control did which and where the sensor sat. Lesson chain: false system image → wrong mental model → unpredictable actions → no timely feedback → user helplessness. The fix (two genuinely independent, degree-calibrated controls) required honest hardware — or a cheap sensor+valve+chip preserving the simple model users already had.

## Key Takeaways
1. If a design needs a label to explain push vs. pull, the design has failed — build the signifier into the object.
2. Affordances define what's possible; signifiers communicate it. Focus design effort on signifiers.
3. Provide a good conceptual model through the system image — it's your only channel to the user, and it's what lets users recover when things go wrong.
4. Feedback must be immediate, informative, and prioritized — and not excessive.
5. Design for how people actually behave, not how you'd like them to behave; assume errors will happen.
6. Design where things go wrong: smooth error recovery is where the person–machine collaboration feels best.
7. Successful products must satisfy *all* disciplines (usability, price, reliability, manufacturability, appeal) — great design also requires great management.

## Connects To
- **Ch 2**: the psychology behind these principles — stages of action, gulfs of execution/evaluation.
- **Ch 3–4**: constraints (the deferred sixth principle's siblings) and knowledge in the world.
- **Ch 5**: full treatment of "human error" as bad design (Three Mile Island).
- **Ch 6**: doing HCD under real industry constraints.
- **External**: J. J. Gibson's ecological psychology (origin of "affordance"); Gestalt grouping principles; semiotics (origin of "signifier").
