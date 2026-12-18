---
name: browsing
description: "Trigger when a real browser page must be opened, seen, interacted with, screenshotted, QA-tested, or visually verified (URLs, localhost apps, web UIs). Not for web search, HTTP fetch, or writing browser test code."
---

# Browsing

Pick the mode first (honor an explicit user-named browser tool over defaults):

- **User-facing:** The user needs to view a UI beside the conversation or act on a page directly (review, payment, approval, handoff). Use a visible user-facing tier.
- **Autonomous QA:** The agent verifies fixes, tests flows, hunts bugs, inspects console/network/a11y/vitals, or captures screenshots/recordings. Use `agent-browser`, even behind auth or CAPTCHA.
- **Mixed (verify and show):** Run QA in `agent-browser` (`--headed` if the user wants to watch), then hand off on a visible tier if needed.

## Autonomous QA (`agent-browser`)

1. Check if `agent-browser` is on `PATH`.
   - If missing, do not install it or run `npx agent-browser`. Ask whether to install (`npm install -g agent-browser`; `agent-browser install` only if no local Chrome/Chromium exists) or fall back to user-facing tiers.
   - If no user can answer, or `agent-browser` is unusable (no shell, missing engine), fall back to user-facing tiers.
2. Once per conversation, before the first browser operation, run `agent-browser skills get core` (plus `agent-browser skills get dogfood` for exploratory QA or bug hunts). Follow its session-isolation (`--session`), cleanup (`close`), and specialized-surface guidance.
3. **Auth/CAPTCHA during QA:** Stay in the same `agent-browser` session instead of switching browsers (switching browsers leaves QA logged out). Toggling `--headed` on a running session relaunches the browser and drops unpersisted state—start `--headed` when interactive auth is expected, or load `agent-browser skills get core --ref authentication` to reuse profiles, saved state, or an existing browser. `--headed` needs a local GUI display (displayless Linux spawns an invisible Xvfb); without one, reuse auth or tell the user.

## User-facing browsing

Inspect your tools and environment, then use the first tier capable of the task (check each before skipping); user-facing tasks require a visible surface:

1. **Harness built-in browser or preview pane** — visible beside the conversation.
2. **Browser MCP, connector, or extension** (e.g., Playwright, Chrome DevTools) — use a visible window when the user must see or act.
3. **Native OS browser** (`xdg-open`, `open`, `start`) — handoff only; you cannot see or drive the page.

## Rules

- Never substitute `curl`, `wget`, throwaway scripts, or web search/fetch for a rendered browser page.
- Whenever the user must view or act on a page, use a visible window for the active mode (user-facing tier or local `agent-browser --headed`). When user action or confirmation is needed (login, SSO, 2FA, CAPTCHA, payment, approval), leave the page open, state exactly what you need, and yield for the user to reply before continuing.
- When falling back to a lower tier or from `agent-browser` to a user-facing tier, state which one and why in one line.
- If no tier can do the job, say so and give the user the URL.
