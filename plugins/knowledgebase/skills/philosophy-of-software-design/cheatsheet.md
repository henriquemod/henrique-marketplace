# Cheatsheet — A Philosophy of Software Design

## Core decision rules

| Situation | Do | Because |
|---|---|---|
| Designing any module | Make it deep, not small | Small modules tend shallow; their interfaces accumulate |
| Interface vs implementation tension | Simplify the interface, complicate the implementation | Modules have more users than developers |
| Rare features in an API | Default the common case, separate escape hatches | Effective complexity = what most users must learn |
| Module has one use today | Generalize the interface, not the functionality | Somewhat general-purpose is deeper and simpler |
| Same knowledge in two classes | Merge them, or extract it into one class | Information leakage couples every change |
| Tempted to split by execution phase | Split by knowledge instead | Temporal decomposition leaks shared knowledge |
| Unsure how to handle a condition | Don't throw upward — handle, mask, or define it away | The caller knows even less than you |
| Tempted to add a config knob | Compute the value internally (dynamically) | Users can't pick better values; static knobs go stale |
| Any major design decision | Sketch 2–3 radically different alternatives first | First ideas on hard problems are rarely best |
| Modifying existing code | Leave the design as if the change was planned from the start | "Not making it better = probably making it worse" |
| Reviewer says it's not obvious | It's not obvious — fix the code, don't argue | Obviousness lives in the reader's mind |
| Under schedule pressure | Still invest 10–20% in design | Delayed cleanups become permanent; payback is in months |

## Split vs join (Ch 9)

Join when: shared knowledge/format · always used together (bidirectional) · one conceptual category · merging kills an intermediate interface or duplication.
Split when: general vs special-purpose mix · truly independent concerns · a subtask is cleanly separable.
Never decide by: line count. A long method with a simple signature that reads top-to-bottom is fine.

## Error-handling decision tree (Ch 10)

1. Can the semantics make the error normal? → **define it out of existence**
2. Fully handleable at low level? → **mask it**
3. Many sites, same handling? → **aggregate** at one high handler
4. Rare and unrecoverable? → **just crash** with diagnostics
5. Callers genuinely need it? → expose it — and only then

## Comment rules (Ch 12–15)

- Comment everything non-obvious to a first-time reader; every class, method, instance variable.
- Below-declaration-level = precision (units, bounds, null, ownership); above-code-level = intuition. Same-level = delete.
- Could the comment be written from the adjacent code alone? Then delete it. Use different words than the name.
- Write comments **first** — a hard-to-write comment is a failing design test.
- Cross-module decisions: document once centrally, pointer comments elsewhere.

## Naming (Ch 14)

Precise + consistent + creates an image, in 2–3 words. Booleans are predicates. Longer name for longer declaration-to-use distance. `i`/`j` only when the whole loop is visible. Can't find a good name → redesign the entity.

## Thresholds & defaults

- **10–20%** of dev time on design investment, continually
- **2–3** radically different alternatives per major decision
- **≤ ~10%** of dev time on comments; write them first
- **2–3 words** per name
- Equally simple designs → pick the naturally efficient one (know your costs: network > disk > allocation > cache miss)
- Measure before and after; no measured gain → back it out

## Red flags (the 14 tells)

| Red flag | Tell |
|---|---|
| Shallow Module | Interface no simpler than implementation |
| Information Leakage | One design decision appears in multiple modules |
| Temporal Decomposition | Structure mirrors execution order |
| Overexposure | Common case forces learning rare features |
| Pass-Through Method | Forwards args, same signature, adds nothing |
| Repetition | Nontrivial code repeated over and over |
| Special-General Mixture | Use-case code inside a general mechanism |
| Conjoined Methods | Can't understand one without the other |
| Comment Repeats Code | Comment writable from adjacent code |
| Implementation Docs Contaminate Interface | Interface comment describes internals |
| Vague Name | Name fits many different things |
| Hard to Pick Name | No precise, intuitive name exists |
| Hard to Describe | Complete doc comment must be long |
| Nonobvious Code | Behavior can't be understood on a quick read |
