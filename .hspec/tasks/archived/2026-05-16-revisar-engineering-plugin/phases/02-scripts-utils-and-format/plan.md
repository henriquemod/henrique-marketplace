# PLAN: Phase 02 — scripts-utils-and-format

**Mode:** multi-phase phase 02
**Generated:** 2026-05-16
**Iteration:** 1

## Summary

Entrega os 5 scripts utilitários bash+jq remanescentes (`archive-task.sh`, `init-hspec.sh`, `gen-slug.sh`, `validate-verdict.sh`, `commit-task.sh`) e reescreve `plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md` adotando o formato YAML frontmatter + blocos `<task>` XML-like (decisão #1). O novo `PLAN-FORMAT.md` reproduz literalmente o schema-alvo já fixado em `phases/01-scripts-core/plan.md` para que `extract-plan.sh` continue parseando determinísticamente — Phase 02 não inventa schema novo, apenas o documenta como contrato canônico para o `plan-builder`. Resolve os dois itens "open-for-planner" deste recorte (estratégia de colisão de archive; sintaxe interna dos blocos `<task>`) e segue as convenções já ancoradas em `plugins/engineering/scripts/README.md` (Phase 01, T-05). Phase 02 NÃO toca em commands, skills (exceto reescrever o PLAN-FORMAT.md, que é arquivo de doc da skill, não a SKILL.md em si), agents ou no SKILL.md de `hspec-create-plan` — toda integração fica para Phase 03.

## Pre-conditions

- Phase 01 está concluída e mergeada: `plugins/engineering/scripts/lib/hspec_common.sh`, `plugins/engineering/scripts/lib/hspec_common.py`, `extract-plan.sh`, `compute-waves.sh`, `hspec-state.sh`, `plugins/engineering/scripts/tests/` e `plugins/engineering/scripts/README.md` existem e funcionam.
- `hspec_common.sh` exporta `find_hspec_root` e `die` (precedente em `add-decision.sh` linhas 49-65); todos os 5 scripts desta fase fazem `source "$(dirname "$0")/lib/hspec_common.sh"` em vez de redefinir esses helpers.
- Exit codes padronizados pelo `README.md` da Phase 01: `2=usage`, `3=missing dep`, `4=no .hspec`, `5-9=state errors`, `10=assert fail`, `11=illegal transition`. Esta fase reserva `12=archive collision`, `13=slug invalid`, `14=verdict schema invalid`, `15=already initialized` (não-fatal — info no stderr, exit 0 com `--idempotent`).
- O schema-alvo dos blocos `<task>` e do JSON emitido por `extract-plan.sh` já está congelado em `phases/01-scripts-core/plan.md` (seções "Schema-alvo do plan.md" e "Schema-alvo do JSON"). O `PLAN-FORMAT.md` reescrito neste plano DEVE ser bit-compatível com esse schema; qualquer divergência é bug deste plano.
- `jq` ≥ 1.6 disponível. Nenhum dos 5 scripts requer Python.
- `.gitignore` já cobre `*.tmp` (padrão herdado de `add-decision.sh`).

## Decisões resolvidas neste plano (open-for-planner)

### D-A — Colisão em `archive-task.sh`

Quando `.hspec/tasks/archived/<slug>/` já existe no momento do archive:

- **Default:** abortar com exit 12 e mensagem pt-BR `"Já existe arquivo em archived/<slug>/. Use --suffix=ts para anexar timestamp, ou --force para sobrescrever."`. Nunca destrói silenciosamente (constraint do FINDINGS).
- **`--suffix=ts`:** renomeia o destino para `archived/<slug>-<UTC-timestamp>/` (formato `YYYYMMDDTHHMMSSZ`). Determinístico dentro do segundo; se colisão persistir no mesmo segundo, anexa `-2`, `-3`, ...
- **`--force`:** apaga o destino existente via `rm -rf` antes do `mv`. Imprime warning em stderr antes de apagar.

Default é abort porque archive é raro e idempotência silenciosa mascararia bug de re-run acidental.

### D-B — Sintaxe interna dos blocos `<task>` no `PLAN-FORMAT.md`

Adota exatamente o schema fixado em `phases/01-scripts-core/plan.md`:

- `<task id="T-NN">` — `id` é **atributo** XML, único campo como atributo. Formato obrigatório `^T-[0-9]{2}$`.
- Filhos obrigatórios: `<name>`, `<description>`, `<files_to_touch>`, `<depends_on>`, `<verification_criteria>`. Filho opcional: `<notes>`.
- `<files_to_touch>` e `<verification_criteria>` contêm **lista markdown** (`- item` por linha), não CSV — itens podem conter vírgulas (ex: descrições de critério). Extração: regex `^\s*-\s+(.+?)\s*$` linha-a-linha.
- `<depends_on>` é **CSV** de ids (`T-01, T-02`) ou vazio. Whitespace ignorado. Vazio = sem dependências.
- `<description>` e `<notes>` são texto livre; `strip()` nas extremidades; quebras de linha preservadas.
- Blocos `<task>` ficam dentro de uma seção `## Tasks` no markdown. Outras seções (`## Summary`, `## Pre-conditions`, etc.) são livres e ignoradas pelo parser.

Esta escolha (atributo só para `id`; tudo o mais como filho; mistura controlada de XML+markdown bullets) prioriza legibilidade humana no `plan.md` enquanto mantém parsing determinístico em Python (`xml.etree` para extrair o bloco, regex para os bullets).

## Tasks

<task id="T-01">
  <name>Implementar gen-slug.sh</name>
  <description>
Script bash que gera um slug determinístico no formato `YYYY-MM-DD-<kebab>` a partir de um título livre em pt-BR ou en. Algoritmo: (1) `date -u +%Y-%m-%d` para o prefixo; (2) lowercase + transliteração ASCII (`iconv -f UTF-8 -t ASCII//TRANSLIT` quando disponível; fallback grep -c removendo non-ASCII); (3) substituir tudo que não for `[a-z0-9]` por `-`; (4) colapsar `-+` em `-`; (5) trim de `-` nas pontas; (6) truncar em 60 chars total. Desambiguação: se `.hspec/tasks/<slug>/` já existe, anexa `-2`, `-3`, ... até achar livre. Usa `find_hspec_root` para localizar `.hspec/`; se ausente, ainda assim emite o slug (não exige `.hspec/` pré-existente — `init-hspec.sh` pode rodar depois). Flags: `gen-slug.sh "<title>"` (posicional obrigatório), `--no-disambiguate` (não checa colisão, apenas emite slug bruto). Saída: slug no stdout, exit 0. Erros: título vazio → exit 13 com mensagem pt-BR; título que reduz a string vazia após normalização → exit 13.
  </description>
  <files_to_touch>
    - plugins/engineering/scripts/gen-slug.sh
    - plugins/engineering/scripts/tests/test_gen_slug.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `test -x plugins/engineering/scripts/gen-slug.sh` retorna 0 (shebang `#!/usr/bin/env bash`, mode 755).
    - `plugins/engineering/scripts/gen-slug.sh "Revisar Engineering Plugin" --no-disambiguate` imprime exatamente `$(date -u +%Y-%m-%d)-revisar-engineering-plugin`.
    - `plugins/engineering/scripts/gen-slug.sh "Café com leite!! 2026" --no-disambiguate` imprime um slug que casa com regex `^[0-9]{4}-[0-9]{2}-[0-9]{2}-cafe-com-leite-2026$`.
    - `plugins/engineering/scripts/gen-slug.sh "" 2>&1 >/dev/null | grep -qiE "título|vazio"` e exit code 13.
    - `plugins/engineering/scripts/gen-slug.sh "!!!" 2>&1 >/dev/null; test $? -eq 13` (slug vazio após normalização).
    - Em um tmpdir com `.hspec/tasks/$(date -u +%Y-%m-%d)-foo/` pré-existente, `cd tmpdir && plugins/engineering/scripts/gen-slug.sh "foo"` imprime `<date>-foo-2`.
    - `bash plugins/engineering/scripts/tests/test_gen_slug.sh` exit 0 (harness cobre os casos acima em tmpdirs isolados via `mktemp -d`).
    - `grep -q 'source.*hspec_common.sh' plugins/engineering/scripts/gen-slug.sh` (reusa helpers da Phase 01).
  </verification_criteria>
  <notes>
Determinismo é o ponto principal: dado o mesmo título e o mesmo dia UTC, sempre emite o mesmo slug. Desambiguação é o único componente não-determinístico, e só é acionada quando explicitamente requerida (default: ativa, mas pode ser desligada com `--no-disambiguate` para testes).
  </notes>
</task>

<task id="T-02">
  <name>Implementar init-hspec.sh</name>
  <description>
Script bash+jq que faz bootstrap do diretório `.hspec/` no diretório onde for invocado (não faz walk-up — init é sempre no `pwd`). Cria: `.hspec/` (se ausente), `.hspec/state.json` com conteúdo `{"active_task": null, "version": 1}` (se ausente ou inválido), `.hspec/tasks/` (se ausente), `.hspec/tasks/archived/` (se ausente). Comportamento idempotente para diretórios (mkdir -p), mas para `state.json` é estrito: se já existe e é JSON válido com `active_task` campo presente, NÃO sobrescreve — emite warning pt-BR no stderr `".hspec/ já inicializado em <path>"` e exit 15. Com `--idempotent`, esse mesmo caso vira exit 0 silencioso. Se `state.json` existe mas é inválido (JSON quebrado ou faltando `active_task`), aborta com exit 5 sem sobrescrever (proteção). Escrita atômica via `.tmp` + `mv`.
  </description>
  <files_to_touch>
    - plugins/engineering/scripts/init-hspec.sh
    - plugins/engineering/scripts/tests/test_init_hspec.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `test -x plugins/engineering/scripts/init-hspec.sh`.
    - Em tmpdir vazio: `cd tmp && bash $REPO/plugins/engineering/scripts/init-hspec.sh && test -d .hspec/tasks/archived && jq -e '.active_task == null and .version == 1' .hspec/state.json` exit 0.
    - Em tmpdir já inicializado: rodar `init-hspec.sh` de novo retorna exit 15 com stderr contendo "já inicializado"; `init-hspec.sh --idempotent` retorna exit 0 sem stderr.
    - Em tmpdir com `.hspec/state.json` contendo `{"broken": true`: `init-hspec.sh` exit ≠ 0 e o arquivo permanece intocado (verifica via md5 antes/depois).
    - `grep -q 'source.*hspec_common.sh' plugins/engineering/scripts/init-hspec.sh`.
    - `grep -qE '\.tmp.*mv|mv.*\.tmp' plugins/engineering/scripts/init-hspec.sh` (escrita atômica).
    - `bash plugins/engineering/scripts/tests/test_init_hspec.sh` exit 0.
  </verification_criteria>
  <notes>
Não faz walk-up porque a semântica é "criar aqui". Se o usuário já está dentro de um repo com `.hspec/` em um parent, init deveria detectar isso? Decisão: não — init é literal (cria no pwd). Quem quiser detectar parent existente usa `find_hspec_root` em outro script.
  </notes>
</task>

<task id="T-03">
  <name>Implementar archive-task.sh</name>
  <description>
Script bash+jq que move `.hspec/tasks/<slug>/` para `.hspec/tasks/archived/<slug>/` e zera `active_task` em `.hspec/state.json` se o slug arquivado for o ativo. Localiza `.hspec/` via `find_hspec_root`. Argumento: `archive-task.sh [<slug>]` — slug posicional opcional; se omitido, usa `active_task` do state.json (erro 6 se também ausente). Flags resolvendo D-A: sem flag → abort em colisão (exit 12); `--suffix=ts` → anexa timestamp UTC `YYYYMMDDTHHMMSSZ` com fallback `-2/-3/...` se segundo colidir; `--force` → `rm -rf` no destino antes do `mv` com warning no stderr. Garante que `.hspec/tasks/archived/` exista (mkdir -p). Atualiza `state.json` atomicamente via `.tmp`+`mv` apenas se o slug arquivado for o `active_task`. Não interage com `hspec-state.sh` (decisão #4: archive é ortogonal à máquina de estado). Mensagens em pt-BR.
  </description>
  <files_to_touch>
    - plugins/engineering/scripts/archive-task.sh
    - plugins/engineering/scripts/tests/test_archive_task.sh
  </files_to_touch>
  <depends_on>T-02</depends_on>
  <verification_criteria>
    - `test -x plugins/engineering/scripts/archive-task.sh`.
    - Em fixture com `.hspec/tasks/foo/`, sem `archived/foo/` pré-existente, `archive-task.sh foo` move o diretório, cria `.hspec/tasks/archived/foo/`, exit 0; `test ! -d .hspec/tasks/foo && test -d .hspec/tasks/archived/foo` retorna 0.
    - Em fixture com `active_task: "foo"` e tarefa `foo` existindo: após `archive-task.sh foo`, `jq -re '.active_task' .hspec/state.json` imprime `null`.
    - Em fixture com `active_task: "foo"` e tarefa `bar` também existindo: após `archive-task.sh bar`, `jq -re '.active_task' .hspec/state.json` ainda imprime `foo` (não zera quando o slug arquivado não é o ativo).
    - Com `archived/foo/` pré-existente e sem flag: exit 12, stderr pt-BR menciona `--suffix=ts` e `--force`, e `.hspec/tasks/foo/` permanece intocado.
    - Com `archived/foo/` pré-existente e `--suffix=ts`: cria `archived/foo-<14chars-timestamp>/` (regex `^foo-[0-9]{8}T[0-9]{6}Z(-[0-9]+)?$`), exit 0.
    - Com `archived/foo/` pré-existente e `--force`: destino antigo é apagado, novo move acontece, exit 0, stderr contém warning sobre sobrescrita.
    - `archive-task.sh nonexistent` (slug que não existe em tasks/): exit ≠ 0 com mensagem pt-BR explícita.
    - `archive-task.sh` sem args e sem `active_task`: exit 6 (mesma semântica de `add-decision.sh`).
    - `bash plugins/engineering/scripts/tests/test_archive_task.sh` exit 0 (harness usa `cp -R` para reconstruir fixture a cada caso, garantindo isolamento).
    - `grep -q 'source.*hspec_common.sh' plugins/engineering/scripts/archive-task.sh`.
  </verification_criteria>
  <notes>
Depende de T-02 apenas porque o harness de teste reusa `init-hspec.sh` para montar fixtures rapidamente (não é dependência de código). Se durante a implementação a equipe preferir construir fixtures à mão e remover essa dependência, é aceitável documentar no README — mas o `depends_on` declarado reflete a ordem em que faz sentido implementar e testar.
  </notes>
</task>

<task id="T-04">
  <name>Implementar validate-verdict.sh</name>
  <description>
Script bash+jq que valida arquivos de verdict emitidos pelos judges (`plan-feasibility-judge`, `plan-alignment-judge`, e os judges de audit). Schema esperado: objeto JSON com campos obrigatórios `verdict` (string ∈ {`PASS`, `REVISE`, `BLOCK`}), `summary` (string não-vazia), `issues` (array — pode ser vazio; cada item: objeto com `severity` ∈ {`major`, `minor`} e `message` string não-vazia). Campos extras são tolerados (forward-compat). Argumento: `validate-verdict.sh <path-to-verdict.json>` (posicional obrigatório) ou via stdin se `-` for passado. Saída: exit 0 silencioso se válido; exit 14 com lista de violações pt-BR em stderr se inválido. Flag `--quiet` suprime mensagens de sucesso (default já é silencioso em sucesso, mas em --quiet também suprime warnings de campos extras desconhecidos). Não modifica nenhum arquivo. Não usa `find_hspec_root` (validate é stateless).
  </description>
  <files_to_touch>
    - plugins/engineering/scripts/validate-verdict.sh
    - plugins/engineering/scripts/tests/fixtures/verdict-pass.json
    - plugins/engineering/scripts/tests/fixtures/verdict-revise-with-issues.json
    - plugins/engineering/scripts/tests/fixtures/verdict-block.json
    - plugins/engineering/scripts/tests/fixtures/verdict-missing-summary.json
    - plugins/engineering/scripts/tests/fixtures/verdict-bad-enum.json
    - plugins/engineering/scripts/tests/fixtures/verdict-issue-bad-severity.json
    - plugins/engineering/scripts/tests/fixtures/verdict-not-json.txt
    - plugins/engineering/scripts/tests/test_validate_verdict.sh
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `test -x plugins/engineering/scripts/validate-verdict.sh`.
    - `validate-verdict.sh plugins/engineering/scripts/tests/fixtures/verdict-pass.json` exit 0.
    - `validate-verdict.sh plugins/engineering/scripts/tests/fixtures/verdict-revise-with-issues.json` exit 0.
    - `validate-verdict.sh plugins/engineering/scripts/tests/fixtures/verdict-block.json` exit 0.
    - `validate-verdict.sh plugins/engineering/scripts/tests/fixtures/verdict-missing-summary.json 2>&1 >/dev/null | grep -qiE "summary"` exit code 14.
    - `validate-verdict.sh plugins/engineering/scripts/tests/fixtures/verdict-bad-enum.json` exit 14 e stderr menciona valores aceitos (`PASS`, `REVISE`, `BLOCK`).
    - `validate-verdict.sh plugins/engineering/scripts/tests/fixtures/verdict-issue-bad-severity.json` exit 14 e stderr menciona `major`/`minor`.
    - `validate-verdict.sh plugins/engineering/scripts/tests/fixtures/verdict-not-json.txt` exit 14 com mensagem pt-BR sobre JSON inválido.
    - `cat plugins/engineering/scripts/tests/fixtures/verdict-pass.json | validate-verdict.sh -` exit 0 (modo stdin).
    - `bash plugins/engineering/scripts/tests/test_validate_verdict.sh` exit 0.
  </verification_criteria>
  <notes>
Implementação típica: uma expressão `jq -e` com múltiplas asserções booleanas encadeadas, coletando os erros em mensagens via `if-then-else`. Alternativa: usar `jq` para inspecionar campos um a um em bash, juntando erros num array antes de imprimir. Qualquer das duas é aceitável desde que as mensagens pt-BR identifiquem o campo problemático.
  </notes>
</task>

<task id="T-05">
  <name>Implementar commit-task.sh</name>
  <description>
Script bash que envolve `git commit` garantindo que a mensagem tenha o prefixo `[hspec/<slug>] ` onde `<slug>` é o `active_task` lido do `.hspec/state.json`. Argumento: `commit-task.sh -m "<message>"` (passa pela mesma flag do git para familiaridade) ou `commit-task.sh -F <file>` (lê mensagem de arquivo). Se a mensagem já começa com `[hspec/<slug>] ` (mesmo slug), não duplica o prefixo. Se começa com `[hspec/<outroslug>] `, aborta com exit 9 e mensagem pt-BR (slug ativo difere do prefixo já presente — provável bug). Para o resto (sem prefixo ou prefixo diferente do padrão), prepend `[hspec/<slug>] `. Não toca em `--amend`, `--no-verify`, ou outros flags — esses são proibidos por política (decisão herdada do `add-decision.sh`-style: scripts hspec não bypassam hooks). Se chamado fora de um repo git, aborta com exit ≠ 0. Se `active_task` é null, aborta com exit 6.
  </description>
  <files_to_touch>
    - plugins/engineering/scripts/commit-task.sh
    - plugins/engineering/scripts/tests/test_commit_task.sh
  </files_to_touch>
  <depends_on>T-02</depends_on>
  <verification_criteria>
    - `test -x plugins/engineering/scripts/commit-task.sh`.
    - Em tmpdir inicializado como git repo + `.hspec/` com `active_task: "demo"`, com um arquivo staged: `commit-task.sh -m "add foo"` cria commit cuja primeira linha é exatamente `[hspec/demo] add foo` (verificável via `git log -1 --pretty=%s`).
    - Mesma fixture, mensagem já prefixada: `commit-task.sh -m "[hspec/demo] add bar"` cria commit com primeira linha `[hspec/demo] add bar` (sem duplicação).
    - Mesma fixture, prefixo errado: `commit-task.sh -m "[hspec/outro] add baz"` exit 9 e nenhum commit criado (verificável via `git log -1 --pretty=%s` comparando antes/depois).
    - Modo `-F`: `echo "from file" > msg.txt && commit-task.sh -F msg.txt` produz commit com primeira linha `[hspec/demo] from file`.
    - Fora de repo git: exit ≠ 0 com mensagem pt-BR explícita.
    - `active_task: null`: exit 6, sem commit.
    - `commit-task.sh --amend` ou `--no-verify` em qualquer posição: exit 2 com mensagem pt-BR `"Flag não permitida: <flag>"`.
    - `bash plugins/engineering/scripts/tests/test_commit_task.sh` exit 0 (cria tmpdir, `git init`, `git -c user.email=test@test -c user.name=test`, etc., para reprodutibilidade sem tocar no repo real).
    - `grep -q 'source.*hspec_common.sh' plugins/engineering/scripts/commit-task.sh`.
  </verification_criteria>
  <notes>
Depende de T-02 apenas pelo harness (mesma razão de T-03). O script invoca `git commit -m "<prefixed-message>"` no final — não usa `--no-verify`, então pre-commit hooks rodam normalmente, alinhado com a política de segurança do `CLAUDE.md` global.
  </notes>
</task>

<task id="T-06">
  <name>Reescrever PLAN-FORMAT.md com schema YAML frontmatter + blocos task XML</name>
  <description>
Substitui completamente `plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md` pelo formato canônico decidido (decisão #1 + D-B deste plano). O novo arquivo documenta: (1) estrutura do `plan.md` — YAML frontmatter delimitado por `---` no topo, com campos `plan_id`, `task_slug`, `mode`, `phase` (para multi-phase), `generated`, `iteration`; (2) seção `## Tasks` contendo blocos `<task id="T-NN">` com filhos obrigatórios `<name>`, `<description>`, `<files_to_touch>` (lista markdown), `<depends_on>` (CSV de ids ou vazio), `<verification_criteria>` (lista markdown), e filho opcional `<notes>`; (3) "Hard rules" (sintáticas) auditadas pelo `plan-feasibility-judge`; (4) "Alignment rules" (semânticas) auditadas pelo `plan-alignment-judge`; (5) variante multi-phase com `ROADMAP.md`; (6) "Anti-patterns" preservados do arquivo atual; (7) exemplo completo e válido (mínimo 2 tasks, uma com `<depends_on>` não-vazio) que sirva como gabarito copiável; (8) referência explícita ao `extract-plan.sh` como a fonte de verdade do parsing. Schema documentado deve ser bit-compatível com o que `extract-plan.sh` da Phase 01 já parseia — qualquer discrepância é bug deste plano e deve ser tratada atualizando ESTE arquivo (não o parser, que está locked).
  </description>
  <files_to_touch>
    - plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
    - `grep -qE '^---$' plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md` (frontmatter mostrado no doc).
    - `grep -qE '<task id="T-[0-9]+"' plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md`.
    - `grep -q '<files_to_touch>' plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md`.
    - `grep -q '<depends_on>' plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md`.
    - `grep -q '<verification_criteria>' plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md`.
    - `grep -q '<notes>' plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md`.
    - `grep -qE 'extract-plan\.sh' plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md` (referência ao parser canônico).
    - `grep -qE 'ROADMAP\.md' plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md` (variante multi-phase preservada).
    - `grep -qE 'Anti-pattern' plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md` (seção preservada).
    - O exemplo embutido no doc, quando extraído para um arquivo temporário, é parseável pelo `extract-plan.sh` da Phase 01: `awk '/^```markdown$/,/^```$/' PLAN-FORMAT.md | sed '1d;$d' > /tmp/example.md && plugins/engineering/scripts/extract-plan.sh /tmp/example.md | jq -e '.tasks | length >= 2 and (.[1].depends_on | length >= 1)'` exit 0. (Critério mais forte: o gabarito não pode mentir.)
    - `grep -qE 'PASS|REVISE|BLOCK' plugins/engineering/skills/hspec-create-plan/PLAN-FORMAT.md` (vereditos referenciados nas alignment rules — opcional mas garante coerência com `validate-verdict.sh`).
  </verification_criteria>
  <notes>
Este é o único arquivo desta fase fora de `plugins/engineering/scripts/`. Apesar de viver em `skills/hspec-create-plan/`, ele é documentação de formato (não a SKILL.md em si), então sua reescrita NÃO viola o limite "Phase 02 não toca em skills" do escopo — a SKILL.md de `hspec-create-plan` continua intocada e será atualizada apenas em Phase 03. O parser `extract-plan.sh` é a fonte de verdade canônica; este doc o reflete em prosa para humanos e agentes.
  </notes>
</task>

<task id="T-07">
  <name>Atualizar scripts/README.md com os 5 novos scripts e novos exit codes</name>
  <description>
Atualiza incrementalmente `plugins/engineering/scripts/README.md` (criado em Phase 01 T-05) adicionando: (a) entrada de uma linha para cada um dos 5 scripts novos descrevendo propósito; (b) novos exit codes reservados nesta fase (12=archive collision, 13=slug invalid, 14=verdict schema invalid, 15=already initialized); (c) entrada para cada novo arquivo de teste (`test_gen_slug.sh`, `test_init_hspec.sh`, `test_archive_task.sh`, `test_validate_verdict.sh`, `test_commit_task.sh`); (d) menção a `PLAN-FORMAT.md` como contrato de input para `extract-plan.sh`. Mantém o documento conciso (não excede ~120 linhas totais). Não reescreve seções existentes salvo para inserir as novas entradas em ordem alfabética de script.
  </description>
  <files_to_touch>
    - plugins/engineering/scripts/README.md
  </files_to_touch>
  <depends_on>T-01, T-02, T-03, T-04, T-05, T-06</depends_on>
  <verification_criteria>
    - `grep -q gen-slug.sh plugins/engineering/scripts/README.md`.
    - `grep -q init-hspec.sh plugins/engineering/scripts/README.md`.
    - `grep -q archive-task.sh plugins/engineering/scripts/README.md`.
    - `grep -q validate-verdict.sh plugins/engineering/scripts/README.md`.
    - `grep -q commit-task.sh plugins/engineering/scripts/README.md`.
    - `grep -qE '12.*archive|archive.*12' plugins/engineering/scripts/README.md`.
    - `grep -qE '13.*slug|slug.*13' plugins/engineering/scripts/README.md`.
    - `grep -qE '14.*verdict|verdict.*14' plugins/engineering/scripts/README.md`.
    - `grep -qE '15.*initialized|initialized.*15' plugins/engineering/scripts/README.md`.
    - `grep -qE 'test_gen_slug|test_init_hspec|test_archive_task|test_validate_verdict|test_commit_task' plugins/engineering/scripts/README.md`.
    - `grep -q PLAN-FORMAT.md plugins/engineering/scripts/README.md`.
    - `wc -l plugins/engineering/scripts/README.md | awk '{ exit !($1 <= 130) }'` (≤ 130 linhas).
  </verification_criteria>
  <notes>
Última task da fase. Depende de tudo para garantir que as entradas no README descrevem corretamente o que de fato foi entregue. Se uma das tasks acima precisar mudar nome de flag ou exit code durante implementação, este README captura essa mudança e nada precisa ser revisado a posteriori.
  </notes>
</task>
