# Chapter 15: The Other Face

## Core Idea
A program has two faces: one to the machine, one to the human user — and for a program product the human face matters just as much. Exhortation to document fails; *showing how* works. Prescribe exactly what each audience needs, kill the detailed flow chart, and merge documentation into the source: the self-documenting program.

## Frameworks Introduced
- **Documentation by audience** (three levels):
  1. **To use a program** — a prose overview first ("most documentation fails in giving too little overview; the trees are described… but there is no map of the forest"). Nine items, often in 3–4 pages: purpose; environment; domain and range; functions realized and algorithms used; input-output formats; operating instructions (incl. abnormal endings); options; running time; accuracy and checking. **Most of this must be drafted before the program is written** — it embodies basic planning decisions.
  2. **To believe a program** — test cases shipped with every copy: *mainline* cases (chief functions, common data); *barely legitimate* cases (edge of the input domain: largest, smallest, valid exceptions); *barely illegitimate* cases (just over the boundary — proper diagnostics required).
  3. **To modify a program** — a clear internal overview: subprogram structure graph; complete algorithm descriptions or literature references; layout of all files; pass structure; and a discursive discussion of contemplated modifications, hooks, exits, and the original author's observations on hidden pitfalls.
- **The Flow-Chart Curse**: "the flow chart is a most thoroughly oversold piece of program documentation." Many programs need none; few need more than one page. The one-page chart is really a *program structure graph* — handy. The detailed blow-by-blow flow chart is "an obsolete nuisance": in high-level language the boxes hold single statements, the sequential arrows are redundant, and what's left is best drawn on the listing. Flow charting is more preached than practiced — experienced programmers draw them *after the fact* if standards demand; that's good judgment, not embarrassment.
- **Self-documenting programs**: data-processing teaching says never maintain independent files in synchronism — yet we keep a machine-readable program and separate human-readable documentation, and the documentation is notoriously poor and worse-maintained. **Merge the files**: incorporate the documentation in the source program.
  - Approach: (1) harness what must be there anyway — labels, declarations, symbolic names — to convey maximum meaning; (2) use space and format to show subordination and nesting; (3) insert the prose as *paragraph comments* (line-by-line comments are usually adequate or excessive; the missing layer is overview-giving paragraphs).
  - Because documentation lives in structure, naming, and format, much of it is done when the program is first written — *which is when it should be written*.

## Key Concepts
- **The cash-register lesson** (Watson Sr.): exhortation didn't sell registers; the sales manager *showing how* did. Brooks lectured on documentation zeal for years, uselessly; showing students *how* worked. Teach documentation by demonstration, not sermon.
- **Meta-techniques from the worked example** (see below): mnemonic names with version digits; run logs keyed to job-name suffixes; literature references instead of restated algorithms ("saves space… allows the knowledgeable reader to skip with confidence"); DECLARE as a complete legend via comments; statement labels mirroring the published algorithm's step numbers; indentation for structure; hand-drawn (or margin-kept) flow arrows on the listing.
- **The objections dissolve**: extra source-code bulk and keystrokes are outweighed once prose lives online too — amalgamation reduces *total* characters stored and typed.

## Mental Models
- **Stand way back and come in slowly**: overview before detail, forest before bark, in every document.
- **One file, one truth**: any documentation kept apart from the artifact it describes will diverge from it.

## Anti-patterns
- **Exhortation-driven documentation programs**: more fervent lectures, same skimpy docs.
- **ANSI-standard detailed flow charts**: after-the-fact, machine-generated "indispensable design tools."
- **Bark-and-leaves docs**: heavily commented lines with no map of the forest.
- **Separate prose maintained in parallel** with the code it describes.

## Worked Example
Brooks exhibits QLTSRT7, a self-documenting PL/I sort subroutine, with twelve numbered techniques: (1) job name = mnemonic + run-number suffix (QLT4), tied to a run log; (2) program name with version digit (…7 = 1967); (3) prose description as comments on PROCEDURE; (4) algorithm documented by citing Brooks & Iverson, *Automatic Data Processing*, Program 7.23; (5) deviations from the book algorithm stated (changes, specialization, representation); (6) every variable declared with mnemonic name + comment, turning DECLARE into the complete legend; (7) labeled initialization; (8) statement labels (K11, K13…) matching the published algorithm's step numbers; (9) indentation showing grouping; (10) logical flow arrows added in the comment margin; (11) short line comments only for the non-obvious; (12) statements grouped per line to match thought-groups. The documentation *is* the program.

## Key Takeaways
1. Write the user overview (all nine items) before the code; it's planning, not paperwork.
2. Ship test cases with every copy: mainline, barely legitimate, barely illegitimate.
3. Give modifiers structure graphs, file layouts, pass structure, and your pitfall notes — not flow charts.
4. Keep at most a one-page structure graph; put everything else in (or on) the listing.
5. Make the source self-documenting: meaningful names, format-as-structure, paragraph comments, literature references.

## Connects To
- **Ch 1**: documentation is precisely what promotes a program to a programming *product*.
- **Ch 11**: high-level language + self-documentation reduce change-induced errors.
- **Epilogue**: the tar pit stays sticky; the craft demands our best methods, common sense, and "a God-given humility to recognize our fallibility and limitations."
