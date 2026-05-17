# FINDINGS: hspec-gemini-cli-web-research-subagent

## 1. Narrative thread

A dor concreta: durante grills longos, o agente do hspec faz buscas na web dentro da própria sessão Claude Code, consumindo tokens da subscription Claude num momento em que a inteligência do orquestrador é mais valiosa do que a recuperação de fatos externos. O usuário tem Gemini CLI e Codex CLI instalados localmente, ambos com subscriptions próprias e modelos com janela de 1M tokens — ideais para delegar pesquisas web densas.

A solução desenhada é uma **capability transversal** do hspec: scripts em `plugins/engineering/scripts/` que recebem um briefing curado pela skill consumidora (grill, plan-phase, audit), executam o CLI externo escolhido pelo usuário em modo headless (`gemini -p ... -o json` ou equivalente), validam o JSON contra um schema fixo, persistem o resultado em `.hspec/tasks/<slug>/research/<timestamp>-<query-slug>.json`, e devolvem.

O trigger é **híbrido com confirmação**: quando o agente de uma skill detecta que precisa de research externa, propõe via `AskUserQuestion` com um menu dinâmico construído em runtime via `command -v` — só aparecem os CLIs efetivamente instalados, com Claude interno sempre presente como opção. Default é o primeiro CLI externo na ordem `gemini > codex > claude-interno`, alinhado ao objetivo de descarregar tokens. Se o backend escolhido falhar (auth, quota, modelo indisponível), o wrapper captura stderr e oferece confirmação para fallback direto pro Claude interno — sem cascata silenciosa que poderia anular o ganho de tokens.

O contrato de I/O carrega o peso do design: a skill consumidora monta um **briefing** com pergunta principal, sub-perguntas, contexto inferido da conversa em andamento, critérios de boa resposta, e o schema JSON colado literalmente no prompt enviado ao backend. O output é JSON com `summary`, `findings[{claim, source}]`, `confidence`, e `gaps`. Se a validação falhar duas vezes, o wrapper retorna o Markdown bruto como fallback gracioso. Quando um resultado de research alimenta uma decisão travada, a decisão referencia o arquivo via `links` (ex: `"research:2026-05-17-gemini-headless"`), preservando a cadeia causal que o `hspec-audit` reconstrói depois.

Fisicamente: **só scripts, sem subagent** (decisão deliberada por simplicidade — a curadoria do briefing já acontece upstream nas skills, e o output do CLI externo já vem curado pelo modelo de 1M). A integração com as skills é via uma **skill compartilhada referenciada** em `plugins/engineering/skills/web-research/SKILL.md`, importada por uma linha curta em cada skill consumidora.

## 2. Out of scope

- Camada de subagent encapsulando a chamada do CLI (evolução futura se surgir necessidade de inteligência durante a execução).
- Configuração persistente de preferência de backend (`.hspec/config.json`, override per-repo etc.) — ordem é hardcoded `gemini > codex > claude`.
- Cascata automática entre CLIs externos no fallback (decisão 7).
- Auth/setup dos CLIs externos — responsabilidade do usuário.
- Suporte a outros CLIs além de gemini e codex (extensível depois, mas não nesta task).
- Telemetria/métricas de economia de tokens.

## 3. Open for planner

- Definir IDs exatos dos modelos 1M context disponíveis em cada CLI na época da implementação (verificar `gemini --help`, `codex --help`, docs de cada provedor).
- Definir o schema JSON final em detalhe (chaves, tipos, opcionais) — base proposta: `{summary, findings[{claim, source}], confidence, gaps}`.
- Layout interno do `research-dispatch.sh`: como roteia entre backends, como invoca cada CLI, como faz validação de JSON (provavelmente `jq` + schema check), como implementa o retry (1x) e fallback para Markdown.
- Template do `AskUserQuestion` reutilizável (texto, header, ordem das opções dado o menu dinâmico).
- Conteúdo de `plugins/engineering/skills/web-research/SKILL.md`: protocolo completo incluindo quando oferecer, como montar briefing, persistência, link em `decisions.json`.
- Modificações pontuais em `hspec-grill/SKILL.md`, `hspec-create-plan/SKILL.md` e `hspec-audit/SKILL.md` para referenciar a skill compartilhada.
- Estrutura do arquivo de briefing (JSON passado para `research-dispatch.sh`): chaves esperadas e como o schema de output é embedado.
- Decisão de plan-phase: testes — vale criar fixtures para o dispatcher ou validação é manual?

## 4. Suggested entry points

- `plugins/engineering/scripts/` — onde mora o novo `research-dispatch.sh` (e possivelmente helpers `research-gemini.sh`, `research-codex.sh`, `research-claude.sh` se a separação ajudar testabilidade).
- `plugins/engineering/skills/web-research/SKILL.md` — novo diretório de skill compartilhada.
- `plugins/engineering/skills/hspec-grill/SKILL.md` — adicionar seção curta referenciando `web-research`.
- `plugins/engineering/skills/hspec-create-plan/SKILL.md` — idem.
- `plugins/engineering/skills/hspec-audit/SKILL.md` — idem.
- `.hspec/tasks/<slug>/research/` — novo diretório de artefatos por task; entra no padrão de arquivamento existente.
- `plugins/engineering/scripts/add-decision.sh` — já suporta strings livres no campo `--links`, sem mudança necessária; verificar.
