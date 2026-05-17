# FINDINGS: 2026-05-17-archive-task-to-obsidian-vault

**Generated:** 2026-05-17 | **Grilled decisions:** 10

## 1. Narrative thread

A feature estende o arquivamento do hspec para espelhar tasks num vault Obsidian centralizado e cross-projeto, env-gated por `SPEC_OBSIDIAN_VAULT`. A mecânica se divide em dois canais distintos, escolhidos pelas características da operação que cada um governa.

Para o ato de arquivar (uniforme, raro, hoje executado tanto pelo `archive-task.sh` quanto inline pelo `hspec-audit` SKILL.md), travamos um **PreToolUse hook** que intercepta qualquer `mv`/`git mv` apontando para `.hspec/tasks/archived/` e roda a operação a partir da pasta-fonte antes do `mv` original prosseguir (decisão #1). Isso elimina duplicação entre script e SKILL inline e cobre workarounds ad-hoc do agente — um único ponto de verdade no boundary do filesystem. Renomeamos a operação de "copy" para **transpilar** (decisão #2) porque ela já carrega sanitização e abre espaço para evoluções futuras como vetorização, frontmatter e formato LLM-otimizado para busca em terminal.

A sanitização opera por **deny-list explícita** (decisão #3): tudo é transpilado por default, exceto `.commit-bodies/`, artefatos de iteração de plano, verdicts intermediários de judges, lixo de edição e `.judge-cache/`. Conservador por princípio — material a mais é tolerável; material faltando é irrecuperável a partir do vault. Quando a env está ausente o hook emite warn pt-BR e libera o `mv` (decisão #4), preservando a premissa do TASK.md de comportamento atual intacto. Mesmo modelo aplica para vault inacessível, e colisão de destino sobrescreve por simplicidade (decisão #10).

Para mutações granulares do grill em **CONTEXT.md** e **ADRs** (frequentes, semanticamente ricas), travamos um canal separado: scripts explícitos em vez de hook (decisão #6), consolidados num único `grill_vault.py` (decisão #7) com subcomandos `context get/set` e `adr new/get/set-section`, edit cirúrgico por unidade natural (entrada de glossário, seção de ADR). Python sobre shell para hospedar SDKs externos no futuro. A leitura é **vault-first com fallback local** (decisão #8), coerente com a visão de vault como corpus canônico cross-projeto.

Layout interno do vault: `$SPEC_OBSIDIAN_VAULT/<owner>/<repo>/tasks/<slug>/` para tasks e `<owner>/<repo>/CONTEXT.md` + `<owner>/<repo>/adr/<id>.md` para artefatos project-wide (decisão #5). `<owner>` é inferido do remote `origin` do git, com fallback `local` quando não há remote. Validação de consistência de formato dos artefatos da task fica deliberadamente fora desta entrega (decisão #9) — a responsabilidade vive nas skills cerimoniais que produzem cada formato.

## 2. Out of scope (for this task)

- **Validação de shape dos artefatos da task antes da transpilação** — rejeitada (decisão #9); responsabilidade de cada SKILL produtora.
- **Snapshot lazy de CONTEXT.md/ADRs dentro da pasta da task no vault no momento do archive** — discutido como complemento ao eager mirror, mas o pivô para scripts (decisão #6) tornou a discussão obsoleta; pode ser revisitado se virar necessidade.
- **Vetorização, frontmatter Obsidian, índices de busca otimizados para LLM** — motivação declarada para escolher Python (decisão #7), mas a implementação dessas camadas não entra agora.
- **Auto-criação do vault root** — `$SPEC_OBSIDIAN_VAULT` precisa preexistir (gerenciado pelo Obsidian); script só cria níveis internos `<owner>/<repo>/tasks/<adr>` com `mkdir -p`.
- **Hook eager para Write/Edit em CONTEXT.md e docs/adr/*.md** — rejeitado em decisão #6; scripts vencem para mutações granulares.

## 3. Open for planner

- **Onde o hook do plugin é declarado e como o agente o herda.** Constraint travada: o hook é PreToolUse, intercepta padrões `mv`/`git mv` cujo destino casa `.hspec/tasks/archived/`, e é shippado pelo plugin engineering (não settings global do usuário). O planner decide o arquivo concreto (`.claude/hooks/...` do plugin? `plugins/engineering/hooks/...`? `settings.json` do plugin?) e a forma do matcher.
- **Linguagem do hook em si.** Constraint travada: hook precisa rodar `SPEC_OBSIDIAN_VAULT` check, ler `git remote get-url origin`, fazer recursive copy aplicando a deny-list, e devolver controle ao `mv`. Planner decide se shell ou Python (alinhamento natural com decisão #7 sugere Python, mas hook em shell é mais leve — trade-off do planner).
- **Mecânica concreta de aplicar a deny-list na cópia.** Constraint travada: a deny-list é a da decisão #3. Planner escolhe entre `rsync --exclude`, walk recursivo Python com pattern match, ou outra abordagem; precisa cobrir tanto diretórios (`.commit-bodies/`, `.judge-cache/`) quanto globs de arquivo (`PLAN-REVIEW-iter-*.md`, `*.tmp`, `*~`).
- **Refactor do `hspec-grill` SKILL.md (e qualquer outra SKILL que toque CONTEXT.md/ADRs)** para chamar `grill_vault.py` em vez de Edit/Write direto. Constraint travada: a substituição preserva semântica idempotente da operação `context set` por termo, e mantém a "Update CONTEXT.md inline" como behavior (não vira batch ao final).
- **Parser surgical edit de ADR por seção (Status, Context, Decision, Consequences).** Constraint travada: seções fixas pelo `ADR-FORMAT.md`; planner decide se regex ou parser markdown estruturado.
- **Caminho do `grill_vault.py` dentro do plugin** e como ele é resolvido pelo SKILL (caminho relativo? `$PLUGIN_ROOT`? walk-up de `.hspec/`?).
- **Migração de tasks já arquivadas** antes da feature existir — transpila retroativamente ou só prospectivo? Não foi grillado; o planner pode propor um subcomando one-shot `grill_vault.py backfill` ou deixar fora.

## 4. Suggested entry points

- `plugins/engineering/scripts/archive-task.sh` — script atual de arquivamento; referência para o conjunto de operações que o hook precisa cobrir.
- `plugins/engineering/skills/hspec-audit/SKILL.md` (linhas 192-209) — bloco inline de `git mv` + edit de `state.json` que também precisa ser interceptado pelo hook.
- `plugins/engineering/skills/hspec-grill/SKILL.md` — consumidor principal do `grill_vault.py`; precisa ser refatorado para trocar Edit/Write em CONTEXT.md e `docs/adr/<id>.md` pelas chamadas ao script.
- `plugins/engineering/skills/hspec-grill/CONTEXT-FORMAT.md` — define a unidade "entrada de termo" que vira a granularidade do `context set` idempotente.
- `plugins/engineering/skills/hspec-grill/ADR-FORMAT.md` — define as seções do ADR (Status, Context, Decision, Consequences) que viram a granularidade do `adr set-section`.
- `plugins/engineering/scripts/lib/hspec_common.sh` — local provável para uma função auxiliar de detecção de `<owner>/<repo>` se o hook for shell, ou referência de onde o `grill_vault.py` busca utilities equivalentes.
