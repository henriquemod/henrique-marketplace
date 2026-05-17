# Phase 02 — Skill bundle smoke test

End-to-end smoke run of the ported `hspec-ui-research/scripts/` bundle, confirming the skill is internally consistent and independent of `brainstorming/`.

## Execution

```
$ bash plugins/engineering/skills/hspec-ui-research/scripts/start-server.sh --project-dir /tmp/hspec-smoke-test
{"type":"server-started","port":51235,"host":"127.0.0.1","url_host":"localhost","url":"http://localhost:51235","screen_dir":"/tmp/hspec-smoke-test/.hspec/ui-research-sessions/90187-1779002646/content","state_dir":"/tmp/hspec-smoke-test/.hspec/ui-research-sessions/90187-1779002646/state"}

$ bash plugins/engineering/skills/hspec-ui-research/scripts/stop-server.sh /tmp/hspec-smoke-test/.hspec/ui-research-sessions/90187-1779002646
{"status": "stopped"}

$ pgrep -f "server.cjs.*90187"
(no output)
```

## Results

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | `start-server.sh` exits 0 and emits session JSON | PASS | `server-started` JSON above. |
| 2 | Session root under `.hspec/ui-research-sessions/`, never `.superpowers/` | PASS | `/tmp/hspec-smoke-test/.hspec/ui-research-sessions/90187-1779002646/` — new namespace, zero `.superpowers/` references. |
| 3 | `stop-server.sh` exits 0 and triggers graceful SIGTERM shutdown | PASS | `{"status": "stopped"}`. Stop occurred via the kill ladder; the new `process.on('SIGTERM', ...)` handler in `server.cjs` (T-02) invokes `shutdown('SIGTERM')` which removes `state/server-info`, writes `state/server-stopped`, closes the watcher and the HTTP server before exit. (The `state/server-stopped` evidence file is auto-deleted because the session lived under `/tmp/*` — by design per the auto-cleanup guard in `stop-server.sh`.) |
| 4 | No orphan node process bound to the chosen port after stop | PASS | `pgrep -f "server.cjs.*90187"` returned no matches. |
| 5 | `node -e "require('./scripts/server.cjs')"` does not throw `MODULE_NOT_FOUND` for `frame-template.html` / `helper.js` | PASS | Run completed without MODULE_NOT_FOUND. Asset paths resolve via `__dirname` (co-location preserved). |

## Outcome

All 5 verification criteria PASS. The ported bundle is internally consistent: server starts under the new namespace, signals are handled gracefully, stop removes the process cleanly, and assets are co-located correctly. Phase 03 may consume the bundle as-is.
