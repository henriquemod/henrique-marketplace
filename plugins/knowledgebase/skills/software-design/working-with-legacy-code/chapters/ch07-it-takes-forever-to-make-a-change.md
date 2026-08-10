# Chapter 7: It Takes Forever to Make a Change

## Core Idea
Slow change comes from two sources — understanding tangled code and lag time between edit and feedback — and both are attacked the same way: break dependencies so every class can compile and run in its own test harness in seconds. (A thin chapter: one argument, one worked example.)

## Frameworks Introduced
- **Lag Time**: The amount of time that passes between a change you make and the moment you get real feedback about it.
  - When to use: Diagnose why "five-minute changes" take hours to validate — the Mars-rover mode of working (edit, build everything, wait, discover).
  - How: Break dependencies until you can recompile and test the code you're working on in under 10 seconds (motivated teams reach under 5). Target: every class or module compiles separately from the others in its own harness.
- **Compilation Firewall via Extract Interface / Extract Implementer**: Interpose interfaces between a class cluster and its volatile dependencies so changes to implementations no longer force recompilation of dependents.
  - When to use: A cluster of classes rebuilds slowly, or classes can't be instantiated in a harness because all their dependencies are concrete.
  - How: 1) Try to use the classes in a harness — every failure is a dependency to break. 2) Extract interfaces (or implementers in C++, where you only touch instantiation sites, not references) for dependencies you don't want in tests. 3) Also extract interfaces for your cluster's public classes so *their* users stop recompiling. 4) Optionally move the cluster into its own package/library.
- **The Dependency Inversion Principle**: Depend on interfaces or abstract classes rather than concrete classes; interfaces change far less often than the code behind them, so depending on less volatile things minimizes recompilation cascades.
  - When to use: Any time a class holds a concrete reference to something you'll want to edit, fake, or extend independently.
  - How: When your code depends on an interface, it changes only when the interface changes; you can edit implementers or add new ones without touching users.

## Key Concepts
- **Lag time**: Feedback delay between making a change and learning its effect — the reason people batch changes and crawl.
- **Legacy vs. well-maintained understanding**: In a well-maintained system, figuring out a change takes a while but the change is easy; in a legacy system, figuring out is slow *and* the change is hard, and you learn little that transfers.
- **Build dependency**: Anything that must recompile because something else changed; after harness dependencies are broken, dependents of your cluster remain the compile-time cost.
- **Compilation firewall**: An interface layer that stops implementation edits from rippling into recompiles of dependents.
- **Pinch point**: A place where test-writing for a wider area is easier (pointer to Ch 12's technique for testing chunks instead of every class).
- **Average vs. total build time**: More interfaces and packages make a full rebuild slightly slower, but the average incremental make dramatically faster — the trade Feathers explicitly endorses.

## Mental Models
- Think of batch-building as driving the Mars rover: act, wait 14 minutes, see what happened. Compress feedback below ~10 seconds and work changes from waiting-at-a-bus-stop into driving — concentration deepens and mistakes are caught almost instantly.
- Use "who recompiles when I touch this?" as the design probe: everything that depends on what you changed is paying a tax; interfaces are how you stop collecting it.
- Treat the one-time cost of getting a class cluster compiling separately under test as an investment with a permanent dividend: you do it once, then reap the benefit forever.

## Anti-patterns
- **Bundling changes to avoid building too often**: The batching that lag time incentivizes slows you further when any change in the bundle hits an obstacle.
- **Depending on concrete classes everywhere**: Every dependency on a volatile concrete class is a recompilation trigger and a harness-blocker.
- **Treating slow builds as unavoidable**: In most mainstream languages you can always break dependencies down to sub-10-second compile-and-test loops; slowness is a dependency problem, not fate.

## Worked Example
The Opportunity-handling cluster: `AddOpportunityFormHandler` needs changes, but its constructor demands a concrete `ConsultantSchedulerDB` (which connects to a database) and an `AddOpportunityXMLGenerator`. Step 1: Extract Implementer on `ConsultantSchedulerDB` — it becomes an interface, production code moves to `ConsultantSchedulerDBImpl`, and tests pass a fake. Side effect: `AddOpportunityFormHandler` no longer recompiles when `ConsultantSchedulerDBImpl` changes. Step 2: Extract Implementer on `OpportunityItem` too — now a "compilation firewall" isolates the handler from all database-implementation edits. Step 3: split packages so `OpportunityProcessing` (handler + tests + interfaces) has no dependency on the database implementation package. Step 4: extract an interface for `AddOpportunityFormHandler` itself, so packages that use it stop recompiling on most of its changes. Result: total rebuild slightly slower, average build dramatically faster, and the cluster is testable.

## Key Takeaways
1. Two costs make changes slow: understanding (worse in legacy code, where effort doesn't accumulate into comprehension) and lag time (edit-to-feedback delay).
2. Goal: compile and run tests for any class you're editing in under 10 seconds; you should be able to build every class separately in its own harness.
3. First move is always the same — try to instantiate the class in a harness; each failure names the next dependency to break.
4. Depend on interfaces/abstract classes, not concrete classes (Dependency Inversion Principle); interfaces are less volatile, so dependents stop recompiling.
5. Extract interfaces in both directions: for what your cluster uses (to fake it and stop inbound recompiles) and for what your cluster exposes (to shield its users).
6. Accept the trade: slightly costlier full rebuilds and some conceptual overhead of extra interfaces/packages, in exchange for dramatically faster average makes — Feathers judges it clearly worth it.

## Connects To
- **Ch 9 / Ch 10**: The harder instantiation and method-level dependency breaks when "just include the class" fails.
- **Ch 12**: Pinch points — testing a larger chunk when breaking every class's dependencies is too expensive.
- **Ch 16 / Ch 17**: Where to go when understanding, not build speed, is the bottleneck.
- **Robert C. Martin, *Agile Software Development: Principles, Patterns, and Practices***: The fuller treatment of package- and interface-level dependency management this chapter samples.
