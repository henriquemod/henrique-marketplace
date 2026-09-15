# LESSONS - auto-maintained by scripts/lessons.py

> Machine-owned. Do NOT hand-edit. Changes are overwritten on the next `lessons.py` write.
> Canonical state lives in `.specs/lessons.json`. Edit lessons only via the script.
> promote_threshold=2 distinct features · window_days=45 · quarantine_threshold=2

## Confirmed (load these at Specify/Design)

Corroborated across multiple features. Safe to apply as guidance.

_none_

## Candidates (under observation - do NOT load as guidance yet)

Seen once or not yet corroborated. Tracked, not trusted.

### L-001 - Check wrapped list and reference spacing in the generated PDF separately from heading spacing.
- signal: `surviving_mutant` · recurrence: 1 feature(s) · scope: `plugins/utils/skills/visual-mental-map` · harmful: 0
- features: visual-mental-map-formatting
- evidence: plugins/utils/skills/visual-mental-map/scripts/typst/report.typ:21 (plugins/utils/skills/visual-mental-map)
- last seen: 2026-09-15T19:30:48Z

### L-002 - Check legend colors in the generated PDF because correct metadata can be discarded during rendering.
- signal: `surviving_mutant` · recurrence: 1 feature(s) · scope: `plugins/utils/skills/visual-mental-map` · harmful: 0
- features: visual-mental-map-formatting
- evidence: plugins/utils/skills/visual-mental-map/scripts/typst/report.typ:134 (plugins/utils/skills/visual-mental-map)
- last seen: 2026-09-15T19:30:48Z

## Quarantined (failed when applied - ignore)

A confirmed lesson that recurred alongside failure. Kept for the maintainer to review.

_none_
