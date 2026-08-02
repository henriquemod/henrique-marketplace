# Chapter 11: Applying Analysis Patterns

## Core Idea
Analysis patterns — documented conceptual models from prior projects (notably Fowler's *Analysis Patterns*) — let you skip expensive trial and error by starting from a model that is already expressive, implementable, and aware of subtleties. They are starting points to refactor from, never out-of-the-box solutions.

## Frameworks Introduced
- **ANALYSIS PATTERNS**: "Groups of concepts that represent a common construction in business modeling. It may be relevant to only one domain or it may span many domains" (Fowler 1997). Conceptual, not technological — but the best ones carry implementation discussion and long-term maintenance consequences.
  - When to use: you face a challenging domain and recognize a familiar sort of responsibility or web of relationships (accounts, inventory, observations, contracts); or a mechanistic-looking part of the system (a batch script, an integration layer) hides implicit domain logic.
  - How: (1) Read the relevant pattern including its implementation discussion, not just the diagram. (2) Rough out a version of your model incorporating its elements. (3) Take it to the domain expert and let their reactions reshape it — expect to drop parts that don't fit. (4) Refactor code toward the result; keep iterating as hands-on work refines the model. (5) Keep pattern terminology intact wherever the underlying concept survives.
  - Why it works / failure mode: it imports crunched knowledge — model insights plus anticipated downstream consequences — from projects that already paid the tuition. It fails when treated as a spec to comply with (forcing Transaction where the domain has no atomic transfer) or when discussed as pure "analysis" divorced from design, reopening the deadly analysis/design divide that is antithetical to MODEL-DRIVEN DESIGN.
- **Account / Entry model** (Fowler, "Inventory and Accounting"): an Account holds things of value; every change is an inserted Entry (negative Entries remove value); Entries are never removed, so full history is retained; balance is the combined effect of all Entries.
  - When to use: it isn't enough to track an amount — you must account for and control each change to it.
  - How: model Account as an interface encapsulating whether the balance is computed on demand or cached; add value only by inserting Entries; subclass Entry only where responsibilities genuinely differ (e.g., Payment vs. Accrual), not by superficial category.
- **Transaction (double-entry) model**: money is conserved — it never appears or disappears, only moves between Accounts; every credit has a matching debit, created atomically.
  - When to use: a closed system that includes all sources and sinks and needs bookkeeping rigor.
  - How: a Transaction ties a balancing pair of Entries in *different* Accounts, created all at once. If your domain's postings are independent in timing (accrual now, payment weeks later) or balance within one Account, this pattern does not fit — drop it rather than distort it.
- **Posting Rule**: an explicit object that establishes a dependency between Accounts — triggered by a new Entry in its input Account, it derives a new Entry (via a calculation Method) and inserts it into its output Account.
  - When to use: accounts must automatically update other accounts (income → estimated tax; asset entries → ledger postings) and the cross-posting dependency logic is tangling.
  - How: make each rule an object; give it responsibility for knowing its output Account/ledger; drop Method if the posted amount is trivially the full amount; then choose exactly one firing mode per rule set (see Reference Table).
  - Why it works / failure mode: it turns implicit "sweep it under the rug" batch logic into an explicit, enhanceable OBJECT MODEL. Fails when firing timing is left ambiguous — timing and control of updates is the trickiest part of any dependency design.

## Key Concepts
- **Analysis pattern**: a reusable conceptual model fragment for a common business construction, packaged with the reasoning and consequences behind it.
- **Account**: an object holding things of value whose every change is captured as a retained Entry.
- **Entry**: an immutable record of one change to an Account's value; history is never deleted.
- **Accrual**: accounting for income or expense at the time it is incurred, regardless of when money actually changes hands.
- **Posting Rule**: an object making the update dependency between an input and output Account explicit.
- **Firing mode**: the clearly defined point of initiation and responsibility for a set of Posting Rules — vocabulary as vital to the pattern's success as the objects themselves.
- **Conservation**: the double-entry principle that money only moves between Accounts, valid only in a closed system.
- **Kit of model fragments**: what analysis patterns provide — unlike a framework or component, which is a complete working whole meant for code reuse.

## Mental Models
- Think of an analysis pattern as borrowed experience from a mature project: it tells you which models were tried, which worked, and what implementation and maintenance problems followed — before you pay for that learning yourself.
- Use the domain expert as the filter on any borrowed pattern: pattern elements that excite the expert (Account with visible history) stay; elements the expert shrugs at (Transaction linking accrual to payment) go.
- Think of pattern vocabulary as an extension of the UBIQUITOUS LANGUAGE: a widely understood, well-explained term like "accrual" or "Posting-Rule-based firing" removes ambiguity and channels discussion into a defined set of choices.
- When a part of the system seems like "just complicated application code," suspect a blind spot: analysis patterns are particularly good at revealing domain logic hiding in mechanistic corners like nightly batches.

## Anti-patterns
- **Treating analysis patterns as out-of-the-box solutions**: they are seeds for iterative development; the result usually resembles the pattern but adapted — sometimes it doesn't obviously resemble it at all.
- **Forcing a pattern element the domain contradicts**: keeping Transaction when accruals and payments have no one-to-one link, or Method when the posted amount is always the full amount, adds complications instead of removing them.
- **Keeping a pattern's name after changing its concept**: if you use "Transaction" for something that isn't an atomic two-account transfer, you lose the embedded understanding and corrupt shared vocabulary. If the concept evolves, rename it.
- **Discussing model ideas without implementation context**: reopens the analysis/design divide; the valuable patterns include design directions and maintenance consequences.
- **Leaving update timing implicit in dependency designs**: mixed or undeclared firing responsibilities make rule systems impossible to follow; each rule set needs one clearly defined initiation point.

## Reference Tables

| Firing mode | Who initiates | When updates happen | Trade-off |
|---|---|---|---|
| Eager firing | The Entry insertion itself | Immediately, on every insert | Most obvious, typically least practical; couples calculation to insertion time |
| Account-based firing | A message sent to the Account | Deferred; processes all Entries since last firing | Allows batching per Account |
| Posting-Rule-based firing | External agent tells the rule to fire | Rule looks up all input-Account Entries since it last fired | Keeps control external (e.g., a batch); avoids coupling rules to insert paths |

## Worked Example
**Earning interest with accounts.** An app tracks loans, calculates interest and fees, and feeds a nightly batch that posts figures to a legacy accounting system. It works but is awkward, tricky to change, and communicates poorly. Developer 1 reads Fowler's "Inventory and Accounting" chapter and, with Developer 2, drafts a model using Account, Entry, and Transaction. The domain expert's review reshapes it: she is delighted that Account/Entry gives a visible history of accruals and payments — but Transaction dies, because in this domain accruals and payments have no one-to-one, same-moment link ("There is a lot of flexibility in when they pay"). The expert's word *accrual* enters the model, cleanly separating daily interest accrual from monthly payment. Result: Interest Calculator creates Accrual Entries into an Interest Account; payments are independent Entries; the balance ties it together. During refactoring, Entry is subclassed into Payment and Accrual (genuinely different responsibilities), but a compromise intrudes: project standards required human-readable relational tables, and the O/R mapping framework forced concrete subclasses per table (Fee Payment, Interest Payment, ...) — a calculated compromise absorbed without abandoning MODEL-DRIVEN DESIGN. The complex logic now lives in SIDE-EFFECT-FREE FUNCTIONS, with the remaining command guarded by ASSERTIONS.

**Follow-on — the nightly batch.** Weeks later, the new model's clarity exposes the batch as swept-under-the-rug domain logic. Developer 2 applies Fowler's Posting Rules: each rule knows which legacy ledger to post to (replacing tangled ledger-name selection logic combining fee/interest type with asset class); Method is dropped since the full amount always posts; Posting-Rule-based firing is chosen so the batch keeps control and calculations aren't coupled to batch timing. Pragmatic deviation: the Asset looks up rules via SINGLETON access and passes the Account, because Asset knows each Account's nature — conceptually they'd prefer rules associated directly with Accounts, and they note it as a target for future refactoring. The batch shrinks to iterating Assets and sending a few self-explanatory messages.

## Key Takeaways
1. Mine documented analysis patterns when your domain resembles a well-studied one — you inherit model insight plus implementation and maintenance consequences that are expensive to discover yourself.
2. Use patterns as starting points for knowledge crunching with domain experts, and let the expert veto or reshape any element; expect the final model to depart from the pattern's details while preserving its essence.
3. Keep the basic concept behind any well-known pattern term intact; if your model evolves away from the concept, change the name — borrowed vocabulary only strengthens the UBIQUITOUS LANGUAGE while it stays honest.
4. Prefer patterns that document reasoning and consequences over bare object diagrams; the "why" and "what happens downstream" are the most valuable parts.
5. Look for domain models hiding in "mechanical" code — batches, scripts, integrations; making that logic explicit (e.g., Posting Rules) moves complexity into a domain layer where it becomes clearer and more abstract.
6. In any rule/dependency design, decide and name the firing mode explicitly — one clearly defined initiation point per rule set.
7. Accept infrastructure-driven compromises (like O/R-mapping-forced subclasses) consciously and move on without abandoning MODEL-DRIVEN DESIGN.

## Connects To
- **Ch 1**: analysis patterns feed the knowledge-crunching dynamo with pre-crunched knowledge from other projects.
- **Ch 2**: pattern terms like "accrual" and the firing modes enrich the UBIQUITOUS LANGUAGE with widely understood vocabulary.
- **Ch 3**: patterns must be applied with implementation in view — separating analysis from design is antithetical to MODEL-DRIVEN DESIGN.
- **Ch 9**: adopting Account, Entry, and accrual is making implicit concepts explicit, jump-started by published models.
- **Ch 10**: the refactored result exhibits supple design — SIDE-EFFECT-FREE FUNCTIONS, ASSERTIONS; Ch 10's same accounting example is revisited here.
- **Ch 12**: companion chapter — design patterns (GoF) as model patterns, versus analysis patterns as domain-model patterns.
- **Ch 13**: patterns stimulate refactoring toward deeper insight rather than replacing it.
- **Fowler's *Analysis Patterns* (1997)**: the source catalog — Inventory and Accounting models used throughout this chapter.
