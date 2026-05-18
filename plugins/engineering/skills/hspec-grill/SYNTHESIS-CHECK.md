# Synthesis check protocol

Imediatamente antes de disparar o `AskUserQuestion` de fechamento ("Concluir/Continuar"), execute uma checagem deterministica que captura quais gates de pre-plan a task vai exigir. O resultado eh persistido em `state.json.{ui,research}.required` por meio de jq idempotente — ``hspec research gates`` (consumido por `hspec-create-plan`) apenas LE estas flags, nunca escreve. Este eh o UNICO ponto onde elas sao gravadas (D4).

## Heuristica UI (anchor terms travados)

Rode um unico `grep -E -i` sobre a concatenacao de `TASK.md`, `decisions.json` e `FINDINGS.md` (rascunho que voce esta prestes a escrever) procurando os anchor terms canonicos definidos em `plugins/engineering/shared/UI-HEURISTICS.md` — NAO widen, NAO adicione sinonimos.

Match → sinal positivo para UI.

## Heuristica Research

Reusa o precedente ja documentado em [FINDINGS-FORMAT.md](./FINDINGS-FORMAT.md): a presenca da sub-secao `### Needs external research` sob `## Open for planner`, com conteudo nao-vazio, eh sinal positivo. Vazio ou ausente → sinal negativo.

## AskUserQuestion por sinal positivo

Para CADA sinal positivo, dispare uma `AskUserQuestion` pt-BR DEDICADA antes da pergunta final "Concluir/Continuar". Concretamente:

- UI positivo:
  > "Detectei sinais de que essa task toca interface (anchor terms encontrados: `<lista>`). Quer que o `/engineering:hspec-create-plan` exija o gate `/engineering:hspec-ui-research` antes de planejar?"
  > Opcoes: Sim (grava `ui.required=true`) / Nao (grava `ui.required=false`) / Pular pergunta (grava `false`).

- Research positivo: analogo, gravando `research.required`.

## Persistencia (jq idempotente, NAO novo subcomando de `hspec state`)

Para cada resposta, persista com:

```bash
TS=$(jq -r '.active_task' .hspec/state.json)
SF=".hspec/tasks/$TS/state.json"
TMP="$SF.tmp"
jq --argjson v <true|false> '.ui = (.ui // {}) | .ui.required = $v' "$SF" > "$TMP" && mv "$TMP" "$SF"
```

Para o gate de research a operacao eh analoga: `research.required = $v`.

## Zero sinais positivos

Quando nenhuma heuristica acende, grave silenciosamente `{required: false}` para AMBOS os blocos. A mutacao tem a mesma forma da lazy migration documentada em `hspec-create-plan/SKILL.md` (T-03 desta fase), garantindo que re-entrada na grill ou no create-plan permanece idempotente.

## Escape hatch (D4)

Mesmo com `required: false`, o usuario pode invocar `/engineering:hspec-ui-research` ou `/engineering:hspec-research` manualmente. As skills irmas NAO exigem a flag para rodar; ela apenas ARMAS o bloqueio em `hspec-create-plan`. Este eh o escape hatch travado em D4 e na questao "Open for planner" sobre invocacao manual com `required: false`.
