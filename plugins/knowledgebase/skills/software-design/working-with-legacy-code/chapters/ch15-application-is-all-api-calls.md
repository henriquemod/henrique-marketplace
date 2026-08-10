# Chapter 15: My Application Is All API Calls

## Core Idea
Systems that are little more than sequences of third-party API calls are hard to change because the design hints live in someone else's library and you can't rename or extend what you don't own. The way out is to identify the computational core of the code, then separate your logic from the API using one of two techniques: Skin and Wrap the API, or Responsibility-Based Extraction.

## Frameworks Introduced
- **Skin and Wrap the API**: Make interfaces that mirror the API as closely as possible, then create wrapper classes around the library classes.
  - When to use: The API is relatively small; you want to completely separate out dependencies on a third-party library; you have no tests and can't write them because you can't test through the API.
  - How: (1) Define an interface whose methods mirror the API class's methods — Preserve Signatures (312) to minimize mistakes. (2) Write a thin wrapper class implementing that interface that delegates to the real API class. (3) Make application code depend on the interface. (4) In production, wire in the real wrapper; in tests, wire in a fake. Everything is then testable except the thin delegation layer.
- **Responsibility-Based Extraction**: Identify responsibilities in the API-laden code and extract methods (and classes) for them, named at the level of what the code is doing for you, not which API it calls.
  - When to use: The API is more complicated; you have a tool with safe extract-method support, or you're confident you can extract safely by hand.
  - How: (1) Ask "what is this chunk of code really doing for us?" — write a one-paragraph description. (2) List the distinct responsibilities. (3) Note which responsibilities are tied to the API and which are actually your logic. (4) Extract each responsibility into its own method, then move related methods into new classes with constructor-supplied collaborators. Caveat: you may extract some of your own logic along with API code to get a higher-level name, and that extracted code may still not be testable.

## Key Concepts
- **API-intensive system**: Code where nearly every line touches a library you don't own, so structural hints are absent and you can't rename or extend the vocabulary.
- **Computational core**: The part of the code that does real work for your application, as opposed to the mechanics of talking to a library.
- **Preserve Signatures (312)**: Copy method signatures verbatim when creating wrappers or extractions to minimize the chance of introducing errors.
- **Final-class trap**: In Java, `final` classes (like JavaMail's `Session`) can't be subclassed, which blocks subclass-based fakes and makes skinning some APIs impossible directly.
- **Fake collaborator**: A test implementation of an interface (e.g., `FakeMailSender` implementing `MailService`) that lets you exercise logic without real side effects like sending mail.
- **Layering**: Breaking a system into pieces inevitably produces some "higher level" than others; the highest-level piece holds the primary logic and is what you most want under test.
- **Thin wrapper vs. higher-level wrapper**: Many teams use both — a thin skin for testing plus a higher-level wrapper that presents a better interface to the application.

## Mental Models
- Think of an all-API-calls program as one big object, then apply the responsibility-separation heuristics of Ch20 to it. Even if you can't restructure immediately, naming the responsibilities improves every decision afterward.
- Use a one-paragraph plain-English description of what the code does as your extraction map: each sentence tends to name a responsibility ("receives incoming messages", "sends a message", "builds new messages from an incoming one", "wakes up periodically").
- When choosing a technique, ask "who owns the complexity?" Small API you want gone entirely → skin it. Big API you must live with → extract your responsibilities away from it.
- Nearly every system has some core logic that can be peeled away from API calls — assume it's there even when all you can see is library calls.

## Anti-patterns
- **"It's just API calls, we don't need tests"**: Many legacy nightmares started as "simple" glue code; it grows into a patchwork of untestable code where every change requires a full manual run.
- **Skinning a complicated API**: Mirroring a large API produces an enormous amount of wrapper work for little gain — that's when Responsibility-Based Extraction fits better.
- **Extracting with API-typed logic and stopping**: Responsibility-Based Extraction can leave your logic still entangled with API types (the extracted code may not be testable); recognize the residual coupling instead of declaring victory.

## Code Examples
```java
public class MailSender
{
  private HostInformation host;
  private Roster roster;

  public MailSender (HostInformation host, Roster roster) {
    this.host = host;
    this.roster = roster;
  }

  public void sendMessage (Message message) throws Exception {
    Transport transport
        = getSMTPSession ().getTransport ("smtp");
    transport.connect (host.smtpHost,
                       host.smtpUser, host.smtpPassword);
    transport.sendMessage (message, roster.getAddresses ());
  }

  private Session getSMTPSession () {
    Properties props = new Properties ();
    props.put ("mail.smtp.host", host.smtpHost);
    return Session.getDefaultInstance (props, null);
  }
}
```
- **What it demonstrates**: Responsibility-Based Extraction — the inline SMTP-sending snippet from a monolithic `main` becomes a named class with one responsibility, ready to sit behind a `MailService` interface with a `FakeMailSender` for tests.

## Reference Tables

| Circumstance | Skin and Wrap the API | Responsibility-Based Extraction |
|---|---|---|
| API size | Relatively small | More complicated |
| Goal | Completely separate dependency on third-party library | Depend on higher-level interfaces rather than low-level calls |
| Test situation | No tests, can't test through the API | Have safe extract-method tooling or confidence to extract by hand |
| Coverage result | Everything under test except a thin delegation layer | Extracted logic may remain mixed with API code and untestable |
| Cost | More work up front | Less work, but residual coupling |

Many teams use both: a thin wrapper for testing and a higher-level wrapper for a better application interface.

## Worked Example
Feathers works through a ~150-line `MailingListServer` whose `main` does everything: parse eight command-line args, open a POP3 store and INBOX via JavaMail, loop with `Thread.sleep`, and for each message build a `MimeMessage` forward (set from/reply-to/recipients, prefix the subject with `[list]`, add an `X-Loop` header) and send it over SMTP — nothing but API calls.

1. **Describe it**: "Reads config from the command line and addresses from a file. Checks mail periodically. When it finds mail, forwards it to each address."
2. **List responsibilities**: (1) receive each incoming message and feed it into the system; (2) send a mail message; (3) make new messages from each incoming one based on the roster; (4) sleep, waking periodically to check for mail.
3. **Rate API coupling**: 1 and 2 are tied to the JavaMail API; 3 uses API message classes but can be tested with dummy incoming messages; 4 is pure threading, nothing to do with mail.
4. **Target design**: `ListDriver` (timer thread) → `MailReceiver` → `MessageForwarder` → `MailSender`, with `MessageProcessor` and `MailService` interfaces between them so each class tests independently — `MessageForwarder`, the primary logic, runs in a harness against a `FakeMailSender`.
5. **Technique choice**: Skinning fails here — `Transport` comes from `Session`, and `Session` is `final`, so it can't be subclassed. With refactoring tools available, Responsibility-Based Extraction wins: the SMTP snippet becomes the `MailSender` class above.

The primary logic that was "buried and unapproachable" in `main` ends up in a testable class — four classes and two interfaces give real layering to what looked like pure glue.

## Key Takeaways
1. Never skip tests because code "just calls an API" — that's how legacy patchwork starts.
2. First step is always to identify the computational core: write down what the code really does for you.
3. Separate responsibilities by API affinity — some are inherently API-bound, some are your logic in disguise.
4. Skin and Wrap when the API is small or you want it fully quarantined; use Responsibility-Based Extraction when the API is complex and you have safe extraction support.
5. Preserve Signatures while wrapping or extracting to keep the change mechanical and safe.
6. Watch for language blockers (final classes, no subclassing) that rule skinning out before you commit to it.
7. Expect layering: the highest-level extracted class holds your primary logic — get that one under test first.

## Connects To
- **Ch14 (Dependencies on Libraries Are Killing Me)**: Skin and Wrap is the isolation move when third-party libraries are the core problem.
- **Ch20 (This Class Is Too Big...)**: Treat an all-API program as one big object and apply Ch20's responsibility-seeing heuristics.
- **Ch25 catalog — Preserve Signatures (312)**: The safety mechanic used throughout both techniques.
- **Adapter pattern / Hexagonal architecture (ports & adapters)**: Skin and Wrap is the legacy-rescue form of putting your own interface between the domain and external services.
