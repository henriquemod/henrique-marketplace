# Cheatsheet — Domain-Driven Design (Evans)

## Which building block is this? (Ch 5–6)

| Question | Yes → |
|---|---|
| Does it have identity that persists through attribute changes? | ENTITY — strip it to identity + life cycle; push behavior into VALUE OBJECTS |
| Do only its attributes matter, interchangeable with an equal copy? | VALUE OBJECT — make it immutable, share freely |
| Is it a significant operation that belongs to no object? | SERVICE — stateless, named in the UBIQUITOUS LANGUAGE |
| Is it a rule/predicate (validate, select, build-to-order)? | SPECIFICATION — a VALUE OBJECT with `isSatisfiedBy()` |

Default bias: model as a VALUE OBJECT unless identity is genuinely required — identity is expensive.

## Aggregate rules (Ch 6)

- One root ENTITY per AGGREGATE; external objects hold references **only to the root**.
- Internal objects: reachable by traversal only; may be handed out only as transient copies/values.
- Invariants spanning multiple objects → those objects belong in **one** AGGREGATE, enforced on every commit.
- Delete the root ⇒ everything inside goes with it.
- Contention on a big AGGREGATE ⇒ boundary too wide; invariants scattered across AGGREGATES ⇒ too narrow.
- FACTORY creates it (atomically, invariants enforced); REPOSITORY retrieves it (roots only); reconstitution creates **no new identity**.

## Where does this logic live? (Ch 4)

If it's about the domain → domain layer. Coordinating tasks → application layer. Showing/receiving → UI. Technical capability → infrastructure. Business logic in the UI (SMART UI) is only acceptable when the app is simple, short-lived, and will never grow — there is no gradual migration out.

## Integrating with another model: pick the relationship (Ch 14)

Work down from most commitment to least — take the first that matches reality:

1. Same team, one model possible → **stay in one BOUNDED CONTEXT** + CONTINUOUS INTEGRATION.
2. Two teams, will coordinate closely → **SHARED KERNEL** (small shared subset, joint changes, both test suites).
3. Upstream will listen to you → **CUSTOMER/SUPPLIER** (your needs in their planning + automated acceptance tests).
4. Upstream won't cooperate, their model is usable → **CONFORMIST** (adopt it wholesale, zero translation).
5. Their model would corrupt yours (esp. legacy) → **ANTICORRUPTION LAYER** (facades + adapters + translators).
6. Integration isn't worth its cost → **SEPARATE WAYS** (duplicate the small overlap).
7. Many integrators → **OPEN HOST SERVICE**, ideally speaking a **PUBLISHED LANGUAGE**.

Always draw the CONTEXT MAP of what **is**, before deciding what should be.

## Distillation: where do the best people work? (Ch 15)

- The distinctive, value-carrying part → **CORE DOMAIN**: strongest developers, deepest modeling.
- Needed but not distinctive (currency, time zones, org charts) → **GENERIC SUBDOMAIN**: buy it, outsource it, or implement minimally.
- Sophisticated "how" (graph math, rule engines) → **COHESIVE MECHANISM**, out of the model.
- Escalate distillation effort only as needed: DOMAIN VISION STATEMENT → HIGHLIGHTED CORE → SEGREGATED CORE → ABSTRACT CORE.
- Rule of thumb: if you'd happily buy it off the shelf, it is not your CORE DOMAIN.

## Refactoring toward deeper insight: when (Ch 8, 13)

Refactor when: the design doesn't express the team's current understanding; important concepts are implicit; a key area can become suppler. Tells that a hidden concept wants out: awkward phrasing in the UBIQUITOUS LANGUAGE, procedural clumps, contradictions between experts, repeated "except when…" rules. A BREAKTHROUGH often follows a modest refactoring streak — don't schedule it, position for it, and don't freeze the model after one.

## Supple design checklist (Ch 10)

- Would a client developer understand the interface without reading the implementation? (INTENTION-REVEALING INTERFACES)
- Can they call it without fear? Queries compute, commands mutate — never both. (SIDE-EFFECT-FREE FUNCTIONS)
- Are post-conditions and invariants stated? (ASSERTIONS)
- Do operations compose within one type? (CLOSURE OF OPERATIONS)
- Does each class stand alone conceptually? (STANDALONE CLASSES)

## Tells & smells

| If you see… | You probably have… |
|---|---|
| Translation layers inside one team's code | An undeclared BOUNDED CONTEXT split |
| The same term meaning two things in one codebase | False cognate — split contexts or unify the model |
| Domain experts bored by your model discussion | Wrong model — it's not their language |
| "Manager"/"Util" classes full of procedures | Missing ENTITIES/VALUE OBJECTS or a hidden SERVICE |
| Getters/setters everywhere, logic in controllers | Anemic model — behavior belongs in the objects |
| Every change touches five modules | Wrong CONCEPTUAL CONTOURS — refactor toward the domain's own joints |
| Your best engineers on infrastructure | Inverted distillation — put them on the CORE DOMAIN |
