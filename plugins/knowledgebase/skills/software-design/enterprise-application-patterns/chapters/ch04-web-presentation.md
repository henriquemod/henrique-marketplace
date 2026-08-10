# Chapter 4: Web Presentation

## Core Idea
Structure Web presentation with Model View Controller: scripts are good at interpreting requests and server pages at formatting responses, so split input handling (controller) from response rendering (view) and keep all nonpresentation logic out of both (model).

## Frameworks Introduced
- **Model View Controller (330)**: an input controller pulls information off the request, forwards the work to a model object (which does the domain logic and gathers response data), then picks a view and hands it the response data — often via an agreed spot on the HTTP session shared by controller and view.
  - When to use: essentially always for Web apps — it's the natural fit once you notice scripts suit request interpretation and server pages suit response formatting.
  - How: (1) route the request to an input controller; (2) controller delegates business logic to model objects (Transaction Script 110 or Domain Model 116 — never in the presentation); (3) controller inspects results, selects the view, and forwards control plus response data to it.
  - Why it works / failure mode: models completely separated from Web presentation are easy to modify, easy to test, and ready for additional presentations later. The classic failure is confusion over the word "controller" — hence Fowler's term *input controller*, distinct from Application Controller (379) and from use-case controllers.
- **Application Controller (379)**: an intermediate layer that owns application flow — which screens appear in which order.
  - When to use: lots of screen-ordering/navigation logic, or no simple mapping between pages and domain actions. The test: *if the machine controls screen flow you need one; if the user does, you don't.* Written presentation-independent, one can be reused across presentations sharing the same flow.
- **View patterns — Template View (350), Transform View (361), Two Step View (365)**: two decisions — Template vs. Transform, and single-stage vs. two-stage.
  - Template View: write the page in HTML with embedded markers for dynamic content (ASP, JSP, PHP). Powerful and flexible, but full programming languages in pages breed messy, unmaintainable code — stay disciplined, push logic into helper objects.
  - Transform View: a transform program (typically XSLT) over model data; very effective when domain data is XML or easily converted; the input controller picks the stylesheet.
  - Two Step View: first stage produces a *logical screen* from domain data (one per screen), second stage renders it to HTML (one for the whole application). Use when screens share a basic layout, when multiple front-end customers skin one application (airlines fronting a shared reservation system), or for multiple output devices (browser vs. palmtop) — limited by whether a common logical screen exists at all (browser vs. cell phone usually can't).
- **Input controller patterns — Page Controller (333) and Front Controller (344)**:
  - Page Controller: one input controller per page — more precisely per *action* (button or link); in the simplest case the server page itself doubles as controller, though a separate object is often cleaner.
  - Front Controller: one object handles *every* request, interprets the URL, and creates a handler object per request type — centralizes all HTTP handling and avoids reconfiguring the Web server when the site's action structure changes.

## Key Concepts
- **Script**: a program (CGI, Java servlet) with functions/methods handling the HTTP call — reads the request object, writes the response as a stream.
- **Server page**: a program structured around the returned text page — HTML with embedded scriptlets (PHP, ASP, JSP); great for "show album #1234", messy once display decisions depend on input.
- **Input controller**: MVC's controller renamed to dodge the overloaded word — handles the request and decides what to do with it (two responsibilities worth separating).
- **Model**: the domain objects doing the real work, fully ignorant of the Web presentation.
- **View**: the component turning model/response data into the response page.
- **Logical screen**: Two Step View's intermediate, presentation-neutral screen representation.
- **Action**: a button or link — the true unit a Page Controller maps to (usually, but not always, one per page).
- **Helper object**: where Template View logic goes so pages stay clean.

## Mental Models
- Use a script for what comes *in* and a server page for what goes *out* — MVC is just this old observation formalized.
- The Application Controller test: machine drives the screen flow → you need one; user can visit any screen in any order → you don't.
- Think of Two Step View as centralizing "what HTML we emit" in one place: change one second-stage object, change every screen on the site — but only if a shared logical screen structure exists (design-heavy sites won't have one).
- Think of a Page Controller per *action*, not per page; reach for Front Controller when you want all HTTP handling in one object.

## Anti-patterns
- **Business logic in server pages**: full languages embedded in HTML make messy, hard-to-maintain code — discipline plus helper objects, or don't use server pages as views.
- **Model coupled to the presentation**: the first and most important reason for MVC is total separation; without it you can't test the logic properly or add another presentation.
- **Misreading "controller"**: conflating input controller (MVC 330), Application Controller (379), and use-case controllers leads to wrong designs — most pre-Web MVC presentations got it wrong.
- **Application Controller by default**: if the user can see any screen in any order, the extra layer buys nothing.
- **Two Step View on design-intensive sites**: where every screen is visually unique, no good logical screen structure exists and the pattern fails.

## Code Examples
(No code in this chapter — it's a discussion of pattern choices.)

## Reference Tables

Pattern-selection summary (synthesized from the chapter's advice):

| Decision | Option | Choose when |
|---|---|---|
| View style | Template View (350) | Page-structured HTML with markers; needs discipline + helpers |
| View style | Transform View (361) | Domain data is XML or easily converted; XSLT-style transforms |
| View stages | Single stage | One view per screen; visually independent screens |
| View stages | Two Step View (365) | Shared layout across screens; multi-brand front ends; multiple devices with a common logical screen |
| Input controller | Page Controller (333) | One controller per action/page; simplest, can be the server page itself |
| Input controller | Front Controller (344) | Centralize all HTTP handling; URL interpreted by one object spawning per-request handlers |
| Flow | Application Controller (379) | Machine-driven screen flow or no page↔action mapping |
| Flow | None | User-driven navigation |

## Worked Example
Request lifecycle under MVC (Figure 4.1): a request arrives at the input controller, which pulls information off the request and forwards the business work to a model object. The model talks to the data source, does everything the request asked, and gathers the response data. Control returns to the input controller, which examines the results, decides which view should display the response, and passes control plus data to it — commonly by parking the data in an agreed place on the shared HTTP session rather than a direct call. Contrast the two view topologies: single stage (Figure 4.2) has one view per screen rendering domain data straight to HTML; two-stage (Figure 4.3) has a first-stage view per screen producing a logical screen, and a single second-stage view rendering all logical screens to HTML — so one airline front end differs from another only in its second stage.

## Key Takeaways
1. Apply MVC to every Web app: separated models are easier to modify, easier to test, and reusable across presentations — especially vital when the view is a server page.
2. Split the input controller's two jobs — handling the HTTP request and deciding what to do with it — even a server page can delegate the deciding to a helper.
3. Choose Template View for HTML-shaped work with discipline, Transform View when data is XML-friendly; procedural-script views end up imitating one of the two anyway.
4. Add Two Step View only when screens share a logical structure; the payoff is site-wide HTML changes and multi-front-end/multi-device support from one second stage.
5. Add an Application Controller only when the machine controls screen flow.
6. Front Controller centralizes HTTP handling so the site's action structure can change without Web server reconfiguration.

## Connects To
- **Ch 1**: this is the presentation layer of the three-layer scheme, with the dependency rule making models Web-ignorant.
- **Ch 2**: the model delegates to Transaction Script (110) or Domain Model (116); use-case controllers there are yet another "controller" to keep distinct.
- **Ch 14**: catalog write-ups of MVC (330), Page Controller (333), Front Controller (344), Template View (350), Transform View (361), Two Step View (365), Application Controller (379).
- **Ch 18**: Service Stub-style testability arguments echo here — separated models are the testable ones.
