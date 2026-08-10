# Chapter 16: Version Control and Branch Management

## Core Idea
Version control is the engineer's primary tool for managing the interplay between source code and time, but the technology matters far less than the policy on top of it: a single Source of Truth, trunk-based development, and the One-Version Rule remove choice — and removing choice is what lets an organization scale.

## Frameworks Introduced
- **The One-Version Rule**: "Developers must never have a choice of 'What version of this component should I depend upon?'"
  - When to use: any organization-wide decision about repositories, branches, forks, or third-party package intake.
  - How: (1) declare one branch in one repository the Source of Truth; (2) allow only a single checked-in version of each third-party package in steady state; (3) forbid forks of internal code unless renamed/repackaged so original and fork can safely coexist in one binary; (4) during unavoidable migrations, keep two versions only transiently and block *new* dependencies on the old one.
  - Why it works / failure mode: it collapses the "time" dimension of software complexity — no diamond dependencies, no merge-strategy meetings, one revision per release. Failure mode: unrenamed forks partition the codebase into incompatible flavors where adding one dependency edge can break the build or cause runtime linkage bugs.
- **Trunk-Based Development**: one repository, no long-lived dev branches; everyone syncs to trunk and commits small increments.
  - When to use: as the default branch-management policy; DORA research shows it predicts high-performing organizations.
  - How: rely heavily on tests and CI to keep the build green; disable incomplete features at runtime (flags) instead of hiding them on branches; make merges small and done by the change author; treat every long-lived branch request as rare and expensive (fewer than ~10 of Google's ~1,000 monorepo teams have one).
  - Why it works / failure mode: small merges by authors are cheap; big batched merges make regressions hard to triage. Failure mode: teams see "big merge broke stability," conclude "merges are risky," and slow merges down instead of fixing testing — spawning a Merge Coordinator role and weekly merge-strategy meetings, pure overhead that scales superlinearly.
- **Source of Truth**: one specific branch in one specific repository is where things are "done."
  - When to use: always — especially with DVCS (Git), where centrality is policy, not technology.
  - How: declare the primary repo+branch explicitly; ensure no engineer ever faces uncertainty about where a change gets pushed; Sources of Truth may be hierarchical across organizations (RedHat's kernel tree vs. Linus's) as long as each engineer's push target is unambiguous.
- **VCS as extended filesystem**: `VCS(filename, time, branch) => file contents` — a filesystem maps name to contents; a VCS adds time and branch as explicit inputs.
  - When to use: explaining why VCS matters to skeptics, and why choosing a VCS is like choosing a filesystem format — the content and usage policy matter more than the tool.

## Key Concepts
- **Repository**: the managed set of files plus VCS metadata (revisions, sync points, history).
- **Centralized VCS**: single central repo (Subversion, Perforce, Piper); source of truth is baked into the design.
- **Distributed VCS (DVCS)**: any clone is a full repository (Git, Mercurial); centrality is purely a policy choice.
- **Dev branch**: a branch expected to merge back to trunk; used as a stability crutch, it is inherently misguided — tests and CI solve instability better.
- **Release branch**: a branch capturing the exact code of a release, expected to be *abandoned*, never remerged; benign with minimal cherry-picks, and unnecessary once you achieve continuous deployment.
- **Cherry-pick**: a minimal, targeted merge of a single fix from trunk to a release branch.
- **Work-in-progress as a branch**: every uncommitted local change is conceptually a branch — branch policy discussions must account for pending work.
- **Piper**: Google's in-house centralized VCS running as a distributed microservice — 80+ TB, ~50,000 engineers, 60,000–70,000 commits per workday, monorepo with OWNERS files for granular approval rights.
- **Virtual monorepo (VMR)**: federated fine-grained repositories stitched together with an agreed commit ordering and dependency graph, approximating monorepo behavior (Git submodules, Bazel external deps).
- **Build horizon**: Google's cap on version skew — every production job must be rebuilt and redeployed at most every six months.

## Mental Models
- Think of version numbers as timestamps: allowing version skew adds a time dimension to your dependency graph, and dependency across time is far more costly than time-invariant code.
- Use "narrowing to a single source of truth" as shift-left: deciding what's in the release at commit time, not at merge-meeting time.
- Think of an unrenamed fork as a coloring problem: it partitions the codebase into flavors that can never link together, so every new dependency edge risks crossing partitions.
- When choosing monorepo vs. manyrepo, treat it like one big filesystem vs. ten small ones: the storage layout is debatable; what's non-negotiable is One Version.

## Anti-patterns
- **Long-lived dev branches for stability**: the same commits merge eventually; batching them makes failures harder to isolate and creates unscalable merge-coordination overhead.
- **Forking shared infrastructure in place**: without renaming, any project depending on both flavors gets build failures or subtle runtime bugs; shading works for functions but never for vocabulary types.
- **No declared Source of Truth in DVCS**: recreates "Presentation v5 - final - redlines - Josh's version v2"; someone ends up hand-keeping a feature list, reinventing centralization badly.
- **Treating shading/linker-hiding as a solution**: it's lost labor spent working around technical debt, not producing anything.
- **Skipping version control for "real" projects**: management that sees the job as "software development" (write code) rather than "software engineering" (keep code working over time) undervalues the project-wide undo and audit trail.

## Worked Example
The Abseil fork scenario: a team hits a bug in shared infrastructure (Abseil/Guava-class code). Instead of fixing it in place, they fork it inside the monorepo — same library name, same symbols — and tell nearby teams "we have an improved version over here." Other teams build on the fork. Now any target whose transitive dependencies include *both* flavors fails at build time at best, or links two mismatched versions and produces baffling runtime bugs at worst. The fork has partitioned the codebase; "adding a dependency" now theoretically requires running all tests in the codebase to verify no partition was crossed. The monorepo satisfied the *letter* of Single Source of Truth, but violating One Version reintroduced all the chaos anyway — proving the rule is about versions of components, not just repository count.

## Key Takeaways
1. Use version control for anything bigger than a one-developer toy that will never be updated — the reflection ritual of committing has value on its own.
2. Enforce the One-Version Rule: no choice in where to commit or which version of an existing component to depend on. It annoys individuals but massively simplifies the organization.
3. Default to trunk-based development with small, frequent commits; use tests, CI, and runtime feature flags — not branches — to keep trunk stable.
4. Release branches are fine (cherry-picks minimal, never remerge); dev branches should be rare, short-lived, and understood as expensive.
5. If a team asks for a long-lived branch, look for the real requirement — usually "compatibility over time" (data at rest, API skew) — and cap it deliberately (e.g., a build horizon).
6. Monorepo is not the point; you can get monorepo semantics from fine-grained repos with unpinned "at head" interrepository dependencies and a consistent virtual trunk.
7. When picking a VCS, default to Git ("there's value in doing what everyone else does") and put your energy into policy, not tooling debates.

## Connects To
- **Ch 11 (Testing Overview)**: consistent unit testing is what makes trunk-based development safe — tests replace dev branches as the stability mechanism.
- **Ch 18 (Build Systems)**: distributed, reproducible builds remove the last need for full local checkouts, favoring cloud-centered VCS.
- **Ch 21 (Dependency Management)**: One Version inside your repo is the mirror of the diamond-dependency problem across organizations.
- **Ch 22 (Large-Scale Changes)**: LSCs are only tractable when there's one trunk to refactor, not an unbounded set of hidden branches.
- **DORA/Accelerate**: independent research confirming trunk-based development predicts high-performing organizations.
- **Hyrum's Law**: Google's own dependence on Piper's monotonic commit numbers shows how VCS interfaces accrete hidden dependents.
