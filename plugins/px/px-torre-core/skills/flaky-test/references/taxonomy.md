# Taxonomia de flakes do px-torre-core

Cada classe traz três coisas: **no log** (como a falha aparece), **no código** (o padrão de grep que encontra o mecanismo antes dele falhar — usado pela auditoria estática) e **correção** (o padrão já assentado neste repo).

Os padrões de grep assumem `rg` a partir da raiz do repo, escopo em `tests/` salvo indicação contrária. São sensores de suspeita, não veredito: cada hit exige leitura do trecho antes de virar achado.

---

## 1. Fronteira de relógio (meia-noite / segundo / virada de mês)

**No log**: asserts de data errando por um dia ou um segundo; run que falhou perto de 00:00 ou na borda do mês; `toDateString()` divergindo.

**No código**: `rg -n "Carbon::(today|now)\(\)|now\(\)->(startOfDay|toDateString|format)" tests/` em teste sem `setTestNow`/`freezeTime` na mesma classe.

**Correção**: `Carbon::setTestNow()` fixado num **instante interior seguro — meio-dia, meio do mês** (`Carbon::create(2026, 1, 15, 12, 0, 0)`), resetado no `tearDown()`. Nunca congelar numa borda.

---

## 2. Relógio do PHP vs `NOW()` do Postgres

**No log**: teste com tempo congelado ainda falha numa comparação `whereRaw("... < NOW()")`.

**No código**: `rg -n "NOW\(\)|CURRENT_(DATE|TIMESTAMP)" app/ database/` cruzado com testes que congelam tempo para exercitar essas queries.

**Correção**: não usar `setTestNow` — o Postgres ignora. Semear dado com margem de um período inteiro (`subDays(31)` para expiração de 30 dias). Ver a ressalva T2 em `.claude/docs/test-quality/references/determinism-mocking.md`.

---

## 3. Unique composta + factory aleatória (paradoxo do aniversário)

**No log**: `UniqueConstraintViolationException` / `SQLSTATE[23505] duplicate key`; a falha pula entre testes a cada run.

**No código**: `rg -n "->count\([0-9]+\)|->times\(" tests/` em factory cujo model tem unique composta e cuja coluna restrita vem de faker.

**Correção**: `->sequence(fn (Sequence $s) => [...])` para tornar a coluna restrita distinta por linha. **Nunca alargar o range do faker** — só deixa mais raro. (T2.1)

---

## 4. Ordenação não determinística

**No log**: assert sobre resultado de `first()`/`take(n)` alterna entre duas linhas válidas; empate na coluna ordenada.

**No código**: `rg -n "orderBy\(" app/` sem desempate por `id`; `rg -n "->first\(\)|->take\(|\[0\]" tests/` sobre coleções vindas de query sem ordem total.

**Correção**: desempate secundário `orderBy('id')`. Se a ambiguidade está no código de **produção** (query de repositório), corrigir lá — é bug de determinismo real que o teste expôs, e vale corrigir.

**Emenda 4a — slot limitado**: quando a ordenação decide **quem ganha uma vaga limitada** (ação em lote com quota), o assert de contagem (`"1 com sucesso, 1 com erro"`) é simétrico e passa nas duas ordens — só o assert de identidade pega a inversão (`Failed asserting that null is identical to <id>` logo após uma mensagem que passou). Corrigir em produção (`orderBy('id')` no fetch do lote); relaxar o assert para "exatamente um anexado" esconde indeterminismo real de produção.

**Emenda 4b — URL assinada**: teste com relógio congelado ainda flaka em **URL assinada** recalculada: o disco fake grava `now()->addHour()->timestamp` na URL e a expectativa recalcula depois do request, então cruzar a borda do segundo erra por 1 (`?expiration=…855` vs `…854`). `$this->freezeTime()` antes do request.

---

## 5. Irmãos em paralelo / linhas compartilhadas

**No log**: asserts de contagem errando por N; linhas aparecendo que o teste não criou; IDs hardcoded colidindo.

**No código**: `rg -n "assertCount\(|::count\(\)|assertDatabaseCount\(" tests/` sobre query não escopada; `rg -n "['\"]id['\"] => [0-9]{1,4}\b" tests/` para IDs hardcoded baixos.

**Correção**: escopar as queries às entidades do próprio teste (filtrar pela company/freight criada); tirar IDs hardcoded; reusar linhas canônicas do seed para colunas `UNIQUE`.

---

## 6. Mocks `alias:`/`overload:` (reuso de worker)

**No log**: `RuntimeException: Could not load mock X, class already exists` — verde sozinho, vermelho depois de outro arquivo.

**No código**: `rg -n "mock\(['\"](alias|overload):" tests/`.

**Correção**: costura injetável — embrulhar a chamada estática num método `protected` e sobrescrever numa subclasse anônima. **Nunca `@runInSeparateProcess`** — mata o teste inteiro aqui. (T5.1)

---

## 7. Rate limiting

**No log**: 429 vindo de autenticação repetida em helpers, ou teste de rate limit passando à toa.

**No código**: `rg -n "RateLimit|throttle" tests/ app/Http/` em teste sem `EnforcesRateLimitInTests`.

**Correção**: testes que asseguram o próprio limiter usam `use EnforcesRateLimitInTests` (limpa o allowlist de `127.0.0.1` vindo do phpunit.xml).

---

## 8. Efeito colateral de observer/evento

**No log**: linhas extras, hooks de dedup disparando, notificações/jobs mutando estado no meio da fixture.

**No código**: `rg -L -n "DisableModelObserver" tests/` para classes sem o trait; `rg -n "factory\(" tests/` em fixture de model observado, fora de `withoutEvents()`.

**Correção**: `withoutEvents()` em volta da criação da fixture; conferir que a classe usa `DisableModelObserver` e reabilita só o que precisa.

---

## 9. Chamada externa não mockada

**No log**: timeouts, erros de DNS, payload real de API na falha.

**No código**: `rg -L -n "Http::fake" tests/` em testes que exercitam client HTTP; `rg -n "new Client\(|Guzzle" app/` para clients próprios.

**Correção**: `Http::fake()` + `Http::assertSent()`. Cuidado com estáticos que carregam client HTTP próprio (Google ADC) que `Http::fake()` não intercepta → costura da classe 6.

---

## 10. Overflow de mês/dia do Carbon

**No log**: diff de data errando por um dia ou um mês; só falha nos dias 29-31 (ou 29/02); fixture construída com `subMonth()`/`subMonths(n)`/`subYears(n)`.

**No código**: `rg -n "subMonths?\(|subYears?\(|addMonths?\(" tests/ app/`, e especialmente `rg -n "subMonths?\([^)]*\)->startOf"` (ordem invertida).

**Correção**: duas correções distintas, ambas necessárias — fixar o relógio num dia que existe em **todo** mês (`Carbon::parse('2026-06-15 12:00:00')`) **e** ordenar as chamadas para o overflow não poder acontecer (`now()->startOfMonth()->subMonth()`, nunca `subMonth()->startOfMonth()`). `travelTo(Carbon::now())` congela a data *real* e não corrige nada aqui.

---

## 11. Busca numérica vazando pelo `ilike` (a espécie chamariz)

**No log**: teste com `search=<id>` conta 2 esperando 1; `Failed asserting that 2 is identical to 1`; `assertExactJson` com uma linha a mais — verde local, vermelho no CI.

**No código**: `rg -n "['\"]search['\"] =>|\?search=" tests/` em teste que assere contagem exata sem fixar id alto nem as colunas aleatórias.

**Correção**: um banco CI novo dá ao alvo um id de 1-2 dígitos, e o SearchPipe (espelhando o `$search` do Nova) faz OR de `ilike '%termo%'` sobre `cpf`/`cnpj`/`md5_hash`/`email`/`uuid`/`(price+commission)::text` aleatórios do chamariz. Dar ao alvo um id alto e distintivo (`['id' => 98111111]`, ou `setval(pg_get_serial_sequence('freights','id'), 98311110)` antes de montar as fixtures) **e** fixar toda coluna aleatória que o pipe busca. Ler o SearchPipe antes de escrever ou julgar um teste de busca; asserir `contains` em vez de contagem exata também imuniza.

---

## 12. Valor aleatório de factory cruzando um branch de comportamento

**No log**: uma linha criada pelo teste some do resultado, sem erro; passa na maioria dos runs.

**No código**: `rg -n "randomElement\(|faker->numberBetween|->randomFloat" database/factories/` em coluna que o código de produção usa como limiar ou classificação.

**Correção**: o sorteio cruza um limiar ou dispara um observer cujo efeito a query sob teste filtra — `rating <= 2` abre uma moderação; classificação `success_route`/`churn_activation` do `SuccessManagerTeam` dispara o `CompanyPortfolioDivertObserver` e zera `companies.success_manager_id`. Fixar exatamente o atributo que o branch lê. Conferir também se a factory grava o **valor** do enum, não o label (`randomElement(Enum::options())` devolve labels).

---

## 13. Comparação de id entre tabelas

**No log**: `assertContains`/`assertNotContains` sobre ids falha por causa de uma linha de outra tabela.

**No código**: `rg -n "assertNot?Contains\(" tests/` sobre coleção mista de tipos.

**Correção**: sequências independentes entregam o mesmo número a duas entidades. Asserir sobre pares `"entidade:id"` (ou filtrar por tipo antes) — nunca ids crus de coleção mista.

---

## 14. Dependência de linha de seed/migration

**No log**: uma classe inteira quebra depois de um PR não relacionado que semeou uma linha nova; `setUp()` apaga fixtures por nome (`where('name', 'nova_v1_access')`).

**No código**: `rg -n "where\('name', '" tests/` dentro de `setUp`/`tearDown`; `rg -n "FeatureFlag|system_parameters" tests/`.

**Correção**: limpar a tabela inteira (`FeatureFlag::query()->delete()`), ou criar as linhas de que o teste precisa (`system_parameters`) em vez de depender do seed. Lista de nomes conhecidos é correção com prazo de validade.

---

## 15. Recurso compartilhado no processo (`/tmp`, cache array, estáticos, singletons memoizados)

**No log**: assert de vazamento sobre `glob(sys_get_temp_dir().'/prefix_*')` falha numa árvore intacta; hook de dedup em `creating` anula o insert e deixa `id = null`.

**No código**: `rg -n "sys_get_temp_dir\(|tempnam\(|static \\\$" tests/ app/`.

**Correção**: o ParaTest reusa processo e `/tmp` entre testes e arquivos, e runs interrompidos deixam entulho. Marcar artefatos com token por run (`uniqid()`) e filtrar por ele; para caches em processo e hooks de dedup, montar a fixture dentro de `withoutEvents()` ou resetar o cache no `setUp()`.

---

## 16. Roteamento de réplica sob ParaTest

**No log**: 500 só no CI, `relation "..." does not exist`, em endpoint de métrica/leitura; passa local.

**No código**: `rg -n "db_read_routing|pgsql_replica" app/ config/ tests/`.

**Correção**: `pgsql_replica.database` resolve de `env('DB_DATABASE')` na carga do config — o banco base que o worker nunca migrou; o `RefreshDatabase` só transaciona o `pgsql`. `config(['db_read_routing.purposes.<purpose>' => false])` no `setUp()`. Não é flaky: quebrado deterministicamente no CI, verde deterministicamente local.
