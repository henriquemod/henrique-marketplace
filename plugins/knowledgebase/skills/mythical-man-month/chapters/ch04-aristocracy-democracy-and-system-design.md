# Chapter 4: Aristocracy, Democracy, and System Design

## Core Idea
**Conceptual integrity is the most important consideration in system design.** It is better to omit anomalous features and reflect one set of design ideas than to have many good but independent, uncoordinated ideas — and achieving it requires design to proceed from one mind (or a few resonant minds), via a strict separation of architecture from implementation.

## Frameworks Introduced
- **Conceptual integrity as the supreme criterion** (the Reims cathedral argument): most European cathedrals show the pridefulness of successive builders who "improved" on their predecessors; Reims's unity came from eight generations of self-abnegation. Programming systems usually show worse disunity — not from succession, but from splitting design among many men.
- **Ease of use = function ÷ conceptual complexity**: the ultimate test of design. Neither function alone (OS/360's builders' measure) nor simplicity alone (PDP-10 TSS's) suffices. And *simplicity is not enough without straightforwardness*: TRAC and Algol 68 have few concepts but require involuted, idiomatic combinations to get things done.
- **Architecture vs. implementation** (Blaauw): "Where architecture tells *what* happens, implementation tells *how* it is made to happen."
  - Architecture = the complete, detailed specification of the *user interface* (the manual). The architect is **the user's agent**.
  - A clock's architecture is the face, hands, and winding knob; the implementation is whatever mechanism powers it. One S/360 architecture had ~9 implementations; one Model 30 implementation served 4 architectures.
- **Three parallel phases** (Blaauw): **architecture, implementation, realization** — they can begin in parallel and proceed simultaneously; the implementer has plenty to do (data flows, module boundaries, table structures, algorithms, tools) long before external specs are final.

## Key Concepts
- **Aristocracy of architects**: yes — someone must control the concepts; "that is an aristocracy that needs no apology." No — setting external specs is not *more* creative than implementation, just *different* creative work.
- **Form is liberating**: discipline is good for art; the worst buildings are those with too-generous budgets. External architecture *enhances* the implementing group's creative style — they focus at once on the unaddressed part and "inventions begin to flow."
- **Implementers' three objections** to a small spec-writing team: specs too rich/ignoring cost (a real danger — Ch 5's answer); architects hog the creative fun (illusion); implementers sit idle waiting (illusion — see parallel phases).

## Mental Models
- **Design must proceed from one mind** or a very small number of agreeing, resonant minds; schedule pressure demands many hands — resolve it with the architecture/implementation split plus surgical teams (Ch 3).
- **If good ideas don't fit, leave them out.** Features that do not integrate with the system's basic concepts are best omitted; if too many important-but-incompatible ideas pile up, scrap the system and start again on different basic concepts.
- **Unconstrained groups architect; constrained groups invent.** In an unconstrained implementing group, most thought and debate goes into architecture and implementation gets short shrift (Conway's PL/C team: "we finally decided to implement the language unchanged and unimproved, for the debates about language would have taken all our effort").

## Anti-patterns
- **Function-count worship**: hailing a design as best because it has the most function.
- **Committee architecture**: getting "the good ideas from all the team" into the external spec by democratic accretion.
- **Idle-hands staffing**: giving spec-writing to the big implementation team because they're available.

## Worked Example
The multimillion-dollar mistake. Organizing OS/360 external specs: the architecture manager (10 good men) said his team could write them right in ten months — three months over schedule. The control program manager (150 men) said his team could do it on schedule, with architecture "coordinating"; otherwise his 150 would "sit twiddling their thumbs." The architecture manager predicted that route would be late *anyway* and lower quality. Brooks gave it to the implementers for schedule reasons and the siren appeal of putting 150 to work. Result: three months late, much lower quality, conceptual integrity lost, the system far costlier to build and change, and roughly a year added to debugging.

## Key Takeaways
1. Rank conceptual integrity above feature count; ease of use is function per unit of conceptual complexity.
2. Separate architecture (what, the user's agent) from implementation (how) — and keep the architect scrupulously out of implementation.
3. Few architects, yes: someone must control the concepts. Implementation remains equally creative work.
4. Constraints improve architecture and implementation alike; "form is liberating."
5. Never hand external specs to the implementation horde to keep them busy — the phases can overlap legitimately instead.

## Connects To
- **Ch 5**: what disciplines the architect (the "too rich specs" danger).
- **Ch 6**: how architects' decisions reach a thousand implementers intact.
- **Ch 13**: conceptual integrity also makes the product easier to build and less bug-prone.
