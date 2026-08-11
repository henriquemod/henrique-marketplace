---
name: flaky-test
description: O catálogo de mecanismos que já produziram testes flaky no px-torre-core — 18 classes, cada uma com a assinatura no log, a assinatura no código e a correção canônica — mais a regra de veredito flaky vs falha real. Use sempre que um teste PHPUnit/ParaTest falhar, o usuário colar um log de erro, apontar um run do GitHub Actions vermelho, ou perguntar "esse teste é flaky?", "teste quebrou no CI mas passa local", "analisa essa falha", "flaky test", "intermittent failure", "teste intermitente" — mesmo sem a palavra "flaky". Também ao escrever ou revisar um teste novo, para não reintroduzir uma classe conhecida. Especialmente quando a falha menciona unique constraint, datas/horas, ordenação, um teste de busca contando uma linha a mais, uma relation que não existe no CI, rate limit, ou só acontece em CI/execução paralela. NÃO use para auditar um escopo de arquivos em busca de flakes latentes — isso é o comando /px-torre-core:flaky-test-analysis.
license: CC-BY-4.0
metadata:
  author: Henrique Souza
  version: 1.0.0
---

# Flaky Test — catálogo do px-torre-core

Este repositório trava uma guerra longa e documentada contra testes flaky. O catálogo abaixo foi ganho commit a commit: ~30 correções, 18 classes distintas. Casar a falha com uma classe existente antes de inventar teoria nova.

A pergunta é sempre a mesma: **a falha vem do código sob teste estar errado, ou do teste depender de algo fora do seu controle** (relógio de parede, sorteio aleatório de factory, ordem de linhas, irmãos em paralelo, reuso do processo worker)? A primeira é falha real — reportar, não corrigir. A segunda é flaky — diagnosticar, corrigir, provar até onde for viável.

## Como usar o catálogo

1. Ler o teste que falhou e o código de produção que ele exercita. O log nomeia o sintoma; o código nomeia a causa.
2. Casar a assinatura do log com o índice abaixo, e abrir `references/taxonomy.md` na classe suspeita — lá está a assinatura completa, a assinatura no código (padrão de grep) e a correção canônica.
3. Checar arte prévia — a falha pode ser espécie conhecida neste arquivo:
   - `git log --oneline -i --grep="flak" -- <arquivo-de-teste>`, e no repo inteiro com as palavras-chave da falha.
   - `git log -p --follow -- <arquivo-de-teste> | head -100` — esse teste já foi "corrigido" antes? Reincidente costuma significar que a correção anterior tratou sintoma.
4. Ler a doc de qualidade do repo quando a classe apontar para ela: `.claude/docs/test-quality/references/determinism-mocking.md` (T2 tempo, T2.1 unique composta + factory aleatória, T5.1 ordem de `alias:`/`overload:`) e `.claude/docs/test-quality/CLAUDE.md` (classes base, `DisableModelObserver`, como rodar testes).

## As duas perguntas que decidem

**Por hipótese:** que entrada fora do controle do teste teria que ser diferente para ele passar? Se dá para nomear (relógio às 23:58, dois sorteios colidindo, linha de um worker irmão, classe já autoloaded), há mecanismo flaky. Se não dá, o veredito pende para falha real.

**O espelho — por que passou local?** A assimetria costuma entregar a classe de bandeja:

- Banco local persistido → ids com muitos dígitos; um banco CI novo entrega id `1` (classe 11).
- Dev compartilha um banco só → `pgsql` e `pgsql_replica` são o mesmo schema (classe 16).
- Sem dead tuples local → ordem do heap coincide com ordem de id (classe 4).
- Rodou um arquivo só, num processo → estáticos, `/tmp` e estado de autoload nunca colidiram (classes 6, 15).
- Hoje é dia 12 → um bug de overflow de mês precisa do dia 29-31 (classe 10).
- Banco local antigo → a sequence já passou de qualquer id fixo do teste; no CI ela ainda está subindo em direção a ele (classe 17).

## Índice das classes

Assinatura completa, padrão de grep e correção canônica de cada uma em `references/taxonomy.md`.

| # | Classe | Como aparece |
|---|--------|--------------|
| 1 | Fronteira de relógio | assert de data errando por um dia/segundo; run perto de 00:00 ou virada de mês |
| 2 | Relógio do PHP vs `NOW()` do Postgres | teste com tempo congelado ainda falha num `whereRaw("... < NOW()")` |
| 3 | Unique composta + factory aleatória | `SQLSTATE[23505] duplicate key`; a falha pula entre testes a cada run |
| 4 | Ordenação não determinística | assert sobre `first()`/`take(n)` alterna entre duas linhas válidas |
| 5 | Irmãos em paralelo / linhas compartilhadas | contagem errando por N; linhas que o teste não criou; IDs hardcoded colidindo |
| 6 | Mocks `alias:`/`overload:` (reuso de worker) | `Could not load mock X, class already exists` — verde sozinho, vermelho depois de outro arquivo |
| 7 | Rate limiting | 429 vindo de autenticação repetida, ou teste de limite passando à toa |
| 8 | Efeito colateral de observer/evento | linhas extras, hook de dedup disparando, job mutando estado no meio da fixture |
| 9 | Chamada externa não mockada | timeout, erro de DNS, payload real de API na falha |
| 10 | Overflow de mês/dia do Carbon | diff de data errando por um dia ou mês; só falha nos dias 29-31 |
| 11 | Busca numérica vazando pelo `ilike` | teste de `search=<id>` conta 2 esperando 1 — verde local, vermelho no CI |
| 12 | Valor aleatório de factory cruzando um branch | linha criada some do resultado; passa na maioria dos runs |
| 13 | Comparação de id entre tabelas | `assertContains` de ids falha por uma linha de outra tabela |
| 14 | Dependência de linha de seed/migration | a classe inteira quebra depois de um PR não relacionado |
| 15 | Recurso compartilhado no processo (`/tmp`, cache array, estáticos) | assert de vazamento falha numa árvore intacta; `id = null` depois de um hook de dedup |
| 16 | Roteamento de réplica sob ParaTest | 500 só no CI, `relation "..." does not exist`, em endpoint de métrica |
| 17 | Insert com id explícito não avança a sequence | `duplicate key ... _pkey` num INSERT sem `id`, batendo num id que o próprio teste fixou |
| 18 | `statement_timeout` no seed canônico sob paralelismo | `SQLSTATE[57014] canceling statement due to statement timeout` dentro de um seeder |

Uma falha pode combinar classes (factory aleatória + worker paralelo, por exemplo). Nomear todo mecanismo encontrado, mas corrigir o que o log mostra disparando.

## Veredito

Um destes, com evidência:

- **FLAKY** — a entrada fora de controle e o mecanismo estão identificados; o código sob teste está correto. → corrigir.
- **FALHA REAL** — a falha é determinística dado o código (ligada a um diff recente de produção, reproduz todo run, nenhuma entrada fora de controle na cadeia). → reportar causa raiz e parar. **Não alterar comportamento de produção sem ser pedido.**
- **INCONCLUSIVO** — dizer exatamente o que falta ("preciso do timestamp do run para testar a hipótese de meia-noite", "preciso saber se um retry passou") e perguntar.

Disciplina de evidência: todo veredito cita file:line no teste e no código de produção, mais a linha do log que aquilo explica. "Parece flaky" não é veredito; "o assert compara `Carbon::today()` calculado às 23:59:58 contra uma linha criada depois da meia-noite — tests/Unit/TermsRoutesTest.php:42" é.

Reprodução dá confiança, nunca é portão: alguns flakes disparam 1 em 1000 runs, e **não reproduzir jamais rebaixa um veredito FLAKY** que tem mecanismo nomeado. Técnicas determinísticas de repro por classe em `references/reproduction.md`.

## Corrigir (só no veredito FLAKY)

- Aplicar a correção canônica da classe — esses padrões estão assentados; não inventar estilo novo para classe conhecida.
- Corrigir na **raiz**: se o mecanismo é uma query de produção ambígua (classe 4), o `orderBy` pertence ao repositório, não à expectativa do teste.
- Respeitar as regras de autoria do repo (`.claude/docs/test-quality/CLAUDE.md` §Authoring): `DisableModelObserver` em toda classe, `Carbon::setTestNow()` resetado no `tearDown()`, nomes de teste em snake_case, `vendor/bin/sail bin pint --dirty` antes de fechar.
- Diff cirúrgico: tocar só o mecanismo flaky. Outros flakes latentes no mesmo arquivo entram no relatório — não corrigir o que não foi pedido.
- Depois da correção: rodar o teste/classe afetada (`vendor/bin/sail artisan test --compact --filter=<nome>`) e re-rodar o repro — o instante ruim simulado tem que passar agora.

## Formato do relatório

```
## Análise de flakiness — <TestClass::test_method>

**Veredito**: FLAKY | FALHA REAL | INCONCLUSIVO (confiança: alta/média/baixa)
**Classe**: <número e nome da taxonomia, ou "novo padrão">
**Mecanismo**: <a entrada fora de controle e como ela produz exatamente essa linha de log>

### Evidência
<file:line + o trecho de log que cada um explica>

### Reprodução
<o que foi tentado e o resultado — ou por que foi pulado; registrar explicitamente que
não reproduzir não enfraquece o veredito quando o mecanismo está nomeado>

### Correção   ← só quando FLAKY
<resumo do diff; resultado do run após a correção; resultado do re-run do repro>

### Flakes latentes no mesmo arquivo   ← só se avistados
<listados, não corrigidos>
```

Reportar no idioma do usuário. Em FALHA REAL, terminar na causa raiz e no caminho de código afetado — a correção é decisão do time dono, não desta análise.

## Catálogo vivo

Mecanismo novo que não casa com nenhuma classe: nomear como "novo padrão" no relatório e propor a entrada nova ao final — número seguinte, assinatura no log, assinatura no código, correção canônica — para `references/taxonomy.md`. Um flake corrigido que não vira entrada volta.

## Recursos

- **`references/taxonomy.md`** — as 18 classes completas: assinatura no log, assinatura no código (grep), correção canônica, mais as emendas às classes 4, 10, 13 e 14.
- **`references/reproduction.md`** — como reproduzir cada classe de forma determinística, e quando pular o repro.
