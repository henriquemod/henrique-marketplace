# Patterns & Techniques — A Philosophy of Software Design

## Design It Twice
**When to use**: every major design decision (class interface, then again its implementation).
**How**: sketch 2–3 radically different alternatives; list pros/cons; rank by ease of use for callers, then simplicity, generality, efficiency; pick or hybridize. If all share the same awkwardness, use that flaw as the spec for a new design.
**Trade-offs**: an hour or two per class vs days implementing the wrong design.

## Deep Module Design
**When to use**: creating any class, method, or service.
**How**: maximize functionality per unit of interface. Default the common case; move rare features into separated escape hatches. The best interface may be none at all (garbage collection).
**Trade-offs**: simple interface may need a more complex implementation — accept it; modules have more users than developers.

## Somewhat General-Purpose Interface
**When to use**: designing a module that currently has one use.
**How**: implement today's functionality, but shape the interface for a broader class of problems. Ask: simplest interface covering all current needs? how many situations will each method serve? easy for today's need?
**Trade-offs**: over-generalizing forces caller boilerplate; add range/batch ops when callers loop.

## Separate General from Special-Purpose
**When to use**: a mechanism contains code for one specific use case (Red Flag: Special-General Mixture).
**How**: keep the lower layer pure mechanism; pull special-purpose logic up into the layer that owns the use case.
**Trade-offs**: adds a layer boundary, but decouples use-case changes from the mechanism.

## Pull Complexity Downward
**When to use**: unavoidable complexity related to a module's own functionality.
**How**: absorb it in the implementation instead of exporting exceptions or config knobs. Gate: (a) related to existing functionality, (b) simplifies many callers, (c) yields a simpler interface.
**Trade-offs**: pulling down *unrelated* complexity is information leakage, not depth.

## Self-Tuning over Config Knobs
**When to use**: tempted to export a configuration parameter.
**How**: ask "can users really pick a better value than we can compute?" Compute dynamically from measurements (e.g. retry interval from observed latency); if a knob must exist, give it an auto-computed default.
**Trade-offs**: static knobs go stale and externalize an incomplete solution to every admin.

## Define Errors Out of Existence
**When to use**: an exception would burden every caller.
**How**: restate the API's guarantee so the error case is normal behavior (unset = "ensure it no longer exists"; substring = "chars in range, if any"; empty selection instead of "no selection" flag).
**Trade-offs**: only when the condition carries no information callers need; never mask what robustness requires.

## Exception Masking
**When to use**: a condition can be fully handled at a low level (TCP retransmit, NFS retry).
**How**: detect and recover inside the module; higher layers never see it. An instance of pulling complexity downward.

## Exception Aggregation
**When to use**: many sites need identical handling (request errors in a server).
**How**: one handler high in the stack (top of the dispatch loop) catches a shared superclass; the exception record carries the message.

## Just Crash
**When to use**: rare, unhandleable errors — OOM, disk hard failure, internal inconsistency.
**How**: centralize check-and-abort (ckalloc pattern): print diagnostics, abort.
**Trade-offs**: not when recovery is the product (replicated storage).

## Context Object
**When to use**: a variable threads through methods that never use it.
**How**: one per-instance object holds global-ish state; major objects keep a reference set in their constructor. Keep contents immutable where possible.
**Trade-offs**: unlike true globals, allows multi-instance testing.

## Decorator Checklist
**When to use**: before writing any wrapper class.
**How**: try in order — add to the underlying class; merge with the use case; merge into an existing decorator; build a stand-alone class.
**Trade-offs**: decorators are usually shallow pass-through boilerplate (BufferedInputStream should not exist — buffering belongs in the class).

## Comments-First Workflow
**When to use**: writing any new class.
**How**: class interface comment → method interface comments + empty signatures → iterate until clean → instance-variable comments → bodies. Done code = done comments.
**Trade-offs**: comments cost ≤~5–10% of dev time and double as a design gauge: a hard-to-write comment means a bad abstraction.

## Comment-as-Depth-Gauge
**When to use**: reviewing any abstraction.
**How**: write the complete interface comment; if it must mention implementation details or overlaps the body's major features, the module is shallow — redesign.

## Pointer Comments + designNotes
**When to use**: a design decision spans modules.
**How**: document once in a central labeled place (designNotes file or the "owning" code); everywhere else write "See comment in X". Stale pointers are self-evident; stale duplicates are silent.

## Naming as Design Probe
**When to use**: any entity that resists a precise 2–3 word name.
**How**: if no name creates a clear image of the entity, the entity's design is muddled — split or refactor it instead of settling for a vague name.

## When in Rome (Consistency)
**When to use**: any design decision in an existing codebase.
**How**: find how a similar decision was made and copy it. Change a convention only if (1) you have significant new information and (2) it's worth updating every old use.
**Trade-offs**: don't force dissimilar things into the same mold.

## Design Around the Critical Path
**When to use**: performance-critical code that has grown slow.
**How**: write "the ideal" — minimum code for the common case ignoring current structure; find the closest clean design; encode all special cases so a single up-front test rules them out; handle them off the hot path.
**Trade-offs**: measure before and after; back out changes with no measured gain unless they simplify.

## Measure Before Modifying
**When to use**: any performance work.
**How**: measure deep (not just top-line), keep a baseline, identify the actual cost, re-measure after each change.
**Trade-offs**: intuition is unreliable even for experts; unmeasured "optimizations" are pure complexity.

## Test-First for Bug Fixes Only
**When to use**: fixing a bug (the one place Ousterhout endorses test-first).
**How**: write a failing unit test that triggers the bug, fix, confirm it passes.
**Trade-offs**: full TDD is rejected as tactical programming — increments should be abstractions, not features.
