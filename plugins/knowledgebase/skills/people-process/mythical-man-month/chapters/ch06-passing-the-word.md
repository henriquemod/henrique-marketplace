# Chapter 6: Passing the Word

## Core Idea
Ten architects can hold conceptual integrity over a system a thousand people build — but only with a whole technology of dissemination: a precise written manual, formal + prose definitions with one designated standard, weekly conferences and annual "supreme courts," multiple implementations, a telephone log, and an independent product-test group.

## Frameworks Introduced
- **The Manual (written specification)**: the external specification — it describes *every detail of what the user sees* and scrupulously refrains from describing what the user does not see (that is the implementer's business and design freedom). Changes must be **quantized**: dated versions on a schedule. Style: precise, full, accurately detailed; each definition self-contained and all agreeing; "precision is more important than liveliness."
  - Prose consistency requires **one or two writers** even when ideas come from ten (S/360's *Principles of Operation*: two pens — Blaauw and Padegs; the mini-decisions get made consistently).
- **One standard, one derivative** (the chronometer rule): "Never go to sea with two chronometers; take one or three." With both formal and prose definitions, ONE must be the standard and the other clearly labeled derivative (either can be primary: Algol 68 chose formal; PL/I and S/360 chose prose).
- **Conferences and courts**: (1) a **weekly half-day conference** of all architects plus official implementer/market representatives — chief architect presides, written proposals, emphasis on creativity, consensus or chief-architect decision, minutes promptly disseminated, instant appeal to project manager possible; (2) **annual (better: semiannual) two-week "supreme court" sessions** before freeze dates, resolving the backlog of ~200 accumulated minor appeals and grievances — with managers present, decisions made, and an updated manual at every seat each morning. Useful for getting decisions *accepted*, not just made.
- **Multiple implementations**: when manual and machine disagree and there is only one implementation, the manual loses. With ≥2 implementations built simultaneously, the spec holds — the costs of fixing errant machines can exceed the cost of fixing the manual. Apply when defining any programming language: build at least two implementations initially.
- **The telephone log**: encourage puzzled implementers to *call the architect rather than guess*; log every question and answer; concatenate and distribute the logs weekly. Answers are ex cathedra pronouncements everyone must hear.

## Key Concepts
- **Formal vs. prose definitions**: formal = precise, complete, gaps conspicuous; prose = comprehensible — shows structure, marks exceptions, gives examples, explains *why*. Expect future specs to include both.
- **Implementation as definition**: tempting (all questions settled by experiment, answers instant and "correct by definition") but dangerous: it **over-prescribes** — side effects become de facto architecture (the 1401 emulation surfaced **30 "curios"** in widespread use), sharp questions get unplanned answers, inelegant accidents become mandatory, and the standard drifts if the implementation is modified.
- **Direct incorporation**: define intermodule interface syntax by *shipping the declaration* — implementations must include it at compile time (macro / %INCLUDE); with symbolic-only references, the declaration can change with recompilation but no program alteration.
- **Product test as surrogate customer**: the independent testing organization is "the project manager's best friend — his daily adversary," specialized in finding the places where the word didn't get passed. Needs to operate early and simultaneously with design.

## Mental Models
- **Define what is NOT prescribed as carefully as what is** (Blaauw's compatibility appendix: enumerates exactly where the architecture is intentionally silent and results may differ between models, copies, or the same copy after an engineering change).
- **A guess by an implementer is a spec change nobody reviewed.** Make asking cheaper than guessing, and publish every answer.

## Anti-patterns
- **Committee prose**: many pens writing the manual → inconsistent mini-decisions.
- **Two standards**: prose and formal definition both treated as authoritative.
- **Single-implementation truth**: letting whatever the code does become the architecture.
- **Late product test**: bringing in the auditing group after implementation instead of alongside design.

## Key Takeaways
1. The manual describes everything the user sees and nothing he doesn't; quantize its changes into dated versions.
2. One or two people cast the group's decisions into prose.
3. Designate one definition as standard; label every other description derivative.
4. Decide fast weekly; sweep up grievances in scheduled court sessions; disseminate everything.
5. Two initial implementations keep a spec honest; one telephone log keeps interpretations consistent; an independent test group keeps everyone honest.

## Connects To
- **Ch 4**: this machinery is how the aristocracy's decisions retain integrity at scale.
- **Ch 7**: the workbook structures all these documents; organization cuts the residual communication.
- **Ch 11**: quantized manual versions prefigure quantized program releases.
