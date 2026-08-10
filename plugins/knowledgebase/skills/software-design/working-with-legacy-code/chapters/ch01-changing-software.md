# Chapter 1: Changing Software

## Core Idea
Nearly every change to software — adding features, fixing bugs, refactoring, optimizing — is really about changing a small amount of behavior while preserving a vastly larger amount, and the hard part is *knowing* that the preserved behavior didn't change.

## Frameworks Introduced
- **Four Reasons to Change Software**: 1. Adding a feature, 2. Fixing a bug, 3. Improving the design, 4. Optimizing resource usage.
  - When to use: to classify any change you're about to make by what it holds invariant, instead of arguing "bug vs. feature".
  - How: identify what varies (structure, new functionality, existing functionality, resource usage) and what must stay fixed; concentrate verification on the small changed part and on knowing the rest is preserved.
- **The Three Risk Questions**: To mitigate the risk of change, ask: 1. What changes do we have to make? 2. How will we know that we've done them correctly? 3. How will we know that we haven't broken anything?
  - When to use: before any change in a system where behavior matters (i.e., always).
  - How: if you can't answer question 3, you're relying on hope; the rest of the book exists to give you a real answer (tests around the change).
- **Behavioral Change vs. Bug/Feature Talk**: "bug fix" vs. "feature" is organizational bookkeeping; the technically important distinction is adding behavior vs. changing existing behavior.
  - When to use: whenever scoping a change.
  - How: if you must *modify* existing code, you may be changing behavior; if you are only *adding* code and calling it, you are usually adding behavior. Adding a method changes nothing until something calls it.

## Key Concepts
- **Behavior**: The most important thing about software — what users depend on; adding it pleases users, changing or removing what they depend on breaks trust.
- **Refactoring**: Improving design without changing behavior — a series of small structural modifications, supported by tests, distinct from both low-risk reformatting and risky rewriting.
- **Optimization**: Holding functionality invariant while changing a resource the program uses, usually time or memory.
- **Structure / Functionality / Resource usage**: The three things that can change when you work in a system.
- **Risky change**: Change made without a way of knowing the preserved behavior is intact.
- **Fear of change**: The compounding team-level consequence of avoiding change; it worsens daily and fades only when better techniques arrive.

## Mental Models
- Think of every change as a small island of intended difference in an ocean of behavior that must be preserved — the effort belongs as much to "know nothing else moved" as to the change itself.
- Use "am I modifying existing code, or only adding new code that gets called?" as the practical test for whether you're changing behavior versus adding it.
- Think of refactoring, optimization, feature addition, and bug fixing as siblings: all four preserve far more functionality than they alter.
- Understanding is the key resource: if you knew exactly which behavior was at risk, you could ignore the rest. You usually don't — that's the real problem.

## Anti-patterns
- **"If it's not broke, don't fix it" (minimizing change to manage risk)**: Avoided changes make classes and methods grow larger and harder to understand; the codebase decays anyway.
- **Inlining instead of extracting ("I'll just put the lines right here, it's safer")**: Less editing today, bigger unstructured methods forever.
- **Getting rusty**: Teams that rarely restructure lose the skill; breaking down a big class is routine only if you do it a couple of times a week.
- **"Just try harder / add more scrutiny"**: After all that analysis, still nobody *knows* they got it right — care without feedback isn't safety.

## Code Examples
```java
public class CDPlayer
{
    public void addTrackListing(Track track) {
        ...
    }

    public void replaceTrackListing(String name, Track track) {
        ...
    }
    ...
}
```
- **What it demonstrates**: Adding `replaceTrackListing` neither adds nor changes behavior — until it's called (e.g., wired to a new UI button, which then also subtly changes existing rendering behavior).

## Reference Tables
What typically changes with each kind of work:

| | Adding a Feature | Fixing a Bug | Refactoring | Optimizing |
|---|---|---|---|---|
| Structure | Changes | Changes | Changes | — |
| New Functionality | Changes | — | — | — |
| Functionality | — | Changes | — | — |
| Resource Usage | — | — | — | Changes |

All four hold existing functionality (nearly) invariant.

## Worked Example
The company logo move: a manager asks to move the logo from the left of the page to the right (and animate it next release). Is it a bug fix or a feature? Feathers shows the question is undecidable and beside the point: after the change, the system displays a logo on the right (behavior added) and no longer displays one on the left (behavior removed). Even the "pure addition" variant — adding a logo where none existed — changes what renders in that space. The lesson: analyze changes as behavior added vs. behavior changed, and notice it is nearly impossible to add behavior without changing some.

## Key Takeaways
1. Classify work by what it holds invariant (structure/functionality/resources), not by bug-vs-feature labels.
2. Preserving existing behavior is the largest challenge of change — larger than making the change itself.
3. Modifying code risks changing behavior; only-adding-and-calling code usually adds behavior.
4. Always answer the three questions: what to change, how to know it's correct, how to know nothing else broke.
5. Avoiding change doesn't reduce risk — it grows unmaintainable code, erodes skill, and breeds fear.
6. More care and scrutiny without feedback mechanisms doesn't make change safe; understanding plus verification does.

## Connects To
- **Ch 2**: The answer to "how will we know we haven't broken anything?" — Cover and Modify with tests as a software vise.
- **Ch 8 (How Do I Add a Feature?)**: Techniques for the "adding behavior" side of the distinction (Sprout/Wrap).
- **Fowler's *Refactoring***: This chapter uses the same definition of refactoring; Feathers extends it to codebases without tests.
