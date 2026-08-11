# Reprodução de flakes

Reprodução dá confiança, nunca é portão. Alguns flakes disparam 1 em 1000 runs: **não reproduzir não rebaixa um veredito FLAKY** com mecanismo nomeado. Reproduzir vale quando é barato — e quase sempre é, porque a maioria das classes tem repro *determinístico* (simular o instante ruim em vez de rodar e rezar).

## Onde pegar a falha

**Log colado**: extrair classe de teste, método, mensagem de assert/exceção e o dado que vazou para a mensagem (datas, IDs, SQL, nome da constraint).

**Run do GitHub Actions ou PR**: o job de teste vive no workflow "Pull Request Validator" e roda `php artisan test -p --processes=4 --parallel --exclude-group=rich-seeds-local-only,destructive-seeds`.

- A partir de um PR: `gh pr checks <número>` para achar o run ID.
- Logs são enormes; nunca despejar cru: `gh run view <run-id> --log-failed | grep -B 5 -A 40 -E "FAILED|Errors?:|Failures?:|Exception"`.
- Registrar se o mesmo commit passou num retry — pass/fail no código idêntico já é evidência forte de flakiness.

## Repro determinístico por classe

**Fronteira de relógio (1)**: não rerodar e rezar — *simular* o instante ruim. `Carbon::setTestNow(Carbon::create(2026, 1, 15, 23, 59, 58))` temporariamente no teste, e rodar uma vez.

**Colisão de unique (3)**: rodar o teste isolado um punhado de vezes — `for i in {1..10}; do vendor/bin/sail artisan test --compact --filter=<método> || break; done` — ou subir o `count(N)` temporariamente para tornar a colisão quase certa.

**Overflow de mês (10)**: `travelTo(Carbon::parse('2026-07-31 12:00:00'))` — o overflow dispara todo run num dia 31.

**Colisão de substring de id (11)**: reproduzir o banco CI novo localmente com `DB::statement("SELECT setval(pg_get_serial_sequence('<tabela>','id'), 1)")` no topo do teste. Sensor determinístico: o teste antigo devolve 2 linhas, o corrigido devolve 1.

**Sequence atrás de id fixo (17)**: sensor determinístico — `DB::statement("SELECT setval(pg_get_serial_sequence('<tabela>','id'), <menor id fixo menos 1>)")` no `setUp`, depois dos ids fixos. Em `LineRequiredCoursesStatusServiceTest`, `setval(..., 62)` reproduz `Key (id)=(63) already exists` em 3 dos 12 testes da classe.

**Dependência de ordem/paralelismo (4, 5, 6, 15)**: rodar o arquivo inteiro, depois o arquivo junto com o arquivo suspeito anterior, em modo paralelo.

**Roteamento de réplica (16)**: não precisa de repro estatístico — é determinístico no CI. Confirmar lendo a resolução de `pgsql_replica.database`.

Repro caro (varredura ParaTest completa): pular e dizer que pulou.

## Depois da correção

Sempre: rodar o teste/classe afetada (`vendor/bin/sail artisan test --compact --filter=<nome>`) e re-rodar o repro que existia — o instante ruim simulado tem que passar agora. Remover do teste qualquer instrumentação temporária de repro (`setTestNow` de borda, `setval`, `count` inflado) antes de fechar.
