# Chapter 4: The Seam Model

## Core Idea
Stop seeing a program as a huge sheet of text: see it as a set of seams — places where you can alter behavior without editing in that place — each with an enabling point where you choose which behavior runs; this view reveals dependency-breaking opportunities already latent in any codebase.

## Frameworks Introduced
- **Seam**: "A seam is a place where you can alter behavior in your program without editing in that place."
  - When to use: whenever you need to exclude or sense a dependency under test while keeping source identical in production and test.
  - How: find a call whose behavior can be swapped from elsewhere (override, link substitution, macro), then exploit its enabling point.
- **Enabling Point**: "Every seam has an enabling point, a place where you can make the decision to use one behavior or another."
  - When to use: a seam is only usable once you've located its enabling point — the source must stay the same in production and test.
  - How: object seam → the object-creation site or argument list; link seam → the makefile/classpath/build script; preprocessing seam → a preprocessor define (e.g., `TESTING`).
- **Object Seam**: Change which method executes at a call without changing the calling method — via polymorphism (subclass-and-override, or pass a different object).
  - When to use: the best choice in object-oriented languages; most explicit and maintainable.
  - How: e.g., wrap a global call in a virtual member function, subclass, override with a no-op; or accept the collaborator as a parameter. A call is NOT a seam when the object is constructed in the same method that calls it — no enabling point.
- **Link Seam**: Substitute implementations at link/classpath-resolution time.
  - When to use: dependencies pervasive across a codebase (e.g., a third-party graphics library called everywhere) and no better alternative.
  - How: build a stub library of same-signature functions (empty bodies for separation; recording into a `std::queue<GraphicsAction>` for sensing); enabling point lives outside the program text — makefile, classpath, deployment script. Usage tip: make the difference between test and production environments obvious.
- **Preprocessing Seam**: Use the C/C++ macro preprocessor to replace text before compilation.
  - When to use: C/C++ only, when dependencies are pervasive and no better option exists.
  - How: `#include "localdefs.h"` after the real declarations; inside, under `#ifdef TESTING`, `#define` the target function as a macro that records its arguments into globals.

## Key Concepts
- **Huge sheet of text**: The naive view of a program as one long listing where any edit can change the whole document's meaning — the view seams replace.
- **Seam types vary by language**: Each step from program text to running code (preprocess, compile, link, dispatch) exposes its own kind of seam.
- **Object seam prerequisite**: The call's receiver (or an overridable method) must be decidable from outside the calling method.
- **Static-method call as near-seam**: A private static call becomes an object seam by removing `static` and making it protected, then overriding in a testing subclass.
- **"Tell" interface**: An interface that is almost all commands and few queries (like a graphics library) — the easiest candidate for empty link-seam stubs, since fabricated return values aren't needed.
- **Seam maintainability ranking**: Object seams are most explicit; preprocessing and link seams are less visible and tests depending on them are harder to maintain.

## Mental Models
- Ask of any troublesome call: "how could I change what this does without editing this method?" — every answer you find is a seam; the count is usually surprising.
- Think of the enabling point as the switch and the seam as the socket: identical source, different behavior, chosen elsewhere.
- Use the seam lens both ways: to find test entry points in old code, and to structure new code so testing stays easy.
- When picking among available seams, default to object seams; reserve link and preprocessing seams for pervasive dependencies with no better alternative.

## Anti-patterns
- **Deleting/editing the offending line "just for the test"**: source code must be the same in production and test; that's the whole constraint seams solve.
- **Excessive preprocessing in production code**: `#ifdef` forests force you to maintain several programs in one source file; macros hide terribly obscure bugs.
- **Constructing collaborators inside the method that uses them**: `new FormulaCell(...)` followed by `cell.Recalculate()` in the same method has no enabling point — no seam.
- **Invisible test/production divergence with link seams**: the enabling point lives in build scripts, so make the difference between environments obvious or maintainers will be bitten.
- **Fabricating return values in stubs for query-heavy interfaces**: defaults often aren't right when exercising code; empty stubs suit "tell" interfaces only.

## Code Examples
```cpp
class CAsyncSslRec
{
    ...
    virtual void PostReceiveError(UINT type, UINT errorcode);
    ...
};

void CAsyncSslRec::PostReceiveError(UINT type, UINT errorcode)
{
    ::PostReceiveError(type, errorcode);
}

class TestingAsyncSslRec : public CAsyncSslRec
{
    virtual void PostReceiveError(UINT type, UINT errorcode)
    {
    }
};
```
- **What it demonstrates**: Creating an object seam over a global function — add a same-signature virtual that delegates via `::`, then subclass to null it out; behavior preserved in production, silenced in test.

```c
#ifdef TESTING
struct DFHLItem *last_item = NULL;
int last_account_no = -1;

#define db_update(account_no,item)\
    {last_item = (item); last_account_no = (account_no);}
#endif
```
- **What it demonstrates**: A preprocessing seam — `localdefs.h` replaces `db_update` with a recording macro; the enabling point is the `TESTING` define.

## Reference Tables
| Seam type | Mechanism | Enabling point | When preferred |
|---|---|---|---|
| Object seam | Polymorphic dispatch (override / injected object) | Object-creation site or argument list | Default in OO languages — most explicit |
| Link seam | Linker/classpath resolves to substitute library | Makefile, classpath, build/deploy script (outside program text) | Pervasive third-party calls |
| Preprocessing seam | Macro text replacement before compile | Preprocessor define (e.g., `TESTING`) | C/C++ only, pervasive dependencies, last resort |

## Worked Example
`CAsyncSslRec::Init()` must run under test without executing `PostReceiveError(SOCKETCALLBACK, SSL_FAILURE)` — a global function calling a painful subsystem — while production keeps the call. Three seams exist at that single call, none requiring an edit to `Init`:
1. **Link seam**: stub library with an empty `PostReceiveError`; enabling point = makefile/IDE settings (link test library when testing, production library otherwise).
2. **Preprocessing seam**: add an `#include`, define a `PostReceiveError` macro under a testing define; enabling point = the preprocessor define.
3. **Object seam**: declare a virtual `PostReceiveError` member delegating to the global; subclass `TestingAsyncSslRec` overrides it as a no-op; enabling point = the place where the object is created (instantiate the testing subclass in tests).
Verdict: use the object seam — most explicit, most maintainable.

## Key Takeaways
1. A seam lets you alter behavior without editing at that place; a seam without a locatable enabling point isn't usable.
2. Source code must be identical in production and test — behavior changes only at enabling points.
3. Prefer object seams in OO languages; keep link and preprocessing seams for pervasive dependencies with no better option.
4. A single dependency call often has multiple seams — enumerate them before choosing.
5. Objects constructed where they're used create seamless calls; introducing a parameter or virtual method creates the seam.
6. Seeing code in terms of seams changes both how you test existing code and how you structure new code.

## Connects To
- **Ch 3**: Seams are where fakes get swapped in for sensing and separation.
- **Ch 2**: Powers step 3 (break dependencies) of the Legacy Code Change Algorithm with minimal edits.
- **Dependency-breaking catalog (Ch 25)**: Named techniques are largely recipes for creating object seams.
- **Dependency injection**: Modern DI frameworks are institutionalized object seams with the enabling point in configuration.
