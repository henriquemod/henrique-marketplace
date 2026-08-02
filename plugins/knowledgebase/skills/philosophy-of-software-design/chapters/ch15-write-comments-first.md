# Chapter 15: Write The Comments First (Use Comments As Part Of The Design Process)

## Core Idea
Write comments at the very beginning, as part of designing the code: this produces better comments, better designs (comments are the only full representation of abstractions, so writing them early lets you review and tune abstractions before coding), and makes documentation enjoyable instead of drudgery.

## Frameworks Introduced
- **The comments-first workflow**: documentation as the first step of implementation.
  - When to use: every new class or major method — instead of writing comments after coding and unit testing.
  - How: (1) write the class interface comment; (2) write interface comments and signatures for the most important public methods, bodies empty; (3) iterate on these until the structure feels right; (4) write declarations and comments for the most important instance variables; (5) fill in method bodies, adding implementation comments as needed; (6) for each method or variable discovered along the way, write its comment before (or with) its body/declaration. When the code is done, the comments are done — no backlog.
  - Why it works / failure mode: design issues are fresh in mind, and writing a method's interface comment before its body keeps you focused on the abstraction, undistracted by implementation. The delayed alternative fails structurally: delay compounds, docs often never get written, and when written by a mentally checked-out author they repeat the code and omit the design ideas already forgotten.
- **Comments as a design tool** ("canary in the coal mine of complexity"): use the difficulty of describing something to measure its depth.
  - When to use: while iterating on interface comments in the workflow above — before any implementation exists.
  - How: if a method or variable requires a long comment, that's a red flag for a bad abstraction. Judge interface complexity by the comment that describes it: short, simple, and complete → simple interface. Compare interface comment against implementation: if the interface comment must describe all the major features of the implementation, the method is shallow. Same for variables: a long comment to fully describe one suggests the wrong variable decomposition. Caveat: this only measures depth if the comment is complete and clear — an incomplete or cryptic comment measures nothing.
  - Why it works: to write a good comment you must identify the essence of the thing — its most important aspects — which is exactly the design act; doing it early means evaluating design decisions while they're still cheap to fix.

## Key Concepts
- **Delayed comments are bad comments**: postponed documentation tends never to get written, and when it is, the checked-out author produces code-repeating comments missing the key design ideas.
- **"The code is still changing"**: the standard rationalization for delay — masking that developers see documentation as drudge work.
- **Comment backlog**: the growing pile of undocumented code that makes documentation ever less attractive; comments-first keeps it permanently empty.
- **Depth gauge**: an interface comment's length/simplicity relative to its completeness is the best available measure of interface complexity.
- **Comments as canary**: comments serve as a canary in the coal mine of complexity — the first early-warning signal that an abstraction is wrong.
- **Strategic programming link**: if your goal is great design rather than code that merely works, comment-writing is how you identify the best designs — hence fun.

## Mental Models
- Use the **interface comment as a prototype of the abstraction**: iterate on prose before code, the cheapest medium in which to change a design.
- Think of a long or difficult comment as **a failing design test**, not a writing problem — respond by refactoring the method or re-decomposing the variables.
- When tempted to defer comments, run the **back-of-the-envelope check**: typing code plus comments is ≤ ~10% of development time, comments ≤ ~5%; delaying saves a fraction of 5%, while comments-first stabilizes abstractions and likely reduces code revisions — possibly faster overall.
- Aim for **the design that can be expressed completely and clearly in the fewest words**; simple comments are evidence of a good design and a legitimate source of pride.

## Anti-patterns
- **Red Flag: Hard to Describe**: the comment that describes a method or variable should be simple and yet complete; if you find it difficult to write such a comment, that's an indicator that there may be a problem with the design of the thing you are describing.
- **Comments at the end of development**: one of the surest ways to produce poor quality documentation — memory of the design has faded, so comments repeat the code and omit the important parts.
- **"I'll go back and do it later"**: don't fool yourself — you probably won't; and each delay makes the backlog larger and the task less attractive.
- **Treating a trivially-short but incomplete comment as proof of depth**: the gauge only works when the comment provides all information needed to invoke the method.

## Worked Example
The depth-gauge comparison. Take a method mid-design: write its complete interface comment before the body. Outcome A — the comment is a couple of clear sentences covering behavior, arguments, results, and cases: the interface is simple; proceed. Outcome B — a complete comment turns out long and complicated, or can't avoid describing the major features of the planned implementation: the method is shallow or the abstraction is wrong; redesign now, while it's only prose. Ousterhout closes the loop against the "rework cost" objection with arithmetic: comments cost at most ~5% of development time, so delaying can't save much — while early, stable abstractions save coding time, potentially making comments-first faster in total.

## Key Takeaways
1. Write the class interface comment first, then public-method interface comments and signatures, then instance-variable comments, then bodies.
2. Never let a comment backlog form — comment each new method before its body.
3. Use interface comments to review and tune abstractions before implementing them.
4. Long or difficult comment → design problem; fix the design, not just the wording.
5. Judge a method's depth by comparing its interface comment with its implementation; overlap means shallow.
6. Delaying comments saves a fraction of ~5% of dev time — a false economy against the design benefits of writing them first.
7. If comment-writing isn't fun, you're likely doing it at the wrong time (the end) for the wrong purpose (looking respectable).

## Connects To
- **Ch3**: strategic vs tactical programming — comments-first is strategic programming's concrete daily practice.
- **Ch4**: deep classes; the interface comment is the direct measuring instrument for depth.
- **Ch12**: rebuts excuse #2 ("no time") with the same cost arithmetic; **Ch13**: defines the interface/implementation comment separation this workflow depends on.
- **Ch14**: Hard to Pick Name is the naming-scale twin of Hard to Describe.
- External: parallels TDD's write-the-check-first logic, but for abstractions; README-driven / documentation-driven development.
