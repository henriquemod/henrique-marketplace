---
description: Archive an active hspec task — moves .hspec/tasks/<slug>/ to .hspec/tasks/archived/<slug>/ and clears active_task. Escape hatch for aborting incomplete tasks; also handles the normal "archive after audit" path when the user chose to keep the task open.
---

You are orchestrating the archive step of the hspec framework. This command is the escape hatch — it can be invoked at any state to fold a task into the archive, freeing the slot for a new task.

User invoked with: `$ARGUMENTS` — usually empty, may contain an explicit `<slug>`.

Archive é ortogonal à state machine — este command NÃO consulta nem transiciona via state machine. Toda a lógica determinística (mover diretório, zerar `active_task`, lidar com colisão de slug já existente em `archived/`) vive em `plugins/engineering/scripts/archive-task.sh`.

## Step 1 — Resolver slug e confirmar com o usuário

1. Se `$ARGUMENTS` traz um slug explícito, use-o. Caso contrário, leia `.hspec/state.json` e pegue `active_task`. Se ambos vazios → aborte:

   > Nenhuma task ativa para arquivar e nenhum slug informado.

2. Leia `.hspec/tasks/<slug>/state.json` (se existir) para mostrar o status atual ao usuário.

3. AskUserQuestion:

   > Arquivar task `<slug>` (estado atual: `<status>`)?
   >
   > Os artefatos vão para `.hspec/tasks/archived/<slug>/`. Esta ação é irreversível para reabrir a task no fluxo normal. O slot fica livre para iniciar uma nova task com `/engineering:hspec-new-task`.
   >
   > - Confirmar arquivamento
   > - Cancelar

Se "Cancelar": emita "Arquivamento cancelado. Task `<slug>` permanece ativa." e encerre.

## Step 2 — Invocar archive-task.sh

Em "Confirmar", execute:

```
plugins/engineering/scripts/archive-task.sh [<slug>]
```

- Sem argumento: o script resolve o slug a partir de `.hspec/state.json` (`active_task`).
- Com argumento: arquiva o slug informado (não precisa coincidir com `active_task`).

### Flags de colisão (passe diretamente ao script quando aplicável)

Se já existir `.hspec/tasks/archived/<slug>/` (colisão de slug arquivado), o script aborta por padrão. Use uma das flags:

- `--suffix=ts` — anexa um timestamp ao destino (ex: `archived/<slug>-2026-05-16T12-30-00/`), preservando o arquivo anterior.
- `--force` — sobrescreve o destino existente em `archived/`. Destrutivo; use só quando o conteúdo prévio for descartável.

Sem flag, em colisão o script falha e o command propaga a stderr ao usuário sem mascarar.

### Propagação de erros

stderr de `archive-task.sh` é propagada as-is ao usuário (mesmas mensagens canônicas pt-BR do próprio script). Não reescreva nem traduza.

## Step 3 — Confirmar ao usuário

Em sucesso do script, emita:

> Task `<slug>` arquivada em `.hspec/tasks/archived/<slug>/`. Slot liberado.
>
> Pra iniciar uma nova task: `/engineering:hspec-new-task`.

Encerre a orquestração.

## Entry states — `shipped` e `audited` (ambos válidos)

Archive aceita **dois entry states canônicos** como ponto de entrada do fluxo "happy path":

- **`shipped`** — caminho normal pós-PR. A task passou por audit → ship (PR aberto, ticket vinculado). Transição: `shipped → archived`. O archive **preserva `pr_url` e `ticket`** no state.json arquivado, pra rastreabilidade histórica do PR/ticket que originaram a task.
- **`audited`** — **escape hatch documentado** para arquivamentos sem PR. Casos típicos: spike tasks exploratórias que não viram entrega, experimentos descartados, ou tasks cujo audit concluiu "não vale shippar". Transição: `audited → archived`. Não exige `pr_url`; campos ausentes ficam ausentes no arquivo.

Por que dois entry points? Nem toda task auditada vira PR. Forçar `shipped` como único caminho criaria fricção em fluxos legítimos de descarte pós-audit. Manter `audited` como entrada paralela preserva o archive como saída limpa pra spikes e abortos tardios, sem confundir com o escape hatch de emergência (que continua valendo de qualquer estado — ver abaixo).

Quando `pr_url` e `ticket` estão presentes no state.json da task (qualquer entry state), o archive **preserva esses campos** no destino arquivado.

## Notes

- Este command roda em qualquer estado da task (`initialized` … `audited` … `shipped`). Não há gate de state machine — archive é a saída de emergência, e `shipped`/`audited` são os entry states canônicos do happy path.
- Este command NÃO gera AUDIT.md nem DEBRIEFING.md. Pra esses artefatos, rode `/engineering:hspec-audit` antes (requer estado `implemented`).
- Tasks arquivadas ficam para referência histórica. Não há garbage collection automática — limpeza manual é escolha do usuário.
- Este command **não** dispatcha agents nem skills LLM — toda a lógica é determinística em `archive-task.sh`.
- **Sem commit terminal no caminho standalone (D3 da task `2026-05-17-evitar-state-json-sujo-apos-transicao-em-hspec-au`).** `archive-task.sh` faz `mv` de filesystem comum (não `git mv`), edita `.hspec/state.json` via `jq` direto no working tree e termina sem invocar script de commit nem assert de árvore limpa. Consequência: se a task arquivada tinha mutações unstaged no per-task `state.json` (típico após `hspec-ship`, que por D2 também não comita), elas ficam no working tree como dirt para o usuário commitar manualmente depois. O contrato D3 (`git add` explícito do per-task `state.json` para que seja absorvido pelo commit terminal do archive) NÃO se aplica mecanicamente aqui porque NÃO existe commit terminal no standalone — `git add` sem `commit` seria no-op. Quem aplica D3 é o caminho integrado `hspec-audit` Step 5/B.3, que SIM comita. Se um dia este standalone ganhar um commit terminal, o staging explícito do per-task `state.json` precisa entrar junto (mesma simetria de D3).
