# Chapter 21: Dependency Management

## Core Idea
Managing a *network* of dependencies you don't control, as it changes over time, is one of the hardest unsolved problems in software engineering — SemVer's version-number estimates are a lossy compression of change risk, and evidence from tests/CI is the higher-fidelity alternative.

## Frameworks Introduced
- **The Four Dependency-Management Models**: Nothing Changes (static dependency model), Semantic Versioning (SemVer), Bundled Distribution, and Live at Head.
  - When to use: choosing an organizational policy for how external code enters and updates in your codebase.
  - How: (1) *Nothing Changes* — pin everything, allow only non-breaking bug fixes; right for most *new* organizations until lifespan forces change. (2) *SemVer* — major.minor.patch numbers plus SAT-solver version selection; works with few, fine-grained, well-maintained dependencies. (3) *Bundled Distribution* — a distributor (e.g., a Linux distro) finds, patches, and tests one mutually compatible set, so you depend on "RedHat version N" instead of 72 libraries. (4) *Live at Head* — unpin everything, always depend on the current version, and require providers to test changes against all visible dependents before committing.
  - Why it works / failure mode: each model trades who pays the upgrade cost; Nothing Changes fails silently over time because security bugs eventually force upgrades with no warning system.
- **Live at Head**: the dependency-management extension of trunk-based development.
  - When to use: within one organization (or an ecosystem) that has ubiquitous unit tests, CI, and visibility into dependents.
  - How: never pin versions; providers may not commit a change that breaks visible downstream tests; when a break is necessary (e.g., security), first update dependents or ship an automated migration tool; consumers keep tests passing or lose their protection signal. Version selection reduces to "what is the most recent stable version of everything?"
  - Why it works / failure mode: replaces a maintainer's *estimate* of safety with experimental evidence from running dependents' tests; fails without tests, CI compute, and unpinned dependencies — which is why it's unproven outside orgs like Google.
- **Minimum Version Selection (MVS)** (Russ Cox, Go): when a requirement says `libbase >= 1.7`, select 1.7 exactly — not the newest 1.8.
  - When to use: any SemVer ecosystem where you want higher-fidelity builds.
  - How: walk each dependency forward only as far as constraints require, producing versions closest to what the author actually developed and tested against; then run your tests.
- **Import checklist**: before taking a dependency, ask: does it have tests that pass? Who provides it (reputation)? What compatibility does it promise? What usage is supported? How popular is it, how long will you depend on it, how often does it break? Internally: how hard to build in-house, who will upgrade it, how hard will upgrades be?

## Key Concepts
- **Dependency management**: managing networks of libraries and packages your organization doesn't control, including their change over time.
- **Diamond dependency problem**: `liba` and `libb` both depend on `libbase`; if they require incompatible `libbase` versions, no consistent build of `libuser` exists.
- **Conflicting requirements**: the general form of the diamond problem — any node required in two incompatible versions via two paths in the network.
- **SemVer**: major.minor.patch versioning where major = breaking, minor = additive, patch = low-risk fix; consumed by SAT-solver-like version-satisfiability algorithms.
- **Dependency hell**: no assignment of versions satisfies all SemVer constraints in the network.
- **Shading/versioning**: language tricks (e.g., Java symbol renaming) to embed multiple versions of one dependency — partial fix at best; breaks when types cross library boundaries.
- **ABI vs. API compatibility**: binary-artifact compatibility (C++ standard library upholds it for ~a decade) vs. source-level compatibility (Go and Abseil promise only the latter).
- **third_party**: Google's monorepo directory for external code, requiring two OWNERS — a policy the authors admit fails when packages become load-bearing but orphaned.
- **Compatibility promise**: a provider's explicit statement of what changes to expect (SD-8 for C++, Go's source-compat promise, Abseil's "API changes ship with a refactoring tool", Boost's "no promise").

## Mental Models
- Use "prefer source control problems over dependency-management problems" when you can redefine "organization" more broadly: code you control inside one repo with visibility and CI is far cheaper to evolve than code you must negotiate with.
- Think of a SemVer version number as a human's lossy, unproven *estimate* of risk — then notice that SAT-solvers treat those estimates as absolute truth. That mismatch produces both overconstraint (false dependency hell) and overpromise (Hyrum's Law breakage that "patch-safe" changes cause anyway).
- Think of a dependency as a contract with rights and responsibilities on both sides — the provider owes clarity about what will change; the consumer owes staying within supported usage.
- Use the "infinite resources" thought experiment when evaluating tooling: with free compute, you'd just run every affected downstream test — which is Live at Head. Every cheaper scheme is an approximation of that.

## Anti-patterns
- **Importing for the demo, owning for decades**: adding a package to solve today's programming problem without asking who upgrades it; by the time a CVE forces the upgrade, the OWNERS have moved on and Hyrum's Law reliance has accreted.
- **Treating "breaking change" as a property of the change**: a change is breaking only relative to how consumers actually use it; no absolute classification exists without knowing downstream usage.
- **Depending on no-promise projects in long-lived code**: embedding a Boost-style "compatibility not prioritized" library into a decades-lifespan codebase.
- **"Throw it over the wall" open sourcing**: releasing a library without a plan and mandate for long-term support — forks diverge, reputation suffers, and external Hyrum's Law dependents constrain your internal evolution.
- **SemVer major bumps for unused APIs**: bumping major because `Bar` broke, blocking solvers for consumers who only use `Foo` — overconstraint from coarse granularity.

## Worked Example
**The gflags release.** Circa 2006 Google open sourced its C++ command-line flags library. It couldn't move the internal code (no large-scale-change ability yet), couldn't reincorporate external patches (legal separation of in-house vs. externally contributed code), and over time nobody's job was to maintain the external version — so it rotted and was eventually forked by outsiders. Worse: teams with portability needs quietly discovered the stable common API subset between internal and external forks and built on it. When library teams later tweaked observable-but-undocumented internals, those builds broke and an optimization worth thousands of CPUs fleet-wide was delayed — Hyrum's Law acting across forked APIs in separate organizations. Companion case: AppEngine's paying customers refused a Python 32→64-bit upgrade, freezing the C++ compiler/standard-library versions for the entire transitive dependency closure for almost three years. Lesson: external users of an API cost far more than internal ones, and outside dependents you can't see will exert Hyrum's Law inertia on your code.

## Key Takeaways
1. Prefer source control problems to dependency-management problems — pull code inside your organization's visibility and CI whenever the option exists.
2. Never import a dependency without answering the ownership questions: who upgrades it, how often, and at what cost. Adding it is nearly free; keeping it is not.
3. Treat SemVer as a risk estimate, not a guarantee. Expect both false dependency hell (overconstraint) and Hyrum's Law breakage from "safe" patch releases (overpromise), and expect human error at network scale.
4. When stuck on SemVer, use MVS: select the minimum satisfying versions — closest to what authors actually tested — and take the smallest possible step forward.
5. Trust tests and CI over version numbers: actual evidence that a set of versions works together beats any maintainer's self-attestation.
6. Providers: publish an explicit compatibility promise, and if you break an API, ship an automated migration tool (the Abseil rule).
7. Don't release code externally without a plan and mandate for long-term support; unmaintained releases cost reputation and invite external Hyrum's Law constraints on your internals.

## Connects To
- **Ch 1 (What Is Software Engineering?)**: Hyrum's Law and "programming vs. software engineering" (time) are the engine of every failure mode here.
- **Ch 12 (Unit Testing)**: the four varieties of change map onto risk-tiered testing strategies for dependency updates.
- **Ch 16 (Version Control and Branch Management)**: trunk-based development is the source-control half; Live at Head extends it to upstream dependencies.
- **Ch 22 (Large-Scale Changes)**: the ability to atomically migrate all users is what makes breaking changes cheap inside the monorepo — and its absence doomed gflags.
- **Ch 23 (Continuous Integration)**: CI against visible dependents is the evidence mechanism Live at Head presupposes.
- **SemVer (semver.org) and Go modules' MVS**: the industry standards this chapter critiques and refines.
