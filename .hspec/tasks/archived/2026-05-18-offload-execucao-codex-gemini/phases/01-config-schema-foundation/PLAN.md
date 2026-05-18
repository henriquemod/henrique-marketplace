---
plan_id: 2026-05-18-offload-execucao-codex-gemini/phase-01
task_slug: 2026-05-18-offload-execucao-codex-gemini
mode: multi-phase
phase: 01-config-schema-foundation
generated: 2026-05-18
iteration: 1
---

# PLAN: Fase 01 — Fundação de schema/config para agents (Codex offload)

## Resumo

Esta fase introduz a superfície de configuração que as fases 02 (executor) e 03 (auditor) vão consumir. Ela é puramente de fundação: estende `.hspec/config.json` com o bloco `agents` (chaves `implement_plan_executor`, `audit`, `executor_effort_ladder`), atualiza o template em `init-hspec.sh`, expõe os valores via `hspec-config.sh` com getters análogos a `get use_worktrees`, adiciona suíte de teste espelhando `test_hspec_config_worktree.sh` e registra a nova superfície na documentação. Nenhuma alteração em `hspec-implement-plan` ou `hspec-audit` ocorre aqui (D1 / fora de escopo desta fase).

Hard constraints respeitados:
- Schema aceita `"claude" | "codex"` hoje e `"gemini"` como valor forward-looking (D2, D10). Apenas validação léxica — nenhum wiring para gemini.
- Defaults: `implement_plan_executor = "claude"`, `audit = "claude"`, `executor_effort_ladder = ["low","medium","high"]` (D2, D3).
- Retrocompat: tasks pré-existentes sem o bloco `agents` continuam funcionando — reader sempre retorna defaults.

## Tasks

<task id="T-01">
  <name>Estender template do init-hspec.sh com bloco agents</name>
  <description><![CDATA[
Atualizar plugins/engineering/scripts/init-hspec.sh para que, ao criar um .hspec/config.json novo, o arquivo já contenha o bloco "agents" com defaults documentados em D2/D3. A escrita continua atômica (.tmp + mv) e só ocorre quando o arquivo ainda não existe — instalações existentes NÃO devem ser mutadas (retrocompat). O JSON gerado deve conter, ao lado de use_worktrees, a chave "agents" com:
  - implement_plan_executor: "claude"
  - audit: "claude"
  - executor_effort_ladder: ["low","medium","high"]
Manter o JSON compacto/legível em uma única linha (consistente com o template atual) ou expandir para multi-linha — qualquer escolha precisa ser jq-válida.
  ]]></description>
  <files_to_touch>
- plugins/engineering/scripts/init-hspec.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
- <![CDATA[grep -q '"agents"' plugins/engineering/scripts/init-hspec.sh]]>
- <![CDATA[grep -q '"implement_plan_executor"' plugins/engineering/scripts/init-hspec.sh]]>
- <![CDATA[grep -q '"audit"' plugins/engineering/scripts/init-hspec.sh]]>
- <![CDATA[grep -q '"executor_effort_ladder"' plugins/engineering/scripts/init-hspec.sh]]>
- <![CDATA[Em diretório tmp vazio, rodar `bash plugins/engineering/scripts/init-hspec.sh` e validar `jq -e '.agents.implement_plan_executor == "claude" and .agents.audit == "claude" and (.agents.executor_effort_ladder == ["low","medium","high"])' .hspec/config.json` retorna true.]]>
- <![CDATA[Em diretório tmp com .hspec/config.json pré-existente sem bloco agents, rodar init-hspec.sh --idempotent NÃO altera o config.json (verificar via diff antes/depois).]]>
  </verification_criteria>
  <notes><![CDATA[Decisões: D2 (schema + defaults), D3 (ladder default), D10 (gemini permitido no schema, sem wiring). FINDINGS §2 Scope-In itens 1 e 2.]]></notes>
</task>

<task id="T-02">
  <name>Expor getters dos agents em hspec-config.sh</name>
  <description><![CDATA[
Estender plugins/engineering/scripts/hspec-config.sh adicionando três novos subkeys ao getter "get" (padrão estabelecido por `get use_worktrees`):

  - `get implement_plan_executor` — lê .agents.implement_plan_executor. Default "claude" quando ausente. Valores aceitos para echo verbatim: "claude", "codex", "gemini". Qualquer outro valor cai para o default "claude" (whitelist defensiva, mesmo padrão do toggle worktrees que aceita só true|false).
  - `get audit` — lê .agents.audit. Mesma whitelist: "claude" | "codex" | "gemini". Default "claude".
  - `get executor_effort_ladder` — lê .agents.executor_effort_ladder. Default ["low","medium","high"]. Saída em formato CSV simples ("low,medium,high") para consumo em bash via IFS=','. Validação: array deve ser não-vazio e conter apenas strings do conjunto {"minimal","low","medium","high","xhigh"} (alinhado a D4); se inválido, cai para o default e echo "low,medium,high".

Não introduzir novo top-level getter — manter o despachador `get <subkey>` já existente. Atualizar o cabeçalho de comentário do script listando os novos getters.
  ]]></description>
  <files_to_touch>
- plugins/engineering/scripts/hspec-config.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
- <![CDATA[grep -q 'implement_plan_executor)' plugins/engineering/scripts/hspec-config.sh]]>
- <![CDATA[grep -q 'audit)' plugins/engineering/scripts/hspec-config.sh]]>
- <![CDATA[grep -q 'executor_effort_ladder)' plugins/engineering/scripts/hspec-config.sh]]>
- <![CDATA[Em tmpdir com `.hspec/config.json` = `{}`, `bash hspec-config.sh get implement_plan_executor` imprime exatamente "claude".]]>
- <![CDATA[Em tmpdir com `.hspec/config.json` = `{"agents":{"implement_plan_executor":"codex"}}`, getter imprime "codex".]]>
- <![CDATA[Em tmpdir com valor inválido (`"agents":{"implement_plan_executor":"foo"}`), getter cai para "claude".]]>
- <![CDATA[Em tmpdir sem bloco agents, `get executor_effort_ladder` imprime "low,medium,high".]]>
- <![CDATA[Cabeçalho de comentário do script lista as três novas chaves (grep -q 'implement_plan_executor' no topo, antes da linha 'set -euo pipefail').]]>
  </verification_criteria>
  <notes><![CDATA[Decisões: D2, D3, D4 (tiers válidos do ladder), D10. Espelhar exatamente o padrão case-dentro-de-case de `use_worktrees` em hspec-config.sh:58-77.]]></notes>
</task>

<task id="T-03">
  <name>Criar suíte de teste para os novos getters</name>
  <description><![CDATA[
Adicionar plugins/engineering/scripts/test_hspec_config_agents.sh espelhando o estilo de test_hspec_config_worktree.sh (fail/pass helpers, tmpdirs descartáveis, trap de cleanup, ALL TESTS PASSED ao final). Cobertura mínima por getter:

implement_plan_executor:
  1. Default "claude" quando config.json é `{}` (sem bloco agents).
  2. Default "claude" quando bloco agents existe mas chave ausente (`{"agents":{}}`).
  3. Echo verbatim "codex" quando definido.
  4. Echo verbatim "gemini" quando definido (forward-looking; aceito léxico, sem wiring).
  5. Fallback para "claude" em valor inválido (ex.: "foo").

audit: mesmos 5 cenários (defaults claude, aceita codex/gemini, fallback claude).

executor_effort_ladder:
  1. Default "low,medium,high" quando ausente.
  2. Echo customizado válido (ex.: array `["medium","high"]` → "medium,high").
  3. Fallback para default em array vazio.
  4. Fallback para default quando contém tier inválido (ex.: `["low","ultra"]`).

Compat smoke: rodar init-hspec.sh em tmpdir limpo e validar que os três getters retornam os defaults (T-01 + T-02 integration).
  ]]></description>
  <files_to_touch>
- plugins/engineering/scripts/test_hspec_config_agents.sh
  </files_to_touch>
  <depends_on>T-01,T-02</depends_on>
  <verification_criteria>
- <![CDATA[Arquivo plugins/engineering/scripts/test_hspec_config_agents.sh existe e tem shebang `#!/usr/bin/env bash`.]]>
- <![CDATA[Arquivo está com bit de execução (chmod +x equivalente ao precedente test_hspec_config_worktree.sh).]]>
- <![CDATA[`bash plugins/engineering/scripts/test_hspec_config_agents.sh` sai 0 e imprime "ALL TESTS PASSED" na última linha.]]>
- <![CDATA[grep -cE '^pass ' no script é >= 14 (cobertura: 5 + 5 + 4 + smoke).]]>
- <![CDATA[grep -q 'gemini' no script (cenário forward-looking presente).]]>
- <![CDATA[grep -q 'executor_effort_ladder' no script.]]>
  </verification_criteria>
  <notes><![CDATA[Precedente direto: plugins/engineering/scripts/test_hspec_config_worktree.sh. Reusar mesmo padrão de trap multi-tmpdir.]]></notes>
</task>

<task id="T-04">
  <name>Documentar a nova superfície de config</name>
  <description><![CDATA[
Registrar as três novas chaves na documentação do plugin engineering. Se já existir um documento canônico de superfície de config (ex.: plugins/engineering/docs/CONFIG-SURFACE.md ou similar), estender ali; caso contrário, criar plugins/engineering/docs/CONFIG-SURFACE.md com seção dedicada. Conteúdo mínimo (pt-BR):

- Tabela ou lista das chaves: caminho JSON (`.agents.implement_plan_executor`, `.agents.audit`, `.agents.executor_effort_ladder`), tipo, valores aceitos, default, e getter correspondente em hspec-config.sh.
- Nota explícita: `"gemini"` é aceito léxico pelo schema mas NÃO é wireado nesta fase nem nas fases 02/03 — porta arquitetural aberta para futura expansão (D10).
- Nota explícita: retrocompat — `.hspec/config.json` sem bloco `agents` é válido; reader retorna defaults.
- Link/anchor para o teste (test_hspec_config_agents.sh) como referência viva.

Antes de criar arquivo novo, verificar via `ls plugins/engineering/docs/` e `grep -r 'use_worktrees' plugins/engineering/docs/` se há documento existente que cobre `use_worktrees` — se houver, estender lá.
  ]]></description>
  <files_to_touch>
- plugins/engineering/docs/CONFIG-SURFACE.md
  </files_to_touch>
  <depends_on>T-01,T-02</depends_on>
  <verification_criteria>
- <![CDATA[Arquivo de doc existe e contém grep -q 'implement_plan_executor', grep -q 'executor_effort_ladder', grep -q 'audit'.]]>
- <![CDATA[Doc menciona "gemini" e marca como forward-looking/não-wireado (grep -qi 'forward' ou 'futur' próximo a 'gemini').]]>
- <![CDATA[Doc menciona retrocompat / defaults (grep -qi 'default' e 'retrocompat\|backward').]]>
- <![CDATA[Doc cita o teste test_hspec_config_agents.sh (grep -q 'test_hspec_config_agents.sh').]]>
  </verification_criteria>
  <notes><![CDATA[Se a tooling do plugin já tiver um índice docs/ com README, adicionar entrada lá também — não obrigatório se o arquivo for descoberto via convenção. Decisões cobertas: D2, D3, D10.]]></notes>
</task>
