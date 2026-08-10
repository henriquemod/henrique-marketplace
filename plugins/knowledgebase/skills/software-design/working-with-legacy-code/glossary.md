# Glossary — Working Effectively with Legacy Code

**change point** — A place in code where you need to make a change. (Ch 11)

**characterization test** — A test written to document the current behavior of a piece of software and preserve it as you change its code; it characterizes what the code *does*, not what it should do. (Ch 13)

**cover and modify** — Feathers's alternative to Edit and Pray: get the code under tests first, then change it with feedback. (Ch 1)

**coupling count** — The number of values passing in and out of a method when called (parameters, plus one if there is a return value). Useful for choosing what to extract from a monster method without tests: prefer low counts. (Ch 22)

**edit and pray** — Working carefully without tests and hoping the change is right; the industry-standard anti-pattern Feathers contrasts with Cover and Modify. (Ch 1)

**effect sketch** — A small hand-drawn sketch showing which variables and method return values can be affected by a change. Used to decide where to write tests. (Ch 11)

**enabling point** — The place where you can make the decision to use one behavior or another at a seam. Every seam has one. (Ch 4)

**fake object** — An object that impersonates a collaborator of a class during testing. (Ch 3)

**feature sketch** — A hand-drawn sketch showing how methods in a class use other methods and instance variables. Used to decide how to break apart a large class. (Ch 20)

**free function** — A function not part of any class (C functions, C++ non-member functions). (Ch 19)

**interception point** — A place where a test can be written to sense some condition in a piece of software. The best one is usually the change point itself. (Ch 11)

**legacy code** — Feathers's definition: simply, code without tests. Code without tests is bad code no matter how well written. (Preface)

**link seam** — A seam where behavior is varied by linking to a different library (replacing JARs, DLLs, object files) during testing. (Ch 4)

**mock object** — A fake object that asserts conditions internally. (Ch 3)

**monster method** — A method so long and complex that you are afraid to touch it; hundreds or thousands of lines. Variants: bulleted method, snarled method. (Ch 22)

**object seam** — A seam where behavior is varied by replacing one object with another, usually by subclassing and overriding. The most useful seam type in OO languages. (Ch 4)

**pinch point** — A narrowing in an effect sketch: a natural encapsulation boundary where tests for a whole cluster of features can be written in one place. (Ch 12)

**preprocessing seam** — A seam enabled by a macro preprocessor (C/C++): behavior varied via `#define`/includes before compilation. (Ch 4)

**programming by difference** — Using inheritance to add a feature quickly without modifying existing code; the tests that provoke the feature enable refactoring to a cleaner state afterward. (Ch 8)

**scratch refactoring** — Refactoring purely to understand code, then throwing the changes away. No tests needed because nothing is kept. (Ch 16)

**seam** — A place where you can vary behavior in a program without editing in that place. (Ch 4)

**sensing** — Breaking dependencies to *sense* effects of computations you can't otherwise see in a test. Complement of separation. (Ch 3)

**separation** — Breaking dependencies so a piece of code can be *put into* a test harness at all. (Ch 3)

**sprout class** — Creating a new class for a new feature and calling it from the legacy code, when even a sprout method's home class can't be tested. (Ch 6)

**sprout method** — Writing new code as a fresh, tested method and calling it from the untested legacy method, instead of editing the legacy code inline. (Ch 6)

**test-driven development (TDD)** — Writing one failing test at a time, making it pass, then refactoring. Code developed this way has coverage by default. (Ch 8)

**test harness** — A piece of software that enables unit testing (e.g., xUnit). (Ch 2)

**testing subclass** — A subclass made to allow access to a class for testing (Subclass and Override Method). (Ch 25)

**unit test** — A test that runs in under 1/10th of a second and is small enough to localize problems when it fails. Tests that touch the database, network, or file system are not unit tests. (Ch 2)

**wrap class** — Adding behavior by wrapping the existing class (decorator or simple wrapper) rather than editing it. (Ch 6)

**wrap method** — Renaming an untested method, creating a new method with the old name that calls the original plus new tested behavior. (Ch 6)
