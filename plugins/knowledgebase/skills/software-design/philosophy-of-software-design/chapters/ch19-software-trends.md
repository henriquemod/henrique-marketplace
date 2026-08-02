# Chapter 19: Software Trends

## Core Idea
Evaluate every software development trend or paradigm against one question: does it actually reduce complexity in large systems? Many popular practices (implementation inheritance, feature-driven agile, TDD, getters/setters) sound good but make complexity worse when applied uncritically.

## Frameworks Introduced
- **The complexity litmus test**: "Whenever you encounter a proposal for a new software development paradigm, challenge it from the standpoint of complexity."
  - When to use: any time a team proposes adopting a methodology, pattern, or language mechanism.
  - How: (1) identify what dependencies and obscurity the practice creates or removes; (2) check whether it encourages strategic or tactical programming; (3) adopt only if it demonstrably minimizes complexity at scale.
  - Why it works / failure mode: trends are marketed on surface benefits; complexity is the true cost driver. Failure mode is cargo-culting — assuming "the pattern is good, so more of it is better."
- **Agile increments should be abstractions, not features**: develop incrementally, but each increment adds or refactors an abstraction rather than hacking in a feature.
  - When to use: sprint planning and any iterative process.
  - How: defer an abstraction until some feature needs it; then design it cleanly and somewhat general-purpose (Ch 6) in one sitting, not in feature-sized fragments.
  - Why it works / failure mode: keeps iteration's learning benefits while avoiding tactical accumulation. Failure mode: "working software ASAP" pressure defers design forever.
- **Prefer composition over implementation inheritance**: before inheriting an implementation, check whether small helper classes can provide the shared functionality.
  - When to use: whenever tempted to share code via a parent class.
  - How: extract shared behavior into helper classes the originals build upon; if inheritance is unavoidable, separate parent-managed state from subclass state (subclasses access parent instance variables read-only or via parent methods) — information hiding within the hierarchy.

## Key Concepts
- **Interface inheritance**: parent defines method signatures only; multiple implementations make the interface deeper and force real abstraction.
- **Implementation inheritance**: parent supplies default method bodies; reduces change amplification but creates parent–child dependencies and information leakage.
- **Class hierarchy information leakage**: shared instance variables mean modifying one class requires understanding others in the hierarchy.
- **Unit tests**: small, focused, developer-written tests runnable in isolation; their design value is enabling refactoring.
- **System tests (integration tests)**: whole-application tests, typically by a QA team, verifying parts work together.
- **Test-driven development**: writing tests before code — Ousterhout rejects it as "tactical programming pure and simple."
- **Design pattern**: a canned solution to a recurring problem; good when it fits, harmful when forced.
- **Getters/setters**: shallow accessor methods that expose implementation state, violating information hiding.

## Mental Models
- Think of an interface's depth as the number of different implementations it supports — many implementations force the interface to capture essentials and shed details.
- Use tests as refactoring insurance: without a suite, developers minimize changes, so complexity accumulates and design mistakes never get fixed.
- When evaluating any practice, ask "does this push me toward strategic or tactical programming?" — agile-as-features and TDD both push tactical.
- Treat "this pattern is good" as saying nothing about whether *more* of it is better.

## Anti-patterns
- **Deep implementation-inheritance hierarchies**: worst case requires complete knowledge of the entire hierarchy to change any class.
- **Feature-driven agile**: putting off design to ship working software fast rapidly accumulates complexity.
- **Test-driven development for new code**: no obvious time to design; tempts you to hack in the next feature to pass the next test.
- **Forcing problems into design patterns**: a custom approach is cleaner when the pattern doesn't fit; over-application is the greatest risk.
- **Getter/setter proliferation**: shallow methods that clutter interfaces while exposing implementation — better not to expose the variable at all.

## Worked Example
Tcl byte-code compiler: the team replaced Tcl's interpreter with a byte-code compiler — a huge change touching almost every part of the core engine. Tcl's excellent unit test suite ran against the new engine and caught bugs so effectively that only one bug surfaced after the alpha release. This is the concrete case for unit tests as the enabler of major structural improvement: without the suite, a rewrite of that scale would have been too risky to attempt.

## Key Takeaways
1. Judge every methodology by whether it reduces complexity — not by popularity.
2. Use interface inheritance freely; treat implementation inheritance with caution and try composition first.
3. Make agile increments abstractions, not features; design each abstraction fully once it's needed.
4. Write unit tests — they are what makes refactoring safe — but don't write them first, except for bug fixes: write a failing test that triggers the bug, then fix it, then watch it pass.
5. Apply design patterns when they fit; never force them.
6. Avoid exposing instance variables at all; getters/setters are shallow clutter, not information hiding.

## Connects To
- **Ch 2**: implementation inheritance trades change amplification for dependencies and information leakage.
- **Ch 5**: information hiding is the yardstick for inheritance, getters/setters, and private members.
- **Ch 3**: tactical vs strategic programming is the lens for agile and TDD critiques.
- **Ch 6**: "somewhat general-purpose" is how each abstraction increment should be designed.
- External: Gang of Four design patterns; the Agile Manifesto; composition-over-inheritance principle.
