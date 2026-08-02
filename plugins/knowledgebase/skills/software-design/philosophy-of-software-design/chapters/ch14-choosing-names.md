# Chapter 14: Choosing Names

## Core Idea
Names are a form of documentation and a form of abstraction; because systems have thousands of them, name quality is complexity-is-incremental in action — good names make code obvious, and a single mediocre name can cause a six-month bug hunt.

## Frameworks Introduced
- **Precision and consistency**: the two properties of good names.
  - When to use: every variable, method, and entity you name.
  - How (precision): reject generic/vague names; the name must pin down what the entity is *and what it is not* (getCount → numIndexlets; x,y → charIndex, lineIndex; blinkStatus → cursorVisible). Boolean names should always be predicates. Names can also be *too specific* (a delete method's argument `selection` implies selected text; `range` is right).
  - How (consistency) — three requirements: (1) always use the common name for the given purpose; (2) never use the common name for anything else; (3) make the purpose narrow enough that all variables with the name behave the same. Need two of the same kind? Keep the common name, add a distinguishing prefix: srcFileBlock/dstFileBlock.
  - Why it works / failure mode: consistent names let readers reuse knowledge and make instant safe assumptions, like reusing a class. Failure mode is exactly the block bug — one name, two behaviors — where the reader's reflexive assumption becomes a data-corrupting lie.
- **Create an image**: the goal of a name is to create an image in the reader's mind of the thing being named.
  - When to use: as the acceptance test for a candidate name.
  - How: ask "if someone sees this name in isolation — no declaration, no docs, no usage — how closely can they guess what it refers to? Is there a name that paints a clearer picture?" Cap names at two-three words; pick the few words capturing what matters most.
  - Why it works: it forces the writer to evaluate the name from the reader's seat, where all naming quality is actually decided.

## Key Concepts
- **Names as abstraction**: a name is a simplified way of thinking about a complex entity, focusing attention on what's most important.
- **Precision**: the name narrows what the entity could be; vagueness invites wrong assumptions and misuse.
- **Consistency**: one purpose per common name, one common name per purpose, everywhere.
- **Predicate rule**: boolean variable names should read as predicates so true/false meanings are guessable (cursorVisible).
- **Distance rule (Gerrand)**: "the greater the distance between a name's declaration and its uses, the longer the name should be" — the one Go-style claim Ousterhout endorses.
- **Loop-variable exception**: i and j are fine when the whole loop is visible at once; keep i outermost, j nested, always.
- **result convention**: acceptable only in methods that return it; misleading in void methods, where the name should say what the value is (mergedLine, totalChars).
- **Readability is decided by readers**: not writers — complaints that code is cryptic trump the author's taste for short names.

## Mental Models
- Think of naming as **investment mindset applied thousands of times**: a little extra time per name compounds into lower system complexity, and the skill itself gets cheaper with practice until good names are nearly free.
- Use **"what it is not"** as a probe: block fails because it doesn't exclude the other kind of block; fileBlock vs diskBlock each excludes the other.
- Treat **difficulty naming something as design feedback**: if no precise, intuitive, short name exists, the entity likely conflates several things — refactor (e.g. split one variable into several), don't just pick a longer name.

## Anti-patterns
- **Red Flag: Vague Name**: if a variable or method name is broad enough to refer to many different things, it doesn't convey much information to the developer and the underlying entity is more likely to be misused.
- **Red Flag: Hard to Pick Name**: if it's hard to find a simple name that creates a clear image of the underlying object, that's a hint that the object may not have a clean design.
- **Settling for "reasonably close"**: the first name that roughly matches (block) is exactly how subtle bugs get planted.
- **Special values with unexplained specialness**: VOTED_FOR_SENTINEL_VALUE says "special" but not the meaning; NOT_YET_VOTED says both.
- **One short name, many meanings (Go culture)**: ch for character or channel, d for data/difference/distance — ambiguity that invites block-style confusion; short names are only safe if used with strict systemwide consistency (n always and only a count).

## Worked Example
The Sprite bug — the hardest of Ousterhout's career. The distributed OS's file system used `block` for both physical disk block numbers and logical file block numbers. At one point a logical block number was used where a physical one was required, so an unrelated disk block was zeroed. Files randomly lost data; the failure was rare; students gave up on it; it took Ousterhout six months. Several people read the faulty code and saw nothing — seeing `block` used as a physical block, they reflexively assumed it held one. With fileBlock and diskBlock the bug would likely never have been written: the programmer would have known fileBlock couldn't go there.

## Key Takeaways
1. Don't settle for names "reasonably close" to right — take the extra time for precise, unambiguous, intuitive names.
2. Test candidate names in isolation: what image does this create for someone with zero context?
3. Names must not be too generic (count, status, x, result) or too specific (selection for any range).
4. Make boolean names predicates.
5. Enforce the three consistency requirements; distinguish same-kind variables with prefixes on the common name (srcFileBlock/dstFileBlock).
6. Longer distance from declaration to use demands a longer name; whole-loop-visible i and j are fine.
7. If naming something is hard, suspect the design — split or refactor the entity rather than forcing a name.

## Connects To
- **Ch2/Ch3**: complexity is incremental and the investment mindset — naming is both, thousands of times over.
- **Ch12/Ch13**: good names reduce the need for comments but never replace precision comments (units, invariants); comment and name are designed together (numLinesWithLength).
- **Ch15**: Hard to Pick Name and Hard to Describe are sibling red flags — both use the act of describing as a design probe.
- External: the Go short-name style (Gerrand's talk) as the considered counter-position; obviousness as the criterion later formalized in Ch18.
