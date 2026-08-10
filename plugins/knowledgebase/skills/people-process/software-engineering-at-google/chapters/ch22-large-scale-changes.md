# Chapter 22: Large-Scale Changes

## Core Idea
As a codebase grows, the largest possible atomic change counterintuitively *shrinks* — so keeping a codebase malleable requires a social-plus-technical process (LSCs) that shards one logical change into thousands of small, independently tested, reviewed, and committed pieces.

## Frameworks Introduced
- **The LSC Process (four phases)**: Authorization → Change creation → Shard management → Cleanup.
  - When to use: any logically-related change too large to submit atomically — deprecations, compiler/language upgrades, antipattern cleanups, old-to-new system migrations.
  - How: (1) *Authorization* — author writes a brief proposal (reason, estimated impact, FAQ), gets domain review from API owners, and a small oversight committee approves and typically routes reviews to a single "global approver". (2) *Change creation* — generate edits with automated tooling wherever possible; regenerate cheaply as users backslide. (3) *Shard management* — a platform (Rosie at Google) splits the master change along project/ownership boundaries and drives each shard through an independent test-mail-review-submit pipeline. (4) *Cleanup* — define "done" and install a review-time check (Tricorder) that blocks new uses of the removed thing to prevent backsliding.
  - Why it works / failure mode: it centralizes cost with the team that has domain expertise and incentive to finish; fails when heterogeneity (per-project checks, formats, VCSs) or haunted graveyards block automation.
- **The TAP Train** (Test Automation Platform train): batch-testing strategy for LSC shards.
  - When to use: many independent, mostly-safe machine-generated changes competing for limited CI compute.
  - How: every 3 hours: (1) run 1,000 randomly sampled tests per change; (2) bundle all passers into one "train" uber-change; (3) run the union of all directly affected tests (can be every test at Google, 6+ hours); (4) rerun each nonflaky failure against each individual change to find the culprit; (5) emit a per-change safety report.
  - Why it works: LSCs rarely interact and are narrow, semantics-preserving refactorings, so most tests pass for most changes — batching amortizes the cost.
- **Cattle vs. Pets for commits**: treat LSC shards as nameless cattle that can be rolled back or rejected at any time and cheaply regenerated, unlike the handcrafted "pet" changes engineers raise for weeks.
- **The 500-edit rule of thumb**: if a change requires more than ~500 edits, it's more efficient to learn and run change-generation tooling than to edit by hand (experienced code janitors set the bar much lower).

## Key Concepts
- **Large-scale change (LSC)**: a set of logically related changes that cannot practically be submitted as a single atomic unit.
- **Haunted graveyard**: a system so ancient, obtuse, or complex that nobody dares change it — anathema to LSCs; the cure is thorough testing.
- **Rosie**: Google's platform that shards a master change and manages independent testing, mailing, reviewing, and committing of each shard.
- **Global approver**: one expert with repo-wide approval rights who reviews all shards of an LSC using pattern-based tooling, instead of burdening hundreds of local owners.
- **Kythe**: semantic indexing tool providing the codebase-wide "who calls this?" map that refactoring tools build on (with AST tools like ClangMR, Refaster).
- **Unfunded mandate**: dictating that every team migrate itself without funding it — diffuse benefits mean organic migrations rarely finish.
- **Backsliding**: reintroduction of the deprecated pattern while (or after) the LSC runs, via copy-paste and old habits; countered with review-time flagging.
- **Sublinear human effort**: the requirement that generating all edits takes roughly constant human time regardless of repository size.

## Mental Models
- Think of your largest committable atomic change as a *decreasing* function of codebase and headcount growth — plan for sharding, not for heroic weekend mega-commits.
- Use centralization when a migration's costs would otherwise be paid as first-time learning by every team: a few experts with a playbook internalize the externality and gain economies of scale.
- Think of thorough tests as the exorcism for haunted graveyards: with tests, arbitrary changes to ancient code become knowable-safe; without them, the code freezes and blocks all infrastructure progress.
- Design new systems with the migration path from the old system in mind — the LSC starts at design time, not after launch.

## Anti-patterns
- **The atomic mega-commit**: VCS limits, merge conflicts, testing scope, and review burden all scale against you; at Google scale it's not unwise, it's impossible.
- **Organic migration by decree**: announcing "everyone move to the new API" — engineers copy existing code as examples, so the old pattern self-perpetuates and the migration never completes.
- **Local-owner review for mechanical shards**: routing thousands of identical edits to individual project owners wastes reviewer capital; owners end up rubber-stamping anyway — use a global approver.
- **Per-project special checks applied to LSCs**: heterogeneous presubmit policies add friction that LSC authors can't be expected to learn; standardize or waive them for LSC shards.
- **Letting flaky tests gate LSC throughput**: a machine-generated semantics-preserving change is more trustworthy than a recently flaky test; Google ignores recently-flaky tests for automated submission.

## Worked Example
**scoped_ptr → std::unique_ptr.** Google's C++98-era smart pointer had 500,000+ references across millions of files when C++11's strictly-better `std::unique_ptr` arrived — the largest LSC attempted to that point. Over several months, engineers used the migration infrastructure to rewrite references while gradually adapting `scoped_ptr`'s behavior toward `std::unique_ptr`; at peak they generated, tested, and committed 700+ independent changes touching 15,000+ files per day (today 10x that). The long tail was pure Hyrum's Law: nuanced behavior dependencies, races with concurrent edits, and generated code invisible to tooling, all fixed manually as tests surfaced them. Because `scoped_ptr` appeared in widely-used API signatures, small independent changes were hard — the endgame was to make `scoped_ptr` a *type alias* of `std::unique_ptr`, then do textual substitution, then delete the alias. Companion story: "Operation RoseHub" (2017), where 50+ Googlers ran a human-sharded LSC sending 2,600+ patches to open source GitHub projects to fix the Mad Gadget Apache Commons vulnerability.

## Key Takeaways
1. Build the LSC habit: the process makes formerly "final" decisions (names, locations, APIs) revisable, which changes what you can afford at design time.
2. Centralize migrations with the infrastructure team that owns the new system — never issue unfunded mandates to consumer teams.
3. Invest in change-generation tooling whose human cost is sublinear in repo size; past ~500 edits, tooling beats hands.
4. Shard by ownership boundaries and make every shard independently committable, tested against the transitive closure of affected tests.
5. Use a single global approver with pattern-based review tooling for mechanical changes; send shards to local owners only when their *context* is needed.
6. Run automated formatters as a separate pass so machine-generated changes read like human ones — LSCs never become the status quo without this.
7. Prevent backsliding: pair every removal with a static check that flags new uses of the deprecated thing at review time.
8. Prefer statically typed languages and features like type aliasing/forwarding functions when you care about decades-long maintainability — they make incremental migration possible.

## Connects To
- **Ch 8 (Style Guides and Rules)**: consistency and automated formatting are preconditions for machine-generated changes fitting in.
- **Ch 9 (Code Review)**: OWNERS files, reviewer discovery, and the global-approver variant of the review contract.
- **Ch 11 (Testing Overview)**: flaky/brittle tests are the main throughput tax on LSCs; testing culture is what exorcises haunted graveyards.
- **Ch 15 (Deprecation)**: LSCs are the execution engine for deprecations; cleanup and anti-backsliding close the loop.
- **Ch 16 (Version Control)**: the monorepo's visibility makes codebase-wide analysis and atomic-ish migration feasible.
- **Ch 21 (Dependency Management)**: the ability to migrate all callers is what lets an organization Live at Head and make breaking changes cheaply.
- **Refactoring (Fowler)**: traditional refactoring models assume atomic, human-scale changes — LSCs are what refactoring becomes when that assumption breaks.
