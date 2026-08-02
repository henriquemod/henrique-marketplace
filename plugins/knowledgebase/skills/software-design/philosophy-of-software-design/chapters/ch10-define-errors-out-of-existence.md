# Chapter 10: Define Errors Out Of Existence

## Core Idea
Exception handling is one of the worst sources of complexity in software; the cure is to reduce the number of places where exceptions must be handled — best of all by redefining operation semantics so the "error" is normal behavior and there is nothing to report.

## Frameworks Introduced
- **Define errors out of existence**: redefine an API's semantics so the exceptional condition becomes well-defined normal behavior.
  - When to use: the exception information isn't needed outside the module, and callers routinely have to work around or ignore the error.
  - How: restate what the operation *guarantees* instead of what it *does*. Tcl `unset`: change "delete a variable" (fails if absent) to "ensure a variable no longer exists" (absent = already done, just return). Java `substring`: change "return chars between two valid indexes (else throw)" to "return the characters of the string (if any) with index >= beginIndex and < endIndex" — well-defined for negative indexes or beginIndex > endIndex.
  - Why it works / failure mode: simpler API plus more functionality = deeper method; less code for callers means fewer bugs overall ("the best way to reduce bugs is to make software simpler"). Fails when the caller genuinely needs the condition — hiding needed information makes robust callers impossible (see Taking it too far).

- **Exception masking**: detect and handle the condition at a low level so higher levels need not be aware of it.
  - When to use: one low-level place (often a library method used by many callers) can resolve the condition better than any caller could.
  - How: handle inside the implementation and keep it out of the interface. TCP resends dropped packets internally; NFS clients retry a dead server forever (applications hang, then resume seamlessly) rather than surfacing errors no application could act on.
  - Why it works / failure mode: reduces the interface and adds functionality — deeper classes; an instance of pulling complexity downward. Fails when masked information is essential (a network module that silently swallowed all errors made robust applications impossible).

- **Exception aggregation**: handle many exceptions with a single piece of code instead of distinct handlers per site.
  - When to use: many call sites can raise conditions that all get the same treatment (e.g., "generate an error response").
  - How: let exceptions propagate several stack levels to one top-level handler near the request-dispatch loop; carry the human-readable message inside the exception record; distinguish request-aborting exceptions from system-fatal ones via a common superclass. New methods that throw compatible exceptions plug in with no handler changes.
  - Note the symmetry: aggregation handles high (propagate up to catch the most), masking handles low — both position one handler where it catches the most exceptions.

- **Just crash**: for errors that are difficult/impossible to handle and rare, print diagnostics and abort.
  - When to use: out-of-memory, disk hard errors, unopenable sockets, inconsistent internal data structures — cases where recovery buys almost nothing and costs much.
  - How: e.g., wrap `malloc` in `ckalloc`, which checks the result and aborts with a message; never call `malloc` directly. Application-dependent: a replicated storage system must *not* crash on I/O errors — recovery is its core value.

- **Design special cases out of existence**: the same principle applied beyond errors — design the normal case so it handles special cases automatically, with no extra code.

## Key Concepts
- **Exception (Ousterhout's broad sense)**: any uncommon condition that alters the normal flow of control — including special return values, not just thrown exceptions.
- **Secondary exceptions**: exceptions raised by exception-handling code itself (resend causes duplicates; the backup copy is also lost) — often subtler than the primary ones.
- **Exceptions as interface**: thrown exceptions are part of a class's interface; many exceptions = complex interface = shallower class, and propagation pollutes higher-level interfaces too.
- **Error promotion**: converting many small errors into one larger error handled by an existing mechanism (RAMCloud crashes a server on a corrupted object, reusing crash recovery) — only viable when the promoted error is rare.
- **Request-abort exception pattern**: one exception type (with subclasses) that aborts the current request, cleans up, and continues with the next; caught at a single point in the request loop; kept distinct from system-fatal exceptions.
- **"Code that hasn't been executed doesn't work"**: exception paths rarely run, so their bugs hide; a study found >90% of catastrophic failures in distributed data-intensive systems came from incorrect error handling.
- **Pulling complexity downward**: taking a burden into the implementation so callers don't bear it — masking is a prime example.

## Mental Models
- Think of every `throw` as a purchase billed to your callers: throwing is easy, handling is hard — the complexity lives in the handlers.
- When tempted to throw, ask "if I can't figure out what to do here, will the caller know?" Usually not — an exception here is punting, not empowering.
- Think of the four techniques as a preference order: define away > mask (low) or aggregate (high) > just crash — and use "is this information important outside the module?" as the gate. Unimportant: hide it, the more the better. Important: it must be exposed.
- Use the layer test from Ch 7: a concept in the user's mental model ("no selection") need not exist in the implementation.

## Anti-patterns
- **Over-defensive erroring**: interpreting "detect and report errors" as "the more errors detected, the better" — rejecting anything suspicious proliferates unnecessary exceptions (Ousterhout calls Tcl's error-throwing `unset` one of his biggest Tcl design mistakes; users just wrap it in catch-and-ignore).
- **Throwing to dodge a hard case**: using an exception to avoid designing a clean behavior passes the problem to a caller who knows even less.
- **Per-call-site handlers**: wrapping each `getParameter` call in its own try/catch duplicates identical handling everywhere — aggregate instead.
- **Checking every malloc**: expecting every caller to check a NULL return adds complexity everywhere and still fails when someone forgets — centralize (ckalloc) or crash.
- **Masking taken too far**: a module that discards all network exceptions leaves callers unable to detect lost messages or dead peers — essential information must be exposed even at interface cost.
- **The "errors catch bugs" objection, unexamined**: error-ful APIs may catch some bugs but force extra caller code, whose complexity breeds other bugs; simplicity wins on net.
- **State-flag special cases**: a "selection exists?" boolean spawns checks everywhere; represent the special case inside the normal one instead.

## Worked Example
**Windows vs Unix file deletion.** Windows refuses to delete a file that any process has open — users hunt down and kill the offending process, or reboot. Unix instead *redefines* deletion: if the file is open, remove its name from the directory (so no new opens can reach it and the name is reusable), return success, and keep the data alive until every process holding it open closes it; then free it. This defines away two errors at once: (1) delete never fails because a file is in use; (2) processes using the file get no new errors — the alternative of invalidating their open handles would have manufactured failures for them to handle. A "doomed but readable" file sounds odd, yet Ousterhout reports never seeing it cause significant problems; the Unix definition is simpler for both developers and users. Same move as `unset` ("ensure not exists") and `substring` (clamp the range; Python list slices already return empty for out-of-range).

## Key Takeaways
1. Reduce the number of places exceptions must be handled — that, not more diligent handling, is the lever on complexity.
2. First choice: redefine semantics so the error case is normal behavior (define errors out of existence); it makes APIs simpler *and* deeper.
3. Mask low when one low-level spot can resolve the condition for everyone; aggregate high when many sites need identical handling.
4. For rare, unrecoverable errors (OOM, disk hard errors, internal inconsistency), just crash with a clear diagnostic — unless recovery is the product (replicated storage).
5. Exceptions are part of the interface; every one you throw makes the class shallower and taxes callers up the stack.
6. Apply the same thinking to non-error special cases: design the normal case to subsume them (the always-existing, possibly-empty selection).
7. The boundary: hide what's unimportant, as much as possible — but information callers need for robustness must be exposed.

## Connects To
- **Ch 4**: deep modules — every technique here deepens classes by shrinking the exception surface of the interface.
- **Ch 8 (Pull complexity downwards)**: masking and `ckalloc` are exception-flavored instances of the same principle.
- **Ch 6 & 9**: the selection example continues the GUI editor thread; aggregation "replaces several special-purpose mechanisms with a single general-purpose mechanism."
- **Ch 7**: different layer, different abstraction — "no selection" exists for the user, not in the implementation.
- External: crash-only software / fail-fast (RAMCloud's promotion and "just crash"); Python's forgiving slice semantics as an existing error-free API; the Yuan et al. 2014 OSDI finding on error-handling-caused catastrophic failures.
