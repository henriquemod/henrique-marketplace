# Chapter 12: Why Write Comments? The Four Excuses

## Core Idea
Comments capture design information that was in the designer's mind but can't be represented in code; without them you cannot hide complexity, because a method's declaration alone is too thin to serve as an abstraction.

## Frameworks Introduced
- **The Four Excuses**: the justifications developers give for not commenting, each rebutted in turn.
  - When to use: whenever you (or a teammate, or a code review) push back on writing documentation.
  - How — the excuses and rebuttals:
    1. "Good code is self-documenting" — false: informal interface aspects (what a method does, meaning of results, rationale, when to call it) can't live in code; writing code so users read implementations yields many shallow methods and still doesn't scale.
    2. "I don't have time to write comments" — investment mindset: typing code is ~10% of dev time, so matching that for comments adds at most ~10%; the maintainability payback offsets it quickly, and abstraction comments (Ch15) pay for themselves immediately.
    3. "Comments get out of date and become misleading" — keeping docs current is cheap relative to the code changes that force it; avoid duplication, keep docs near code (Ch16), and use code reviews to catch stale comments.
    4. "All the comments I have seen are worthless" — the excuse with the most merit, but solvable: writing solid documentation is not hard once you know how (Ch13-16).
  - Why it works / failure mode: naming the excuses lets you counter them with argument rather than exhortation. Fails when a team treats commenting as drudge work bolted on at the end — the fix is Ch15's comments-first process, not more discipline.

## Key Concepts
- **Self-documenting code myth**: the belief that well-written code needs no comments — "a delicious myth, like a rumor that ice cream is good for your health."
- **Abstraction (via comments)**: if users must read a method's code to use it, there is no abstraction; comments complete the simplified view while hiding implementation.
- **Declaration insufficiency**: a signature (name, argument names/types) omits essential information — e.g. a substring(start, end) signature can't say whether end is inclusive or what happens if start > end.
- **Human-language expressiveness**: comments are less precise than code but more expressive, enabling simple, intuitive descriptions.
- **Investment mindset**: spend extra time up front on structure (including comments) to work efficiently long-term.
- **Cognitive load**: comments cut it by supplying needed information and letting readers ignore the irrelevant.
- **Unknown unknowns**: documentation clarifies system structure so it's clear what code/information a given change touches.

## Mental Models
- Think of a comment as **capturing information that was in the mind of the designer but couldn't be represented in the code** — from hardware-quirk details up to class rationale.
- Use the **10% typing bound** when someone claims comments are too expensive: comment-writing time is bounded by code-typing time, itself a small slice of development.
- Think of undocumented code as forcing future developers (including you after a few weeks) to **rederive or guess the original knowledge** — slow, and a bug risk when they guess wrong.

## Anti-patterns
- **Deprioritizing documentation**: under permanent time pressure something always outranks comments, so allowing deprioritization means ending with no documentation at all.
- **Designing for implementation-readers**: expecting users to read method bodies drives you to many tiny shallow methods, exposes all complexity, and still forces readers through nested implementations.
- **Writing off comments because existing ones are mediocre**: most documentation is so-so because developers were never taught how, not because comments are inherently worthless.

## Worked Example
The substring method: two arguments, start and end. From the declaration alone a caller cannot tell whether the character at end is included in the result, or what happens when start > end. No refactoring or renaming can put that information into the signature — only a comment can, which is why "self-documenting code" fails precisely at the interface level where abstraction lives.

## Key Takeaways
1. Comments are not an afterthought to design — they are part of abstraction; without them complexity can't be hidden.
2. Rebut each of the four excuses explicitly; only "comments I've seen are worthless" has partial merit, and it's fixable by learning technique.
3. Budget-wise, good comments cost at most ~10% of development time and repay it in maintainability.
4. Good documentation attacks two of the three complexity symptoms: cognitive load and unknown unknowns.
5. Comments clarify dependencies and eliminate obscurity — the two root causes of complexity.
6. Write abstraction-level comments during design (Ch15); they pay for themselves immediately.

## Connects To
- **Ch2**: complexity symptoms (change amplification, cognitive load, unknown unknowns) and causes (dependencies, obscurity) that comments mitigate.
- **Ch3**: the investment mindset that justifies the up-front cost.
- **Ch4**: abstraction as a simplified view — comments are the only medium that completes it.
- **Ch13**: what to write; **Ch14**: naming reduces (but never removes) the need for comments; **Ch15**: comments as design tool; **Ch16**: keeping comments up to date.
- External: counters the "clean code needs no comments" school (Martin); aligns with design-by-contract's insistence on documented interfaces.
