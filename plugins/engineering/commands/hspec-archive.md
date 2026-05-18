---
description: Archive an active hspec task — moves .hspec/tasks/<slug>/ to .hspec/tasks/archived/<slug>/ and clears active_task. Escape hatch for aborting incomplete tasks; also handles the normal "archive after audit" path when the user chose to keep the task open.
---

You are orchestrating the archive step of the hspec framework. This command is the escape hatch — it can be invoked at any state to fold a task into the archive, freeing the slot for a new task.

User invoked with: `$ARGUMENTS` — usually empty, may contain an explicit `<slug>`.

Archive é ortogonal à state machine — este command NÃO consulta nem transiciona via state machine. Toda a lógica determinística (cópia filtrada para o vault Obsidian, cópia para `archived/`, remoção do SRC, zeragem do `active_task`, colisão, deny-list, rollback e commit terminal) vive em `plugins/engineering/scripts/archive_impl.py`, exposto via `hspec archive task`.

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

## Step 2 — Invocar `hspec archive task`

Em "Confirmar", execute:

```
hspec archive task [<slug>] [--local] [--force | --suffix=ts]
```

- Sem `<slug>`: o SDK resolve a partir de `.hspec/state.json` (`active_task`).
- Com `<slug>`: arquiva o slug informado (não precisa coincidir com `active_task`).
- Sem `--local` e sem `SPEC_OBSIDIAN_VAULT` exportada: o SDK aborta com erro hard (vault é o destino canônico). Se o usuário não tem vault configurado e quer arquivar mesmo assim, passe `--local` para pular o vault.

### Flags de colisão

Se já existir `.hspec/tasks/archived/<slug>/` OU `<vault>/<owner>/<repo>/tasks/<slug>/` (colisão em qualquer um dos dois lados), o SDK aborta por padrão. Use uma das flags:

- `--suffix=ts` — anexa um timestamp UTC ao destino colidente (ex: `archived/<slug>-20260516T123000Z/`), preservando o arquivo anterior. Aplica-se simétrica nos dois lados.
- `--force` — sobrescreve o(s) destino(s) colidente(s). Destrutivo; use só quando o conteúdo prévio for descartável.

### Propagação de erros

O SDK emite mensagens em **en-US** (decisão #15). Esta skill traduz a mensagem para pt-BR ao surfacear ao usuário — preserve o sentido literal mas mantenha o tom canônico em português, sem inventar fatos.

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
- Este command **não** dispatcha agents nem skills LLM — toda a lógica determinística vive em `hspec archive task` (`scripts/archive_impl.py`).
- **Commit terminal owned by the SDK (decisão #10).** `hspec archive task` fecha o caminho standalone com `hspec commit run --stage archive` por padrão, deixando o working tree limpo. O commit absorve a remoção do SRC, a chegada da task em `archived/<slug>/` e o `.hspec/state.json` mutado, sem exigir staging manual do usuário. O caminho integrado `hspec-audit` Step 5 invoca o mesmo SDK com `--no-commit`, porque o pipeline de audit já tem seu próprio commit terminal (D2/D3 da task `2026-05-17-evitar-state-json-sujo-apos-transicao-em-hspec-au`).
