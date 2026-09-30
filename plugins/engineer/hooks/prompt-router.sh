#!/bin/sh
# engineer — UserPromptSubmit: names the standard that governs this prompt.
#
# Claude Code drops descriptions from an over-budget skill listing,
# least-invoked first, so a principles skill that has not fired recently loses
# the keywords it needs to ever fire again. Naming it outright breaks the loop.
#
# Keep it to one awk process. This hook runs on every prompt, and on a machine
# whose endpoint security vets each exec, a process per pattern ran past the
# hook timeout under load, and a timed-out hook's output is discarded.

exec awk '
function add(line) { out = out (out == "" ? "" : " ") line }

{ s = s $0 }

END {
  # Claude Code sends the text as "user_prompt", Codex as "prompt". Stop when
  # neither is there: matching the whole payload would let cwd and
  # transcript_path fire as if the user typed them.
  if (!sub(/.*"(user_)?prompt"[ \t\r]*:[ \t\r]*"/, "", s)) exit
  sub(/"[ \t\r]*[,}].*$/, "", s)
  p = tolower(s)
  if (p == "") exit

  # The padding lets [^a-z] stand for a word boundary at either end.
  w = " " p " "
  pr = w ~ /[^a-z]prs?[^a-z]|pull request|#[0-9]+/
  bot = p ~ /coderabbit|releezy|sourcery|copilot/
  review = p ~ /review|revis|coment|comment|thread|reviewer|revisor|feedback|responde|respond|reply|answer/

  # A named review bot is signal enough; anything else needs a PR reference
  # too, so "review this function" stays out of review triage.
  if (bot || (pr && review))
    add("Review feedback on a PR: apply skill engineer:pr-review-principles to triage the findings, then utils:gh-communication to write the replies and resolve the threads.")

  if ((p ~ /pull request/ || w ~ /[^a-z]prs?[^a-z]/) && p ~ /abre|abrir|open|manda|mandar|criar|create|sobe|subir|push|descri|description|titul|title/)
    add("Opening or rewriting a PR: apply skill engineer:pr-principles, and utils:gh-communication for the body.")

  if (p ~ /devx-[0-9]+|qual-[0-9]+|jira|atlassian|ticket|card|chamado/)
    add("Anything posted to Jira: apply skill utils:jira-communication before writing it.")

  # The Plain output style lives in the system prompt; a spec skill loads
  # mid-turn, far later in the window, and mints T1/M2 IDs the style forbids.
  # Restate the rule next to the prompt that is about to break it.
  depth = p ~ /explica|explain|detalha|detail|walk me|why |porque|por que|write.?up|report/
  if ((p ~ /spec|especifica|plano|roadmap|milestone|breakdown|tarefas|task list|design doc/ || w ~ /[^a-z]plan(ejar|ning)?[^a-z]/) && !depth)
    add("Plain output: invent no IDs or tags (M1, T2, Phase 3) in the reply, the spec file, or code comments — name each item by what it is. Answer short; detail only when asked.")

  if (out != "")
    printf "{\"hookSpecificOutput\":{\"hookEventName\":\"UserPromptSubmit\",\"additionalContext\":\"%s\"}}\n", out
}'
