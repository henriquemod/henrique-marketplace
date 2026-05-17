---
plan_id: 2026-05-17-hspec-pr-comments-review
task_slug: 2026-05-17-hspec-pr-comments-review
mode: single-phase
generated: 2026-05-17
iteration: 1
---

# PLAN: hspec-pr-comments-review

Implementa a nova skill `engineering:hspec-pr-comments-review` integrada ao fluxo hspec, subsume `pr-review-resolver/`, estende `commit-task.sh` com o novo stage `pr-review`, e cria o slash-command shim. Decisões 1-9 em `decisions.json` são travadas; este plano apenas as materializa.

## Decisões de planning resolvidas (a partir de FINDINGS "Open for planner")

- Investigation agents: usar `Agent` genérico (subagent type `general-purpose`). Razão: `codebase-analyzer`, `thoughts-locator` e `web-search-researcher` não existem como subagent types neste marketplace. A skill descreve os prompts originais e instrui o LLM a spawnar `Agent` com esses prompts. Fallback de leitura direta documentado.
- Default `--type` para stage `pr-review`: vazio (forçar `--type` explícito). Razão: o stage produz N+1 commits por rodada com tipos heterogêneos (fix, refactor, chore, perf, docs); um default oculto induz erro silencioso.
- `hspec_stage_requires_body` para `pr-review`: false (body opcional). Razão: o artefato `round-NN.md` já carrega o porquê detalhado.
- Leak-guard regex: incluir `pr-review` na alternância proibida ao lado de `grill|plan|audit|implement-plan|implement|debrief`.
- Detecção do número da rodada: contar arquivos `round-NN.md` existentes e somar 1. Flag opcional `--round=N` como override.
- Rebase/force-push: exigir tree limpa e branch sincronizada; oferecer pull --rebase via AskUserQuestion (não automático).
- pr_url ausente/inválido: abortar com mensagem pt-BR exigindo que hspec-ship tenha rodado.
- Granularidade de confirmação: bloco único para fixes HIGH-CONFIDENCE; rebuttals individuais (replies pt-BR públicas exigem confirmação fina).

## Tasks

<task id="T-01">
  <name>Estender stage enum em commit-task.sh para pr-review</name>
  <description><![CDATA[
Adicionar `pr-review` ao validador de stage em `plugins/engineering/scripts/commit-task.sh`. Tocar:
- Linha ~148: incluir `pr-review` na alternativa do case STAGE.
- Linha ~151 e ~156: incluir `pr-review` nas mensagens pedagógicas (lista de stages válidos exibida em erros).
- Bloco de help/usage (linha ~50): adicionar `pr-review` à enumeração "Stages válidos".

Nenhuma outra mudança neste arquivo. Decisões padrão por stage moram em `lib/hspec_commit.sh` (T-02).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/commit-task.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria><![CDATA[
    - `grep -q 'pr-review' plugins/engineering/scripts/commit-task.sh` retorna 0.
    - `grep -c 'pr-review' plugins/engineering/scripts/commit-task.sh` retorna ao menos 3 (case enum, duas mensagens pedagógicas, usage).
    - Invocar `bash plugins/engineering/scripts/commit-task.sh --stage pr-review --subject ""` NÃO falha com exit 23 (stage desconhecido); falha com 2 (subject vazio).
  ]]></verification_criteria>
</task>

<task id="T-02">
  <name>Estender lib/hspec_commit.sh: defaults, body-requires e leak-guard para pr-review</name>
  <description><![CDATA[
Editar `plugins/engineering/scripts/lib/hspec_commit.sh`:

1. `hspec_stage_default_type` (linhas ~28-44): NÃO incluir `pr-review` em nenhuma branch que ecoe tipo (cai no default vazio). Adicionar comentário explicando que `pr-review` exige `--type` explícito porque mistura fix, refactor, chore, perf e docs por commit.

2. `hspec_stage_requires_body` (linhas ~50-60): NÃO incluir `pr-review` na lista que retorna 0 (body opcional para este stage). Adicionar comentário.

3. `hspec_validate_subject` leak-guard regex (linha ~148): substituir a alternância de tokens proibidos por uma que inclua `pr-review` (longest-first preservado: `implement-plan` e `pr-review` antes dos demais).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/lib/hspec_commit.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria><![CDATA[
    - `grep -q 'pr-review' plugins/engineering/scripts/lib/hspec_commit.sh` retorna 0.
    - A regex de leak-guard contém o token `pr-review` na alternância (uma linha casa o pattern com `implement-plan` e `pr-review`).
    - Source da lib e chamada `hspec_stage_default_type pr-review` ecoa string vazia.
    - Source da lib e chamada `hspec_stage_requires_body pr-review` retorna 1 (body NÃO obrigatório).
    - Source da lib e chamada `hspec_validate_subject "feat(x): touch pr-review path"` retorna 1 (rejeita por leak-guard).
  ]]></verification_criteria>
</task>

<task id="T-03">
  <name>Migrar fetch_unresolved_threads.py para o plugin</name>
  <description><![CDATA[
Mover o script GraphQL `pr-review-resolver/scripts/fetch_unresolved_threads.py` para `plugins/engineering/skills/hspec-pr-comments-review/scripts/fetch_unresolved_threads.py`.

Operação: `git mv` (preserva history). Criar o diretório pai com `mkdir -p` antes do mv. Sem alteração de conteúdo. Garantir bit de execução preservado.

Pré-passo: criar `plugins/engineering/skills/hspec-pr-comments-review/` se não existir (a SKILL.md propriamente dita é criada em T-04, mas o diretório precisa existir para o mv).
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-pr-comments-review/scripts/fetch_unresolved_threads.py
    - pr-review-resolver/scripts/fetch_unresolved_threads.py
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria><![CDATA[
    - `test -f plugins/engineering/skills/hspec-pr-comments-review/scripts/fetch_unresolved_threads.py` retorna 0.
    - `test ! -e pr-review-resolver/scripts/fetch_unresolved_threads.py` retorna 0.
    - `git log --follow plugins/engineering/skills/hspec-pr-comments-review/scripts/fetch_unresolved_threads.py` mostra histórico anterior ao mv.
    - Executar o script via `python3` sem args não dispara ImportError (sintaxe OK, deps importáveis).
  ]]></verification_criteria>
</task>

<task id="T-04">
  <name>Criar SKILL.md de hspec-pr-comments-review subsumindo pr-review-resolver</name>
  <description><![CDATA[
Criar `plugins/engineering/skills/hspec-pr-comments-review/SKILL.md` adaptando o conteúdo de `pr-review-resolver/SKILL.md` ao framework hspec. Estrutura obrigatória (mirror de hspec-ship/SKILL.md e hspec-audit/SKILL.md):

1. Frontmatter YAML com `name: hspec-pr-comments-review` e `description:` trigger-rico adaptado do pr-review-resolver original.

2. Pré-condição: invocar `plugins/engineering/scripts/hspec-state.sh assert --expect shipped`. Mensagem pt-BR canônica em violação.

3. Resolução do PR alvo: ler `pr_url` de `.hspec/state.json` via jq. Se ausente, null ou inválido, abortar com mensagem pt-BR exigindo hspec-ship.

4. Sincronização da branch: `git fetch origin` + `git status --porcelain`; se tree suja, abortar; se branch atrás do remote, AskUserQuestion pt-BR oferecendo `git pull --rebase` (default: Cancelar).

5. Fetch de threads: invocar `python3 plugins/engineering/skills/hspec-pr-comments-review/scripts/fetch_unresolved_threads.py <owner> <repo> <pr_number>`. Se zero threads, reportar pt-BR "Nenhum thread não-resolvido no PR. Nada a fazer." e sair idempotentemente (decisão #8). Sem criar round-NN.md.

6. Investigação por thread (paralela): para cada thread, spawnar Agent genérico com prompts equivalentes ao Agent A (codebase-analyzer) e Agent B (thoughts-locator) do original. Documentar fallback de leitura direta. Web-research opcional via Agent.

7. Verdicts e tiers de confiança: copiar a tabela HIGH/LOW/INVALID/NEEDS-CONTEXT do pr-review-resolver. Traduzir cabeçalhos user-facing para pt-BR.

8. Relatório consolidado e confirmação: bloco único de fixes HIGH-CONFIDENCE via AskUserQuestion pt-BR (Confirmar todos / Cancelar / Revisar item-a-item). Rebuttals confirmados individualmente — uma AskUserQuestion por rebuttal.

9. Detecção da rodada: contar `round-*.md` existentes em `.hspec/tasks/<slug>/pr-review/` e somar 1. Flag opcional `--round=N` override. Criar `pr-review/` se não existir.

10. Execução de fixes: aplicar mudança, `git add` arquivos do fix, commitar via `commit-task.sh --stage pr-review --type fix|refactor|chore|perf --subject` ..., capturar hash, postar reply pt-BR de confirmação via `gh api .../replies` + reaction THUMBS_UP + `resolveReviewThread`.

11. Execução de rebuttals: postar reply pt-BR + reaction EYES; NÃO resolver thread.

12. Commit terminal: gerar `.hspec/tasks/<slug>/pr-review/round-NN.md` com schema rígido (PR url, base/final commits, lista de threads com verdict/ação/porquê/rebuttal literal, resumo, hashes). Commitar via `commit-task.sh --stage pr-review --type docs --subject "docs(pr-review): round NN ..."`.

13. Push: AskUserQuestion pt-BR ("Push pro remote agora? Confirmar/Cancelar", default Cancelar). Se Confirmar, `git push origin <branch>`.

14. Resumo final ao usuário: hashes, replies, reactions, threads resolved/abertos, skips.

15. Guidelines: traduzir do pr-review-resolver original (nunca agir sem confirmação, replies em pt-BR, etc).

Strings user-facing em pt-BR. Conteúdo postado no GitHub SEMPRE pt-BR.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-pr-comments-review/SKILL.md
  </files_to_touch>
  <depends_on>T-03</depends_on>
  <verification_criteria><![CDATA[
    - `test -f plugins/engineering/skills/hspec-pr-comments-review/SKILL.md` retorna 0.
    - `grep -q 'name: hspec-pr-comments-review' plugins/engineering/skills/hspec-pr-comments-review/SKILL.md`.
    - `grep -q 'hspec-state.sh assert --expect shipped' plugins/engineering/skills/hspec-pr-comments-review/SKILL.md`.
    - O token `--stage pr-review` aparece pelo menos 2 vezes (commit por fix + commit terminal).
    - `grep -q 'AskUserQuestion' plugins/engineering/skills/hspec-pr-comments-review/SKILL.md`.
    - O padrão `round-` (NN.md) é referenciado.
    - `grep -q 'fetch_unresolved_threads.py' plugins/engineering/skills/hspec-pr-comments-review/SKILL.md`.
    - `grep -q 'pt-BR' plugins/engineering/skills/hspec-pr-comments-review/SKILL.md`.
    - `grep -qi 'idempot' plugins/engineering/skills/hspec-pr-comments-review/SKILL.md`.
  ]]></verification_criteria>
</task>

<task id="T-05">
  <name>Criar slash-command shim hspec-pr-comments-review.md</name>
  <description><![CDATA[
Criar `plugins/engineering/commands/hspec-pr-comments-review.md` espelhando o estilo de `hspec-archive.md`, `hspec-audit.md`, `hspec-ship.md`.

Conteúdo mínimo:
- Frontmatter no padrão dos outros commands hspec com `description:` curta pt-BR.
- Corpo: invocar a skill `engineering:hspec-pr-comments-review` (ex.: "Invoque a skill hspec-pr-comments-review para resolver comentários não-resolvidos do PR da task ativa.").
- Mencionar pré-condição shipped e que é opcional/repetível por rodada.

Sem duplicar o conteúdo da SKILL.md — é apenas o ponto de entrada `/engineering:hspec-pr-comments-review`.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/commands/hspec-pr-comments-review.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria><![CDATA[
    - `test -f plugins/engineering/commands/hspec-pr-comments-review.md` retorna 0.
    - `grep -q 'hspec-pr-comments-review' plugins/engineering/commands/hspec-pr-comments-review.md`.
    - Tamanho do arquivo entre 10 e 200 linhas (shim curto, não duplicado da skill).
  ]]></verification_criteria>
</task>

<task id="T-06">
  <name>Remover pr-review-resolver/ do projeto</name>
  <description><![CDATA[
Após a migração do script (T-03), remover todo o conteúdo restante de `pr-review-resolver/`:
- pr-review-resolver/SKILL.md
- qualquer outro arquivo remanescente em pr-review-resolver/
- o diretório pr-review-resolver/ em si

Usar `git rm -r pr-review-resolver/`. Decisão #9 é cut limpo: zero coexistência.

Pré-requisito: T-03 já moveu o script. Se T-03 falhar, T-06 não pode rodar.
  ]]></description>
  <files_to_touch>
    - pr-review-resolver/SKILL.md
    - pr-review-resolver/
  </files_to_touch>
  <depends_on>T-03</depends_on>
  <verification_criteria><![CDATA[
    - `test ! -e pr-review-resolver` retorna 0 (diretório inteiro sumiu).
    - `git ls-files pr-review-resolver/` retorna vazio.
  ]]></verification_criteria>
</task>

<task id="T-07">
  <name>Verificação integrada end-to-end do stage pr-review</name>
  <description><![CDATA[
Smoke test estático do contrato commit-task.sh + lib + SKILL + command, após T-01, T-02, T-04 e T-05 estarem live. Não produz commit; apenas valida que as peças se encaixam.

Passos:
1. `bash plugins/engineering/scripts/commit-task.sh --stage pr-review --type fix --subject "fix(foo): teste de smoke" --help` — não falha com stage desconhecido.
2. Source `plugins/engineering/scripts/lib/hspec_commit.sh` e validar:
   - `hspec_stage_default_type pr-review` ecoa vazio.
   - `hspec_stage_requires_body pr-review` retorna 1.
   - `hspec_validate_subject "chore(x): pr-review smoke"` retorna 1 (leak-guard).
3. Referência cruzada: `grep -l 'pr-review'` lista 4 arquivos: commit-task.sh, hspec_commit.sh, SKILL.md, command shim.

Esta task NÃO produz commit hspec stage pr-review real (não há rodada de PR aplicável a esta task hspec); validação estática apenas.
  ]]></description>
  <files_to_touch>
    - plugins/engineering/scripts/commit-task.sh
    - plugins/engineering/scripts/lib/hspec_commit.sh
    - plugins/engineering/skills/hspec-pr-comments-review/SKILL.md
    - plugins/engineering/commands/hspec-pr-comments-review.md
  </files_to_touch>
  <depends_on>T-01,T-02,T-04,T-05</depends_on>
  <verification_criteria><![CDATA[
    - Os três sub-passos do description executam com os resultados esperados.
    - `grep -l 'pr-review'` lista os 4 arquivos (commit-task.sh, hspec_commit.sh, SKILL.md, command shim).
    - Invocar commit-task.sh com `--stage pr-review --subject ""` falha por subject vazio (não por stage desconhecido).
  ]]></verification_criteria>
  <notes>Pure verification task; no file mutations beyond reading.</notes>
</task>
