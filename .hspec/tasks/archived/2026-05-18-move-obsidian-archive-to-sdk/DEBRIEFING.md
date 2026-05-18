# Archive de task agora vive no SDK, vault-first explícito

A gente tinha um hook `PreToolUse` que tentava interceptar `mv`/`git mv` por regex pra copiar a task arquivada pro Obsidian vault. Heurística frágil — qualquer pipeline um pouquinho diferente passava batido — e o pior é que com `SPEC_OBSIDIAN_VAULT` não setada o hook virava no-op silencioso: a gente "arquivava", liberava o slot, e dias depois descobria que nada tinha caído no vault.

Agora tem um comando explícito: `hspec archive task [--local] [--force | --suffix=ts] [--no-commit] [<slug>]`. Python de verdade em `scripts/archive_impl.py`, registrado como namespace no `bin/hspec`, com wrapper Bash fino em `lib/cmd-archive.sh` (mesmo padrão do `cmd-vault.sh`). Default é vault-first; sem env do vault, erro duro e a task continua ativa. Pra archive só-local, `--local` desliga o vault inteiro.

O hook morreu junto, o `scripts/archive-task.sh` legado também, e os dois consumidores (skill `hspec-archive` standalone e skill `hspec-audit` integrado) já passam a chamar o SDK direto. Sem shim, sem caminho duplo.

## O que pode pegar

### Default é vault-first e a env faltando vira erro duro

A gente discutiu se devia cair pra `--local` automaticamente, ou abrir prompt interativo, ou manter o fallback silencioso do hook. Fomos com erro duro porque archive "local por engano" é destrutivo na prática: o slot fica livre, a gente toca a vida, e quando precisa do registro no vault não tá lá. `--local` cobre o caso legítimo de quem realmente não quer vault. Default explícito, opt-in pra qualquer comportamento diferente disso.

**Se perguntarem:** "e se a env tá setada mas o filesystem do vault tá fora do ar?" — também erro duro, nada se move, `active_task` preservado. A ideia é que ou termina consistente nos dois lados, ou não termina.

### Deny-list aplica nos dois lados, não só no vault

O hook antigo filtrava `.commit-bodies/`, `.judge-cache/`, verdict files, `*.tmp` etc só no caminho do vault — o `archived/` local recebia tudo cru. Reverte isso: agora a deny-list vale pros dois destinos. O raciocínio é que o `archived/` local também serve como referência histórica navegável, não junkyard de artefato de processo. Pipeline único, mesmo filtro nos dois `copytree`.

**Se perguntarem:** "isso quebra retro-compat com archives antigos?" — não, isso só muda o que entra em archives *novos*. Quem já tem `archived/<slug>/` com `.commit-bodies` dentro continua exatamente como tá.

### Vault-first com rollback enquanto SRC existe

Ordem é: valida tudo, copia pro vault, copia pro `archived/` local, `rm -rf SRC`, zera `active_task`. Se qualquer coisa quebra antes do `rm -rf`, a gente faz rollback nos destinos que já foram populados — enquanto a fonte tá intacta, é só `rmtree` no que copiou. Depois do `rm -rf`, se algo falhar (improvável: só sobra a mutação do `state.json` e o commit), aí surface erro com guidance, sem rollback automático.

**Se perguntarem:** "por que não local-first?" — porque local-first reproduz o modo de falha "archive fantasma" que motivou o refactor: a fonte some, o slot libera, e a cópia pro vault ainda nem aconteceu.

### Colisão de slug usa flags unificadas

Se já existe um `archived/<slug>/` ou um diretório no vault com o mesmo slug, default é erro com mensagem dizendo qual lado colidiu. `--force` sobrescreve onde colidiu (pode ser um lado só ou os dois). `--suffix=ts` anexa timestamp UTC onde colidiu. Mesmas flags pros dois lados — menos superfície de CLI, princípio "default = erro, opt-in pra destrutivo" mantido.

**Se perguntarem:** "e se eu quero forçar só num lado e não no outro?" — caso patológico, workaround manual. A gente preferiu menos flag a mais flag por completude.

### Standalone fecha com commit terminal, integrado não

O caminho standalone (skill `hspec-archive`) encerra com `hspec commit run --stage archive` automaticamente — `archived/<slug>/` e `state.json` mutado entram num único commit thematic e o working tree fica limpo. Isso paga uma dívida documentada antes ("sem commit terminal no standalone"). Pro caminho integrado (`hspec-audit`), o SDK aceita `--no-commit` e a skill chamadora absorve as mudanças no seu próprio pipeline de stages (audit/debrief/archive) — assim o audit não precisa reorganizar o que já tava funcionando.

**Se perguntarem:** "por que duas semânticas?" — porque o audit tem pipeline de commit cuidadosamente desenhado (D2/D3 da task anterior `2026-05-17-evitar-state-json-sujo`); forçar ele a absorver um commit interno do SDK reorganizaria tudo a custo alto. `--no-commit` é convenção SDK conhecida (`git stash`, `gh pr merge`), então não é estranho.

### Hook + script legado + tests migram tudo na mesma task

A gente cogitou deixar o hook vivo como rede de segurança, ou migrar só uma skill agora e a outra em follow-up. Rejeitado: o ponto inteiro do refactor é uma autoridade única. Hook morto, `archive-task.sh` morto, as duas skills migradas, três testes do hook reescritos contra o contrato novo (mesmas fixtures, asserts novos) — zero call-site legado quando o commit final cai.

**Se perguntarem:** "e se precisar reverter?" — `git revert` da range `46bba35..654f2fc` traz o hook de volta inteiro. Não foi pensado pra ser fácil reverter por etapas porque o ganho de uma única autoridade vinha justamente de não ter as duas coisas conviv­endo.

## O agente decidiu sozinho

- **T-08 também tocou `ARCHIVE-COMMIT.md`.** O plano só listava `SKILL.md` em `files_to_touch`, mas o `git mv` cru que precisava sair vive no companion `ARCHIVE-COMMIT.md`. Editar só o `SKILL.md` ia deixar contradição entre o preâmbulo (agora SDK) e a B.3 (ainda `git mv`). Decisão de implementação #16, classificada minor, auto-registrada.

- **Os três tests do hook foram renomeados.** Saíram como `test_archive_task_happy.sh` / `_negative.sh` / `_collisions.sh` em vez de manter o sufixo `_hook`. O `test_archive_task.sh` órfão também foi removido. O plano permitia explicitamente dropar o sufixo e revisar duplicação; o agente foi por nomes intent-driven pra refletir o contrato novo. Decisão #17, minor, auto-registrada.
