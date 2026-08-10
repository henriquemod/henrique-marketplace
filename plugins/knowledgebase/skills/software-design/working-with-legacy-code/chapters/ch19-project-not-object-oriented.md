# Chapter 19: My Project Is Not Object Oriented. How Do I Make Safe Changes?

## Core Idea
Procedural languages offer far fewer seams than OO languages, so the default strategy is to get a large chunk of code under test via link and preprocessing seams, bias new work toward testable pure-logic functions, and — when the language has an OO successor — migrate mechanically toward objects to gain object seams.

## Frameworks Introduced
- **Link seam (36) with a fake library**: Replace problem functions at link time.
  - When to use: A function under test calls library functions with bad side effects (I/O, third-party notification) that are peripheral to the main logic.
  - How: Write functions with the same names and signatures as the originals but empty/fake bodies (e.g., a no-op `ksr_notify`), build them into a library, and link to it in the test build. Limitation: one definition per executable — making a fake behave differently per test requires condition code inside the fake, which gets messy.
- **Preprocessing seam (33) for tests in C**: Use the macro preprocessor to null out dependencies and embed tests.
  - When to use: C (or another macro-preprocessor language) where link seams are too coarse or tedious.
  - How: (1) `#ifdef TESTING` + `#define ksr_notify(code,packet)` to define the offending call out of existence. (2) Add a test `main()` (or `test_*` functions called from a separate `main`) under `#ifdef TESTING`. (3) For cleanliness, move test defs into `#include "scannertestdefs.h"` at the top and `#include "testscanner.tst"` at the bottom of the source file. (4) Build the file by itself with `TESTING` defined to produce a test executable. Restrict macro tricks to test-only code paths.
- **Function-pointer struct seam**: Simulate polymorphism with function pointers.
  - When to use: A new function must interleave external calls (database access) with logic, and the language supports function pointers.
  - How: Define a struct of function pointers (e.g., `struct database { void (*retrieve)(...); void (*update)(...); }`), initialize it to real functions in production and fakes in tests, and pass or extern it into the functions that need it. Call as `db.update(...)`.
- **TDD reformulation for procedural code (from Ch8)**: Design new functions so logic and dependencies separate.
  - When to use: Adding any new behavior to procedural legacy code.
  - How: Instead of writing `send_command` that builds a message and calls `mart_key_send` inline, test-drive a pure `form_command` function that returns the message, then write `send_command` as a two-line wrapper binding logic to the dependency. Pure logic lives in testable functions; thin wrappers hold the calls.
- **Encapsulate Global References (339) → Parameterize Constructor (379) migration**: Mechanically move C code toward C++ objects to create object seams.
  - When to use: Your procedural language has an OO successor (C→C++, VB, OO COBOL/Fortran extensions).
  - How: (1) Compile under C++ (wholesale or piece by piece). (2) Wrap the problem function's declaration in a class (`class ResultNotifier { virtual void ksr_notify(...); }`) whose default implementation delegates to the original `extern "C"` function — Preserve Signatures (312) throughout. (3) Declare a global instance; recompile and let the errors show every call site; prefix calls with the object (`globalResultNotifier.ksr_notify(...)`). (4) Encapsulate again: put `scan_packets` into a `Scanner` class. (5) Parameterize Constructor so `Scanner` takes a `ResultNotifier&`, defaulting to the global one; tests pass a fake.

## Key Concepts
- **Pinch point (180)**: A narrow test point covering a wide area of code — the first thing to look for when dependencies can't be broken locally in procedural code.
- **Link seam (36)**: Behavior substitution at link time by supplying alternate definitions of functions.
- **Preprocessing seam (33)**: Behavior substitution via macro replacement and conditional compilation.
- **Object seam (40)**: The OO seam — easy to see in code, breaks code into smaller pieces, and stays useful for extension after testing.
- **Preserve Signatures (312)**: Keep names and signatures identical while wrapping to minimize error.
- **Shadowing hazard avoided by delegation**: Wrapping the free function in a class method of the same name lets the compiler find every call site for you.
- **"One big object"**: Any procedural program is equivalent to a single class holding all its functions; a mechanical `class program { ... }` wrap changes nothing behaviorally.

## Mental Models
- Think of every procedural program as an object-oriented program with exactly one object; Encapsulate Global References is just subdividing that object into workable pieces.
- Use "easy case vs. hard case" triage: if you can set inputs (globals, structs), call the function, and inspect results — like Linux's `set_writetime` — just test it; seams are only for functions whose effects escape the program.
- When writing new procedural code, ask "how would I test this?" first — the question itself pushes pure computation into separate functions with thin dependency-binding wrappers.
- Lean on the compiler as a call-site finder: moving a declaration into a class makes every unqualified use a compile error, i.e., a to-do list.

## Anti-patterns
- **Think hard, patch, and hope**: The pandemic procedural-legacy strategy; verifiable change requires getting code under test first.
- **Per-test behavior in link-seam fakes**: One definition per executable means condition-laden fake bodies — tedious and messy; prefer other seams when you must sense or vary return values.
- **Rampant macro use in production paths**: Macros are safe here only because usage is restricted to code that runs under test.
- **Stopping at link/preprocessing seams**: They get code under test but "really don't do much to improve design beyond that" — object seams do; move toward them when the language allows.

## Code Examples
```c
#include "ksrlib.h"

#ifdef TESTING
#define ksr_notify(code,packet)
#endif

int scan_packets(struct rnode_packet *packet, int flag)
{
    struct rnode_packet *current = packet;
    int scan_result, err = 0;

    while(current) {
        scan_result = loc_scan(current->body, flag);
        if(scan_result & INVALID_PORT) {
            ksr_notify(scan_result, current);
        }
        ...
        current = current->next;
    }
    return err;
}

#ifdef TESTING
#include <assert.h>
int main () {
    struct rnode_packet packet;
    packet.body = ...
    int err = scan_packets(&packet, DUP_SCAN);
    assert(err & INVALID_PORT);
    return 0;
}
#endif
```
- **What it demonstrates**: A preprocessing seam — `TESTING` defines the side-effecting call out of existence and compiles in an assert-based test driver, all without touching production behavior.

```c
struct database
{
    void (*retrieve)(struct record_id id);
    void (*update)(struct record_id id, struct record_set *record);
};

extern struct database db;
db.update(load->id, loan->record);
```
- **What it demonstrates**: A function-pointer struct as a hand-rolled seam — production points at real DB functions, tests point at fakes; works in any language with function pointers.

## Worked Example
The `scan_packets` migration to C++, end to end. Problem: `scan_packets` calls `ksr_notify`, which notifies a third-party system — unacceptable during tests.

1. Compile the code under C++.
2. Wrap the dependency, preserving its signature:
```cpp
class ResultNotifier
{
public:
    virtual void ksr_notify(int scan_result,
                            struct rnode_packet *packet);
};

// default implementation delegates to the real C function
extern "C" void ksr_notify(int scan_result, struct rnode_packet *packet);
void ResultNotifier::ksr_notify(int scan_result, struct rnode_packet *packet)
{
    ::ksr_notify(scan_result, packet);
}
```
3. Declare `ResultNotifier globalResultNotifier;`, recompile, and fix each error by qualifying calls: `globalResultNotifier.ksr_notify(scan_result, current);`. Behavior is unchanged.
4. Encapsulate Global References again: move `scan_packets` into `class Scanner`, then Parameterize Constructor:
```cpp
class Scanner
{
private:
    ResultNotifier& notifier;
public:
    Scanner();                          // : notifier(globalResultNotifier)
    Scanner(ResultNotifier& notifier);  // : notifier(notifier)
    int scan_packets(struct rnode_packet *packet, int flag);
};
```
5. Update callers to create a `Scanner`; tests construct one with a fake `ResultNotifier`. "Not great examples of object-oriented design, but good enough to use as a wedge to break dependencies and allow us to test as we move forward."

## Key Takeaways
1. In procedural legacy code, first look for a pinch point and use link (and preprocessing) seams to get a large chunk under test — local dependency breaking is often impractical.
2. C's preprocessor is a legitimate testing tool when confined to test builds: `#ifdef TESTING`, macro null-outs, and included test files.
3. Bias toward new functions over edits to old ones — at minimum the new code gets tests.
4. Separate pure logic (`form_command`) from dependency binding (`send_command`); TDD naturally drives this split.
5. Function-pointer structs give you a poor man's object seam in plain C.
6. If an OO successor language exists, migrate: Encapsulate Global References + Parameterize Constructor, always Preserving Signatures, is a mechanical, safe wedge.
7. Object seams beat link/preprocessing seams because they improve design, not just testability.

## Connects To
- **Ch4 (Seam Model)**: This chapter is the seam model applied where object seams don't exist — link (36), preprocessing (33), object (40).
- **Ch12 (Many Changes in One Area)**: Pinch points (180) are the strategy for testing large chunks when dependencies can't be broken.
- **Ch8 (How Do I Add a Feature?)**: TDD (88) works in procedural code and drives the logic/dependency split.
- **Ch20 (This Class Is Too Big...)**: Once code compiles as objects, Ch20's guidance drives grouping functions into well-shaped classes.
- **Dependency injection**: Parameterize Constructor with a default global is DI before the term — the same production-default/test-override pattern.
