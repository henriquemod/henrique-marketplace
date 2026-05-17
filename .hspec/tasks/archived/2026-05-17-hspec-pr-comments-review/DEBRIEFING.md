# hspec-pr-comments-review: revisar comentário de PR sem sair do framework

A gente tinha uma skill velha (`pr-review-resolver/`) que sabia puxar comentários não-resolvidos de um PR no GitHub e ajudar a responder. Funcionava, mas vivia solta — fora do fluxo hspec, sem deixar rastro na task. Quando alguém abria o archive depois, sumia o "porquê" das mudanças que vieram de review. Essa PR resolve isso trazendo a skill pra dentro do framework como `engineering:hspec-pr-comments-review`, posicionada logo depois do `ship` (PR aberto) e antes do `archive`.

O comando é opcional e repetível: roda quando o reviewer comenta, fica quieto quando não tem nada a fazer, e cada rodada gera um `round-NN.md` na pasta da task com verdict por thread, ação tomada e o porquê. Quando o `archive` rolar, esse histórico viaja junto — é o que o pedido original queria: "quando eu rodar um archive essa parte tambem vá junto".

Tecnicamente, a gente subsumiu o conteúdo da skill antiga (não delegou, não bifurcou), criou um novo stage `pr-review` no `commit-task.sh`, mexeu na lib de defaults/leak-guard e apagou o diretório antigo da raiz. Cut limpo, ponto.

## O que pode pegar

### Por que não virou um status novo no state-machine?

A gente cogitou criar um `review-resolved` entre `shipped` e `archive`, mas isso obrigaria toda task a passar pelo gate — e muita PR é aprovada de cara, sem comentário. Status intermediário viraria fricção pura. Foi com o caminho oposto: zero status novo, a skill roda em `shipped`, pode rodar N vezes (uma por onda de review), e o archive nem sabe que ela existe.

**Se perguntarem:** se vier "mas como o archive sabe que tem review pendente?", a resposta é que ele não precisa saber. Notificação nativa do GitHub já cobre o lembrete; o valor da skill é a *trilha persistente*, não o gate.

### Por que subsumir a skill velha em vez de delegar?

`pr-review-resolver/` foi colocado na raiz só como referência inicial. Manter coexistência criaria dois pontos de verdade e confundiria quem ler o repo no futuro. A gente foi com subsume direto: o conteúdo virou parte de `plugins/engineering/skills/hspec-pr-comments-review/SKILL.md` adaptado ao framework (pré-condição via `hspec-state.sh`, commits via `commit-task.sh`, etc), e o diretório antigo sumiu na mesma task — cut limpo.

**Se perguntarem:** se vier "e o histórico do script Python que migrou?", a resposta é que ele nunca foi tracked (estava em `.gitignore`), então não tinha história git a preservar — virou copy+add fresh. Decisão registrada e justificada nos artefatos da task.

### Stage `pr-review` novo no commit-task.sh

Cada thread HIGH-CONFIDENCE corrigido vira um commit isolado, e no fim da rodada um commit terminal `docs` sela o `round-NN.md` com os hashes já resolvidos. Pra isso bater no validador, a gente adicionou `pr-review` ao enum de stages, fez o `--type` default ficar vazio (porque o stage mistura `fix`, `refactor`, `chore`, `perf`, `docs` por commit — default oculto seria erro silencioso), e marcou body como opcional (o `round-NN.md` já carrega o porquê).

**Se perguntarem:** se vier "por que body opcional aqui mas obrigatório em outros stages?", a resposta é que o artefato Markdown da rodada já é o body estendido — duplicar no commit message seria ruído.

### Leak-guard agora rejeita o token bare `pr-review`

A regex de `hspec_validate_subject` rejeita tokens whitespace-delim de stages no subject (consistência com `grill|plan|audit|implement-plan`). Aceitamos o custo: subjects sobre o tema usam quoting (`'pr-review'`), parênteses de escopo (`refactor(pr-review): ...`) ou similar. Trivial overhead, simetria preservada.

**Se perguntarem:** se vier "isso não vai pegar o usuário de surpresa?", a resposta é que o validador já fala português claro no erro, e o exemplo no SKILL.md mostra o quoting. É a mesma regra que vale pros outros stages.

### Push pós-rodada exige confirmação explícita

A skill commitou local e pergunta antes de empurrar pro remote (`AskUserQuestion` com Cancelar como default-safe). A gente discutiu auto-push puro, mas push é side-effect de rede e merece consentimento — principalmente porque a rodada toda culmina em respostas públicas pt-BR no PR.

**Se perguntarem:** se vier "isso não atrasa o fluxo?", a resposta é que o prompt é uma tecla; auto-push silencioso é ergonomia falsa pro tipo de operação que tá rolando.

### PR sem threads abertos é no-op total

Invocar a skill num PR limpo reporta "Nenhum thread não-resolvido" em pt-BR e sai. Zero commit, zero `round-NN.md` vazio, zero mudança de estado. A gente cogitou criar um arquivo "no-op" como registro defensivo, mas isso polui git log e enche o archive de arquivos vazios. O PR no GitHub já é a fonte da verdade de "estava limpo neste momento".

**Se perguntarem:** se vier "como eu sei que rodei e tava limpo?", a resposta é o próprio output pt-BR da invocação — não precisa de side-effect persistente.

## Ficou em aberto

- A skill descreve dois prompts de Agent paralelos (codebase-analyzer / thoughts-locator) que no marketplace original do `pr-review-resolver` eram subagent types dedicados. Aqui a gente usa `general-purpose` com os mesmos prompts, e documentou fallback de leitura direta. Se ficar lento em PRs grandes, vale considerar criar subagents dedicados — não nessa PR.
- Estratégia de rebase/force-push entre rodadas: hoje a skill exige tree limpa e oferece `git pull --rebase` via prompt (não automático). Se o branch divergir muito, o usuário cancela e resolve fora. É conservador de propósito.

## O agente decidiu sozinho

- **Resolução dos 8 "open for planner" direto no PLAN.md em vez de virarem decisões formais `phase=planning` em `decisions.json`.** O agente materializou as escolhas (default `--type` vazio, body opcional, regex de leak-guard, detecção de rodada por contagem, etc) no próprio plano, com justificativa inline. Funcionou — os judges aprovaram —, mas a trilha fica menos navegável que se cada uma virasse uma decisão indexada. Para próximas tasks, vale considerar promover esse tipo de resolução a `decisions.json` antes do PLAN ser escrito.
- **Decision #12 (T-07 aceito com 3/4 arquivos contendo o token bare).** O critério literal do PLAN era que 4 arquivos contivessem `pr-review` como token bare; o shim do command só tem `hspec-pr-comments-review` (prefix qualificado). O agente aceitou como satisfeito porque o shim referencia o stage indiretamente via nome de skill — racional defensável, mas é minor deviation auto-recorded, não validada com o usuário antes.
