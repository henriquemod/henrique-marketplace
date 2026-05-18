---
name: hspec-pr-comments-review
description: "Resolve comentários não-resolvidos do PR de uma task hspec em estado 'shipped' — classifica cada thread com tier de confiança, aplica fixes e posta rebuttals em pt-BR sob confirmação explícita. Acione para: 'revisar comentários do PR', 'resolver feedback', 'tratar reviews', 'passar pelo PR', 'triagem de comentários', 'address PR comments'; ou quando o usuário fornecer URL/número de PR e pedir para agir sobre o feedback. NÃO acione para abrir PR (use hspec-ship), nem para criar bug a partir de issue GitHub (use github-to-jira-bug), nem quando state != 'shipped', nem para merge."
---
<required_reading>
- plugins/engineering/shared/REQUIRED-READING.md
- plugins/engineering/shared/CONTEXT-BUDGET.md
- plugins/engineering/shared/TRIGGER-SURFACE.md
- plugins/engineering/shared/GATES.md
- plugins/engineering/shared/LANGUAGE-POLICY.md
- plugins/engineering/shared/COMMIT-PROTOCOL.md
- plugins/engineering/shared/PRECONDITIONS.md
</required_reading>

> **Language:** Durable artifacts in this skill are authored in en-US per [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md). pt-BR exceptions are listed there.

# hspec-pr-comments-review

Resolve sistematicamente comentários de review não-resolvidos do PR da task hspec ativa. Para cada thread, dispara investigação especializada, atribui um veredito com tier de confiança, e — sob confirmação do usuário — aplica o fix ou posta o rebuttal em pt-BR. Cada rodada é commit-rastreada via `commit-task.sh --stage pr-review` e materializada num `round-NN.md` na pasta da task.

A skill é **idempotente**: rodar de novo sem threads pendentes não cria artefato algum nem commit. Cada rodada cria um `round-NN.md` novo (numeração contínua); cada fix vira um commit `--stage pr-review --type <fix|refactor|chore|perf>`; o `round-NN.md` final fecha a rodada com `--stage pr-review --type docs`.

## Linguagem

**Tudo postado no GitHub é em pt-BR** — replies, rebuttals, comentários. Relatórios internos ao usuário podem ser em qualquer idioma da conversa, mas o que cai no PR é sempre pt-BR.

## Pré-condições e transições de state

1. **Validar state.** Rodar `plugins/engineering/scripts/hspec-state.sh assert --expect shipped`. Se sair non-zero, relatar a diagnóstico do script ao usuário — scripts emitem em en-US; o agente traduz ao surfacing (ver [LANGUAGE-POLICY.md](../../LANGUAGE-POLICY.md)) e abortar. Sem duplicar validação em prosa: o script já produz mensagens en-US canônicas — o agente traduz ao relatar.
2. **Sem transição.** Esta skill NÃO transiciona state. A task continua em `shipped` durante toda a rodada de review e depois dela. Rodadas múltiplas são esperadas.
3. **Pré-requisitos externos.** `gh` CLI autenticado, `python3` disponível, Agent tool disponível para investigação paralela.

## Step 1 — Resolver PR alvo

Ler `.hspec/state.json` para descobrir `active_task`, depois `.hspec/tasks/<slug>/state.json` e extrair `pr_url` via `jq`:

```bash
PR_URL=$(jq -r '.pr_url // empty' .hspec/tasks/<slug>/state.json)
```

Se `pr_url` estiver ausente, `null`, vazio ou não casar com `^https://github.com/[^/]+/[^/]+/pull/[0-9]+$`, abortar com mensagem pt-BR:

> "`pr_url` ausente ou inválido no state da task `<slug>`. Rode `/engineering:hspec-ship` primeiro para abrir o PR antes de revisar comentários."

Parsear `owner`, `repo`, `pr_number` do URL.

## Step 2 — Sincronização da branch

```bash
git fetch origin
git status --porcelain
```

- Se o output de `git status --porcelain` não estiver vazio (working tree suja), abortar em pt-BR: "Working tree suja. Commit ou stash antes de rodar pr-comments-review."
- Comparar `git rev-list --left-right --count origin/<branch>...HEAD`. Se a branch local estiver atrás do remote, usar **AskUserQuestion** em pt-BR ("Branch atrás do remote por N commits. Fazer `git pull --rebase`?") com opções **Confirmar** e **Cancelar** (default: Cancelar). Se Cancelar, abortar.

## Step 3 — Fetch de threads não-resolvidos

Invocar o script bundleado:

```bash
python3 plugins/engineering/skills/hspec-pr-comments-review/scripts/fetch_unresolved_threads.py <owner> <repo> <pr_number>
```

Retorna JSON com metadata do PR (title, body, head/base, commits) e os threads não-resolvidos (comments, path, line, diff patch).

**Saída idempotente.** Se zero threads não-resolvidos, reportar em pt-BR:

> "Nenhum thread não-resolvido no PR. Nada a fazer."

e sair com sucesso. **NÃO** criar `round-NN.md`, **NÃO** commitar — a skill é idempotente nesse caso (decisão #8).

## Step 4 — Investigação paralela por thread

Para cada thread, spawnar **dois Agents genéricos em paralelo** (tipo `general-purpose`, pois `codebase-analyzer`/`thoughts-locator`/`web-search-researcher` não existem como subagent types neste marketplace). Lançar todos os pares numa única mensagem para máxima paralelização.

### Agent A — Analisador de código (papel equivalente ao `codebase-analyzer` original)

```
Analise a implementação no local abaixo em detalhe.

## Alvo
- Arquivo: <thread.path>
- Linhas: <thread.startLine ou thread.line> até <thread.line>
- Linhas originais (no review): <thread.originalStartLine> até <thread.originalLine>

## O que analisar
1. Ler o arquivo e entender o código nas linhas referenciadas.
2. Traçar fluxo de dados entrando e saindo dessa seção.
3. Identificar callers, dependências, side effects.
4. Ler arquivos relacionados (imports, tipos, testes) para o contexto amplo.
5. Anotar padrões/convenções que o código segue.

## Diff
```
<thread.diff_patch>
```

Devolva análise com referências exatas arquivo:linha.
```

### Agent B — Pesquisador de contexto (papel equivalente ao `thoughts-locator`)

```
Procure documentos de design, tickets, notas de pesquisa ou planos relacionados a:

- Título do PR: <pr.title>
- Arquivo em discussão: <thread.path>
- Palavras-chave da feature: <2-3 do título do PR e do corpo do comentário>

Liste documentos relevantes com path e resumo de uma linha.
```

**Fallback:** se o Agent retornar vazio ou falhar, o LLM principal lê diretamente o arquivo e o diff via Read/Bash. Documentado aqui como fallback aceitável — não é o caminho preferido.

### Web research opcional

Se o comentário cita docs externas, APIs de bibliotecas, best practices ou specs, spawnar um Agent adicional com instrução de web-search:

```
Verifique a alegação técnica feita no review:
- Alegação: "<trecho do comentário>"
- Contexto: <arquivo e função do código>

Encontre fontes autoritativas (docs oficiais, specs, referências reputadas) e reporte.
```

## Step 5 — Vereditos e tiers de confiança

Após todos os Agents concluírem, sintetizar findings e atribuir veredito + tier por thread.

| Tier | Significado | Ação |
|---|---|---|
| **VÁLIDO — ALTA CONFIANÇA** | Bug claro, lógica faltando ou melhoria válida, confirmado por análise de código | Aplicar fix após aprovação |
| **VÁLIDO — BAIXA CONFIANÇA** | Provavelmente válido, mas investigação inconclusiva ou contexto ambíguo | Apresentar ao usuário, recomendar revisão manual |
| **INVÁLIDO — ALTA CONFIANÇA** | Revisor entendeu errado; análise prova que implementação atual está correta | Postar rebuttal após aprovação |
| **INVÁLIDO — BAIXA CONFIANÇA** | Provavelmente OK, mas não dá pra confirmar 100% | Apresentar ao usuário, recomendar revisão manual |
| **NEEDS-CONTEXT** | Não é possível determinar — exige conhecimento de domínio, regra de negócio ou info fora do código/docs | Sinalizar ao usuário com explicação do que falta |

**Regras de confiança:** ALTA exige evidência corroborante do Agent A (fluxo de dados traçado, teste cobrindo o cenário, etc.). BAIXA quando análise é ambígua ou toca regra de negócio. NEEDS-CONTEXT quando depende de info não documentada no repo. Não inflar confiança para evitar perguntar ao usuário.

## Step 6 — Relatório consolidado e confirmação granular

Compor relatório agrupado por tier. Headers user-facing em pt-BR ("VÁLIDO — ALTA CONFIANÇA", "INVÁLIDO — ALTA CONFIANÇA", "BAIXA CONFIANÇA — Seu julgamento", "NEEDS-CONTEXT").

**Granularidade de confirmação (decisão #11):**

1. **Fixes ALTA CONFIANÇA — bloco único.** Apresentar a lista inteira com proposta de fix por item, e disparar UMA **AskUserQuestion** pt-BR com opções:
   - `Confirmar todos` — aplica todos os fixes ALTA CONFIANÇA listados.
   - `Cancelar` — não aplica nenhum.
   - `Revisar item-a-item` — entra em modo loop, uma AskUserQuestion por fix.
2. **Rebuttals ALTA CONFIANÇA — confirmação individual.** Uma **AskUserQuestion** pt-BR por rebuttal, exibindo o texto literal que será postado, com opções `Confirmar`, `Editar`, `Pular`. Replies públicas exigem confirmação fina.
3. **BAIXA / NEEDS-CONTEXT.** Sempre item-a-item, com opções `Aplicar fix`, `Postar rebuttal`, `Pular (resolvo manual)`.

Não prosseguir até resposta do usuário em cada bloco. Não inferir consentimento.

## Step 7 — Detecção da rodada

```bash
mkdir -p .hspec/tasks/<slug>/pr-review
N=$(ls .hspec/tasks/<slug>/pr-review/round-*.md 2>/dev/null | wc -l | tr -d ' ')
ROUND=$(printf "%02d" $((N + 1)))
```

Override opcional: se o usuário passar `--round=N`, usar N (com zero-pad). Útil para refazer uma rodada após `git reset`.

## Step 8 — Execução de fixes aprovados

Para cada fix ALTA CONFIANÇA aprovado (ou BAIXA CONFIANÇA cujo usuário escolheu `Aplicar fix`):

1. Aplicar a mudança no(s) arquivo(s) via Edit/Write.
2. `git add <arquivos do fix>` (nunca `git add -A`).
3. Commitar via:
   ```bash
   plugins/engineering/scripts/commit-task.sh \
     --stage pr-review \
     --type fix \
     --subject "fix(<scope>): <síntese pt-BR do que mudou>" \
     --plan-task pr-review-round-<NN>-thread-<thread_id>
   ```
   Tipos válidos para fixes: `fix`, `refactor`, `chore`, `perf` (escolher conforme a natureza). `--type` é obrigatório neste stage (decisão de planning: sem default).
4. Capturar o hash do commit (`git rev-parse HEAD`).
5. Postar reply pt-BR confirmando o fix:
   ```bash
   gh api repos/<owner>/<repo>/pulls/<pr_number>/comments/<comment_database_id>/replies \
     -f body="Resolvido em <hash>. <síntese pt-BR de uma linha do que foi feito>."
   ```
6. Adicionar reaction `THUMBS_UP` no comentário original:
   ```bash
   gh api graphql -f query='mutation { addReaction(input: {subjectId: "<comment.id>", content: THUMBS_UP}) { reaction { content } } }'
   ```
7. Resolver o thread:
   ```bash
   gh api graphql -f query='mutation { resolveReviewThread(input: {threadId: "<thread.id>"}) { thread { isResolved } } }'
   ```

## Step 9 — Execução de rebuttals aprovados

Para cada rebuttal aprovado:

1. Postar reply pt-BR com o texto exato confirmado:
   ```bash
   gh api repos/<owner>/<repo>/pulls/<pr_number>/comments/<comment_database_id>/replies \
     -f body="<rebuttal pt-BR aprovado>"
   ```
2. Adicionar reaction `EYES`:
   ```bash
   gh api graphql -f query='mutation { addReaction(input: {subjectId: "<comment.id>", content: EYES}) { reaction { content } } }'
   ```
3. **NÃO resolver o thread.** O revisor decide.

## Step 10 — Commit terminal: round-NN.md

Gerar `.hspec/tasks/<slug>/pr-review/round-NN.md` com schema rígido:

```markdown
# Round NN — <YYYY-MM-DD>

- PR: <pr_url>
- Base commit: <sha antes da rodada>
- Final commit: <sha após a rodada>
- Threads analisados: <N>

## Threads

### Thread <thread.id> — <thread.path>:<linha>

- Revisor: @<login>
- Comentário (síntese): <...>
- Verdict: <VÁLIDO/INVÁLIDO/NEEDS-CONTEXT> — <ALTA/BAIXA CONFIANÇA>
- Ação: <fix aplicado | rebuttal postado | pulado>
- Porquê: <razão pt-BR>
- Rebuttal literal postado (se houver): "<texto exato em pt-BR>"
- Commit hash (se fix): <sha>

(repetir por thread)

## Resumo

- Fixes aplicados: <N> (hashes: ...)
- Rebuttals postados: <N>
- Threads resolved: <N>
- Threads abertos (rebuttal): <N>
- Pulados (manual): <N>
```

Commitar via:

```bash
plugins/engineering/scripts/commit-task.sh \
  --stage pr-review \
  --type docs \
  --subject "docs(pr-review): round NN — N fixes, M rebuttals" \
  --plan-task pr-review-round-NN
```

## Step 11 — Push

**AskUserQuestion** pt-BR: "Push pro remote agora?" com opções `Confirmar` e `Cancelar` (default: Cancelar).

Se Confirmar:

```bash
git push origin <branch>
```

Relay the diagnostic output to the user (scripts emit en-US; translate when surfacing) em falha. Se Cancelar, lembrar o usuário de pushar manualmente.

## Step 12 — Resumo final

Imprimir resumo ao usuário em pt-BR:

- Commits criados (hashes) e se foram pushed.
- Replies postados (links para os comentários).
- Reactions adicionadas (`THUMBS_UP` em N fixes, `EYES` em M rebuttals).
- Threads resolved (somente os com fix aplicado).
- Threads deixados abertos (rebuttals — aguardando o revisor).
- Itens pulados para handling manual.

## Diretrizes (guidelines)

- **Nunca aja sem confirmação.** Toda mudança de código e toda reply pública passa por AskUserQuestion. Performance > zero perguntas é um anti-pattern aqui.
- **Sempre sincronize antes de commitar.** Branch desatualizada gera conflitos — Step 2 não é opcional.
- **Todas as replies no GitHub em pt-BR.** Sem exceção. Análise interna pode ser em qualquer idioma, mas o que sai pro PR é pt-BR.
- **Seja respeitoso em rebuttals.** O revisor agiu de boa fé. Replies construtivas, com referência a evidência (código, docs, testes), nunca dispensivas.
- **Nunca resolva thread que está sendo rebatido.** Só resolve quando há fix aplicado. Rebuttal deixa thread aberto pro revisor responder.
- **Use o sistema de confiança honestamente.** Em dúvida, BAIXA ou NEEDS-CONTEXT. Falsa certeza é pior que perguntar.
- **Aproveite a descrição do PR.** Body do PR e mensagens de commit têm intenção do autor; muitos comentários ignoram restrições já documentadas no PR.
- **Use os diff patches.** Cada thread inclui o patch. Muitos comentários são sobre a mudança, não sobre o estado atual.
- **Edge cases:**
  - Arquivo referenciado não existe mais → anote no relatório.
  - Linhas mudaram → use `originalLine`/`originalStartLine` + diff patch.
  - Thread com múltiplas idas-e-vindas → considere a conversa toda.
  - Branch do PR não checado out → ofereça checkout antes de fixar.
- **Estratégia de commit.** Default: um commit por comentário endereçado. Comentários que tocam mesma área lógica podem ser agrupados se o usuário consentir. Sempre conventional commits.
- **Idempotência.** Zero threads não-resolvidos → reportar e sair, sem `round-NN.md`, sem commit. Re-rodar a skill na mesma rodada já fechada cria a próxima rodada (NN+1) apenas se houver threads novos.

## Anti-patterns

- ❌ Resolver thread cujo veredito foi INVÁLIDO. Só o revisor resolve rebuttals.
- ❌ Postar reply em inglês. Tudo no PR é pt-BR.
- ❌ Inferir confirmação. Sem AskUserQuestion respondido = não acontece.
- ❌ Default `--type` no stage `pr-review`. Sempre explícito (fix/refactor/chore/perf/docs).
- ❌ Criar `round-NN.md` quando não há threads. Idempotência é dura aqui.
- ❌ Pushar sem perguntar. Default da AskUserQuestion de push é Cancelar.
- ❌ Usar `git add -A` ou `git add .` — sempre arquivos explícitos do fix.
