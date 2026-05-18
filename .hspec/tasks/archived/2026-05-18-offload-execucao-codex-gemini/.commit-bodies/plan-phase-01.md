Fase fundacional do offload: estabiliza o schema antes de mexer em qualquer skill — phases 02 e 03 dependem das chaves `agents.*` estarem lidas com defaults retrocompatíveis para que `agents.implement_plan_executor`/`agents.audit` funcionem como gate de roteamento.

Reusa o padrão de `use_worktrees` (mesmo arquivo, mesmo reader, mesmo teste-precedente) em vez de introduzir `.hspec.yaml` ou prompt interativo, conforme decidido no grill.
