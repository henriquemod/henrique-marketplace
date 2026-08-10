# Correção dos defeitos da skill `inertia-parity-fix` Specification

## Problem Statement

A skill `px-torre-core@0.3.0 / inertia-parity-fix` foi executada ponta a ponta num ticket real e entregou o resultado, mas o operador tropeçou em 8 defeitos: o script de comentário no Jira é chamado por um caminho que não existe a partir do repo, exige nomes de variável de ambiente que a máquina não tem, e estoura `KeyError` cru em vez da validação legível que já está escrita; o preflight de evidência manda **parar e perguntar** num ambiente perfeitamente capaz de printar a tela; e dois blocos de shell pressupõem estado que não sobrevive entre chamadas de ferramenta. O único desvio real de comportamento foi o preflight (a skill mandava interromper o usuário sem motivo) — o resto é fricção que faz a skill parecer quebrada na primeira vez que alguém a usa.

## Goals

- [ ] O caminho feliz do Passo 6 (comentar no Jira com evidência embutida) roda em **uma** chamada de Bash, sem wrapper em diretório temporário e sem `export` entre chamadas.
- [ ] O preflight do Passo 5b só interrompe o usuário quando **nenhum** caminho de captura existe — nunca porque um binário instalável não está instalado.
- [ ] Nenhum valor que é local da máquina (porta de banco, caminho absoluto) fica duplicado dentro da skill.

## Out of Scope

Explicitamente excluído. Documentado para evitar escopo crescente.

| Feature | Reason |
| --- | --- |
| Reclassificar o banco `.../px` de "cópia" para "primário de produção ao vivo" | O dono do repo confirmou que a skill está correta: é cópia. O erro está no contexto local dele, que ele mesmo corrige. |
| Corrigir o contexto local do px-torre-core | Outro repositório, e o dono já assumiu a correção. |
| Reescrever os ~30 roteiros de captura para o `playwright` oficial | `playwright-cli` é o pacote npm `@playwright/cli` (Microsoft, v0.1.15) e está instalado nesta máquina; reescrever o protocolo troca uma linha de instalação por 30 edições sem ganho de comportamento. |
| Flags `--host` / `--email` no script | O fallback de variável de ambiente já resolve os dois nomes usados na prática; flag é superfície de API sem demanda. |
| Mover o script para o `bin/` do plugin (invocável por nome puro) | Funcionaria — o harness põe `<plugin>/bin` no PATH —, mas nenhum plugin do marketplace usa esse mecanismo, e o padrão `<skill-dir>/scripts/...` já está estabelecido pelo `tlc-spec-driven`. Reusar o padrão existente é o degrau mais baixo. |
| Fazer o script ler `.env`/`~/.netrc` para achar credencial | Ambiente já expõe as três variáveis; ler arquivo é caminho novo para o mesmo dado. |

---

## Assumptions & Open Questions

Toda ambiguidade está resolvida ou registrada aqui.

| Assumption / decision | Chosen default | Rationale | Confirmed? |
| --- | --- | --- | --- |
| `${CLAUDE_PLUGIN_ROOT}` não serve para o snippet de Bash | Instruir a resolver o diretório da skill (o harness injeta `Base directory for this skill:` no prompt) e escrever `<skill-dir>/scripts/...`, igual ao `tlc-spec-driven` | Verificado nesta sessão: `env` não tem `CLAUDE_PLUGIN_ROOT`, então `${CLAUDE_PLUGIN_ROOT}` expandiria para string vazia e o caminho ficaria pior que o atual | y |
| As portas de banco divergem entre máquinas (51571/54926 aqui, 15432/15433 na Linux do relatório) | Remover **qualquer** número de porta de banco da skill e deixar a URL vir do contexto que o projeto já carrega na sessão, sem nomear de onde | Confirmado pelo dono: são túneis Teleport e a porta troca a cada conexão nova, então nenhum número escrito na skill sobrevive à próxima conexão. O contexto do projeto já chega na sessão sem a skill pedir | y |
| O marketplace pode citar o arquivo de contexto particular do px-torre-core como fonte | Não pode: nenhum arquivo particular do repo é nomeado em nenhum lugar do marketplace, inclusive nas 2 menções que já existem hoje | Restrição do dono — para todos os efeitos este marketplace desconhece a existência daquele arquivo. A regra que a menção carregava (não spawnar subagente sem pedido) fica; a citação sai | y |
| Porta do app (não é Teleport) | Manter a regra que já existe — derivar do `APP_URL` do `.env` da worktree — e mantê-la explícita, inclusive o anti-padrão de hardcodar a porta | Pedido do dono: "instrua o agente a utilizar a porta provisionada na worktree". A alocação a partir de 8100 é comportamento do `worktree-setup.sh`, não valor rotativo, e é o que justifica a regra | y |
| Qual dos três desfechos de B5 adotar | (a) documentar a origem (`npm i -g @playwright/cli`) e trocar o desfecho do preflight de "pare e pergunte" para "instale e siga" | A evidência decidiu: o binário existe e é um pacote npm público. Perguntar ao usuário sobre uma instalação de um comando é o mesmo defeito que B5 aponta | y |
| `--dry-run` hoje funciona sem credencial | Preservar: a validação de credencial roda em `main()` apenas no caminho que vai à rede | Regressão silenciosa em quem usa `--dry-run` para revisar o ADF antes de postar | y |
| Onde a validação de credencial deve rodar | No topo de `main()`, antes de abrir o `.md` e antes de qualquer `open()` de evidência | O relatório mostra o traceback saindo de `upload()` depois de o arquivo já ter sido lido; falhar antes de tocar arquivo é o desfecho legível | y |

**Open questions:** none - todas resolvidas ou registradas acima.

---

## User Stories

### P1: Postar o comentário no Jira em uma chamada ⭐ MVP

**User Story**: Como agente executando o Passo 6, quero copiar o comando do script e rodá-lo direto, para não precisar descobrir o caminho real do plugin nem inventar um wrapper em diretório temporário.

**Why P1**: São os quatro defeitos que bloqueiam (B1–B4). Sem eles a skill não conclui o passo que ela mesma define como obrigatório.

**Acceptance Criteria**:

1. WHEN a skill instrui a rodar `jira_evidence_comment.py` THEN a skill SHALL apresentar o caminho resolvido a partir do diretório da própria skill (`<skill-dir>/scripts/...`), nunca relativo ao cwd do repositório, nos 4 pontos onde o comando aparece.
2. WHEN o script roda com `JIRA_URL` e `JIRA_USERNAME` no ambiente e sem `JIRA_HOST`/`JIRA_EMAIL` THEN o script SHALL derivar o host de `JIRA_URL` removendo esquema e barra final, usar `JIRA_USERNAME` como e-mail, e completar a postagem.
3. IF nenhuma das variáveis aceitas para host, e-mail ou token estiver no ambiente THEN o script SHALL encerrar com mensagem única listando os nomes aceitos de cada credencial faltante, antes de abrir qualquer arquivo e sem traceback.
4. WHEN `--dry-run` é passado THEN o script SHALL imprimir o ADF sem exigir nenhuma credencial no ambiente.
5. The tabela de Recursos fixos da skill SHALL nomear as três variáveis de ambiente que o script consome, com os nomes alternativos aceitos.

**Independent Test**: com apenas `JIRA_URL`/`JIRA_USERNAME`/`JIRA_API_TOKEN` exportados, `python3 <skill-dir>/scripts/jira_evidence_comment.py --dry-run DEVX-1 comentario.md evidencia.png` imprime o ADF; com o ambiente vazio, a saída é a mensagem legível e não um `KeyError`.

---

### P1: Preflight que não interrompe um ambiente capaz

**User Story**: Como agente no Passo 5b, quero que o preflight só me mande perguntar ao usuário quando não houver nenhum jeito de printar a tela, para não gastar um turno do usuário com uma instalação de um comando.

**Why P1**: Foi o único desvio real de comportamento observado (B5) — a skill mandava interromper o usuário num ambiente funcional. Junto vem o caso do `.env` ausente (B7), que estoura antes de a tabela de desfechos ser consultada.

**Acceptance Criteria**:

1. WHEN `playwright-cli` não é encontrado e o fix toca frontend THEN a skill SHALL instruir a instalar `@playwright/cli` via npm e seguir a coleta, reservando o `AskUserQuestion` para o caso de a instalação falhar.
2. The tabela de Recursos fixos SHALL registrar que `playwright-cli` é o pacote npm `@playwright/cli`, com o comando de instalação.
3. IF o `.env` do `$ROOT` não existe THEN o preflight SHALL provisionar a worktree com `./scripts/worktree-setup.sh` antes de tentar ler `APP_URL`, em vez de deixar o `grep` falhar.
4. The tabela de desfechos do preflight SHALL ter uma linha própria para o `.env` ausente, distinta da linha de `APP_URL` vazio.

**Independent Test**: numa worktree recém-criada sem `.env`, o roteiro do preflight provisiona e resolve a URL sem erro de arquivo inexistente; com `playwright-cli` ausente, o roteiro instala e segue sem abrir pergunta ao usuário.

---

### P2: Documentação que não carrega valor local nem estado de shell inexistente

**User Story**: Como pessoa lendo a skill em qualquer máquina, quero que ela não me dê porta de banco que só valia em outra máquina nem snippet que depende de variável de shell que não sobrevive entre chamadas.

**Why P2**: Não bloqueia a entrega — é atrito e apodrecimento (B6, B8). Mas é o que faz a skill parecer errada na leitura.

**Acceptance Criteria**:

1. The skill SHALL descrever prod e staging só pelo que não é local da máquina (prod é cópia read-only, staging é read-only, nunca DML), sem host, porta ou nome de base, e SHALL registrar que a porta é túnel Teleport e troca a cada conexão nova.
2. The skill SHALL omitir o nome de qualquer arquivo de contexto particular do px-torre-core, inclusive nas duas menções que existem hoje, preservando a regra que elas carregavam.
3. WHERE a skill precisa da URL do app, ela SHALL mandar usar a porta provisionada da worktree (`APP_URL` do `.env`), mantendo o anti-padrão de hardcodar porta.
4. WHEN um snippet da skill precisa de um valor derivado (raiz do repo, URL do app) THEN a skill SHALL escrevê-lo como um comando por linha cuja saída o agente lê e substitui, sem depender de variável de shell entre chamadas de ferramenta.
5. The skill SHALL declarar explicitamente que cada chamada de Bash abre um shell novo, para que ninguém escreva um snippet que dependa de `export` da chamada anterior.

**Independent Test**: `grep` por `51571`, `54926` e por `$ROOT`/`$BASE` usados fora do comando que os define não retorna nada nos três arquivos da skill.

---

## Edge Cases

- IF `JIRA_URL` vem com barra final (`https://x.atlassian.net/`) THEN o script SHALL normalizar para `x.atlassian.net` antes de montar a URL da API.
- IF `JIRA_HOST` e `JIRA_URL` estão os dois presentes THEN o script SHALL preferir `JIRA_HOST`, preservando o comportamento de quem já configurou o nome original.
- IF o `.md` do comentário não existe THEN o script SHALL falhar com mensagem de arquivo inexistente, e não com traceback de credencial.

---

## Requirement Traceability

| Requirement ID | Story | Phase | Status |
| --- | --- | --- | --- |
| IPFIX-01 | P1: Postar em uma chamada (B1) | T2 | Implementing |
| IPFIX-02 | P1: Postar em uma chamada (B2) | T1 | Implementing |
| IPFIX-03 | P1: Postar em uma chamada (B3) | T1 | Implementing |
| IPFIX-04 | P1: Postar em uma chamada (B4) | T1 | Implementing |
| IPFIX-05 | P1: Preflight capaz (B5) | T3 | Implementing |
| IPFIX-06 | P1: Preflight capaz (B7) | T4 | Implementing |
| IPFIX-07 | P2: Documentação (B6) | T5 | Implementing |
| IPFIX-08 | P2: Documentação (B8) | T4 | Implementing |

**ID format:** `IPFIX-[NUMBER]`

**Status values:** Pending → In Design → In Tasks → Implementing → Verified

**Coverage:** 8 total, 8 mapeados para tasks, 0 sem mapeamento

---

## Success Criteria

- [ ] `python3 <skill-dir>/scripts/jira_evidence_comment.py --selfcheck` passa, cobrindo a derivação de host a partir de `JIRA_URL` e a mensagem de credencial faltante.
- [ ] `grep -rn 'scripts/jira_evidence_comment.py'` na skill não retorna nenhuma ocorrência relativa ao repo.
- [ ] `grep -rn '51571\|54926'` na skill não retorna nada.
- [ ] Nenhum arquivo de contexto particular do px-torre-core é nomeado em nenhum arquivo deste marketplace (`grep -rniE 'local\.md'` vazio).
- [ ] Nenhum desfecho do preflight manda perguntar ao usuário quando existe caminho de captura instalável.
