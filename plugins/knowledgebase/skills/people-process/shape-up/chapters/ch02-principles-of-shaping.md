# Chapter 2: Principles of Shaping

## Core Idea
Shaped work sits at the right level of abstraction between two failure modes: wireframes (too concrete, kills creativity and estimation) and words (too abstract, nobody knows what it means). It has three properties: rough, solved, and bounded.

## Frameworks Introduced
- **The three properties of shaped work**:
  1. **It's rough** — visibly unfinished, so designers and programmers see the open spaces where their contributions go. Work that's too fine too early commits everyone to the wrong details.
  2. **It's solved** — thought through at the macro level; all main elements are there and connect. Open questions and visible rabbit holes have been removed.
  3. **It's bounded** — it says what *not* to do; a specific appetite limits scope and tells the team where to stop.
  - When to use: As the acceptance test for whether work is ready to bet on.
- **Two tracks**: Shaping runs on a separate track from building. During any cycle, teams build previously shaped work while shapers work on future candidates. Shaping-track work stays private until a bet is made, so it can be shelved or dropped freely.
- **The four steps of shaping**: (1) Set boundaries, (2) Rough out the elements, (3) Address risks and rabbit holes, (4) Write the pitch.

## Key Concepts
- **Wireframes are too concrete**: Over-specifying leaves designers no room and makes estimation *harder* — pixel-perfect specifics hide implementation complexity, and non-variable scope blocks reconsidering costly decisions.
- **Words are too abstract**: "Build a calendar view" gives no basis for trade-offs; under-specified projects grow without bounds.
- **Who shapes**: Shaping is primarily design work — interaction design from the user's perspective — but requires technical literacy (judge what's possible/easy/hard) and strategic thinking (what are we solving, why does it matter, what counts as success?). Generalist skill set or a pair of close collaborators.
- **Closed-door process**: Shaping is private, rough, fast-moving work — sketches nobody outside the room could interpret.

## Mental Models
- Think of shaped work as **the boundaries and rules of a game**, not a spec — countless ways to play out once the team starts.
- Use abstraction level as a dial: move it down (more concrete) only enough to make the idea evaluable and buildable.

## Worked Example
**The Dot Grid Calendar.** Customers asked Basecamp to "add a calendar" — a six-month project (drag-and-drop, multi-day spanning, month/week/day views, color coding…), yet past data showed only ~10% used calendars. Appetite: one six-week cycle — roughly a tenth of "calendar." Which tenth? Research narrowed the use case (see Ch 3), yielding the **Dot Grid**: a two-month, read-only grid; days with events get dots; a list below scrolls the day's events into view on click. Explicit trade-offs: no dragging events, no spanning multi-day pills, no color coding. The defining artifact was one rough sketch — clear about how it works and what's in/out, silent on look and feel. The shipped feature matched the concept while designers filled in every visual detail.

## Anti-patterns
- **Handing over wireframes/hi-fi mockups**: "I know you're looking at this, but I want you to re-think it" never works — concreteness biases everyone downstream.
- **One-line project definitions**: Team members become mind readers; "we'll know it when we see it."

## Key Takeaways
1. Shape at the right abstraction: rough + solved + bounded.
2. Keep shaping private and parallel to building; only bet on finished shapes.
3. Shaping mixes interface thinking, technical judgment, and business strategy — staff it accordingly.
4. Follow the four steps: boundaries → elements → risks → pitch.

## Connects To
- **Ch 3**: Step 1 — setting boundaries (appetite + narrowed problem).
- **Ch 4**: Step 2 — breadboards and fat marker sketches keep the right fidelity.
- **Ch 5**: Step 3 — de-risking the shaped concept.
