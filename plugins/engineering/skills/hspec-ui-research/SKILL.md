---
name: hspec-ui-research
description: UI research gate paralelo — dispara Codex em background para a vertente programática e conduz o visual companion (foreground, subset etapas 2-4 de brainstorming) para a vertente visual. Sintetiza ambos em UI-RESEARCH.md. Não transiciona status. A partir da fase 03, hspec-create-plan bloqueia até este gate ter rodado quando state.json.ui.required é true.
---

> **Language:** Durable artifacts in this skill are authored in en-US per [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md). pt-BR exceptions are listed there.

# /engineering:hspec-ui-research

## Visão geral

Skill irmã de `/engineering:hspec-research` dedicada à dimensão **UI / frontend** de uma task hspec. Diferente da skill programática, esta tem **duas vertentes que rodam em paralelo**:

- **Programmatic** — Codex em modo background, lendo TASK.md/FINDINGS.md/decisions.json + caminhos frontend, produz relatório estruturado seguindo `UI-RESEARCH-PROMPT.md`.
- **Visual** — companion server local com browser surface, conduzido pelo agente em foreground seguindo o subset _etapas 2-4_ do bundle brainstorming, conforme guia detalhado em `VISUAL-COMPANION.md`.

Por D11 esta skill **não transiciona status da task** — a task continua `grilled` antes, durante e depois.

## Identidade e invocação

- Nome do comando: `/engineering:hspec-ui-research`
- Argumento opcional: task slug. Quando omitido, lê `.hspec/state.json.active_task`.
- Auxiliares (mesmo diretório da skill): `VISUAL-COMPANION.md`, `UI-RESEARCH-PROMPT.md`, `scripts/start-server.sh`, `scripts/stop-server.sh`, `scripts/server.cjs`, `scripts/helper.js`, `scripts/frame-template.html`.

## Pré-condições

1. Existe `.hspec/tasks/<slug>/` para o slug ativo (ou passado).
2. A skill executa mesmo quando `state.json.ui.required` é `false` — escape hatch documentado em D4. A flag é introduzida em phase 03; nesta fase a ausência da chave é tolerada (skill roda silenciosamente).
3. **Não** é exigido status específico — diferente de `/engineering:hspec-research`, esta skill não asserta `grilled`. A task permanece em `grilled` durante toda a execução (D11). Nenhum `hspec-state.sh assert` ou `transition` é invocado.

## Step 1 — Dispatch Codex em background (programmatic track)

Invoque o dispatcher em modo background com o prompt auxiliar deste skill:

```
plugins/engineering/scripts/research-dispatch.sh --background \
  --prompt plugins/engineering/skills/hspec-ui-research/UI-RESEARCH-PROMPT.md \
  --output-dir .hspec/tasks/<slug>/ui-research/programmatic/ \
  --reasoning-effort low
```

O dispatcher persiste o exit code no stamp file `.done` dentro do output dir (convenção herdada do gate de research em commits anteriores — vide D7). Você não bloqueia esperando: prossegue imediatamente para o Step 2 enquanto o Codex roda.

Briefing entregue ao Codex inclui: TASK.md, FINDINGS.md, decisions.json, ADRs sob `docs/adr/`, e os caminhos frontend que o agente detectou no codebase (componentes, design tokens, etc.). O UI-RESEARCH-PROMPT.md descreve em detalhes o schema de saída e as 4 seções fixas.

## Step 2 — Visual companion (foreground, etapas 2-4 do brainstorming)

Leia `VISUAL-COMPANION.md` como guia completo de quando e como invocar o companion. **Esta SKILL.md inlina apenas o subset etapas 2-4 do bundle brainstorming**, por decisão D6:

- **(2) Oferta como mensagem própria.** Apresente o visual companion como uma mensagem dedicada — não escondida em meio a outras coisas.
- **(3) Uma pergunta por vez, multiple-choice quando possível.** Não despeje 5 perguntas; conduza ronda a ronda.
- **(4) Para cada decisão de design, ofereça 2-3 abordagens com trade-offs e uma recomendação.** Mostre alternativas; deixe o usuário escolher; registre o porquê.

**Explicitamente fora de escopo** desta skill: etapas 5-9 do brainstorming (design doc, spec review, handoff para `writing-plans`, hard-gate de implementação). A skill termina em síntese, não em plan/spec.

Outputs do track visual aterrissam em `.hspec/tasks/<slug>/ui-research/visual/` (notas estruturadas das decisões tomadas, screenshots/snapshots quando aplicável).

### Servidor companion (browser surface)

Quando o companion precisa da superfície gráfica, invoque `scripts/start-server.sh` relativo ao diretório desta skill:

```
plugins/engineering/skills/hspec-ui-research/scripts/start-server.sh \
  --project-dir <repo-root>
```

O server.cjs trata `SIGINT` e `SIGTERM` graciosamente (handler adicionado em T-02 desta fase) — `state/server-info` é removido e `state/server-stopped` é escrito antes do exit. O diretório persistente de sessão é `.hspec/ui-research-sessions/<session_id>` (D8 — não mais `.superpowers/brainstorm/...`); o fallback efêmero é `/tmp/hspec-ui-research-<session_id>`. Na saída invoque `scripts/stop-server.sh <session_dir>`.

## Step 3 — Stamp-file polling com timeout escalonado

Ao concluir o Step 2 (visual companion), faça polling do stamp file `.done` em `.hspec/tasks/<slug>/ui-research/programmatic/`. Intervalo de polling: **2 segundos** (concreto, não placeholder). Timeout default: **60 segundos**.

Se o timeout expirar, dispare AskUserQuestion em pt-BR com 3 opções:

- **Aguardar mais Xs** — usuário escolhe um delta (e.g. mais 60s, 120s). Retoma o polling com o novo budget.
- **Cancelar Codex e sintetizar sem ele** — o track programmatic é abandonado; a síntese em Step 4 marca a seção `## Programmatic` como `(não disponível — Codex cancelado por timeout)`.
- **Abortar gate** — exit sem produzir `UI-RESEARCH.md`. Status da task permanece `grilled` (D11).

Se o `.done` aparece com **exit code não-zero** (falha do Codex), relate o diagnóstico capturado ao usuário (scripts emitem en-US; traduzir ao surfacing) e ofereça o mesmo conjunto de 3 opções: Reexecutar / Sintetizar sem / Abortar.

## Step 4 — Síntese em `UI-RESEARCH.md`

Produza `.hspec/tasks/<slug>/UI-RESEARCH.md` na raiz da task com exatamente 2 seções top-level:

```
## Programmatic

<síntese dos arquivos em ui-research/programmatic/ — extraia bullets-chave do output do Codex, mantenha caminhos de arquivo e provenance tags [VERIFIED]/[CITED]/[ASSUMED]>

## Visual

<síntese das notas em ui-research/visual/ — decisões de design tomadas, alternativas descartadas com razão, links para snapshots/screenshots>
```

Os artefatos brutos sob `ui-research/programmatic/` e `ui-research/visual/` permanecem em disco — juntos compõem o "raw" da UI research para auditoria futura (você pode opcionalmente documentar `ui-research/raw/` como o guarda-chuva dos dois subdirs, ou simplesmente declarar isso em prosa dentro do `UI-RESEARCH.md`). Por **D5**, o gatekeeper (phase 03) checa apenas a presença de `UI-RESEARCH.md` na raiz — não o conteúdo dos subdirs.

## Step 5 — Sem mutação de status

Recapitulando D11 explicitamente: esta skill **não modifica `state.json.status` em nenhuma circunstância**. A task entra em `grilled` e sai em `grilled`. Re-entrância após interrupção (Ctrl-C no companion, falha do Codex, etc.) é tratada via o stamp file `.done` (D7) — não via status.

## Tolerância a invocação manual

Conforme questão aberta em FINDINGS resolvida nesta fase: quando o usuário invoca `/engineering:hspec-ui-research` manualmente em uma task cujo `state.json.ui.required` é `false` (ou ausente), a skill **executa normalmente** — não recusa, não muta a flag. Phase 03 pode revisitar este comportamento; phase 02 commita-se a "executar silenciosamente".

## Regras duras

- **Não** invocar `plugins/engineering/scripts/hspec-state.sh transition` em nenhum caminho.
- **Não** invocar `hspec-state.sh assert` — diferente de hspec-research, esta skill não exige status específico.
- **Não** escrever em `decisions.json` (leitura-only no Codex briefing; o agente também não muta durante a síntese).
- O único artefato canônico produzido na raiz da task é `UI-RESEARCH.md`. Os subdirs `ui-research/programmatic/` e `ui-research/visual/` existem apenas para auditoria.
- O contrato de envvars `BRAINSTORM_DIR` / `BRAINSTORM_HOST` / `BRAINSTORM_URL_HOST` / `BRAINSTORM_OWNER_PID` lidos pelo `server.cjs` permanece inalterado nesta fase — só o namespace de disco (`.hspec/ui-research-sessions/`) e os comentários humanos foram renomeados.
