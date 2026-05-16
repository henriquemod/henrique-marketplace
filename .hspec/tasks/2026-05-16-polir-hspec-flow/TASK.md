# TASK: 2026-05-16-polir-hspec-flow

**Created:** 2026-05-16 | **Status:** initialized

## Raw Intent

I want to give a polish in this hspec flow, i just made my first task and archived at @.hspec/tasks/archived/2026-05-16-revisar-engineering-plugin/ , few things got my attention, the debreafing was still too revealing, i was not sure wich LLM were running the sugabents in any of the phases of the framework, lets see how GSD (~/.claude/) aproaches this, i know it asks wich LLM profile to choose, usually i go in `balanced`, and then kind of dinamicly determine wich LLM a subagent will use, other thing, eventought the task is finised, the @.hspec/tasks/archived/2026-05-16-revisar-engineering-plugin/TASK.md still has initialized status, indicating we dindt pay atention on the proper state sync, implementation.md in lowercase while the rest of the md files uses uppercase, at the implementation plan, when finished the agent asked to archive the task instead of suggesting the archive command, not only that but in gsd the suggested next command always have a previous instruction ot do a clean before the suggested command

## Goal (agent interpretation)

*Interpretação do agente:* polir o framework hspec após o primeiro uso real, atacando rugosidades observadas — (1) DEBRIEFING.md ainda revelando demais sobre o processo interno (deveria ser uma defesa de PR, não um log de execução); (2) ausência de seleção/visibilidade de perfil de LLM por subagente (inspirar-se no modelo `balanced` do GSD em `~/.claude/`, que escolhe LLM dinamicamente por subagente); (3) state.json desincronizado — TASK.md de task arquivada ainda mostrava `initialized` em vez do estado final; (4) inconsistência de case em artefatos (`implementation.md` minúsculo enquanto outros são maiúsculos); (5) UX de próximo passo — comandos hspec pedem para "arquivar a task" em prosa em vez de sugerir `/engineering:hspec-archive`, e não seguem o padrão GSD de prefixar a sugestão com instrução de limpeza de contexto.

## Scope

**In:**
- *A definir durante o grill.*

**Out:**
- *A definir durante o grill.*

## Open Questions (for grill)

- *Nenhuma identificada de cara — o grill vai descobrir.*
