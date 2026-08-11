#!/bin/sh
# engineer — UserPromptSubmit: names the standard that governs this prompt.
#
# Claude Code drops descriptions from an over-budget skill listing,
# least-invoked first, so a principles skill that has not fired recently loses
# the keywords it needs to ever fire again. Naming it outright breaks the loop.

IN=$(cat)

# The sed below silently leaves the whole payload in $P when it finds no match,
# so without this guard cwd and transcript_path match as if the user typed them.
case "$IN" in *'"user_prompt"'*) ;; *) exit 0 ;; esac

P=$(printf '%s' "$IN" | tr -d '\n' |
  sed -e 's/.*"user_prompt"[[:space:]]*:[[:space:]]*"//' -e 's/"[[:space:]]*[,}].*$//' |
  tr '[:upper:]' '[:lower:]')

[ -n "$P" ] || exit 0

has() { printf '%s' "$P" | grep -Eq "$1"; }

PR='(^|[^a-z])prs?([^a-z]|$)|pull request|#[0-9]+'
BOT='coderabbit|releezy|sourcery|copilot'
REVIEW='review|revis|coment|comment|thread|reviewer|revisor|feedback|responde|respond|reply|answer'
OUT=''
add() { OUT="${OUT:+$OUT }$1"; }

# A named review bot is signal enough; anything else needs a PR reference too,
# so "review this function" stays out of review triage.
{ has "$BOT" || { has "$PR" && has "$REVIEW"; }; } &&
  add 'Review feedback on a PR: apply skill engineer:pr-review-principles to triage the findings, then utils:gh-communication to write the replies and resolve the threads.'

has 'pull request|(^|[^a-z])prs?([^a-z]|$)' &&
  has 'abre|abrir|open|manda|mandar|criar|create|sobe|subir|push|descri|description|titul|title' &&
  add 'Opening or rewriting a PR: apply skill engineer:pr-principles, and utils:gh-communication for the body.'

has 'devx-[0-9]+|qual-[0-9]+|jira|atlassian|ticket|card|chamado' &&
  add 'Anything posted to Jira: apply skill utils:jira-communication before writing it.'

[ -n "$OUT" ] || exit 0

printf '{"hookSpecificOutput":{"hookEventName":"UserPromptSubmit","additionalContext":"%s"}}\n' "$OUT"
