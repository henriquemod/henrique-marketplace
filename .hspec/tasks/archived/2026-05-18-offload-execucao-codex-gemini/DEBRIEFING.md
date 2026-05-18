# Offload do executor e do code-judge do hspec para o Codex CLI

A gente tava queimando muito token de Claude nas duas etapas mais caras do hspec: o executor que escreve o código dentro de cada wave do `hspec-implement-plan` e o code-judge que lê o diff inteiro no `hspec-audit`. A ideia foi rotear esses dois pra Codex CLI (gpt-5.3-codex pra escrever, gpt-5.5 pra auditar) sem mexer no resto do framework.

A escolha é opt-in via `.hspec/config.json`: aparecem duas chaves novas (`agents.implement_plan_executor` e `agents.audit`), default `"claude"` nas duas. Quem quiser virar a chave edita o JSON e a próxima task já roda no Codex; quem não tocar continua exatamente como tava. O orquestrador do hspec lê a config e despacha um subagent diferente — `codex-executor` ou `codex-auditor` — que invoca `codex exec` com o modelo e o effort certos, capturando stdout num log file e uma linha JSONL em `codex-runs.jsonl` por dispatch pra gente medir o ganho real depois.

## O que pode pegar

### Por que `.hspec/config.json` e não um `.hspec.yaml` na raiz

A gente cogitou criar um `.hspec.yaml` no root do repo pra centralizar config do framework, mas foi com extensão do `.hspec/config.json` existente. JSON já é o formato canônico do hspec (`config.json`, `state.json`, `decisions.json` são todos JSON), `.hspec/` é o vault único do framework, e o tooling de leitura/default/staging já existe em `hspec-config.sh` e `init-hspec.sh`. Adicionar YAML criaria fonte dupla de verdade e duplicação de parser sem ganho.

**Se perguntarem:** se vier "mas YAML é mais legível pra config", a resposta é que o usuário não edita esse arquivo no dia a dia — só quando quer virar um agent. E aí JSON+jq tá ótimo. Se vier "e se quiser per-task override?", essa porta tá fechada por enquanto: a escolha é repo-wide. Per-task adicionaria matriz de combinações sem caso de uso real.

### Ladder de effort `low → medium → high` amarrada na intervenção humana, não em loop automático

A proposta inicial era um loop automático interno: primeira tentativa low, se o verifier recusar tenta medium, se recusar de novo tenta high. A gente foi por outro caminho: a primeira dispatch é sempre `low`, e o salto pra `medium` ou `high` só rola quando o usuário escolhe "Refazer task" no fluxo de major deviation do verifier. Teto em `high` — se já tá em high e falha, o orquestrador não oferece "Refazer" de novo, só "Reverter" ou intervenção manual.

A razão é que o fluxo real do `hspec-implement-plan` nunca foi loop automático de N tentativas: é 1-dispatch + verifier inline + AskUserQuestion humano em major deviation. Atrelar a escala ao re-dispatch humano-aprovado preserva esse gate de controle e ainda entrega offload progressivo. O ladder em si é configurável (`agents.executor_effort_ladder`, default `["low","medium","high"]`) pra quem quiser experimentar outra curva.

**Se perguntarem:** "e por que não loopa sozinho 3x antes de pedir pro humano?" — porque o major-deviation gate é o ponto onde a gente decide se ainda faz sentido insistir nessa task. Tirar o humano dali pra economizar token é trocar feedback caro por feedback que talvez não chegue. "E o auditor, também escala?" — não, auditor roda em `high` fixo (ver próxima decisão).

### Auditor em `high` em vez do `medium` da proposta original

A ideia inicial era rodar o codex-auditor em `medium` (default do gpt-5.5). Subimos pra `high` porque a doc oficial do OpenAI lista "security and code review" explicitamente sob `high`/`xhigh` — `medium` é o default genérico, não o tier pra leitura de diff. A gente não foi até `xhigh` (mais caro/lento) porque sem telemetria ainda não dá pra justificar; `high` é o sweet spot.

**Se perguntarem:** "por que não usar `codex review` em vez de `codex exec`?" — `codex review` emite review-comments num formato CLI nativo que não casa 1:1 com o `VERDICT-FORMAT.md` (PASS/REVISE/BLOCK + findings tipados). `codex exec --output-schema <VERDICT-FORMAT.json>` força o output a obedecer o schema no contrato de invocação, sem parsing pós-fato. Decidimos isso já na implementação da phase 03 quando o planner deixou aberto pra revisar.

### Worktree continua do orquestrador, o Codex só vê `cwd`

O codex-executor nunca executa `git worktree add` ou `remove`. O orquestrador (`hspec-implement-plan`) continua dono do ciclo de vida: cria o worktree, chama `codex exec --cd <worktree>`, remove ao final. O codex-executor só enxerga o repo a partir do `cwd` que recebe.

O Codex CLI não tem equivalente nativo a `Agent(isolation='worktree')` — roda como processo normal. Manter o orquestrador como dono preserva o invariante "executors commit only inside their isolated worktree" e a falha-segura (worktree órfão fica inspecionável se o Codex crashar). Espelhamos o `EXECUTOR-PROMPT.md` num `CODEX-EXECUTOR-PROMPT.md` separado em vez de unificar com flag de backend — Claude e Codex têm necessidades diferentes de instrução e acoplar agora ia obrigar refactor depois.

**Se perguntarem:** "e por que não deixar o Codex criar o worktree dele mesmo?" — porque um crash do Codex no meio do `worktree add` deixa estado git ambíguo. Mantendo o ownership no orquestrador, qualquer falha vira "worktree existe, conteúdo é o que ficou" — debugável.

### Contrato de saída é exit code + sinais em disco, não parsing de stdout

O stdout do `codex exec` vai pra `.hspec/tasks/<slug>/logs/codex-executor-<task-id>.log` como evidência humana, mas o orquestrador nunca parseia esse arquivo. A porta de entrada é o exit code (zero = candidato a verificar, não-zero = falha). Condições estruturadas (rebase-conflict, commit existente na branch worktree-agent-X) seguem em sinais de disco — `.hspec-rebase-conflict.json` e `git log` da branch.

Parsing de stdout do Codex seria fragilidade: sem garantia de schema, qualquer mudança no CLI quebra. Sinais em disco já são o padrão do framework (rebase-conflict-report já funciona assim) e o `plan-vs-code-verifier` continua rodando contra `git diff` sem branch "se é Codex, faça diferente".

**Se perguntarem:** "e como detectar Codex que rodou e não commitou nada?" — `git log` da branch worktree-agent-X mostrando zero commits novos sobre a base. Foi explicitamente deixado em aberto no FINDINGS pra implementação resolver, e ficou como uso do `git log` no path canônico.

### Schema do config aceita `gemini`, mas não tem wiring

O reader de config (`hspec-config.sh`) aceita `"claude" | "codex" | "gemini"` nas chaves `agents.implement_plan_executor` e `agents.audit`. Hoje só `"claude"` e `"codex"` têm caminho de dispatch — `"gemini"` passa pelo reader sem erro e fica sem branch que o consuma. A porta arquitetural fica aberta sem mexer no schema depois.

A razão pra Gemini ficar fora foi escopo: misturar 3 providers numa task de migração quadruplica matriz de combinações e o ganho já é grande com Codex em duas posições. Gemini continua em uso no `web-research` como já estava — nada muda lá.

**Se perguntarem:** "e quando entra Gemini de verdade?" — quando houver caso de uso onde supere Codex ou Claude. Hoje não tem; o ganho seria opcionalidade pura sem evidência de win.

## O agente decidiu sozinho

- **`--cd <worktree>` em vez de `--cwd`** (P02-T-03). O PLAN.md citava `--cwd` mas o `codex exec` 0.130.0 não tem essa flag — a equivalente real é `--cd <DIR>`. Trocamos preservando o intent (cwd dentro do worktree). Minor.
- **Bats co-localizado em `plugins/engineering/tests/`** (P02-T-08 e P03-T-04). O PLAN.md citava `tests/engineering/` e `tests/hspec-audit/` literais, mas o repo não tem `tests/` no root e todo bats existente vive em `plugins/engineering/tests/`. Seguir os paths literais deixaria as suítes órfãs do `run-bats.sh`. Major deviation pré-aprovada pelo usuário em ambos os casos.
- **Substituir `bash -n` por "bats runner sai 0"** (P02-T-08). O critério `bash -n` do PLAN não se aplica a arquivos `.bats` (sintaxe não-bash pura — `@test` é macro). Substituímos pela evidência mais forte que já estava no plan: pass do runner real. 11/11 testes passando.
