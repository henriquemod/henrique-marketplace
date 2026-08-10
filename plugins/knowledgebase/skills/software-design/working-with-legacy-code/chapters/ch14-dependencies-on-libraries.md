# Chapter 14: Dependencies on Libraries Are Killing Me

## Core Idea
Every hard-coded use of a library class is a seam you gave away — avoid littering direct library calls throughout your code, because "you might think that you'll never change them, but that can become a self-fulfilling prophecy." (Very short chapter — advisory essay, no worked example.)

## Frameworks Introduced
- **Thin wrapper over library classes**:
  - When to use: library classes are concrete and `final`/`sealed`, or have non-virtual key functions, leaving no way to fake them under test.
  - How: write a thin wrapper over only the classes you need to separate out; depend on the wrapper everywhere. (And write your vendor to give them grief about making development difficult.)
- **The Once Dilemma**: if a library assumes there will be only one instance of a class in the system (enforced singleton), fake objects become difficult — Introduce Static Setter (372) and other dependency-breaking techniques may be impossible; sometimes wrapping the singleton is the only choice.
- **The Restricted Override Dilemma**: making methods non-virtual has some design value, but blocks introducing sensing and separation. Resolution: pretend public methods are non-virtual in production code (a coding convention) while overriding them selectively in tests — the best of both worlds.

## Key Concepts
- **Vendor lock-in by promiscuous use**: one team's royalty hike made their product unprofitable; separating out the vendor calls would have amounted to a rewrite.
- **Every hard-coded library call is a lost seam**: the place where you could have had a fake, an alternative vendor, or a test.
- **Production/test tension**: "Library designers who use language features to enforce design constraints are often making a mistake. They forget that good code runs in production and test environments."
- **Convention over enforcement**: "Sometimes using a coding convention is just as good as using a restrictive language feature. Think about what your tests need."

## Mental Models
- Treat every direct library call as a decision you're making permanent; wrap what you'd ever need to replace or fake.
- When choosing between a restrictive language feature and a team convention, ask what your tests need first — Smalltalk (no non-virtual possible) and Java (rarely used) show good code doesn't require the enforcement.

## Anti-patterns
- **Promiscuous direct use of a library throughout the code**: swapping vendors becomes a rewrite; royalty or license changes can kill the product.
- **Enforcing singletons/final/non-virtual in library design**: constraints that help production can make testing nearly impossible for every consumer.

## Key Takeaways
1. Never litter direct calls to library classes through your code — isolate them behind your own thin wrappers.
2. `final`/`sealed`/non-virtual library classes leave wrapping as the only testing option; budget for it.
3. Enforced singletons (the once dilemma) may defeat every dependency-breaking technique except wrapping.
4. Prefer coding conventions over restrictive language features when the feature would block sensing and separation in tests.

## Connects To
- **Ch 10 (Can't Run This Method)**: Adapt Parameter and Skin and Wrap the API are the concrete techniques for sealed/final library types.
- **Ch 15 (My Application Is All API Calls)**: the extended treatment of API-dominated code.
- **Introduce Static Setter (372)**: the singleton-breaking technique the once dilemma can block.
- **Hexagonal architecture / ports-and-adapters**: the modern generalization of "wrap what you don't own."
