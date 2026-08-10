# LESSONS - auto-maintained by scripts/lessons.py

> Machine-owned. Do NOT hand-edit. Changes are overwritten on the next `lessons.py` write.
> Canonical state lives in `.specs/lessons.json`. Edit lessons only via the script.
> promote_threshold=2 distinct features · window_days=45 · quarantine_threshold=2

## Confirmed (load these at Specify/Design)

Corroborated across multiple features. Safe to apply as guidance.

_none_

## Candidates (under observation - do NOT load as guidance yet)

Seen once or not yet corroborated. Tracked, not trusted.

### L-001 - Quando um AC exige ORDEM (validar antes de abrir arquivo, checar antes de gravar), escreva uma assertion que exercite o caminho na ordem errada — uma execução manual bem-sucedida não distingue as duas ordens e o mutante sobrevive.
- signal: `surviving_mutant` · recurrence: 1 feature(s) · scope: `scripts` · harmful: 0
- features: inertia-parity-fix-defects
- evidence: M3 jira_evidence_comment.py:180 (scripts)
- last seen: 2026-08-10T23:29:40Z

### L-002 - AC sobre um modo de execução (--dry-run, --check, flag que desliga rede) precisa de assertion própria: provar por execução manual deixa o modo livre para regredir sem que nenhum gate perceba.
- signal: `spec_precision_gap` · recurrence: 1 feature(s) · scope: `scripts` · harmful: 0
- features: inertia-parity-fix-defects
- evidence: IPFIX-04 (scripts)
- last seen: 2026-08-10T23:29:46Z

## Quarantined (failed when applied - ignore)

A confirmed lesson that recurred alongside failure. Kept for the maintainer to review.

_none_
