# Chapter 18: Build Systems and Build Philosophy

## Core Idea
A build system must be both fast and correct, and the way to get both is counterintuitive: take power *away* from engineers — replace arbitrary task scripts with a declarative, artifact-based system that knows exactly what every step does, so it can parallelize, cache, and distribute builds while guaranteeing reproducibility.

## Frameworks Introduced
- **Artifact-based build systems (Blaze/Bazel model)**: buildfiles are declarative manifests of artifacts, dependencies, and limited options — the engineer specifies *what* to build; the system owns *how*.
  - When to use: essentially every new project ("almost every new project benefits from incorporating an artifact-based build system like Bazel right from the start"); mandatory once task-based builds show speed or correctness problems.
  - How: (1) define targets (e.g., `java_binary`, `java_library`) with `name`, `srcs`, `deps`; (2) let the system parse all BUILD files into a dependency graph, compute transitive deps, and schedule; (3) treat tools and toolchains as declared dependencies so builds bootstrap on any machine; (4) sandbox every action (LXC-style) so it sees only declared inputs and its undeclared outputs are discarded; (5) pin external deps by cryptographic hash in a workspace manifest.
  - Why it works / failure mode: because the system knows each step is "just the Java compiler," it can safely parallelize and reuse outputs — the build is a pure function from sources+tools to binaries. Failure mode of the alternative: task-based systems must run single-threaded and rebuild everything, since arbitrary scripts could conflict or be nondeterministic.
- **The functional-programming view of builds**: a build is a mathematical function mapping inputs (sources, tools) to outputs (binaries); like Haskell vs. imperative code, declaring the computation lets the system trivially parallelize and guarantee correctness.
  - When to use: as the reasoning tool for any build design decision — anything that breaks input/output purity (timestamps, network fetches, shared state) breaks caching and distribution.
- **Distributed builds: remote caching then remote execution**: the scaling ladder for build infrastructure.
  - When to use: remote caching when many engineers rebuild the same low-level artifacts; remote execution when no single machine can build in reasonable time (Google binaries depend on tens of thousands of targets).
  - How: cache artifacts keyed on target + hash of inputs in shared storage; verify downloads are faster than local builds (measure network latency). For execution: a build master decomposes requests into actions, schedules them over a worker pool, and workers exchange intermediate artifacts through the cache. Requires self-describing environments, self-contained steps, and deterministic outputs — "nigh-impossible" on a task-based system.
- **Fine-grained modules and the 1:1:1 rule**: one directory = one package = one target = one BUILD file (naming from Pants).
  - When to use: structuring any artifact-based codebase; granularity choice trades maintainability against parallelism/caching.
  - How: favor much smaller targets than task-based habits suggest (a typical Google binary depends on tens of thousands); mitigate BUILD-file toil with automated dependency-management tooling; smaller targets also let CI run only the tests a change could affect.
- **The One-Version Rule (for third-party deps)**: exactly one version of every external library in the repository.
  - When to use: any codebase with more than one engineer.
  - How: pin versions manually in a global workspace manifest (never "1.+" ranges); prevents the diamond dependency problem — if A depends on B and lib-v1, and B later adopts lib-v2, A implicitly depends on both and breaks.

## Key Concepts
- **Fast and Correct**: the two properties a build system optimizes — a single command returns a binary in seconds, and the same inputs give the same result on every machine.
- **Task-based build system**: fundamental unit is a user-written script (Ant, Maven, Gradle, Grunt, Rake); powerful but opaque to the system.
- **Target**: a buildable unit in Bazel corresponding to one artifact, with name, srcs, and deps.
- **Action**: the lowest-level composable unit — declares inputs and outputs, runs one executable; Bazel schedules and caches actions.
- **Toolchain**: a platform-specific bundle of tools and properties, letting targets depend on toolchain *types* for cross-platform builds.
- **Workspace**: a source hierarchy rooted at a WORKSPACE file, including the manifest of hash-pinned external dependencies.
- **Visibility**: the inverse of a dependency — a target controls which other targets may depend on it (public, private, or an explicit allowlist); minimize it like language-level access control.
- **Strict transitive dependency mode**: Blaze fails if a target references a symbol it doesn't directly depend on — otherwise dependencies become part of a target's public contract and can never be removed.
- **Remote caching / remote execution**: sharing built artifacts (ObjFS at Google — Bigtable backend plus the objfsd FUSE daemon serving outputs on demand) vs. spreading the build work itself across workers (Forge: Distributor → Scheduler → Executor pool).
- **Vendoring**: checking third-party dependencies into your own source tree (Google's `third_party` directory), converting external deps into internal ones.

## Mental Models
- Think of a target's dependency list as its public contract: anything usable transitively without declaration can never be safely removed by its owner.
- Use "internal deps have no version" as a simplifier: internal targets are always built from source at the same commit; only external artifacts carry versions — and versions are the source of most pain.
- Think of restricting engineer power as a productivity feature: Googlers *love* the build system (83% satisfaction) precisely because it works on its own — trust means never running `clean`.
- Treat automatic "latest version" dependency ranges as ceding control of your build's stability to strangers on the internet.

## Anti-patterns
- **Shell scripts as a build system**: degrades into rebuild-everything slowness, machine-specific breakage, unreproducible releases, and a nightly build that fails for a new trivial reason every morning.
- **Arbitrary user-defined tasks**: the system can't parallelize (unknown shared resources), can't do reliable incremental builds (can't know when a task must rerun — engineers end up running `clean` habitually), and scripts hide classic bugs: undeclared output-location coupling, removed transitive deps breaking strangers, machine assumptions, nondeterminism, race conditions.
- **Automatic dependency version management** ("1.+"): a build that worked yesterday breaks today with no discoverable cause and no rollback path; manual versions live in source control and are diffable and revertible.
- **Automatically downloading transitive external dependencies** (Maven/Gradle default): silently violates One-Version and creates diamond conflicts; instead generate and pin a global list of all transitive deps.
- **Publishing internal code as versioned artifacts to speed builds**: fragments the consistent source view and complicates debugging — use remote caching instead, which gives the same speed with source-level consistency.
- **Trusting third-party repositories for availability/security**: mirror dependencies onto servers you control and pin hashes; a compromised artifact server means arbitrary code in your build.

## Worked Example
The chapter walks a hobby project's decay without a real build system: `javac *.java` works until code spans directories, languages, and third-party JARs dumped in a lib folder. Shell scripts rescue it briefly, then each scaling step fails in turn — scripts get as complex as the product; rebuilding everything every time is slow but detecting staleness is too error-prone to script; a release requires archaeologies of jar flags; a disk crash reveals no one knows which library versions or environment variables the build needed; each new hire costs hours of "works on my machine" debugging; the nightly cron build fails daily for machine-difference reasons; builds crawl while a vacationing coworker's desktop sits idle. Each pain is a scale problem a modern build system already solves — culminating in the contrast where `bazel build :MyBinary` run twice exits in under a second the second time, and a change to one source file rebuilds only the minimal affected chain.

## Key Takeaways
1. Invest in the build system: developers touch it dozens of times a day and it is often the rate-limiting step on productivity.
2. Restrict power to gain speed and trust: declarative artifact manifests beat Turing-complete build scripts; the system must know what every step does.
3. Go fine-grained: small targets unlock parallelism, incremental builds, distributed execution, and affected-tests-only CI; automate BUILD-file maintenance to offset the toil.
4. Version every external dependency explicitly and manually, under source control, ideally hash-pinned and mirrored — and keep to One Version per library.
5. Enforce strict (direct) dependencies so engineers can delete unused deps without fear; retrofitting this at Google took years, so start strict.
6. Reproducibility is the keystone: it's what makes remote caching sound, remote execution possible, and old commits buildable with their historical dependencies.
7. Artifact-based systems scale down too — Bazel benefits small projects; migrating a large task-based build later is expensive, so start right.

## Connects To
- **Ch 16 (Version Control)**: One-Version here is the build-level enforcement of Ch 16's policy; reproducible builds plus cloud caching remove the need for full local checkouts.
- **Ch 19 (Critique)**: automated build-and-test on every change out for review depends on fast, correct builds.
- **Ch 21 (Dependency Management)**: diamond dependencies and versioning trade-offs get full treatment there.
- **Ch 22 (Large-Scale Changes)**: testing a change across millions of targets is only feasible with distributed, cached builds.
- **Ch 23 (CI)**: keeping trunk green at Google-scale rides entirely on this infrastructure.
- **Functional programming**: the build-as-pure-function analogy (Haskell/ML) is the theoretical backbone of hermeticity and caching.
