# Chapter 11: Map the Scopes

## Core Idea
Break the project into scopes — integrated front-and-back-end slices that can be finished independently — discovered by doing real work, not planned up front. Scopes become the language of the project.

## Frameworks Introduced
- **Scopes**: Parts of the project bigger than tasks, much smaller than the whole, that integrate design + code and can be finished independently in a few days or less. Tracked as to-do lists, one list per scope.
- **Organize by structure, not by person**: Lists per role ("Designers", "Programmers") produce completed tasks that never add up to finished pieces. Lists per structural part (fundraiser example: Food Menu, Venue Setup, Light/Sound) show what's done at the macro level.
- **Scope discovery, not planning**: "You need to walk the territory before you can draw the map." Scopes arise from real interdependencies, discovered by working. Accurate scopes appear around end of week one / start of week two; early shuffling and renaming is normal.
- **Three signs scopes are right**:
  1. You can see the whole project; nothing worrying hides in the details.
  2. Conversations flow because scopes give the right language.
  3. New tasks land in obvious buckets.
- **Three signs to redraw**:
  1. Hard to say how "done" a scope is (unrelated tasks inside).
  2. The name isn't project-specific ("front-end", "bugs") — a grab-bag/junk drawer that never finishes.
  3. Too big to finish soon — a mini-project with all the faults of a master list.

## Key Concepts
- **The language of the project**: "After Bucket Access is done we can implement Invite Clients" — status conversations happen at scope level, pointing at finished software instead of defending individual tasks.
- **Layer cakes**: Thin, evenly distributed back-end under UI (typical information-system apps) — judge by UI surface area; integrate design and code tasks in one scope.
- **Icebergs**: Back-end far exceeds UI (or inverted: complex UI, simple model). Factor the UI (or back-end concerns) into separate scopes — and first *question* whether the complexity is really irreducible.
- **Chowder**: A list for loose tasks that fit nowhere. Keep a skeptical eye: more than 3–5 items means a scope is hiding in there.
- **Nice-to-haves (~)**: Mark discovered improvements with a leading `~`; must-haves vs nice-to-haves is the constant sorting that keeps the time box intact.

## Mental Models
- **The scope map**: Imagine an overhead view — the shaping outline, then scattered discovered tasks, then territories drawn around related work. Well-drawn scopes are the project's **anatomy**: like body parts, everyone knows their names, so you can say where the pain is.
- Scopes as **buckets you lob tasks into** — if you hesitate where a task goes, the map is wrong.

## Worked Example
**Message drafts.** A designer + programmer building draft support captured a pile of tasks after kick-off. End of week one: tasks done, nothing to show. Following "get one piece done," they carved the scope **Start New** (create a new draft) — one design task remained, then the scope was *finished*. Momentum. From the leftover tasks they teased out **Locate** (finding drafts) and **Trash** (deleting); the rest seemed to be **Save/Edit**. Digging into Save/Edit, the designer noticed it was really three things and factored out **Send** (sending the drafted message), then **Store** (persistence) and **Reply** (a special case for drafts when replying). Suddenly the whole project was visible at the macro level — no scope big enough for surprises to hide in. Locate finished after a little wiring; Send and Store progressed; a couple of tasks in Trash and Reply later, the project was done.

## Anti-patterns
- **Person/role-based lists**: Progress that never integrates.
- **Grab-bag scopes** ("bugs", "front-end"): Can never be marked done independently; file bugs under the specific scope they block instead.
- **Premature categorization**: Grouping tasks artificially before real work reveals the structure.

## Key Takeaways
1. Factor the project into scopes that integrate design + code and finish independently in days.
2. Discover scopes from real work around week one — don't plan them at kick-off.
3. Use the right/redraw signs to test your map; watch for icebergs and question their complexity.
4. Keep a small Chowder list; mark nice-to-haves with `~`.
5. Speak the project in scope names — it transforms status conversations.

## Connects To
- **Ch 10**: The first finished piece is your first scope.
- **Ch 12**: Scopes are what you plot on the hill chart.
- **Ch 13**: The `~` marking is the raw material of scope hammering.
