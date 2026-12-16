---
name: browsing
description: "Trigger when a real browser page must be seen or interacted with (URLs, local apps, web UIs). Not for web search or fetch."
---

# Browsing

A page that has to be seen or interacted with needs a real browser, and the
best one is the one closest to where the user is already working. Find out what
your environment offers before opening anything.

## Pick the surface

Check your own tool list and environment first, then use the first tier that
exists. Do not skip a tier without checking it.

1. **Built-in browser of the harness.** Many agentic environments (T3 Code,
   Orca, OpenCode, Cursor, Antigravity, and others) ship a browser or preview
   pane with tools to navigate, click, and screenshot. The user sees it beside
   the conversation, so always use it when it exists.
2. **Browser MCPs, connectors, or extensions.** Playwright, Chrome DevTools,
   a Chrome extension, or similar. Prefer one attached to a window the user
   can see over a headless one.
3. **Native OS browser.** `xdg-open`, `open`, or `start`. Last resort: you
   cannot see or drive the page, so use it only to hand a page to the user.

## Rules

- Never use `curl`, `wget`, or a throwaway headless script as a stand-in for a
  page that must be rendered, seen, or clicked. Raw HTML is not the page.
- Web search and fetch tools are for reading information. They do not count as
  opening a page.
- A headless browser shows the user nothing. If the user has to look at or act
  on the page, it must land on a surface they can see.
- When the user has to step in (login, 2FA, captcha, payment, approval), leave
  the page open on that same surface, say exactly what you need from them, and
  continue from there once they are done.
- If you fall back to a lower tier, say which one in one line and why.
- If no tier can do the job, say so and give the user the URL. Do not improvise.
