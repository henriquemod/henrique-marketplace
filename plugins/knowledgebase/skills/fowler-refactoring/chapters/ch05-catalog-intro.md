# Chapter 5: Introducing the Catalog

## Core Idea

This chapter is deliberately thin — it's the user manual for the catalog that fills the rest of the book (Chapters 6–12). The catalog grew out of Fowler's personal notes on how to perform refactorings safely; he still consults it for refactorings he hasn't used in a while. Treat it as a reference, not reading material.

## Key Concepts

**The entry format** — every catalog entry has five parts:

- **Name**: builds the shared vocabulary. Common aliases are listed, since many refactorings go by different names in the wild.
- **Sketch**: a small before/after code snippet plus diagram. It's a memory jog for refactorings you already know, not an explanation. If it doesn't ring a bell, go read the example.
- **Motivation**: why to do the refactoring — and when *not* to.
- **Mechanics**: a terse step-by-step recipe. Notes, not tutorial — the "why" behind each step lives in the examples. Steps are deliberately tiny and reference special cases, so they double as a checklist.
- **Examples**: deliberately simple textbook code illustrating just the one refactoring. Resulting code often still has problems — fixing those is other refactorings' job. Each entry stays self-contained for reference use.

**The step-size rule**: mechanics emphasize the safest path — very small steps, test after each. In practice you take bigger steps; the moment you hit a bug, undo the last step and drop back to the baby steps. The more complicated the situation, the smaller the steps.

**The mechanics aren't gospel**: they're one workable path, chosen because it usually works well. Vary them as your skill grows — just keep the small-steps principle.

**Catalog scope**: not exhaustive — a curated set of the most common, most useful refactorings worth naming. Trivial ones and rarely-used inverses (every refactoring has a logical inverse) are omitted.

## Key Takeaways

1. Use the catalog as a lookup reference: sketch to recall, mechanics as a checklist, examples for first-time use.
2. Take steps as big as you're comfortable with; on any bug, undo and retry with smaller steps — never debug forward.
3. Mechanics are a reliable default recipe, not the only way; adapt with experience.

## Connects To

- **Chapters 6–12**: the catalog itself, where this format is applied to every refactoring.
