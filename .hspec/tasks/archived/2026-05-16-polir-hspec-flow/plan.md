---
plan_id: 2026-05-16-polir-hspec-flow
task_slug: 2026-05-16-polir-hspec-flow
mode: single-phase
generated: 2026-05-16
iteration: 2
---

# PLAN: polir-hspec-flow

Cobre as 7 decisões locked. Resolve os 5 itens "open for planner" da FINDINGS §3:

- **Log de dispatch**: wrapper script `dispatch-agent.sh` em `plugins/engineering/scripts/` (lookup `profile→model` por tier centralizado num único lugar). Commands chamam o wrapper antes de invocar Skill/Agent (T-04, T-05).
- **`model_tier` no frontmatter**: campo YAML `model_tier:` adicionado ao frontmatter existente de cada agent .md e cada SKILL.md (T-06).
- **Migração de tasks archived com `implementation.md`**: deixar como está (artefato histórico imutável). Apenas referências no código/templates passam a usar `IMPLEMENTATION.md` (T-07).
- **DEBRIEFING contract**: editar `DEBRIEFING-FORMAT.md` (deny-list explícita de telemetria de processo) E adicionar regra ao `debriefing-narrative-judge.md` que cita o FORMAT como source of truth (T-08, T-09).
- **Template de mensagem em `hspec-state.sh`**: estender a string já emitida pelo `assert` (e novo emit pós-`transition`) para incluir a linha "Próximo passo: rode `/clear` para limpar o contexto, depois `/engineering:hspec-&lt;próximo&gt;`." (T-02).

## Tasks

<task id="T-01">
  <name>Criar .hspec/config.json default e helper de leitura</name>
  <description>
Criar arquivo `.hspec/config.json` na raiz do repo (se ausente) com conteúdo `{"profile": "balanced"}`. Adicionar helper `read_profile()` em `plugins/engineering/scripts/lib/hspec_common.sh` que lê `.hspec/config.json` via `jq` e devolve o profile, defaultando para `balanced` se arquivo/campo ausente. Validar profile contra a lista {balanced, power, fast}; se inválido, emitir warning em stderr e usar `balanced`.
  </description>
  <files_to_touch>
    - .hspec/config.json
    - plugins/engineering/scripts/lib/hspec_common.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `jq -r .profile .hspec/config.json` imprime `balanced`.
    - `bash -c 'source plugins/engineering/scripts/lib/hspec_common.sh; read_profile'` imprime `balanced`.
    - Trocar profile pra `power` no config e re-invocar helper imprime `power`.
    - Profile inválido (`xyz`) emite warning em stderr e ainda imprime `balanced`.
  </verification_criteria>
  <notes>Decisões #3 e #4. Profile é mutável; sem migration.</notes>
</task>

<task id="T-02">
  <name>hspec-state.sh: emitir sugestão "/clear + próximo command" pós-transition e em assert</name>
  <description>
Editar `plugins/engineering/scripts/hspec-state.sh`:
1. Após `transition` bem-sucedida, emitir em stderr: `Próximo passo: rode /clear para limpar o contexto, depois /engineering:hspec-&lt;próximo&gt;.` — onde `&lt;próximo&gt;` vem de `next_command_for "$TO"` (strip do prefixo `engineering:hspec-`).
2. No branch `assert` (ramo de erro, exit 10), substituir o atual `Próximo passo: /engineering:$nxt` pela mesma frase canônica com `/clear`.
3. Centralizar a string num helper interno `emit_next_step_hint &lt;status&gt;` para evitar drift.
Quando `next_command_for` devolve vazio (estado terminal `audited`→archive já coberto; `archived` não-existe-na-state), pular a linha.
  </description>
  <files_to_touch>
    - plugins/engineering/scripts/hspec-state.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `hspec-state.sh transition --to grilling` (com task em `initialized`) imprime em stderr a linha exata `Próximo passo: rode /clear para limpar o contexto, depois /engineering:hspec-grill.`.
    - `hspec-state.sh assert --expect grilled` rodando em estado `initialized` imprime em stderr a frase com `/clear` + `hspec-grill`.
    - `grep -c "emit_next_step_hint" plugins/engineering/scripts/hspec-state.sh` ≥ 3 (definição + 2 call sites).
    - Test runner em `plugins/engineering/scripts/tests/` (se houver `hspec-state.bats`/equivalente) ainda passa; senão, criar smoke test.
  </verification_criteria>
  <notes>Decisão #7. Single source of truth da frase de próximo passo.</notes>
</task>

<task id="T-03">
  <name>Remover campo Status do template TASK.md e parar de manipulá-lo</name>
  <description>
Editar `plugins/engineering/skills/hspec-new-task/SKILL.md`: remover do template emitido para `TASK.md` a linha `**Created:** ... | **Status:** initialized` — deixar apenas `**Created:** YYYY-MM-DD`. Buscar qualquer outra referência a `Status:` em TASK.md (scripts, skills, commands) e removê-la — `state.json` é o oráculo único. Não tocar em TASK.md de tasks já existentes (archived/current) — mudança é apenas para tasks novas.
  </description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-new-task/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -n "Status:" plugins/engineering/skills/hspec-new-task/SKILL.md` retorna 0 matches no template do TASK.md (pode existir em prosa explicativa não-template — verificar manualmente).
    - `grep -rn "Status:" plugins/engineering/scripts/ plugins/engineering/commands/` não revela escrita/edição de campo Status em TASK.md.
    - Documentação na SKILL deixa claro: state.json é o oráculo; consulte via `hspec-state.sh get`.
  </verification_criteria>
  <notes>Decisão #5. TASK.md vira narrativo puro.</notes>
</task>

<task id="T-04">
  <name>Criar wrapper dispatch-agent.sh com log de dispatch + lookup profile→model</name>
  <description>
Criar `plugins/engineering/scripts/dispatch-agent.sh`. Responsabilidades:
1. Aceitar args `--agent &lt;name&gt; --tier &lt;opus|sonnet|haiku&gt;` (tier opcional; se ausente, lê do frontmatter do agent em `plugins/engineering/agents/&lt;name&gt;.md` via parse simples YAML).
2. Ler profile via `read_profile` (T-01).
3. Resolver model concreto via tabela `profile × tier → model`. Tabela canônica embutida no script (e SÓ aqui):
   - balanced: opus→claude-opus-4, sonnet→claude-sonnet-4-5, haiku→claude-haiku-4-5
   - power: opus→claude-opus-4, sonnet→claude-opus-4, haiku→claude-sonnet-4-5
   - fast: opus→claude-sonnet-4-5, sonnet→claude-haiku-4-5, haiku→claude-haiku-4-5
   (planner: nomes exatos dos modelos podem ser ajustados pelo implementador; o que importa é a tabela existir num único lugar e o formato do log).
4. Emitir em stderr exatamente: `[hspec] dispatching &lt;agent&gt; (&lt;model&gt;, profile=&lt;profile&gt;)`.
5. Imprimir em stdout uma linha `model=&lt;model&gt;` (consumível pelo caller para passar ao Task tool).
Exit codes: 0 ok; 2 args inválidos; 3 tier inválido; 4 profile inválido (já tratado em T-01 mas defensive).
  </description>
  <files_to_touch>
    - plugins/engineering/scripts/dispatch-agent.sh
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - `dispatch-agent.sh --agent plan-builder --tier opus` emite em stderr `[hspec] dispatching plan-builder (claude-opus-4, profile=balanced)` (com profile default).
    - Trocar `.hspec/config.json` para `{"profile":"fast"}` e re-rodar emite `profile=fast` e modelo correspondente da tabela.
    - `dispatch-agent.sh --agent plan-builder --tier xyz` exit 3.
    - `grep -c "profile=" plugins/engineering/scripts/dispatch-agent.sh` ≥ 1 (formato exato do log).
    - Tabela `profile×tier→model` aparece **apenas** em `dispatch-agent.sh` (`grep -rln "claude-opus-4" plugins/engineering/` mostra só esse arquivo).
  </verification_criteria>
  <notes>Decisões #2 e #3. Single source of truth do lookup.</notes>
</task>

<task id="T-05">
  <name>Integrar dispatch-agent.sh nos commands hspec</name>
  <description>
Em cada command `.md` em `plugins/engineering/commands/` (hspec-grill, hspec-create-plan, hspec-implement-plan, hspec-audit, hspec-archive, hspec-new-task), adicionar instrução para invocar `bash plugins/engineering/scripts/dispatch-agent.sh --agent &lt;agent-name&gt;` antes do Task tool call que dispara o subagent principal. O command lê o `model=...` do stdout do wrapper e passa para o Task tool. Stderr do wrapper aparece naturalmente para o usuário. Para skills, o mesmo padrão se aplica ao SKILL.md correspondente: quando o skill faz Task call, prefixar com dispatch.
Documentar no command: "commands NÃO emitem o log de dispatch por conta própria — apenas o wrapper emite".
  </description>
  <files_to_touch>
    - plugins/engineering/commands/hspec-grill.md
    - plugins/engineering/commands/hspec-create-plan.md
    - plugins/engineering/commands/hspec-implement-plan.md
    - plugins/engineering/commands/hspec-audit.md
    - plugins/engineering/commands/hspec-archive.md
    - plugins/engineering/commands/hspec-new-task.md
  </files_to_touch>
  <depends_on>T-04</depends_on>
  <verification_criteria>
    - `grep -l "dispatch-agent.sh" plugins/engineering/commands/*.md` lista todos os 6 commands acima.
    - Nenhum command emite `[hspec] dispatching` inline (`grep -L "dispatch-agent.sh" ...` e `grep "dispatching" plugins/engineering/commands/*.md` → 0 matches fora de menção ao wrapper).
    - Dry-run mental de cada command mostra a sequência: leitura profile → wrapper → Task tool com `model=` do wrapper.
  </verification_criteria>
  <notes>Decisão #3. Single dispatch path.</notes>
</task>

<task id="T-06">
  <name>Declarar model_tier no frontmatter de todos os agents e skills</name>
  <description>
Adicionar campo YAML `model_tier: &lt;opus|sonnet|haiku&gt;` ao frontmatter existente de:
- `plugins/engineering/agents/*.md` (7 agents): plan-builder, plan-decomposer, plan-feasibility-judge, plan-alignment-judge, plan-vs-code-verifier, debriefing-code-judge, debriefing-narrative-judge.
- `plugins/engineering/skills/*/SKILL.md` (5 skills): hspec-new-task, hspec-grill, hspec-create-plan, hspec-implement-plan, hspec-audit.

Tier assignment (heurística — implementador valida caso a caso, mas defaults sugeridos):
- `opus` para agents/skills que fazem grilling, plan-building, judging de design (plan-builder, plan-decomposer, plan-feasibility-judge, plan-alignment-judge, debriefing-narrative-judge, hspec-grill, hspec-create-plan).
- `sonnet` para verificação estrutural e implementation (plan-vs-code-verifier, debriefing-code-judge, hspec-implement-plan, hspec-audit).
- `haiku` para utilidades baratas (hspec-new-task).

Importante: valores opus/sonnet/haiku — NÃO usar nomes semânticos (reasoning/balanced/fast).
  </description>
  <files_to_touch>
    - plugins/engineering/agents/plan-builder.md
    - plugins/engineering/agents/plan-decomposer.md
    - plugins/engineering/agents/plan-feasibility-judge.md
    - plugins/engineering/agents/plan-alignment-judge.md
    - plugins/engineering/agents/plan-vs-code-verifier.md
    - plugins/engineering/agents/debriefing-code-judge.md
    - plugins/engineering/agents/debriefing-narrative-judge.md
    - plugins/engineering/skills/hspec-new-task/SKILL.md
    - plugins/engineering/skills/hspec-grill/SKILL.md
    - plugins/engineering/skills/hspec-create-plan/SKILL.md
    - plugins/engineering/skills/hspec-implement-plan/SKILL.md
    - plugins/engineering/skills/hspec-audit/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -L "^model_tier:" plugins/engineering/agents/*.md` retorna vazio (todos têm).
    - `grep -L "^model_tier:" plugins/engineering/skills/*/SKILL.md` retorna vazio.
    - Todos os valores são exatamente um de `opus`, `sonnet`, `haiku` (sem aspas necessárias, mas consistente).
    - Nenhuma ocorrência de `reasoning|balanced|fast` como valor de `model_tier`.
  </verification_criteria>
  <notes>Decisão #2. Nomenclatura GSD.</notes>
</task>

<task id="T-07">
  <name>Renomear implementation.md → IMPLEMENTATION.md em todas as referências (forward-only)</name>
  <description>
Substituir todas as referências a `implementation.md` por `IMPLEMENTATION.md` em:
- `plugins/engineering/skills/hspec-implement-plan/SKILL.md` (gera o artefato)
- `plugins/engineering/skills/hspec-audit/SKILL.md`, `AUDIT-FORMAT.md`, `DEBRIEFING-FORMAT.md` (consumidores)
- `plugins/engineering/commands/hspec-implement-plan.md`
- `plugins/engineering/skills/hspec-new-task/SKILL.md` se referenciar
- Qualquer outro hit do grep abaixo.

Não tocar em `.hspec/tasks/archived/2026-05-16-revisar-engineering-plugin/implementation.md` — artefato histórico imutável.
  </description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-implement-plan/SKILL.md
    - plugins/engineering/skills/hspec-audit/SKILL.md
    - plugins/engineering/skills/hspec-audit/AUDIT-FORMAT.md
    - plugins/engineering/skills/hspec-audit/DEBRIEFING-FORMAT.md
    - plugins/engineering/commands/hspec-implement-plan.md
    - plugins/engineering/skills/hspec-new-task/SKILL.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -rln "implementation.md" plugins/engineering/` retorna 0 matches (exceto, se aplicável, documentação que mencione a migração antiga; idealmente 0).
    - `grep -rln "IMPLEMENTATION.md" plugins/engineering/` retorna ≥ 4 matches.
    - `.hspec/tasks/archived/2026-05-16-revisar-engineering-plugin/implementation.md` permanece existente (preservar histórico).
  </verification_criteria>
  <notes>Decisão #6. Forward-only — sem rewriting de archived.</notes>
</task>

<task id="T-08">
  <name>Tightening do DEBRIEFING-FORMAT.md: deny-list explícita de telemetria de processo</name>
  <description>
Editar `plugins/engineering/skills/hspec-audit/DEBRIEFING-FORMAT.md` para inserir uma seção "Proibido (deny-list)" com itens explícitos:
- Contagem de commits, phases, arquivos editados, iterações de judges.
- Narrativa cronológica do desenvolvimento ("primeiro fiz X, depois Y").
- Menção a iterações REVISE de qualquer judge.
- Qualquer telemetria do hspec (estados, transições, tempo gasto).

Reforçar que DEBRIEFING é **defesa de PR**: comportamento mudado, design escolhido + alternativas, riscos, FAQ antecipado. Seção "Se perguntarem" PERMANECE.
  </description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-audit/DEBRIEFING-FORMAT.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -i "deny" plugins/engineering/skills/hspec-audit/DEBRIEFING-FORMAT.md` ou equivalente ("Proibido") retorna match.
    - Os 4 itens da deny-list aparecem textualmente no arquivo.
    - Seção "Se perguntarem" continua documentada como permitida.
  </verification_criteria>
  <notes>Decisão #1. Source of truth do contrato.</notes>
</task>

<task id="T-09">
  <name>debriefing-narrative-judge: regra de rejeição por telemetria de processo</name>
  <description>
Editar `plugins/engineering/agents/debriefing-narrative-judge.md` para adicionar critério de verdict que rejeita DEBRIEFING contendo qualquer item da deny-list de T-08. O judge deve citar `DEBRIEFING-FORMAT.md` como source of truth do contrato (não duplicar a lista — referenciar). Adicionar exemplo curto de violação típica ("DEBRIEFING menciona '25 commits em 3 phases'") com verdict esperado `MAJOR`.
  </description>
  <files_to_touch>
    - plugins/engineering/agents/debriefing-narrative-judge.md
  </files_to_touch>
  <depends_on>T-08</depends_on>
  <verification_criteria>
    - `grep -i "DEBRIEFING-FORMAT" plugins/engineering/agents/debriefing-narrative-judge.md` retorna match.
    - O agent .md lista a checagem de telemetria de processo como um dos critérios MAJOR.
    - Não há duplicação da deny-list (referência ao FORMAT, não cópia).
  </verification_criteria>
  <notes>Decisão #1. Judge é o enforcement; FORMAT é o contrato.</notes>
</task>

<task id="T-10">
  <name>hspec-new-task: criar .hspec/config.json default se ausente</name>
  <description>
Editar `plugins/engineering/skills/hspec-new-task/SKILL.md` para que, ao inicializar uma nova task, o skill verifique se `.hspec/config.json` existe na raiz; se não existir, criar com `{"profile": "balanced"}`. Não sobrescrever se existente. Documentar no SKILL que profile é mutável editando o arquivo direto, sem comando dedicado.
  </description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-new-task/SKILL.md
  </files_to_touch>
  <depends_on>T-01</depends_on>
  <verification_criteria>
    - SKILL.md contém instrução para checar/criar `.hspec/config.json` com `{"profile": "balanced"}`.
    - SKILL.md menciona que profile é livremente editável (sem comando dedicado), espelhando decisão #4.
    - Sem regressão no template do TASK.md (T-03 já removeu Status).
  </verification_criteria>
  <notes>Decisões #3 e #4. Bootstrap suave do config.</notes>
</task>

<task id="T-11">
  <name>Smoke test end-to-end: dispatch log + state transition + frase canônica</name>
  <description>
Adicionar smoke test em `plugins/engineering/scripts/tests/` (ou estender existente) cobrindo:
1. Com `.hspec/config.json` ausente, `dispatch-agent.sh` ainda funciona (default balanced).
2. Com profile=power, log mostra `profile=power` e model derivado.
3. `hspec-state.sh transition` emite a frase canônica com `/clear`.
4. `hspec-state.sh assert` em estado errado também emite a frase canônica.
5. Frontmatter de todos os agents/skills tem `model_tier` válido (varredura).

Test pode ser bash script simples invocável via `bash plugins/engineering/scripts/tests/polir-flow-smoke.sh` retornando exit 0 quando tudo passa.
  </description>
  <files_to_touch>
    - plugins/engineering/scripts/tests/polir-flow-smoke.sh
  </files_to_touch>
  <depends_on>T-02,T-04,T-05,T-06,T-10</depends_on>
  <verification_criteria>
    - `bash plugins/engineering/scripts/tests/polir-flow-smoke.sh` exit 0.
    - Test cobre os 5 cenários listados na descrição (grep das asserções).
    - Test é idempotente (pode rodar 2x seguidas sem deixar lixo).
  </verification_criteria>
  <notes>Verificação integrada das 7 decisões.</notes>
</task>
