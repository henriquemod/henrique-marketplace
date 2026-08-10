# Cheatsheet — Working Effectively with Legacy Code

## The Legacy Code Change Algorithm
1. **Identify change points** (don't know where? → ch16, ch17)
2. **Find test points** (→ ch11 effect sketches, ch12 pinch points)
3. **Break dependencies** (→ ch9, ch10, ch23, ch25 catalog)
4. **Write tests** (characterization tests → ch13)
5. **Make changes and refactor** (TDD or programming by difference → ch8)

Goal per episode: ship the change **and** leave more code under test than you found.

## Symptom → move

| You're stuck because… | Do this | Ch |
|---|---|---|
| No time to do it right | Sprout Method / Sprout Class — new code tested, old code untouched | 6 |
| New behavior wraps old | Wrap Method / Wrap Class (decorator) | 6 |
| Class won't instantiate in a harness | Parameterize Constructor → Extract Interface / Subclass & Override → Extract & Override Factory Method | 9 |
| Constructor does real work (connects, reads files) | Extract & Override Factory Method; in C++, Extract Implementer | 9 |
| Method can't run in a harness (private, static-heavy, hidden deps) | Expose Static Method → Subclass & Override → Break Out Method Object | 10 |
| Global/singleton in the way | Introduce Static Setter; Replace Global Reference with Getter; Encapsulate Global References | 9, 25 |
| Don't know where to test | Draw an effect sketch; test at the interception point closest to the change point | 11 |
| Many changes in one area | Find a pinch point — one test spot covers the cluster | 12 |
| Don't know what the code should do | Characterization tests: write a failing assertion, let the code tell you the actual value, keep it | 13 |
| Third-party API everywhere | Skin and Wrap the API, or Responsibility-Based Extraction | 14, 15 |
| Can't understand the code | Scratch refactoring (then throw it away); print/list markup; sketches | 16 |
| Monster method, no tests possible | Automated extract only with a tool that verifies; else: sensing variables, extract what you know, low coupling-count extractions, Break Out Method Object | 22 |
| Class too big | Feature sketch → find responsibility clusters → extract along the seams | 20 |
| Duplication everywhere | Remove duplication first — it reveals the design (open/closed emerges) | 21 |
| Procedural C, no objects | Link seams, Replace Function with Function Pointer, Definition Completion; migrate toward object seams | 19 |
| Team demoralized | Carve out an island of tested code; work in it daily | 24 |

## Decision rules
- **Sprout vs Wrap**: sprouting when the new feature is *added logic* (you can call out to it); wrapping when the new behavior happens *before/after* the existing behavior. Prefer sprout when the method is a mess; wrap when the new behavior is orthogonal.
- **Seam choice**: prefer **object seams**; use link or preprocessing seams only when the language forces you (C/C++) — they hurt readability at the enabling point.
- **Break dependencies at the point of least risk, not least effort**: prefer conservative signature-preserving moves (Lean on the Compiler, Preserve Signatures) when editing without tests.
- **Fake vs mock**: hand-rolled fakes are usually enough; reach for a mocking framework only when many collaborators need sensing.
- **Test placement**: closest interception point to the change point wins; go to a pinch point only when several changes funnel through it.
- **Library dependencies**: never scatter direct calls to a third-party API — one wrapper layer, yours, thin.

## Thresholds & defaults
- **Unit test budget**: < 1/10 second per test. Touches DB, network, filesystem, or config? Not a unit test.
- **Coupling count**: when extracting from a monster method without tests, prefer extractions with the lowest coupling count (params + return).
- **Legacy code definition**: no tests = legacy, regardless of age or quality.

## Editing without tests (last resort, ch23)
Hyperaware editing · single-goal editing · Preserve Signatures (cut/paste whole signatures, don't retype) · Lean on the Compiler (change a declaration, let errors list every use) · pair programming.
