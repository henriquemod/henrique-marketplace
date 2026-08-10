# Chapter 18: My Test Code Is in the Way

## Core Idea
Test code stops feeling like clutter once you adopt naming conventions and placement decisions that make navigating between production code and tests effortless — ergonomics, not aesthetics, should drive where tests live. (Short, thin chapter: conventions and one placement decision.)

## Frameworks Introduced
- **Class Naming Conventions**: A consistent scheme so tests, fakes, and testing subclasses sort predictably next to production classes.
  - When to use: As soon as a codebase accumulates test code.
  - How: Unit test class = production name + `Test` suffix (Feathers's preference: `DBEngineTest` sorts alphabetically next to `DBEngine`; `Test` prefix also common). Fake collaborators = `Fake` prefix (`FakeAccountOwner`), grouping them together and slightly away from main classes. Testing subclasses (written for Subclass and Override Method (401)) = `Testing` prefix (`TestingCheckingAccount`), grouping those together too.
- **Test Location decision**: Choose between same-directory tests and a separate test tree.
  - When to use: Structuring a project's test placement.
  - How: Default to tests in the same directories as production code — easiest structure. Consider separation only under real deployment size constraints (commercial product on someone else's machine vs. your own server, where doubling binary size may not matter). If you separate, verify it doesn't hurt navigation; in Java a package can span `source/` and `test/` directory trees so location is invisible (some IDEs show both in one view). Alternative: keep code and tests together and strip tests at deployment with scripts or build settings, which good naming conventions make easy.

## Key Concepts
- **Testing subclass**: A subclass written only to enable testing, separating out unwanted dependencies — the class you write for Subclass and Override Method (401).
- **Fake class**: A test stand-in for a collaborator, conventionally prefixed `Fake`.
- **Navigation tax**: The cost of moving up and down directory trees between code and tests; pay it repeatedly and people just stop writing tests.
- **Package spanning**: Java's ability to place classes of one package in two directory trees, making physical test separation navigationally free.

## Mental Models
- Treat back-and-forth navigation between a class and its test as the primary ergonomic metric — pick conventions by how classes line up in an alphabetical browser listing.
- Think of deployment size as the only legitimate reason to separate tests from code; everything else is aesthetics that you'll pay for in navigation tax later.

## Anti-patterns
- **Separating tests for aesthetic reasons**: Teams that "can't stand" tests next to production code end up with painful navigation; after working with co-located tests for a while, it just feels normal.
- **No conventions at all**: Without naming rules you get swamped, forgetting whether you're looking at test or production code.

## Worked Example
Directory listing for a small accounting package under the full convention set:

- `CheckingAccount`
- `CheckingAccountTest`
- `FakeAccountOwner`
- `FakeTransaction`
- `SavingsAccount`
- `SavingsAccountTest`
- `TestingCheckingAccount`
- `TestingSavingsAccount`

Each production class sorts next to its test; fakes group together; testing subclasses group together — alphabetical order does the organizing for free.

## Key Takeaways
1. Adopt a test-class naming convention; `Test` suffix keeps each test beside its class in alphabetical listings.
2. Prefix fakes with `Fake` and testing subclasses with `Testing` so each kind clusters.
3. Default to tests in the same directory as production code.
4. Separate only for genuine deployment-size constraints — and prefer build-time stripping of test code over physical separation.
5. Ergonomics rule: if navigating to tests is a tax, people stop writing them.

## Connects To
- **Ch25 catalog — Subclass and Override Method (401)**: The technique that produces `Testing`-prefixed subclasses.
- **Ch8 (How Do I Add a Feature?)**: These conventions keep the TDD loop's code/test navigation fast.
- **Modern build tooling**: The "strip tests at deploy time" option is what `src/main` vs `src/test` conventions and tree-shaking build pipelines later institutionalized.
