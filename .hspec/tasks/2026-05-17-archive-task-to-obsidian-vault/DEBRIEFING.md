# Archive de tasks hspec espelhado pro vault do Obsidian

A gente fechou o eixo final do fluxo do hspec: quando uma task vai pro `archived/`, agora ela também é transpilada pra um vault Obsidian cross-projeto, controlado pela env `SPEC_OBSIDIAN_VAULT`. Sem a env, o arquivamento local segue igual — a feature é env-gated por contrato. Com a env setada, a pasta vai parar em `$SPEC_OBSIDIAN_VAULT/<owner>/<repo>/tasks/<slug>/`, onde `<owner>/<repo>` saem do remote `origin` do git (com fallback `local/<basename>` quando não tem origin).

A mecânica é em dois canais. Pro archive, que é raro e uniforme, a gente travou um **PreToolUse hook** (`archive_transpile.py`) que intercepta `mv`/`git mv` cujo destino bate em `.hspec/tasks/archived/` e roda a transpilação antes do `mv` original prosseguir — um único ponto de verdade, então tanto o `archive-task.sh` quanto o bloco inline do `hspec-audit` SKILL.md (e qualquer workaround ad-hoc do agente) caem na mesma porta. Pra mutações granulares de CONTEXT.md e ADR durante o grill, que são frequentes e cirúrgicas, a gente foi por outro caminho: um script Python `grill_vault.py` com subcomandos `context get/set` e `adr new/get/set-section`, dual-write local-sempre + vault-quando-env-on, leitura vault-first.

A `hspec-grill` SKILL.md já passa a chamar o `grill_vault.py` em vez de Edit/Write direto em CONTEXT.md e `docs/adr/<id>.md`. Vault inacessível e env ausente caem no mesmo modelo: warn pt-BR no stderr e libera a operação. Nada bloqueia arquivamento.

## O que pode pegar

### Por que "transpile" e não "copy"?

A gente chamou de transpile (e não copy/mirror/sync) porque a operação já carrega sanitização — ela não é uma cópia bit-a-bit. E o nome abre espaço pra evoluções futuras que a gente sabe que vão entrar (frontmatter Obsidian, índices, formato LLM-otimizado pra grep em terminal, eventualmente vetorização) sem ter que renomear o conceito depois.

**Se perguntarem:** se vier "mas hoje é só uma cópia com filtro, não tá over-engineering?", a resposta é que o nome é barato e o custo de renomear conceito depois é alto — em particular em hook, README e docs que vão referenciar isso. Optamos pelo nome que descreve a operação completa, não a versão atual dela.

### Sanitização é deny-list, não allow-list

Tudo é transpilado por default; a deny-list corta `.commit-bodies/`, artefatos de iteração de plano (`PLAN-REVIEW-iter-*.md`, `feasibility-verdict-*.json`, `alignment-verdict-*.json`), verdicts intermediários de judges, `.judge-cache/` e lixo de edição (`*.tmp`, `*.bak`, `*~`). A gente cogitou allow-list (lista explícita do que ENTRA), mas rejeitou: allow-list corta silenciosamente qualquer artefato novo do hspec que aparecer no futuro, e isso é exatamente o oposto do que o vault precisa — material a mais é tolerável, material faltando é irrecuperável.

**Se perguntarem:** se vier "e se o hspec gerar um novo tipo de ruído amanhã?", a resposta é que ele vai pro vault até alguém perceber, e aí a gente edita a deny-list — caminho explícito, sem surpresa silenciosa.

### Hook pro archive, script pro grill — por que dois canais?

Foi tentador uniformizar tudo com um PreToolUse hook eager em Write/Edit de CONTEXT.md e ADRs. A gente rejeitou: hook implícito brilha em operação rara+uniforme (archive), mas vira frágil em mutação frequente+granular (grill). O agente perdia visibilidade do write, não tinha como diferenciar entrada de glossário de draft scratch, e a superfície de matching ficava cheia de exceção. Script dedicado deixa o grill explícito (chama `context set`, chama `adr new`), com env-gating num único ponto e espaço pra evoluir a transpilação sem refatorar consumidor.

**Se perguntarem:** se vier "isso não duplica env-gating em dois lugares (hook + script)?", a resposta é sim, duplica — mas é a mesma checagem trivial (`os.environ.get('SPEC_OBSIDIAN_VAULT')`) em duas portas semânticamente diferentes. A alternativa de centralizar gerava acoplamento sem ganho real.

### Layout do vault tem `<owner>` antes do `<repo>`

A spec vai ser usada em repos pessoais e em repos da empresa (ex: `px-center/...`). Sem o eixo `<owner>`, dois repos com mesmo nome em owners diferentes colapsavam no mesmo namespace do vault. A gente parsa o `<owner>` do remote `origin` (cobre SSH `git@github.com:owner/repo.git` e HTTPS), com fallback `local/<basename do toplevel git>` quando não tem origin. A pasta `tasks/` fica como nível dedicado dentro de `<owner>/<repo>/` pra abrir espaço pra `adr/` e `CONTEXT.md` no mesmo nível (que é como o `grill_vault.py` já escreve).

**Se perguntarem:** se vier "e se eu fizer fork e mudar de owner?", aí vira um novo `<owner>/<repo>` no vault — duplicação intencional, porque a história em owners diferentes é informação real, não ruído.

### Validação de formato dos artefatos ficou de fora

O intent original pedia "validar a consistencia do formato dos arquivos presenter na task". A gente conscientemente jogou isso fora: cada skill cerimonial hspec já valida contra seu próprio `*-FORMAT.md` no momento da escrita, então validar de novo no transpile é tarde (o erro já está no disco), bloquear gera fricção pós-task-completa, e auto-corrigir mascara bug real na skill produtora. Duplicar regex de cada FORMAT.md no hook ou no `grill_vault.py` é manutenção fora de banda.

**Se perguntarem:** se vier "mas e se aparecer um arquivo malformado no vault?", a resposta é que aparece e o vault aceita sem perder buscabilidade — e aí abrimos uma task pra consertar a skill que produziu o artefato malformado, não pra reforçar o hook. Hook valida na porta errada.

### Failure modes: warn não-bloqueante em tudo

Env ausente, vault inacessível, colisão de destino — três pontos que poderiam bloquear archive, e a gente foi por warn pt-BR no stderr + segue o fluxo em todos. Env ausente é o caso óbvio (TASK.md trava "comportamento atual permanece intacto"). Vault inacessível com env setada também não bloqueia porque "env presente" é intent, não garantia de FS ok — bloquear archive por vault offline cria fricção indevida. Colisão sobrescreve porque usuário atua em uma task por vez e o histórico real fica preservado no git do repo-fonte.

**Se perguntarem:** se vier "e se o vault sumir e eu nem perceber?", o stderr do hook já mostra o warn em pt-BR no momento do archive — não silencioso. O ponto onde a gente ainda não tem visibility é se vault sumir entre archives, mas isso é caso patológico (alguém apagou o vault root).

## Ficou em aberto

- **Backfill de tasks já arquivadas antes desta feature existir.** O vault como "fonte única cross-projeto" só começa a valer pra frente. Tasks históricas (incluindo as do próprio repo `henrique-marketplace`) não foram migradas; fica como follow-up explícito — provavelmente um `grill_vault.py backfill` ou subcomando dedicado no hook, em task separada.
- **Frontmatter Obsidian, wikilinks, índices, vetorização.** Motivação declarada pra escolher Python (decisão #7) e pra escolher o nome "transpile" (decisão #2), mas nada disso foi implementado agora. O transpile atual é deny-list + copy.
