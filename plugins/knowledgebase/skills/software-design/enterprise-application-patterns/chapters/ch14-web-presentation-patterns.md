# Chapter 14: Web Presentation Patterns

## Core Idea
Web UIs decompose along two independent axes — who handles the incoming request (input controller) and who renders the response (view) — with MVC's presentation/model split as the non-negotiable foundation beneath both choices.

## Frameworks Introduced

- **Model View Controller (MVC)**: Splits user interface interaction into three distinct roles.
  - When to use: Always separate presentation from model except in trivial systems with no real behavior; separate view from controller only when genuinely helpful (rich clients: rarely; web front ends: commonly).
  - How: Model holds all data and behavior with zero UI machinery; view only displays; controller takes input, manipulates the model, and triggers view updates. Dependencies point one way: presentation depends on model, never the reverse. With multiple simultaneous presentations, use Observer — presentations subscribe to model change events.
  - Why it works: presentation and domain are different concerns, different skills, different libraries; the split enables multiple UIs on one model and makes nonvisual domain logic testable without GUI scripting. Failure mode: the word "controller" gets misquoted — an MVC input controller is a very different beast from an Application Controller.

- **Page Controller**: An object that handles a request for a specific page or action on a Web site.
  - When to use: Sites where most controller logic is simple; the most familiar structure — one URL, one handler.
  - How: One module (server page or script/servlet) per logical page. Responsibilities: decode the URL and form data; create and invoke model objects (pass all needed data so the model never touches the HTTP request); pick the view and forward model info to it. If a server page needs real logic, delegate to a helper object rather than accumulating scriptlets. Mix freely: server pages for simple URLs, script controllers for complex ones — forcing one style everywhere trades away more than consistency buys.

- **Front Controller**: A controller that handles all requests for a Web site.
  - When to use: Complex sites with common per-request behavior (security, i18n, user-specific views) and navigational complexity; otherwise it adds overhead over Page Controller.
  - How: Two parts — a Web handler (a class, not a server page) that pulls just enough from the URL/request to pick an action, and a Command hierarchy [Gang of Four] that executes it and chooses the view. Dispatch statically (explicit conditionals, compile-time checked, flexible URLs) or dynamically (class name from URL or a properties file — add commands without touching the handler). Commands are created per request, so no thread-safety worries in them. Wrap the handler with Intercepting Filter decorators for authentication, logging, locale — configurable at runtime.
  - Why it works: one registration point in the web server, runtime-modifiable behavior via decorators. Failure mode: adopting it just to factor out duplication — a Page Controller superclass gets you most of that for less.

- **Template View**: Renders information into HTML by embedding markers in an HTML page.
  - When to use: The view choice when page structure should drive composition and graphic designers edit pages; the mainstream option (JSP/ASP/PHP).
  - How: Author the static page normally; markers resolve to calls that insert dynamic data. Keep all real logic in a helper object per page — the page holds only marker calls. Prefer focused tags (`<highlight condition="isHighSelling">`, `<locale includes="US,CA">`) over general `<IF>`; condition on a single boolean helper property. Iteration tags are the acceptable general construct.

- **Transform View**: A view that processes domain data element by element and transforms it into HTML.
  - When to use: Team comfortable with XSLT; domain data naturally XML; testing the view without a web server matters; multiple platforms (J2EE + .NET) need one common view.
  - How: Organize around input elements, not output layout — a transform per domain element type, dispatched by recognition (XSLT template matches), order-independent. Feed the engine a DOM (skip string serialization unless crossing a wire) plus a stylesheet; write the resulting HTML to the response.

- **Two Step View**: Turns domain data into HTML in two steps: first by forming some kind of logical page, then rendering the logical page into HTML.
  - When to use: Global look-and-feel changes must be cheap, or one app serves multiple appearances (white-label sites, per-device rendering).
  - How: Stage one (per screen) extracts domain data into a presentation-oriented structure — fields, tables, rows, headers — with no HTML. Stage two (per application, or per appearance) renders that structure to HTML, concentrating every formatting decision in one place. Implement as two chained XSLT stylesheets, as logical-widget classes plus a renderer, or as templates containing only logical-screen tags.

- **Application Controller**: A centralized point for handling screen navigation and the flow of an application.
  - When to use: Wizard-style flows, screens gated by conditions or object state; the telltale is making the same flow change in many input controllers. Skip it when users can visit any screen in any order.
  - How: Input controllers ask it two questions per request: which domain command to run and which view to show, typically looked up from two collections of class/name references keyed by command plus state. Keep it free of UI machinery (no HTTP, no server-page calls) so it's testable standalone and shareable across presentations. State-machine metadata (code-loaded maps or a config file) is a natural representation.

## Key Concepts
- **Input controller**: The object that receives the web request and decides what happens — Page Controller or Front Controller.
- **Helper object**: A plain object holding a page's programming logic so the server page stays marker-only; the standard scriptlet antidote.
- **Scriptlet**: Arbitrary code embedded in a server page — Fowler's candidate for the worst code he's seen ("the same relationship to well-designed software that professional wrestling has to sport").
- **Command**: Per-request object a Front Controller dispatches to; owns the action and the view choice, handler owns only dispatch.
- **Intercepting Filter**: Decorator chain around a Front Controller handler for cross-cutting concerns (auth, logging, locale) [Alur et al.].
- **Code behind**: .NET's split of a page's handler logic into an associated class the aspx page subclasses — Page Controller without page scriptlets.
- **Logical screen / presentation-oriented structure**: Two Step View's intermediate form — display elements (field, table, row) with data but no HTML.
- **Presentation-model dependency rule**: Presentation depends on model; model knows nothing of presentation — the direction is the whole point.
- **Two-stage Web handler**: Rob Mee's variation — a degenerate handler extracts HTTP data and hands it to a framework-independent dispatcher, making the dispatcher testable without a web server.

## Mental Models
- **Two orthogonal decisions**: pick an input controller (Page vs. Front) and a view (Template vs. Transform, optionally staged as Two Step) independently — every web framework is a point in this grid.
- **Controller axis**: use Page Controller when logic is simple and URL-to-handler mapping is natural; move to Front Controller as navigational complexity and cross-cutting per-request behavior grow. They mix fine in one site mid-refactoring.
- **View axis**: Template View is organized around the output page (designer-friendly, test-hostile); Transform View is organized around the input elements (test-friendly, tool-poor). Add Two Step only when a shared logical screen genuinely fits your pages.
- **Think of Two Step View's economics as multiplication vs. addition**: 10 screens × 3 appearances = 30 single-stage views, but 10 first stages + 3 second stages. The saving grows with both factors — and evaporates on design-heavy sites where each page must look different.
- **Application logic vs. domain logic smell test**: "show extra screen if applicant smokes" can live in an Application Controller when rare; when such rules multiply, drive them from the Domain Model instead.

## Anti-patterns
- **Scriptlet-laden server pages**: A page is a poor program module — you lose structure, nonprogrammers can't edit it, and domain logic leaks into and duplicates across views.
- **General `<IF expression=...>` template tags**: Turns the template into a programming language with all the scriptlet problems; use focused tags conditioned on one boolean helper property.
- **All-server-pages or all-scripts dogma**: Uniformity buys less than it costs — simple URLs get scriptlet-laden pages or complex ones get pass-through boilerplate.
- **Model objects touching the HTTP request**: Pass extracted data in; servlet-dependent code belongs in a separate helper, never the model class.
- **Application Controller wired to UI machinery**: Direct HTTP/session access kills standalone testing and multi-presentation reuse.
- **Sharing mutable objects across Front Controller commands**: Fresh commands per request are thread-safe; shared model objects are not automatically so.

## Code Examples
```java
class FrontServlet...
  public void doGet(HttpServletRequest request, HttpServletResponse response)
      throws IOException, ServletException {
    FrontCommand command = getCommand(request);
    command.init(getServletContext(), request, response);
    command.process();
  }
  private FrontCommand getCommand(HttpServletRequest request) {
    try {
      return (FrontCommand) getCommandClass(request).newInstance();
    } catch (Exception e) { throw new ApplicationException(e); }
  }
  private Class getCommandClass(HttpServletRequest request) {
    final String commandClassName =
      "frontController." + request.getParameter("command") + "Command";
    try {
      return Class.forName(commandClassName);
    } catch (ClassNotFoundException e) {
      return UnknownCommand.class;   // Special Case (496) instead of error checks
    }
  }
```
- **What it demonstrates**: Front Controller's whole job — dynamic dispatch by class-name convention to a per-request Command, with Special Case absorbing bad input.

## Reference Tables

| Decision | Option | Choose when |
|---|---|---|
| Input controller | Page Controller | Simple controller logic; natural URL-per-page structure; familiar to the team |
| Input controller | Front Controller | Navigational complexity; cross-cutting per-request behavior; runtime decoration; single web-server registration |
| View | Template View | Designers compose pages; good HTML tooling; discipline available to keep logic in helpers |
| View | Transform View | XML-shaped domain data; view testability without a web server; cross-platform rendering |
| View staging | Single stage | Each page's look is independent; design-heavy sites |
| View staging | Two Step View | Site-wide consistency, cheap global restyling, or multiple appearances/devices over one logical screen |
| Flow logic | In input controllers | Free navigation, little state-dependent flow |
| Flow logic | Application Controller | Wizard flows, state-dependent screens, duplicated flow changes across controllers |

## Worked Example
The asset-management Application Controller: an asset is either On lease or In Inventory, and the response to a `return` or `damage` command depends on that state (return while In Inventory is an illegal action; damage shows different capture pages per state). A Front Controller services each request by asking the Application Controller for a DomainCommand (looked up in a map-of-maps keyed by command string then asset status, fetched by reading the asset's status from the domain), running it, then asking again for a view string it turns into a JSP URL. The state machine is loaded as data — `addResponse("return", AssetStatus.ON_LEASE, GatherReturnDetailsCommand.class, "return")` and three siblings — so flow changes are table edits, not controller surgery, and the controller itself never touches servlet machinery.

## Key Takeaways
1. Separate presentation from model always; separate view from controller only where it pays — on the web it usually does, in rich clients it usually doesn't.
2. Choose input controller and view independently: Page vs. Front Controller is about navigational complexity; Template vs. Transform View is about team tooling and testability.
3. Whatever logic a server page needs, put it in a helper object; the page itself gets only markers and focused tags conditioned on single boolean properties.
4. Start with Page Controller; a superclass captures most duplication people adopt Front Controller for — upgrade when you need runtime decoration or dynamic command dispatch.
5. Reach for Two Step View only when a logical-screen abstraction genuinely covers your pages; it trades design freedom for one-place appearance control.
6. Add an Application Controller when flow changes force edits in many controllers; keep it UI-free so it stays testable and reusable across presentations.
7. Test-hostility is a real cost: Template Views need a running web server; Transform Views and UI-free dispatchers/Application Controllers run in a plain test harness.

## Connects To
- **Ch 4 (Web Presentation)**: The narrative companion — walks the same controller/view decision axes and when to make each choice.
- **Ch 9 (Domain Logic)**: Controllers invoke Transaction Script, Domain Model, or Table Module; the model half of MVC is whatever you chose there.
- **Ch 15 (Distribution)**: Data Transfer Object supplies the serializable/XML input Transform View and Two Step View consume.
- **Ch 18 (Base Patterns)**: Layer Supertype hosts shared controller flow (the .NET template method); Special Case handles unknown commands; Gateway-style separation echoes the helper discipline.
