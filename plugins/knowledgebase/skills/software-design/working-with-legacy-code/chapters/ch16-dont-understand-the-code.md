# Chapter 16: I Don't Understand the Code Well Enough to Change It

## Core Idea
When code is too confusing to change confidently, don't just stare at it harder — use active, low-tech understanding techniques: sketching, listing markup, scratch refactoring, and deleting unused code. (Short chapter: a toolkit of four techniques, no extended worked example.)

## Frameworks Introduced
- **Notes/Sketching**: Draw informal pictures while reading code — names connected by lines, blobs and shapes; no UML required.
  - When to use: Reading through code gets confusing, or you're pairing to establish an approach.
  - How: Write down the last important thing you saw, then the next; draw a line when you see a relationship. Get more formal only if confusion grows. The paper is a conversation and memory tool, not a deliverable — and the practice spreads infectiously when you sketch while explaining code to a partner.
- **Listing Markup**: Print a listing and mark it up physically — especially useful for very long methods.
  - When to use: Working with a long method or dense listing you need to dissect.
  - How, per goal: (1) *Separating responsibilities* — group related lines with a symbol/color per responsibility. (2) *Understanding method structure* — line up blocks: read past opening braces to the first closing brace, mark it and its match, repeat inside-out; or comment block ends with the text of the loop/condition that started them. (3) *Extract methods* — circle code you'd like to extract, annotate with its coupling count (Ch22). (4) *Understanding effects of a change* — mark the lines you'll change, then mark every variable and method call affected by those marks, then everything affected by *those*, repeating until you see how effects propagate; that tells you what to test.
- **Scratch Refactoring**: Refactor purely to learn, then throw the result away.
  - When to use: You want to learn how a piece of code works but have no tests, so real refactoring is hazardous.
  - How: Check out the code, forget about tests, extract methods, move variables, restructure any way that clarifies — then never check it in. Half an hour of this teaches an incredible amount.
- **Delete Unused Code**: If confusing code demonstrably isn't used, delete it.
  - When to use: Any time you can determine code is unused.
  - How: Just delete it — version control keeps the history if you ever need it back. Keeping it "because someone wrote it" only gets in your way.

## Key Concepts
- **Scratch refactoring**: Throwaway refactoring done without tests, solely to build understanding.
- **Listing markup**: Physically annotating a printed listing to expose responsibilities, block structure, extraction candidates, or change effects.
- **Coupling count**: The number annotated on a circled extraction candidate indicating how entangled it is (detailed in Ch22).
- **Effect propagation marking**: Iteratively marking variables/methods affected by a change until the full blast radius is visible — a manual, on-paper effect sketch.
- **Block lining**: Matching braces inside-out on a printout to make deeply nested long methods readable.

## Mental Models
- Treat understanding time as real work — skipping it to "start earning your pay" is the false economy that leads to hoping for the best.
- Use paper as external memory: sketches maintain your mental state while assimilating something complex; precision lives in the conversation, not the notation.
- Treat scratch-refactored code as a hypothesis, not a plan — it proves you understand the code, nothing more.

## Anti-patterns
- **Diving into changes because reading "feels like not working"**: Working on what you know how to do while dizzy from unassimilated detail is how bad changes get made.
- **Trusting a scratch refactoring's conclusions**: A gross mistake mid-scratch can leave you with a false view of the system that bites during the real refactoring.
- **Getting attached to the scratch end-state**: Committing mentally to that structure blinds you to better structures you'd see later, when the code and your insight have changed.
- **Hoarding unused code**: "Someone spent time writing it" is not a reason — version control is the archive; dead code in the working tree only obscures.

## Worked Example
The chapter is illustrative rather than example-driven; its closest walkthrough is the effect-marking procedure: mark the lines you intend to change → mark each variable whose value can change as a result and each method call affected → mark everything affected by those marks → repeat until stable. The final set of marks is your test-coverage checklist for the change.

## Key Takeaways
1. When confused, switch from passive reading to an active technique — sketch, mark up, or scratch-refactor.
2. Sketches need no notation standard; blobs and lines that only that conversation understands are fine.
3. Listing markup has four distinct modes — pick the one matching your question (responsibilities, structure, extraction, change effects).
4. Scratch refactoring is the fastest way to learn a gnarly piece of code — as long as you throw it away and stay unattached to the result.
5. Delete unused code on sight; version control is your safety net.

## Connects To
- **Ch17 (My Application Has No Structure)**: When local sketches tempt you toward the big picture, Ch17's techniques (system stories, Naked CRC) cover the large-scale view.
- **Ch22 (Monster Method)**: Coupling counts for circled extraction candidates come from there.
- **Effect sketches (155) / Ch11**: Listing-markup effect marking is the on-paper twin of effect sketching.
- **Ch20 Heuristic #6**: Scratch refactoring reappears as the last-resort heuristic for seeing responsibilities in a big class.
