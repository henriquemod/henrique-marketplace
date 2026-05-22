# hspec-nuke — Recovery

O nuke é destrutivo no working tree mas **não** no histórico do git. Para recuperar:

- `git reflog` → encontre o sha imediatamente antes do commit de nuke.
- `git revert <sha-do-nuke>` → reintroduz a árvore da task e restaura `active_task`.
- `git checkout <sha-do-nuke>~1 -- .hspec/tasks/<slug>` → traz apenas a pasta da task de volta sem mexer em `state.json`.

Nunca force-push depois de um nuke — isso é o que torna a recuperação possível. Não há diretório `nuked/` preservado no disco; o histórico é a única fonte de verdade.
