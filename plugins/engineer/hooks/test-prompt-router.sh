#!/bin/sh
# Self-check for prompt-router.sh. Feeds real UserPromptSubmit payloads and
# asserts which skill each one names. Run: sh plugins/engineer/hooks/test-prompt-router.sh
set -e

ROUTER=$(cd "$(dirname "$0")" && pwd)/prompt-router.sh

run() { printf '{"cwd":"/tmp/x","hook_event_name":"UserPromptSubmit","user_prompt":"%s"}' "$1" | sh "$ROUTER"; }
wants() {
  got=$(run "$1")
  case "$got" in *"$2"*) ;; *) echo "FAIL: [$1] should name $2, got: ${got:-<empty>}"; exit 1 ;; esac
}
silent() {
  got=$(run "$1")
  [ -z "$got" ] || { echo "FAIL: [$1] should stay silent, got: $got"; exit 1; }
}

wants "check the pr comments that were made" "engineer:pr-review-principles"
wants "analisa os comentarios do PR" "engineer:pr-review-principles"
wants "responde o coderabbit" "engineer:pr-review-principles"
wants "resolve as threads do pull request" "utils:gh-communication"

wants "abre o PR" "engineer:pr-principles"
wants "open a pull request for this" "engineer:pr-principles"
wants "rewrite the pr description" "engineer:pr-principles"

wants "comenta na DEVX-123" "utils:jira-communication"
wants "cria um ticket pro time" "utils:jira-communication"

wants "write a spec for the checkout flow" "invent no IDs"
wants "quebra isso em tarefas" "invent no IDs"
wants "monta o plano de migracao" "invent no IDs"

# Asking for depth is the one case the brevity line must not fire.
silent "explain the spec you wrote"
silent "detalha esse plano pra mim"

# Reviewing someone else's code is not review triage.
silent "review this function for bugs"
silent "refactor the parser"
silent "why does this test fail"

# Codex sends the text under "prompt" instead of "user_prompt".
got=$(printf '{"cwd":"/tmp/x","hook_event_name":"UserPromptSubmit","model":"gpt","prompt":"abre o PR"}' | sh "$ROUTER")
case "$got" in *"engineer:pr-principles"*) ;; *) echo "FAIL: Codex-shaped payload did not route: ${got:-<empty>}"; exit 1 ;; esac

# A repo path carrying a trigger word must not fire on its own.
got=$(printf '{"cwd":"/Users/x/dev/pr-review-tooling","hook_event_name":"UserPromptSubmit"}' | sh "$ROUTER")
[ -z "$got" ] || { echo "FAIL: payload without user_prompt fired: $got"; exit 1; }

# A null prompt is no prompt: the cwd must not route in its place.
got=$(printf '{"cwd":"/Users/x/dev/pr-review-tooling","prompt":null}' | sh "$ROUTER")
[ -z "$got" ] || { echo "FAIL: null prompt routed on the cwd: $got"; exit 1; }

# The router runs on every prompt and must stay a single awk process. With only
# awk on PATH, a grep, sed or tr slipped back in fails here, as a missing route
# or a "not found" on stderr, rather than as a hook timeout on a slow machine.
want=$(run "abre o PR")
SH=$(command -v sh)
bin=$(mktemp -d)
ln -s "$(command -v awk)" "$bin/awk"
got=$(printf '{"cwd":"/tmp/x","hook_event_name":"UserPromptSubmit","user_prompt":"abre o PR"}' | PATH="$bin" "$SH" "$ROUTER" 2>&1)
rm -rf "$bin"
[ -n "$want" ] && [ "$got" = "$want" ] || { echo "FAIL: router needs a command besides awk: ${got:-<empty>}"; exit 1; }

got=$(run "check the pr comments that were made")
case "$got" in
  '{"hookSpecificOutput":{"hookEventName":"UserPromptSubmit","additionalContext":"'*'"}}') ;;
  *) echo "FAIL: output is not the UserPromptSubmit shape: $got"; exit 1 ;;
esac

echo OK
