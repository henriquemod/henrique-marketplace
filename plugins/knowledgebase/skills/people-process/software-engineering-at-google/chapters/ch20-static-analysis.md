# Chapter 20: Static Analysis

## Core Idea
Static analysis finds bugs and codifies best practices before code ever runs, but it only works at scale when it is scalable, usable, and trusted — which means obsessing over developer happiness (low effective false positives), wiring analysis into the core workflow (code review above all), and letting every engineer contribute checks.

## Frameworks Introduced
- **The three key lessons of static analysis**: Focus on developer happiness; Make static analysis part of the core developer workflow; Empower users to contribute.
  - When to use: designing, deploying, or rescuing any static analysis program.
  - How: measure tool performance and deploy only low-false-positive analyzers; build real-time feedback channels from users to analyzer authors ("Not useful" buttons, tracked rates, disabling unresponsive analyzers); integrate at code review, where authors are in a change mindset, analyses have minutes to run while authors are blocked on reviewers, and reviewer peer pressure drives fixes; provide simple APIs (e.g., Refaster's before/after snippets) so domain experts and bug-bitten developers — not just analysis experts — write checks.
  - Why it works / failure mode: user trust is the currency; Tricorder emerged from several *failed* integration attempts that lacked the relentless focus on delivering only valuable results. Failure mode: high false-positive tools get ignored wholesale.
- **Effective false positives**: an issue is an effective false positive if the developer took no positive action after seeing it — regardless of technical correctness.
  - When to use: as the metric for analyzer quality instead of academic false-negative/false-positive rates.
  - How: a technically wrong report the developer happily fixes anyway (e.g., `contains` → `containsKey` on a hash table, clearer either way) is *not* an effective false positive; a technically correct report the developer doesn't understand or considers unimportant *is*. Confusing messages count as false positives because perception is what matters.
  - Why it works / failure mode: research optimizes false negatives; practitioners abandon tools over perceived noise — who wades through hundreds of false reports for a few true ones?
- **The four Tricorder check criteria**: Be understandable; Be actionable and easy to fix; Produce <10% effective false positives; Have potential for significant impact on code quality.
  - When to use: as the acceptance bar for any new check in a shared analysis platform.
- **The three compiler-check criteria**: actionable and easy to fix (ideally with a mechanical suggested fix); zero effective false positives (never stop the build for correct code); correctness issues only — never style or best practices.
  - When to use: deciding whether an analysis is strict enough to graduate from review-time warning to build-breaking compiler error.
  - How: first clean up every existing instance codebase-wide (MapReduce the compilers over the corpus, auto-apply fixes, commit the cleanup), then enable the check as an error so no new instance can ever be committed.

## Key Concepts
- **Static analysis**: analyzing source code (not a running program) for bugs, antipatterns, deprecated APIs, and style issues diagnosable without execution.
- **Tricorder**: Google's microservices-based static analysis platform integrated with Critique — 100+ analyzers across 30+ languages, >50,000 changes analyzed daily, overall effective false-positive rate just under 5%.
- **Analyzer / check**: an analysis service, and an individual rule within one; seven analyzers are themselves plug-in systems hosting hundreds of contributed checks.
- **Error Prone / clang-tidy**: compiler-extending tools that flag AST antipatterns in Java and C++ respectively.
- **Suggested fix**: a machine-applyable patch attached to a finding — applied ~3,000 times/day from Critique; anything fixable automatically should be fixed automatically.
- **Presubmit check**: an analysis that blocks committing a change — built-in checks (no "DO NOT SUBMIT" messages, tests accompany code), team-specified test suites, formatting, or zero-Tricorder-issue requirements; custom team presubmits may be skipped for LSCs via "CLEANUP=".
- **Shardable and incremental analysis**: analyzing only files/lines affected by a pending change, which both scales to billions of lines and gives developers maximal context.
- **Intraprocedural analysis**: nearly all Google analyzers reason within a single function; interprocedural analysis is feasible but needs summary-storage infrastructure.
- **Project-level customization**: optional analyzers enabled per project (e.g., Proto Best Practices for teams with stored serialized data) — never per user.

## Mental Models
- Think of a warning's cost-benefit from the developer's chair: fixing a dead-code warning can *introduce* a bug (suddenly-running untested code), so focus on newly introduced warnings and touch old code only for high-severity issues.
- Treat code review as the sweet spot for analysis results: right mindset, available time, peer pressure, full change context — and authors must convince a human reviewer to ignore a finding.
- Use "break the build or stay silent": developers ignore compiler warnings, so every compiler check is either an error or not shown at all (Go goes furthest — unused variables are errors).
- Think of the diagnostic message as the product: an analyzer teaching "what's wrong, why, and how to fix it" at the exact relevant moment is developer education at scale.

## Anti-patterns
- **User-level customization and suppression settings**: they hide infrastructure bugs and mute feedback — Critique's early per-user confidence sliders concealed a C++ linter mangling Objective-C files and a useless HTML linter; removing customization surfaced and fixed the real problems, and keeps teammates from fixing what a colleague reintroduces.
- **Compiler warnings that don't break the build**: repeatedly proven to be ignored; make it an error or drop it.
- **Optimizing for false negatives over false positives**: the academic default; in practice perceived noise destroys the trust the whole system runs on.
- **Flagging pre-existing issues in stable code by default**: unclear benefit, real risk, no context — reserve backlog sweeps for security and significant bugs.
- **Relying on IDE integration as the primary channel**: needs <100 ms–1 s latency, consistent behavior across many editors, and partial-code accuracy (dead-code analysis misfires on functions awaiting call sites); it's a nice supplement, not the backbone.

## Worked Example
The Guava printf check shows the feedback loop working end to end. Error Prone rolled out a check flagging too many arguments passed to a Guava printf-like function that accepts *only* `%s` specifiers. Weekly "Not useful" bug reports insisted the analysis was wrong — users had counted their `%d`/`%f` specifiers against their arguments and found them matching, not realizing non-`%s` specifiers weren't supported at all. The fix wasn't in the analyzer logic but in the message: once the diagnostic stated directly that the function accepts only `%s`, the bug-report influx stopped. Complementing this, the long-hash example shows the payoff of compiler graduation: `31 * result + (int)(f ^ (f >>> 32))` compiles fine when `f` is an `int`, but the shift is a no-op and `f` XORs itself away; Google fixed 31 occurrences codebase-wide, then enabled the check as a compiler error so the bug can never return.

## Key Takeaways
1. Optimize for developer happiness: track effective false positives (aim under 10% per check, ~5% platform-wide), build "Not useful"-style feedback channels, and disable analyzers whose authors won't fix their noise.
2. Put analysis results in code review first; add presubmit gates for what must not land, compiler errors for mechanical zero-false-positive correctness checks, and IDE/browsing surfaces where appropriate.
3. Attach automatic fixes wherever possible — style and formatting should never consume human reviewer time.
4. Open the platform: domain experts and developers who just got burned by a bug are your analyzer authors; simple APIs (Refaster-style before/after snippets) make contribution cheap.
5. Customize per project, never per user, so a team shares one consistent view of what's flagged.
6. To enable a build-breaking check, clean up every existing instance first (parallel compilation plus auto-fixes), then flip it on — evolution of the compiler must never break innocent existing projects.
7. Show only new warnings on changed code by default, but support whole-codebase views for security sweeps and cleanup planning.

## Connects To
- **Ch 19 (Critique)**: Tricorder findings render as gray comment chips in Critique; "Please fix" and suggested-fix application live in the review UI.
- **Ch 22 (Large-Scale Changes)**: static analysis prevents backsliding during API migrations, and MapReduce-style compiler runs generate the cleanup changes that precede new checks.
- **Ch 23 (CI)**: presubmits and build-breaking checks are enforced by the CI pipeline.
- **Ch 9 (Code Review)**: analyzers scale the reviewer by automating the mechanical findings, freeing humans for design-level feedback.
- **Shift-left**: static analysis is the canonical shift-left move — catching issues at edit/review time instead of production.
