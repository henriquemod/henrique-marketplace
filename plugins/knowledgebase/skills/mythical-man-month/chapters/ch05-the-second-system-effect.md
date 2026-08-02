# Chapter 5: The Second-System Effect

## Core Idea
An architect's second system is the most dangerous one he ever designs: freed from first-system caution and armed with every frill sidetracked "for next time," he over-designs it. Discipline comes from continuous builder communication, per-feature value budgets, and senior architects who already have two systems behind them.

## Frameworks Introduced
- **Interactive discipline for the architect** (the architect–builder bid cycle): like a building architect against contractor bids, the system architect gets early, continuous cost estimates from the builder. Confronted with a too-high estimate, he can *cut the design* or *challenge the estimate* by suggesting a cheaper implementation. To challenge successfully he must:
  - remember the builder owns the inventive responsibility for implementation — **suggest, never dictate**;
  - **always be prepared to suggest a way** of implementing anything he specifies, and **accept any other way** that meets objectives;
  - deal **quietly and privately**;
  - be ready to **forego credit** for suggested improvements.
- **The Second-System Effect**: the first work is spare and clean ("he knows he doesn't know what he's doing"); embellishments get stored for next time; the second system gets them all — Ovid's "big pile." From the third system on, prior experiences confirm which lessons are general and which were particular.
- **Value-budgeting discipline**: assign each little function a value — *capability x is worth not more than m bytes of memory and n microseconds per invocation* — to guide initial decisions and serve as warning during implementation.

## Key Concepts
- **Functional embellishment**: frills accumulated beyond the system's basic concepts (IBM 709: an operation set so rich only about half was regularly used).
- **Refining the obsolete**: the second manifestation — polishing techniques whose *assumptions* have been overtaken. The skater "whose stomach gets ahead of his feet."
- **The manager's countermeasure**: insist on a senior architect **with at least two systems under his belt**, and ask the right questions to keep the philosophy reflected in detailed design.

## Mental Models
- **Ask what assumptions each refined feature rests on.** If the base assumption changed (batch → interactive; static overlays → dynamic allocation), the finest refinement is a dinosaur.
- **You can't skip your second system** — but you can know you're in one and apply extra self-discipline against ornamentation and extrapolated functions.
- **Price every capability.** A feature with no byte/microsecond price attached is a frill waiting to happen.

## Anti-patterns
- **Storing frills for next time** and then spending them all at once.
- **Dictating implementation from the architecture seat** — challenge estimates only by private suggestion.
- **Perfecting the dinosaur**: investing craft in the best-ever version of an obsolete technique instead of the newly-needed one.

## Worked Example
OS/360 as the archetypal second system (its designers came from 1410-7010 DOS, Stretch OS, Project Mercury, IBSYS; hardly anyone had built *two* prior operating systems). Three exhibits: (1) **26 bytes** of the permanently resident date-turnover routine handle December 31 of leap years — a case for the operator, not resident code. (2) The **linkage editor** — the finest static-overlay facility ever built, external structuring, no recompilation to restructure — inside a system whose basic assumptions were multiprogramming and dynamic core allocation; so large and overlaid itself that plain linking ran slower than the compilers, while its very purpose was avoiding recompilation. (3) **TESTRAN** — batch debugging brought to full bloom (selective snapshots without recompilation) precisely as interactive computing and fast-compile made batch debugging obsolete; likewise the fixed-batch **scheduler**, excellent for the predecessor's world, uninfluenced by remote job entry, multiprogramming, and resident interactive subsystems — which its design then made hard.

## Key Takeaways
1. Know when you're designing a second system, and distrust your accumulated frills exactly then.
2. Architect challenges estimates by suggestion — privately, alternatives ready, credit foregone.
3. Give every function a price in bytes and microseconds before arguing about it.
4. Re-check every inherited technique against current system assumptions before refining it.
5. Staff the architecture with people on their third system or beyond.

## Connects To
- **Ch 4**: this is the discipline answering "how do you keep architects from drifting into the blue?"
- **Ch 11**: the throwaway first system is where the architect learns what is general.
- **Ch 9**: value-budgeting is the per-feature version of size budgeting.
