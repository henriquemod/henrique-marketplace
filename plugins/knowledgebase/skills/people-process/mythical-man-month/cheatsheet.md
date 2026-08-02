# Cheatsheet — The Mythical Man-Month

## Estimating: decision rules
- Deliverable is a generalized, documented, integrated product → **multiply the "program" estimate ×9** (×3 product, ×3 system).
- Any estimate → allocate **1/3 plan, 1/6 code, 1/4 component test, 1/4 system test**; never derive the total from coding.
- Size doubles → effort ×~2.8 (**effort ∝ size^1.5**).
- Calendar conversion → assume **~50% of the work week** is actual technical work (Portman).
- Productivity bands (instructions/man-year): few interactions **10,000** · some **5,000** · many **1,500** (Aron). Control programs **600–800**; compilers/translators **2,000–3,000** (Harr, OS/360).
- Complexity ladder: **compilers = 3× batch apps; operating systems = 3× compilers**.
- Statements/man-year ≈ constant → use the highest-level language suitable (**~5× lever**); interactive debugging (**~2×**).

## Late project: decision tree
1. Task partitionable with no communication? → adding people can work (rare in systems work).
2. Sequential (debugging, chained tasks)? → **more people = no schedule effect**; reschedule or trim.
3. Partitionable + communication? → price in training (linear) + intercommunication (**n(n−1)/2**) before adding anyone.
4. Otherwise default: **reschedule generously ("take no small slips") or trim formally** — else the schedule trims itself via hasty design and skipped tests.
5. Remember **Brooks's Law**: adding manpower to a late software project makes it later.

## Design authority
- Ease of use = **function ÷ conceptual complexity** — judge every design by this ratio, not by feature count or spareness alone.
- Good idea that doesn't fit the system's concepts → **leave it out**.
- One mind (or two, uno animo) per design; architecture (what) strictly separated from implementation (how).
- Architect's estimate fight: **suggest, don't dictate; have an alternative ready; keep it private; forego credit**.
- On your second system → distrust every stored frill; price features in **bytes + microseconds**; check inherited techniques against current assumptions.
- Spec authority: **one standard definition**, others labeled derivative; implementer questions answered via logged, published rulings — never by guessing.

## Sizing & space
- Budget **resident space + total space + backing-store accesses**, per component, with the module's exact function attached; keep a kitty.
- Out of space? Order of resort: trade function granularity → space-time trade (know the quick vs. squeezed version) → **reinvent the data representation**.
- "Show me your tables" — data structures first; code follows.

## Schedule control: tells & smells
- "90% coded" / "99% debugged" → fuzzy milestone; replace with **100-percent events** (specs signed; source 100% in library; passes all test cases).
- Underestimates won't move until **~3 weeks** before the date — sharp milestones are your only early warning.
- "The other piece is late anyway" → consult the **critical path**; get excited about one-day slips on it.
- Boss gives orders during a status review → future reports will be sanitized. **Separate status-review from problem-action meetings.**
- PM touching line managers' estimated dates → early-warning signal destroyed.

## Integration: hard rules
- Only **debugged components** enter system test (bolt-together and "documented bug" = wishful thinking).
- **One component at a time**; rerun the full previous test bank each step.
- Quick fix → **purple wire**: conspicuous, journaled, replaced by a documented fix next release.
- Test-bed updates: **large and widely spaced** (or truly small+frequent — Brooks wouldn't risk it).
- Fix-regression risk: every defect fix has a **20–50% chance** of injecting another.
- Maintenance ≥ **40%** of development cost; entropy always wins eventually — plan the redesign.

## First-build rule
- New concept or technology? **Plan to throw one away; you will, anyhow.** Decide in advance who pays: the plan or the customer.

## Documentation minimums
- Before coding: the 9-item user overview (purpose, environment, domain/range, functions, formats, operating instructions, options, running time, accuracy) — 3–4 pages.
- With every shipped copy: test cases — **mainline / barely legitimate / barely illegitimate**.
- For modifiers: structure graph (≤1 page), algorithm references, file layouts, pass structure, pitfall notes.
- Detailed flow charts: **don't**. Docs live in the source (names, format, paragraph comments).
