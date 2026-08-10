# Chapter 8: Style Guides and Rules

## Core Idea
Style guides are the codified laws of a codebase, and the right question is never "what rules should we have?" but "what goal are the rules advancing?" — at Google, that goal is a codebase resilient to scale and time, with enforcement automated wherever possible.

## Frameworks Introduced
- **Rules vs. Guidance**: rules are mandatory laws (violable only via approved waiver); guidance is strong recommendation ("shoulds") with room for variance.
  - When to use: when deciding how strongly to encode any convention.
  - How: make something a rule only if it earns universal enforcement; capture collected wisdom (common mistakes, unfamiliar features) as guidance — primers, tips series, courses, references.
- **The Five Guiding Principles for rules**: rules must (1) pull their weight, (2) optimize for the reader, (3) be consistent, (4) avoid error-prone and surprising constructs, (5) concede to practicalities when necessary.
  - When to use: when writing, evaluating, or challenging any style rule.
  - How: exclude self-evident rules (no goto ban — nobody uses it anyway); prefer "simple to read" over "simple to write" and require in-place evidence of intent (override annotations, unique_ptr + std::move at call sites); pick one answer for trivia to end debate; ban power features most engineers will misuse; allow exceptions for performance, interoperability, and generated code.
  - Why it works / failure mode: each rule taxes every engineer's memory and the maintainers' upkeep, so principles keep the set small and purposeful; failure mode is a lawyerly, ever-growing rulebook nobody can hold in their head.
- **Three categories of style-guide rules**: rules that avoid dangers, rules that enforce best practices, rules that ensure consistency.
  - When to use: to classify why a rule exists and how strictly it must bind.
  - How: dangers = technical musts/must-nots on hard-to-use-correctly features; best practices = comments, file structure, naming, formatting; consistency = arbitrary-but-decided trivia (indentation, import order) where *having* one answer matters more than which answer.
- **Solution-based rule-change process with style arbiters**: rules change through evidence, not preference.
  - When to use: whenever conditions shift — new language versions, rules being circumvented, enforcement tooling decaying.
  - How: proposals must name a problem proven with patterns in existing code (not hypotheticals); community discussion on language mailing lists filters them; final calls go to style arbiters (long-time language experts) who decide by trade-off consensus, not votes — the C++ arbiter group happily has four members because nothing is decided "because I think so."
  - Why it works / failure mode: documenting every rule's pros/cons makes it visible when the underlying factors change; without recorded reasoning, rules fossilize.
- **Automated enforcement hierarchy**: prefer tooling (formatters, error checkers, presubmits) over human verification; reserve humans for judgment-required and social rules.
  - When to use: any enforceable technical rule (~90% of the C++ guide is automatable).
  - How: presubmit checks reject code that differs from formatter output; static analyzers (clang-tidy, Error Prone) surface violations with suggested fixes in review; leave "avoid complicated template metaprogramming" and "keep changes small" to human judgment — never autoreject on an arbitrary line limit.

## Key Concepts
- **Style guide**: the definitive, canonical set of conventions governing code in a language — far more than formatting.
- **Rules pull their weight**: every rule costs learning and maintenance; self-evident rules don't earn their keep.
- **Optimize for the reader**: code is read far more than written; tedious-to-type beats hard-to-read.
- **Local reasoning**: understanding a call site without reading other code — enabled by explicit in-place evidence like `std::move` on a `unique_ptr`.
- **Expert chunking**: consistency lets experts perceive code in meaningful chunks (like chess masters seeing configurations, not pieces).
- **Hierarchy of consistency**: file norms > team > project > codebase; and long-lived code should also match external community standards.
- **Waiver**: an arbiter-granted, need-based exemption from a rule; codebase integrity outranks project-level consistency.
- **Style arbiters**: the designated owners/deciders for each language's guide, ruling by trade-off consensus.
- **Bikeshedding (Parkinson's law of triviality)**: endless debate on trivia like spaces-vs-tabs — killed by simply choosing.
- **Presubmit check**: automated gate that blocks submission unless the code matches formatter/analyzer expectations.

## Mental Models
- Think of the style guide like Google's office infrastructure: local personality is fine, but badges, WiFi, and conference rooms work identically everywhere — a visitor is productive on day one.
- Ask "why does something go into the style guide?" not "what goes in?" — rules exist to advance a named organizational goal.
- Treat "too many rules" as a function of what engineers must *remember*, not the raw count: once clang-format applies formatting rules automatically, their cost drops to near zero.
- Think of new-language-feature restrictions as temporary safety fences: restrict first, watch waiver requests to learn real usage patterns, then loosen the rule once good practice generalizes (the std::unique_ptr path).
- "Consistency is vital; adaptation is key" — a foolish consistency (Emerson's hobgoblin) loses to performance, interop, and platform practicalities.

## Anti-patterns
- **Lawyerly rule interpretation**: "not explicitly outlawed" does not mean legal; enumerating every self-evident prohibition bloats the guide.
- **Optimizing for the writer**: conciseness conveniences (Python conditional expressions, reflection via getattr/hasattr) obfuscate intent, hide security-relevant data flows, and defeat search.
- **Perfect-consistency worship at scale**: Google's C++ guide dropped its "never change rules that make old code inconsistent" promise — retrofitting two billion lines costs more than the value.
- **Fighting external conventions long-term**: Google's two-space Python indents and CamelCase Python names caused constant friction with the outside world and were eventually reversed.
- **Solving social rules with tooling**: auto-rejecting changes over a line-count limit fails because "small change" is judgment-laden (a one-line change across hundreds of files can be easier to review than 20 tricky lines).
- **Relying on human memory for enforcement**: people forget, new hires don't know, rules change — humans also inject biased, inconsistent interpretation that tools don't.

## Worked Example
gofmt. From Go's 2009 open-source release, the team shipped a standard formatter with zero configuration knobs, knowing a format could never be retrofitted later. Motivations: stop code-review time being burned on formatting arguments, and — deeper — make machine-edited code indistinguishable from human-edited code so tools could rewrite Go safely. Payoff: before Go 1.0, the gofix tool auto-migrated pre-1.0 code, and thanks to gofmt its diffs contained only the meaningful API/language changes, easy to review and learn from. Users complained at first; now gofmt is cited as a reason people like Go, every editor emulates it, and thousands of packages read/write Go code portably. The retrofit contrast: bringing buildifier to Google's 200,000 existing BUILD files took one engineer six weeks of owner-wrangling (while 1,000+ new BUILD files landed weekly) — proof that day-one standardization is vastly cheaper than retrofitting.

## Key Takeaways
1. Derive rules from an explicit goal (for Google: resilience to scale and time); reject rules that can't be traced to it.
2. Don't write rules for things people already do right — every rule taxes memory and maintenance, so make each one pull its weight.
3. Optimize for readers: require visible evidence of intent at the point of use, and value "simple to read" over "simple to write."
4. For trivia, the value is *that* you decided, not *what* you decided — pick an answer and exit the bikeshed.
5. Match external community conventions for anything long-lived; internal-only consistency erodes as code meets the outside world.
6. Record the pros/cons behind every rule so you can recognize when changed conditions warrant changing the rule — and require change proposals to cite problems proven in existing code.
7. Automate enforcement (formatters + presubmits + analyzers with suggested fixes); low compliance cost is what makes engineers happily follow rules. Ship the formatter on day one — retrofitting is brutal.

## Connects To
- **Ch 3 (Knowledge Sharing)**: the readability process is the social mechanism that teaches these rules across project boundaries.
- **Ch 9 (Code Review)**: automated formatting and checks remove style nits from review, freeing reviewers for substance.
- **Ch 20 (Static Analysis)**: clang-tidy and Error Prone are the enforcement machinery detailed there.
- **Ch 22 (Large-Scale Changes)**: LSC tooling is what lets old code be migrated to new rules — and what accelerated the buildifier retrofit.
- **Parkinson's law of triviality / Chesterton-style recorded reasoning**: documented trade-offs are what make rules safely changeable later.
