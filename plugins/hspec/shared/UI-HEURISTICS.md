# UI heuristics

Anchor-term regex travado em D4 — usado pelas skills `hspec-grill` (synthesis-check) e `hspec-ui-research` (trigger detection) para decidir se uma task hspec toca a dimensão UI/frontend. NAO widen, NAO adicione sinonimos como `react|vue|angular|html|style`:

```
tela|component|layout|css|tsx|jsx|ui|botão|formulário|mockup|fluxo de usuário
```

Consumo canonico: um unico `grep -E -i` sobre a concatenacao de `TASK.md`, `decisions.json` e (quando disponivel) `FINDINGS.md`. Qualquer match conta como sinal positivo de UI.
