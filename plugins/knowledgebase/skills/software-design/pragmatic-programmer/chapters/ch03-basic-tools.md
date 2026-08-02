# Chapter 3: The Basic Tools

## Core Idea
Tools amplify talent: invest in a small set of general-purpose, lovingly sharpened basics — plain text, the shell, a fluent editor, version control, a debugging discipline, a text-manipulation language, and a daybook — until they become extensions of your hands, and let need (never fashion) drive every addition to the toolbox.

## Frameworks Introduced

- **The Power of Plain Text (Topic 16, Tip 25: Keep Knowledge in Plain Text)**: knowledge is the pragmatic programmer's raw material, and the best persistent format for it is plain text — printable characters in a form that conveys information, understandable to humans.
  - When to use: for every artifact you can control — data files, configuration, documentation, test data, protocols. Structured formats (HTML, JSON, YAML) still count as plain text; "plain" does not mean unstructured.
  - How / criteria:
    1. Prefer self-describing data: `<SOCIAL-SECURITY-NO>123-45-6789</SOCIAL-SECURITY-NO>` beats `<FIELD10>` beats an opaque packed string. Human *readable* is not yet human *understandable* — aim for the latter.
    2. Judge a format by whether you could parse it with only partial knowledge of it; binary formats demand you know everything before you can extract anything.
    3. Keep config in text so you can version it, `diff` it, and checksum it for tamper detection.
    4. Drive tests with plain-text synthetic data and emit plain-text results, so ordinary shell tools can create and analyze them with no bespoke tooling.
  - Why it works: three payoffs — insurance against obsolescence (self-describing data outlives the application that wrote it), leverage (virtually every tool on earth operates on text — this is what enables the Unix small-sharp-tools philosophy), and easier testing. Failure mode: binary formats divorce data from its meaning; the context needed to interpret the bytes lives only in application logic, so the data "may as well be encrypted" once that application is gone. Plain text is also the lowest common denominator that heterogeneous systems will always share.

- **The Debugging Discipline (Topic 20, Tips 29–34)**: debugging is just problem solving — attack it as a puzzle, not an emotional event.
  - When to use: every bug, yours or not — "it doesn't matter whether the bug is your fault or someone else's; it is still your problem" (**Tip 29: Fix the Problem, Not the Blame**).
  - How:
    1. **Tip 30: Don't Panic.** Step back, drop the ego defenses, and never spend a neuron on "but that can't happen" — it can, and it has. Resist fixing symptoms; hunt the root cause, which is often several steps removed from what you observe.
    2. Start from a clean build with warnings maxed out — don't hand-hunt problems the compiler finds for free.
    3. Gather accurate data; watch the reporting user in action if the report came secondhand.
    4. Make the bug reproducible with a *single command*, then **Tip 31: Failing Test Before Fixing Code** — the act of isolating and writing the test often reveals the fix.
    5. **Tip 32: Read the Damn Error Message.** Before anything clever.
    6. For bad (non-crash) results: confirm you can see the wrong value in the debugger first (both authors have wasted hours debugging a run that was actually fine); learn to walk the call stack; keep pen and paper for dead-end bookkeeping.
    7. Use the binary chop on long stack traces, failing datasets, and release regressions (see Worked Example).
    8. Use tracing/logging when time is a factor (concurrency, events, real-time) — debuggers show *now*; regular, parseable trace formats show history.
    9. Rubber duck: explain the code line by line to someone (or something) silent; verbalizing forces out the assumption you were glossing over.
    10. Process of elimination — **Tip 33: "select" Isn't Broken**: it is overwhelmingly more likely that your code calls the library wrong than that the OS, compiler, or third-party library is broken. Hoof prints mean horses, not zebras. And if you "changed only one thing" and it broke, that thing is responsible, however far-fetched.
    11. When surprised: **Tip 34: Don't Assume It — Prove It.** Surprise is proportional to misplaced trust; prove the "known-good" code in *this* context, with *this* data, at *these* boundaries. Then do the post-mortem: why didn't tests catch it, would earlier parameter checks have contained it, where else does the same bug lurk, and does the team share the wrong assumption?
  - Why it works: it replaces intuition and blame — both unreliable — with reproduction, bisection, and proof. Failure mode: myopia (patching the visible symptom) and the "select is broken" reflex, which cost a senior engineer weeks of workarounds for a bug that reading the docs fixed in minutes.

- **Shell Games (Topic 17, Tip 26: Use the Power of Command Shells)**: the shell is the programmer's workbench.
  - When to use: for anything repetitive, combinable, or automatable — and to escape the ceiling of GUI tools.
  - How: gain fluency with pipes to combine small tools in ways their authors never imagined; then customize like a hermit crab making a home — color themes, an informative prompt (short cwd + VCS status + time), aliases and functions for frequent commands (`alias rm='rm -iv'` after one deletion too many), and context-aware command completion.
  - Why it works: GUIs are WYSIWYG but also **WYSIAYG — what you see is *all* you get**; you can't automate, compose, or extend past what the designer anticipated. Failure mode: living entirely inside one IDE's cozy interface and never being able to build the macro tools your actual work needs.

- **Power Editing (Topic 18, Tip 27: Achieve Editor Fluency)**: fluency's real payoff isn't the saved week per year (4% efficiency × 20 hrs/week) — it's that editing mechanics stop consuming thought, so ideas flow straight into the buffer, like an experienced driver controlling the car instinctively.
  - How: measure yourself against the fluency challenge list — move/select by character, word, line, paragraph, and syntactic unit; reindent; comment/uncomment blocks; undo/redo; split panels; jump to line; sort lines; search by string and regex; multiple cursors; show compile errors; run tests — all without the mouse. Then: notice every repetitive action, think "there must be a better way," find it, and drill it many times a day for about a week until it's muscle memory. Grow the editor with extensions; learn its extension language; publish what you build.

- **Version Control (Topic 19, Tip 28: Always Use Version Control)**: a project-wide time machine, and — hosted — the project's hub.
  - When to use: *always*. Single-person team, one-week project, throw-away prototype, non-code (docs, memos, scripts, config, this book's text) — everything you type.
  - How: use it to answer forensic questions (who changed this line, what differs from last week, which files churn most); identify and regenerate releases; branch to isolate islands of work; host centrally and demand security, CLI access to everything, automated builds/tests, merge/PR support, integrated issue tracking, and team communication. Push-to-deploy stops being scary once you internalize that you can always roll back.
  - Failure mode: shared network/cloud directories as "version control" — teams lose changes and fight in the car park; worse, putting the *repository itself* on a synced cloud drive can corrupt its interacting files entirely. On workflow wars: most branching advice just means "this worked for me" — adopt, observe, adjust.

- **Text Manipulation (Topic 21, Tip 35: Learn a Text Manipulation Language)**: text-manipulation languages are the router of the workshop — noisy, brute-force, capable of ruining the piece, and indispensable in skilled hands.
  - When to use: transformations the basic tools don't handle; quick utilities and prototypes where a 5–10x speed multiplier decides whether an experiment happens at all (30 minutes on a crazy idea vs. five hours).
  - How: shell + `awk`/`sed` if you like Unix pipelines; Python or Ruby if you want structure. The authors run their entire book pipeline on them: build system, tested-code inclusion (extracting named segments from real, tested sources instead of DRY-violating copy-paste), website updates, LaTeX conversion, in-text index generation.

- **Engineering Daybooks (Topic 22)**: a paper journal of what you did, learned, sketched, and measured; date the spine when full, shelve it, start the next.
  - How: take meeting notes, log debugging variable values, park ideas that would derail current focus, record where you put things. Use paper, not a file — writing engages the brain differently than typing. Trial it for a month.
  - Why it works: three benefits — more reliable than memory; a parking lot for ideas so you can keep concentrating; and a rubber duck in stationery form — the act of writing a note often makes you realize the thing you're describing is just plain wrong.

## Key Concepts

- **Plain text**: printable characters in a form that conveys information — the *information* clause excludes both gibberish and opaque codes like `Field19=467abe`.
- **Self-describing data**: data carrying its own meaning (named tags, human units), independent of the application that created it.
- **WYSIAYG**: "what you see is all you get" — the hidden ceiling of GUI-only workflows.
- **Editor fluency**: editing without conscious mechanical thought, verified by a concrete no-mouse challenge list.
- **Branch**: an isolated island of development in a VCS, mergeable back later — both an isolation tool and the heart of most team workflows.
- **Binary chop**: divide-and-conquer bisection (O(log n) vs. linear O(n)) applied to stack frames, datasets, or release histories.
- **Tracing statements**: small "got here / x = 2" diagnostics in a regular, machine-parseable format — the debugger for time-dependent systems.
- **Rubber ducking**: explaining code step-by-step to a silent listener to force hidden assumptions into the open.
- **"select is broken"**: shorthand for blaming platform or library when the fault is almost certainly your own calling code.
- **Engineering daybook**: a dated paper journal of work, ideas, and readings, kept serially over a career.

## Mental Models

- **Think of tools as extensions of your hands**: a woodworker's plane molds to its owner's grip; keep basics sharp, add tools only when need arrives, and never let one power tool (an IDE) become the walls of your world.
- **Think of the shell as your workbench**: the place you return to as every piece takes shape — so customize it like a hermit crab makes a shell its home.
- **Use a VCS as a giant undo key**: a time machine back to "the halcyon days of last week, when the code actually compiled" — and once hosted, the meeting place for the whole team.
- **Use the binary chop whenever a search space is ordered**: stack frames, dataset halves, release history — 64 candidates fall in at most six probes.
- **If you see hoof prints, think horses — not zebras**: rank suspects by base rate; your code first, third-party libraries later, the OS almost never.

## Anti-patterns

- **Binary/opaque data formats**: they divorce data from meaning; when the parsing application dies, the data dies with it.
- **GUI-only workflows**: convenient for simple operations, but unautomatable and uncombinable; you inherit the tool designer's imagination as a hard limit.
- **Shared directories (or cloud-synced repos) as version control**: lost work and broken builds at best; corrupted repository state at worst.
- **"That's impossible" debugging**: it plainly is possible — it happened; every neuron spent denying it is wasted.
- **Fixing the symptom you see**: the fault is usually several steps removed; myopic patches leave the root cause alive.
- **Debugging what the compiler could tell you**: warnings off (or ignored) means hand-hunting machine-findable problems.
- **Blaming the platform first ("select is broken")**: weeks of workarounds versus minutes of reading your own code and the docs.
- **Trusting "known-good" code during a surprise failure**: surprise means an assumption is wrong — prove the trusted code in this context, don't gloss over it.
- **Artificial, gentle test cases**: the brush-stroke bug survived because the developer only tested strokes in one direction; test boundaries and realistic usage, brutally.

## Code Examples

```sh
grep '^import ' *.java |
sed -e 's/.*import  *//' -e 's/;.*$//' |
sort -u > list
```
What it demonstrates: three small sharp tools piped together produce a sorted, deduplicated list of every package imported by your Java code — a custom macro tool no GUI menu offers.

## Worked Example

**Finding a bug the pragmatic way.** Testers report a crash when painting with a particular brush; the responsible programmer insists it works — he's tried it. Days of rising tempers later, everyone sits in one room: the tester paints upper-right to lower-left and the app explodes; the programmer had only ever stroked lower-left to upper-right. Lessons: interview the reporting user directly, and never trust gentle artificial tests — exercise boundaries and real usage patterns.

Now generalize the search. First reproduce the crash with a single command and capture it as a failing test (Tip 31). If the failure lives deep in a huge stack trace, don't read all 64 frames: probe the middle frame; if the value is already mangled there, the culprit is earlier, else later — at most six chops to the answer. If the bug appears only on certain production data, binary chop the *dataset*: split it, feed each half through a local copy, keep the failing half, repeat down to a minimal failing input. If the bug is a regression across releases, chop the *release history*: write the failing test, pick the midpoint release between last-known-good and now, run, narrow — good VCS tooling will even automate the bisection for you.

If the search stalls, rubber duck it — explaining aloud forces implicit assumptions into words, where they collapse. If you catch yourself blaming the OS or a library, remember the senior engineer who *knew* `select` was broken on Unix while every other networking app on the box ran fine, spent weeks on workarounds that mysteriously didn't help, and fixed his own bug in minutes once forced to read the documentation. Finish with the surprise audit: amend tests so this bug can't return unseen, add earlier parameter checks, sweep for siblings of the bug, and share the wrong assumption with the team — if one person misunderstood, many probably did.

## Key Takeaways

1. Keep all knowledge — data, config, docs, test fixtures — in self-describing plain text; it outlives every application and every tool can touch it.
2. Live in the shell and customize it; anything you click through repeatedly in a GUI is a macro you haven't written yet.
3. Pursue editor fluency deliberately: notice repetition, find the better way, drill it for a week until it's muscle memory — the goal is zero thought between idea and buffer.
4. Put *everything* under version control, always, and never host a live repository on a shared/synced drive; learn the rollback commands before disaster, not during.
5. Debug without panic or blame: read the error message, reproduce with one command, write the failing test before fixing, binary chop big search spaces, rubber duck when stuck.
6. Assume your code is at fault before the library, the compiler, or the OS — "select" isn't broken — and when a "surprising" bug appears, prove every trusted assumption in this exact context.
7. Learn one text-manipulation language well (shell+sed/awk, Python, or Ruby) — the 5–10x speedup on utilities is what makes 30-minute experiments possible — and keep a paper daybook so your history outlives your memory.

## Connects To

- **Ch2 (Topic 13 Prototypes and Post-it Notes)**: shell one-liners and text-manipulation scripts are the natural medium for throwaway prototypes.
- **Ch5 (Topic 32 Configuration)**: plain-text config is what makes configuration versionable, diffable, and auditable.
- **Ch5 (Topic 30 Transforming Programming)**: pipes composing small tools in the shell foreshadow programming as a series of transformations.
- **Ch1 (Topic 7 Communicate!)**: your editor is also where prose happens; fluency serves communication, not just code.
- **Ch2 (Topic 11 Reversibility)**: version control is the mechanism that makes decisions — including deployments — reversible.
- **Ch9 (Topic 49 Pragmatic Teams; Topic 51 Pragmatic Starter Kit)**: the hosted VCS-as-hub is team infrastructure; version control is the first leg of the starter kit.
- **Ch4 (Topic 24 Dead Programs Tell No Lies)**: crash-early and assertion discipline is what lets debugging start close to the root cause.
- **Ch1 (Topic 6 Your Knowledge Portfolio)** and **Ch7 (Topic 37 Listen to Your Lizard Brain)**: the daybook stores portfolio learning and gives half-formed instincts a place to surface.
