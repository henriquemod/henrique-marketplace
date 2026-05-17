# grill: 2026-05-17-hspec-gemini-cli-web-research-subagent

## Summary

Grilled o design de uma capability transversal do hspec para delegar web research a CLIs externos (Gemini CLI, Codex CLI) em modo headless, com fallback gracioso pro Claude interno. O entendimento original ("subagent wrapper para o grill") evoluiu para "scripts deterministicos invocados por uma skill compartilhada referenciada", disponível em qualquer fase do hspec (grill, plan-phase, audit). O contrato de I/O foi fixado em JSON com schema rígido (`summary`, `findings`, `confidence`, `gaps`), o trigger é híbrido com `AskUserQuestion` de menu dinâmico, e cada resultado de research persiste em `.hspec/tasks/<slug>/research/` com link em `decisions.json` quando alimenta uma decisão — preservando a cadeia causal do audit.

## Locked decisions

- decision-1: Trigger híbrido com `AskUserQuestion` por invocação — rationale: preserva agência sobre gasto de tokens, evita disparo invisível.
- decision-2: Menu dinâmico (`command -v`) — rationale: menor atrito, alinhado a "descarregar tokens", degrada elegante quando só Claude está disponível.
- decision-3: Output JSON com schema fixo + 1 retry + fallback para Markdown — rationale: `gemini -p -o json` suporta nativo; schema força marcação de `gaps`/`confidence`; fallback não trava o grill.
- decision-4: Briefing curado pelo grill-agent com pergunta + sub-perguntas + contexto da conversa + critérios + schema colado no prompt — rationale: backend externo não compartilha contexto; inferência é o core do valor.
- decision-5: Modelos de 1M context obrigatórios em ambos os CLIs externos — rationale: a delegação só faz sentido com qualidade preservada; janela ampla absorve briefing rico + material da web.
- decision-6: Capability transversal (grill + plan-phase + audit) — rationale: dor concentrada no grill mas aplicável às outras fases; wrapper genérico, trigger por skill.
- decision-7: Fallback com confirmação direto para Claude interno (sem cascata externa) — rationale: cascata silenciosa anularia o objetivo da task; Claude interno é o único backend garantido.
- decision-8: Default fixo `gemini > codex > claude-interno` (sem config persistente) — rationale: alinhado ao objetivo; evita superfície de configuração desnecessária.
- decision-9: Persistir em `.hspec/tasks/<slug>/research/<timestamp>-<slug>.json` + link em `decisions.json` quando virar decisão — rationale: audit do hspec depende da cadeia causal; sem rastro, cadeia quebra.
- decision-10: Só scripts em `plugins/engineering/scripts/`, sem subagent — rationale: simplicidade; sem necessidade atual de inteligência durante execução; subagent fica como evolução futura.
- decision-11: Skill compartilhada referenciada em `plugins/engineering/skills/web-research/SKILL.md` — rationale: DRY entre as 3 skills consumidoras; padrão emergente do hspec.

## Open for planner

- Definir IDs exatos dos modelos 1M context disponíveis em cada CLI na época da implementação (verificar `gemini --help`, `codex --help`, docs de cada provedor).
- Definir o schema JSON final em detalhe (chaves, tipos, opcionais) — base proposta: `{summary, findings[{claim, source}], confidence, gaps}`.
- Layout interno do `research-dispatch.sh`: como roteia entre backends, como invoca cada CLI, como faz validação de JSON (provavelmente `jq` + schema check), como implementa o retry (1x) e fallback para Markdown.
- Template do `AskUserQuestion` reutilizável (texto, header, ordem das opções dado o menu dinâmico).
- Conteúdo de `plugins/engineering/skills/web-research/SKILL.md`: protocolo completo incluindo quando oferecer, como montar briefing, persistência, link em `decisions.json`.
- Modificações pontuais em `hspec-grill/SKILL.md`, `hspec-create-plan/SKILL.md` e `hspec-audit/SKILL.md` para referenciar a skill compartilhada.
- Estrutura do arquivo de briefing (JSON passado para `research-dispatch.sh`): chaves esperadas e como o schema de output é embedado.
- Decisão de plan-phase: testes — vale criar fixtures para o dispatcher ou validação é manual?

## Artifacts written

- .hspec/tasks/2026-05-17-hspec-gemini-cli-web-research-subagent/FINDINGS.md
- .hspec/tasks/2026-05-17-hspec-gemini-cli-web-research-subagent/decisions.json
