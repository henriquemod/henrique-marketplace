# Chapter 12: Show Progress

## Core Idea
To-do counts and estimates can't show status: lists grow as teams discover work, and identical estimates hide wildly different uncertainty. The hill chart shows status without asking by shifting the question from done/not-done to unknown/solved.

## Frameworks Introduced
- **Work is like a hill**: Every piece of work has an **uphill** phase (figuring out the approach; uncertainty, unknowns, problem solving) and a **downhill** phase (execution; certainty, confidence, knowing what's left).
- **The hill chart**: Plot each scope as a dot on the hill. Managers self-serve status, compare past states to see *movement*, and spot stuck work without interrupting anyone.
  - When to use: Team updates it whenever due (a few clicks); managers check it before ever asking a status question.
- **Uphill thirds** (against backsliding): first third = "I've thought about this"; second third = "I've validated my approach"; final third = "far enough with what I've built that no other unknowns remain." Backsliding usually means someone did uphill work with their head instead of their hands.
- **Sequence: scariest uphill first**: Push the riskiest scopes over the top early, leave routine screw-tightening for last — the journalist's **inverted pyramid** applied to problem solving.

## Key Concepts
- **The tasks that aren't there**: An empty-looking list may mean done — or undiscovered work. QA at the end of a scope *adds* tasks. Outsiders can't tell which; that's why task counts mislead.
- **Estimates don't show uncertainty**: Two 4-hour tasks — one done ten times before, one never done with unclear interdependencies ("4 hours, or maybe 3 days") — are not the same risk.
- **Nobody says "I don't know"**: Teams hide uncertainty to avoid raising hands. A dot that doesn't move *is* the raised hand — and uphill/downhill language makes the talk about the work, not the person: "What can we solve to get it over the hill?"
- **Stuck dots prompt refactoring**: A dot stuck too long may mean the scope conflates independent parts — split it so each can move (and show more progress, more often).

## Mental Models
- **The dinner party**: Weeks out, no idea what to cook — bottom-left. Vegetarian guests narrow options; choosing Indian — halfway uphill ("percent complete" is a meaningless question here). Recipe picked, shopping list ready — top of the hill; *now* estimating is fair ("an hour to shop, 30 min prep, 45 cooking"). Shopping, prepping, cooking, cleanup — progressively downhill.
- Managers' killer feature is the **second-order view**: not where the work is, but how it's been moving.

## Worked Example
**The stuck "Notify" scope.** Notify sat on the hill for too long. Check-in revealed the work was fine — the scope was wrong. It bundled three independent parts: designing an email, delivering it in the back-end, and an in-app notification display. Delivery code was mostly done, email design nearly figured out, in-app display not started — no single dot position could be true. The fix: split into three scopes, each moving independently. In a real access-control project, snapshots showed scopes moving uphill while the *task count increased* — learning reduced uncertainty and surfaced more details, which is exactly what task counts misread as regress.

## Anti-patterns
- **Counting tasks or hours as status**: Lists grow with discovery; the numbers point the wrong way.
- **Numerical estimates on uncertain work**: "4 hours or maybe 3 days" written as 4 hours.
- **Head-only uphill claims**: "I'll just use that API" → backslide when reality bites. Validate by building.
- **Polishing the email template for weeks** while the geocoder (never done before) waits — work expands to fill the time available.

## Key Takeaways
1. Report status as unknown vs solved (uphill/downhill), never task counts or estimates.
2. Update the hill chart with dots per scope; let managers self-serve and watch movement.
3. Push the scariest scopes uphill first; save routine work for the end.
4. A motionless dot is a silent raised hand — investigate the unknown, or split the scope.
5. Climb the hill with your hands (build/validate), not just your head.

## Connects To
- **Ch 11**: Scopes are the units plotted on the hill.
- **Ch 13**: "All downhill" is a precondition for any rare extension.
- **Ch 9**: Self-serve status is what lets managers respect team autonomy.
