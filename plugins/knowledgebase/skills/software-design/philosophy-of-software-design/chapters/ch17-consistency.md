# Chapter 17: Consistency

## Core Idea
Consistency — similar things done in similar ways, dissimilar things done in different ways — creates cognitive leverage: learn a pattern once and safely apply that knowledge everywhere it appears, working faster with fewer mistakes.

## Frameworks Introduced
- **Ensuring consistency (Document / Enforce / When in Rome)**: The three tips for establishing and maintaining conventions across a team.
  - When to use: Any multi-person or long-lived project where conventions exist or should.
  - How: (1) Document — list the most important conventions where developers will see them (project wiki for style guides; a spot in the code for localized conventions like invariants). (2) Enforce — write a tool that checks for violations and blocks commits that fail it; automated checkers work best for low-level syntactic conventions; nit-picky code reviews teach conventions fastest. (3) When in Rome — in any new file, look around, treat anything that might be a convention as one, and mimic existing decisions rather than inventing new ones.
  - Why it works / failure mode: Newcomers can't follow rules nobody wrote down or enforced; unwritten conventions decay into conflicting ones. Fails if you rely on memory and goodwill instead of checkers.
- **Don't change existing conventions (the two-question test)**: "Having a 'better idea' is not a sufficient excuse to introduce inconsistencies."
  - When to use: Whenever you're tempted to "improve" an established convention.
  - How: Change only if the answer to both questions is yes: (1) Do you have significant new information that wasn't available when the old convention was established? (2) Is the new approach so much better that it's worth updating all old uses? If yes, upgrade completely — when done, there should be no sign of the old convention.
  - Why it works / failure mode: The value of consistency over inconsistency is almost always greater than the value of one approach over another. Partial migrations leave two conventions, which is worse than either alone.

## Key Concepts
- **Consistency**: Similar things done in similar ways; dissimilar things done in different ways.
- **Cognitive leverage**: Once you learn how something is done in one place, that knowledge transfers instantly to every place using the same approach.
- **Invariant**: A property of a variable or structure that is always true (e.g., every stored line ends with a newline); invariants cut special cases and ease reasoning.
- **Style guide**: Org-level rules beyond the compiler — indentation, brace placement, declaration order, naming, commenting, banned language features.
- **Interface with multiple implementations**: A consistency mechanism — understanding one implementation makes the others easier to grasp.
- **Design pattern**: A generally accepted solution to a common problem (e.g., MVC); using one makes code faster to write, likelier to work, and more obvious.
- **Convention enforcement tool**: An automated pre-commit checker that rejects violating code.

## Mental Models
- Think of consistency as making assumptions safe: in a consistent system, "it looks familiar" implies "it behaves the same"; in an inconsistent one, familiar-looking patterns invite wrong assumptions and bugs.
- Use "When in Rome, do as the Romans do" as the default in unfamiliar code: mimic whatever looks like it might be a convention, and before making a design decision, ask whether a similar decision already exists in the project to copy.
- Think of consistency as an investment: deciding conventions, building checkers, mimicking existing code, and nit-picky reviews cost effort now and repay it in faster, less buggy comprehension.
- Trust in consistency only pays when "if it looks like an x, it really is an x" — protect that guarantee.

## Anti-patterns
- **Unilateral "better ideas"**: Introducing a new approach alongside an old convention trades a small local improvement for system-wide inconsistency.
- **Incomplete convention migration**: Upgrading a convention without converting all old uses leaves competing conventions; others may also reintroduce the old one later.
- **Overzealous consistency (taking it too far)**: Forcing dissimilar things into the same mold — same variable name for genuinely different things, an existing design pattern applied to a task that doesn't fit — creates complexity and confusion instead of leverage.
- **Undocumented, unenforced conventions**: If conventions aren't written down and checked, newcomers unknowingly violate them and spawn conflicting ones.

## Worked Example
Line-terminator enforcement: a project mixed Unix (newline) and Windows (CR+LF) developers. An edit on one OS could rewrite every line terminator in a file, making the whole file appear modified and drowning the meaningful diff. The team declared a newlines-only convention, but documentation alone failed — every new developer triggered a fresh rash of problems. The durable fix was a short pre-commit script that scans modified files and aborts the commit if any contain carriage returns (also runnable manually to repair files). Problems vanished instantly, and the checker itself trained new developers. Lesson: automated enforcement beats documentation for low-level syntactic conventions.

## Key Takeaways
1. Consistency means both halves: similar things alike AND dissimilar things different.
2. Document conventions where developers will see them; enforce with pre-commit checkers, because memory doesn't scale.
3. When in Rome: mimic the surrounding code's structure and look for an existing decision before making a new one.
4. Never change a convention without passing the two-question test (significant new information + worth updating all old uses); if you do change it, erase every trace of the old one.
5. Reconsidering established conventions is rarely a good use of developer time.
6. Don't force-fit: consistency only helps while readers can trust that "if it looks like an x, it really is an x."
7. Use invariants to eliminate special cases and make behavior easier to reason about.

## Connects To
- **Ch 14**: Consistent naming is the first example of consistency.
- **Ch 18**: Consistency is one of the two core techniques that make code obvious — familiar patterns let readers draw safe conclusions without analysis.
- **Ch 3 / Ch 15**: Another instance of the investment mindset (upfront convention work repays in speed and fewer bugs).
- **Ch 19 (19.5)**: Design patterns as reusable, consistent solutions.
- External: linters/formatters and CI gates (Prettier, ESLint, EditorConfig, pre-commit hooks); the "principle of least surprise."
