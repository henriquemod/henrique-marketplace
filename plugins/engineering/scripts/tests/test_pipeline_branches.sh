#!/usr/bin/env bash
# test_pipeline_branches.sh — exercita os 4 ramos da pipeline
# create-plan-harness-pipeline-impl.sh (PASS, REVISE->PASS, CAP_EXHAUSTED, BLOCK)
# sem qualquer chamada de rede. Estrategia: PATH prepended com diretorio temporario
# contendo um stub `hspec` que intercepta os subcomandos invocados pelo shim:
#   - hspec harness run deepseek BRIEFING
#   - hspec research dispatch codex BRIEFING
#   - hspec research verdict PATH
#
# STUB_VERDICT_SEQ controla a sequencia de veredictos retornados pelo stub do
# codex (CSV, ex: "REVISE,REVISE,PASS"). Um contador em arquivo avanca a cada
# chamada `research dispatch codex`.
#
# Uso: bash test_pipeline_branches.sh
# Saida: relatorio por caso + exit 0 se todos passarem; exit 1 caso contrario.

set -u
IFS=$'\n\t'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SHIM="$SCRIPT_DIR/../create-plan-harness-pipeline-impl.sh"
HSPEC_BIN="$(cd "$SCRIPT_DIR/../.." && pwd)/bin/hspec"
FIXTURES="$SCRIPT_DIR/fixtures"
DEFAULT_PLAN_FIXTURE="$FIXTURES/plan-raw-fenced.md"

if [[ ! -x "$SHIM" ]]; then
  echo "FATAL: shim nao encontrado/exec: $SHIM" >&2
  exit 1
fi

FAILS=0
PASSES=0

# write_stub_hspec STUB_DIR COUNTER_FILE VERDICT_SEQ
write_stub_hspec() {
  local stub_dir="$1"
  local counter_file="$2"
  local seq="$3"
  mkdir -p "$stub_dir"
  cat >"$stub_dir/hspec" <<STUB_EOF
#!/usr/bin/env bash
# Stub hspec para test_pipeline_branches.sh — intercepta apenas:
#   harness run deepseek BRIEFING
#   research dispatch codex BRIEFING
#   research verdict PATH
set -u
REAL_HSPEC_BIN='$HSPEC_BIN'
COUNTER_FILE='$counter_file'
VERDICT_SEQ='$seq'

cmd="\${1:-}"; sub="\${2:-}"; what="\${3:-}"; arg="\${4:-}"; arg5="\${5:-}"

if [[ "\$cmd" == "plan" && "\$sub" == "extract" ]]; then
  shift 2
  "\$REAL_HSPEC_BIN" plan extract "\$@"
  exit \$?
fi

case "\$cmd \$sub \$what" in
  "harness run deepseek")
    briefing="\$arg"
    if [[ ! -f "\$briefing" ]]; then
      echo "stub hspec: briefing nao existe: \$briefing" >&2
      exit 99
    fi
    out_path="\$(jq -r '.output_path' "\$briefing")"
    if [[ -z "\$out_path" || "\$out_path" == "null" ]]; then
      echo "stub hspec: output_path ausente no briefing" >&2
      exit 99
    fi
    mkdir -p "\$(dirname "\$out_path")"
    if [[ -n "\${STUB_PLAN_FIXTURE:-}" ]]; then
      cp "\$STUB_PLAN_FIXTURE" "\$out_path"
      printf '%s\n' "\$out_path"
      exit 0
    fi
    cat >"\$out_path" <<'PLAN_EOF'
---
plan_id: stub-plan
task_slug: stub-task
mode: single-plan
generated: 2026-05-18
iteration: 1
---

## Tasks

<task id="T-01">
  <name>stub task</name>
  <description><![CDATA[stub]]></description>
  <files_to_touch>
- stub.txt
  </files_to_touch>
  <depends_on></depends_on>
  <verification_criteria>
- true
  </verification_criteria>
</task>
PLAN_EOF
    printf '%s\n' "\$out_path"
    exit 0
    ;;
esac

if [[ "\$cmd" == "research" && "\$sub" == "dispatch" ]]; then
  strict=0
  if [[ "\$what" == "--strict" ]]; then
    strict=1
    backend="\$arg"
    briefing="\$arg5"
  else
    backend="\$what"
    briefing="\$arg"
  fi
  if [[ "\$backend" == "codex" ]]; then
    if [[ ! -f "\$briefing" ]]; then
      echo "stub hspec: briefing codex nao existe: \$briefing" >&2
      exit 99
    fi
    if [[ "\${STUB_CODEX_INVALID:-0}" == "1" ]]; then
      if [[ "\$strict" -eq 1 ]]; then
        echo "stub hspec: modo --strict simulou verdict invalido" >&2
        exit 6
      fi
      artifact="\$(mktemp -t stub-codex-review-invalid.XXXXXX)"
      mv "\$artifact" "\$artifact.md"
      artifact="\$artifact.md"
      printf '%s\n' '{"summary":"not a verdict"}' >"\$artifact"
      printf '%s\n' "\$artifact"
      exit 0
    fi
    # avanca contador
    idx=0
    if [[ -f "\$COUNTER_FILE" ]]; then
      idx="\$(cat "\$COUNTER_FILE")"
    fi
    # pega o idx-esimo item do CSV (0-indexed); se passar do fim, repete o ultimo
    IFS=',' read -r -a seq_arr <<< "\$VERDICT_SEQ"
    last_idx=\$(( \${#seq_arr[@]} - 1 ))
    pick_idx=\$idx
    if [[ \$pick_idx -gt \$last_idx ]]; then pick_idx=\$last_idx; fi
    verdict="\${seq_arr[\$pick_idx]}"
    next_idx=\$(( idx + 1 ))
    printf '%s' "\$next_idx" >"\$COUNTER_FILE"

    artifact="\$(mktemp -t stub-codex-review.XXXXXX)"
    mv "\$artifact" "\$artifact.json"
    artifact="\$artifact.json"
    cat >"\$artifact" <<JSON_EOF
{"verdict":"\$verdict","issues":[],"summary":"stub"}
JSON_EOF
    printf '%s\n' "\$artifact"
    exit 0
  fi
fi

# fallback: research verdict PATH chega como cmd=research sub=verdict what=PATH
if [[ "\$cmd" == "research" && "\$sub" == "verdict" ]]; then
  "\$REAL_HSPEC_BIN" research verdict "\$what"
  exit \$?
fi

echo "stub hspec: subcomando nao suportado: \$*" >&2
exit 99
STUB_EOF
  chmod +x "$stub_dir/hspec"
}

# setup_workspace TMPDIR
# Cria um repo git temporario com .hspec/ + task fixtures, simulando um projeto
# consumidor instalado: ele NAO contem plugins/engineering/.
setup_workspace() {
  local tmp="$1"
  mkdir -p "$tmp"
  (
    cd "$tmp"
    git init -q
    git config user.email test@local
    git config user.name test

    # .hspec/state.json + task fixtures
    mkdir -p .hspec/tasks/stub-task
    cat >.hspec/state.json <<'EOF'
{"active_task":"stub-task"}
EOF
    cat >.hspec/tasks/stub-task/TASK.md <<'EOF'
# stub task
EOF
    cat >.hspec/tasks/stub-task/FINDINGS.md <<'EOF'
# findings
EOF
    cat >.hspec/tasks/stub-task/decisions.json <<'EOF'
{"decisions":[]}
EOF
    if [[ -e plugins ]]; then
      echo "setup_workspace: fixture consumidor nao deve conter plugins/" >&2
      exit 90
    fi
  )
}

run_case() {
  local name="$1"
  local seq="$2"
  local expect_sentinel="$3"
  local expect_exit="$4"
  shift 4
  local extra_checks=()
  if [[ $# -gt 0 ]]; then
    extra_checks=("$@")
  fi

  local tmp
  tmp="$(mktemp -d -t pipeline-branch.XXXXXX)"
  setup_workspace "$tmp"

  local stub_dir="$tmp/stub-bin"
  local counter_file="$tmp/.codex-counter"
  write_stub_hspec "$stub_dir" "$counter_file" "$seq"

  local out_plan="$tmp/PLAN.md"
  local reviews_dir="$tmp/.hspec/tasks/stub-task/reviews"

  local stdout_file="$tmp/stdout.txt"
  local stderr_file="$tmp/stderr.txt"

  set +e
  (
    cd "$tmp"
    PATH="$stub_dir:$PATH" DEEPSEEK_API_KEY=stub STUB_PLAN_FIXTURE="$DEFAULT_PLAN_FIXTURE" \
      bash "$SHIM" "$out_plan" "$reviews_dir" \
      >"$stdout_file" 2>"$stderr_file"
  )
  local rc=$?
  set -e

  local sentinel
  sentinel="$(tail -n1 "$stdout_file" 2>/dev/null || true)"

  local ok=1
  if [[ "$sentinel" != "$expect_sentinel" ]]; then
    ok=0
    echo "[FAIL] $name: esperava sentinela '$expect_sentinel', got '$sentinel'"
  fi
  if [[ "$rc" -ne "$expect_exit" ]]; then
    ok=0
    echo "[FAIL] $name: esperava exit $expect_exit, got $rc"
  fi
  local chk
  for chk in ${extra_checks[@]+"${extra_checks[@]}"}; do
    if ! eval "$chk"; then
      ok=0
      echo "[FAIL] $name: check falhou: $chk"
    fi
  done

  if [[ "$ok" -eq 1 ]]; then
    echo "[OK]   $name (exit=$rc sentinel=$sentinel)"
    PASSES=$((PASSES + 1))
  else
    FAILS=$((FAILS + 1))
    echo "----- stderr ($name) -----"
    sed -n '1,40p' "$stderr_file" >&2 || true
    echo "----- /stderr -----"
  fi

  # cleanup tmpdir
  rm -rf "$tmp"
}

# --- Caso 1: PASS na primeira iteracao, normalizando variantes de output ---
run_normalize_case() {
  local name="$1"
  local fixture="$2"
  local old_fixture="$DEFAULT_PLAN_FIXTURE"
  DEFAULT_PLAN_FIXTURE="$fixture"
  run_case "$name" "PASS" "PASS" 0 \
    'head -n1 "$out_plan" | grep -qx -- "---"' \
    '! grep -q "Agora tenho" "$out_plan"' \
    '! grep -q "$(printf '\''\\x60\\x60\\x60'\'')" "$out_plan"' \
    '"$HSPEC_BIN" plan extract --validate-only "$out_plan" >/dev/null'
  DEFAULT_PLAN_FIXTURE="$old_fixture"
}
run_normalize_case "case-1a-PASS-keeps-valid-plan" "$FIXTURES/plan-raw-valid.md"
run_normalize_case "case-1b-PASS-normalizes-fenced-plan" "$FIXTURES/plan-raw-fenced.md"
run_normalize_case "case-1c-PASS-normalizes-preamble-plan" "$FIXTURES/plan-raw-preamble.md"

# --- Caso 2: REVISE,PASS ---
# Precisamos verificar dentro do tmpdir, mas ele e removido apos run_case.
# Em vez de checar pos-mortem, expandimos run_case inline para este caso.
run_case_2() {
  local name="case-2-REVISE-PASS"
  local seq="REVISE,PASS"
  local tmp; tmp="$(mktemp -d -t pipeline-branch.XXXXXX)"
  setup_workspace "$tmp"
  local stub_dir="$tmp/stub-bin"
  local counter_file="$tmp/.codex-counter"
  write_stub_hspec "$stub_dir" "$counter_file" "$seq"
  local out_plan="$tmp/PLAN.md"
  local reviews_dir="$tmp/.hspec/tasks/stub-task/reviews"
  set +e
  (
    cd "$tmp"
    PATH="$stub_dir:$PATH" DEEPSEEK_API_KEY=stub STUB_PLAN_FIXTURE="$DEFAULT_PLAN_FIXTURE" \
      bash "$SHIM" "$out_plan" "$reviews_dir" \
      >"$tmp/stdout.txt" 2>"$tmp/stderr.txt"
  )
  local rc=$?
  set -e
  local sentinel
  sentinel="$(tail -n1 "$tmp/stdout.txt" 2>/dev/null || true)"
  local ok=1
  [[ "$sentinel" == "PASS" ]] || { ok=0; echo "[FAIL] $name: sentinela=$sentinel"; }
  [[ "$rc" -eq 0 ]] || { ok=0; echo "[FAIL] $name: exit=$rc"; }
  [[ -f "$reviews_dir/iter-2/review.json" ]] || { ok=0; echo "[FAIL] $name: iter-2/review.json ausente"; }
  if [[ "$ok" -eq 1 ]]; then
    echo "[OK]   $name (exit=$rc sentinel=$sentinel iter-2 ok)"
    PASSES=$((PASSES + 1))
  else
    FAILS=$((FAILS + 1))
    sed -n '1,40p' "$tmp/stderr.txt" >&2 || true
  fi
  rm -rf "$tmp"
}
run_case_2

# --- Caso 3: CAP_EXHAUSTED ---
run_case_3() {
  local name="case-3-CAP_EXHAUSTED"
  local seq="REVISE,REVISE,REVISE"
  local tmp; tmp="$(mktemp -d -t pipeline-branch.XXXXXX)"
  setup_workspace "$tmp"
  local stub_dir="$tmp/stub-bin"
  local counter_file="$tmp/.codex-counter"
  write_stub_hspec "$stub_dir" "$counter_file" "$seq"
  local out_plan="$tmp/PLAN.md"
  local reviews_dir="$tmp/.hspec/tasks/stub-task/reviews"
  set +e
  (
    cd "$tmp"
    PATH="$stub_dir:$PATH" DEEPSEEK_API_KEY=stub STUB_PLAN_FIXTURE="$DEFAULT_PLAN_FIXTURE" \
      bash "$SHIM" "$out_plan" "$reviews_dir" \
      >"$tmp/stdout.txt" 2>"$tmp/stderr.txt"
  )
  local rc=$?
  set -e
  local sentinel
  sentinel="$(tail -n1 "$tmp/stdout.txt" 2>/dev/null || true)"
  local ok=1
  [[ "$sentinel" == "CAP_EXHAUSTED" ]] || { ok=0; echo "[FAIL] $name: sentinela=$sentinel"; }
  [[ "$rc" -eq 8 ]] || { ok=0; echo "[FAIL] $name: exit=$rc"; }
  for i in 1 2 3; do
    [[ -d "$reviews_dir/iter-$i" ]] || { ok=0; echo "[FAIL] $name: iter-$i dir ausente"; }
  done
  if [[ "$ok" -eq 1 ]]; then
    echo "[OK]   $name (exit=$rc sentinel=$sentinel 3 iters)"
    PASSES=$((PASSES + 1))
  else
    FAILS=$((FAILS + 1))
    sed -n '1,40p' "$tmp/stderr.txt" >&2 || true
  fi
  rm -rf "$tmp"
}
run_case_3

# --- Caso 4: BLOCK ---
run_case "case-4-BLOCK" "BLOCK" "BLOCK" 7

# --- Caso 5: paths relativos sao resolvidos contra HSPEC_ROOT antes do briefing ---
run_case_5() {
  local name="case-5-relative-paths"
  local seq="PASS"
  local tmp; tmp="$(mktemp -d -t pipeline-branch.XXXXXX)"
  setup_workspace "$tmp"
  local stub_dir="$tmp/stub-bin"
  local counter_file="$tmp/.codex-counter"
  write_stub_hspec "$stub_dir" "$counter_file" "$seq"
  local out_plan=".hspec/tasks/stub-task/PLAN.md"
  local reviews_dir=".hspec/tasks/stub-task/reviews"
  set +e
  (
    cd "$tmp"
    PATH="$stub_dir:$PATH" DEEPSEEK_API_KEY=stub STUB_PLAN_FIXTURE="$DEFAULT_PLAN_FIXTURE" \
      bash "$SHIM" "$out_plan" "$reviews_dir" \
      >"$tmp/stdout.txt" 2>"$tmp/stderr.txt"
  )
  local rc=$?
  set -e
  local sentinel
  sentinel="$(tail -n1 "$tmp/stdout.txt" 2>/dev/null || true)"
  local ok=1
  [[ "$sentinel" == "PASS" ]] || { ok=0; echo "[FAIL] $name: sentinela=$sentinel"; }
  [[ "$rc" -eq 0 ]] || { ok=0; echo "[FAIL] $name: exit=$rc"; }
  [[ -f "$tmp/.hspec/tasks/stub-task/PLAN.md" ]] || { ok=0; echo "[FAIL] $name: PLAN.md ausente"; }
  [[ -f "$tmp/.hspec/tasks/stub-task/reviews/iter-1/review.json" ]] || { ok=0; echo "[FAIL] $name: review.json ausente"; }
  if grep -q "OUTPUT_PLAN_PATH deve ser absoluto" "$tmp/stderr.txt"; then
    ok=0
    echo "[FAIL] $name: erro antigo de path absoluto reapareceu"
  fi
  if [[ "$ok" -eq 1 ]]; then
    echo "[OK]   $name (exit=$rc sentinel=$sentinel relative paths ok)"
    PASSES=$((PASSES + 1))
  else
    FAILS=$((FAILS + 1))
    sed -n '1,60p' "$tmp/stderr.txt" >&2 || true
  fi
  rm -rf "$tmp"
}
run_case_5

# --- Caso 6: Codex strict invalido aborta sem consumir iteracao 2 ---
run_case_6() {
  local name="case-6-codex-strict-invalid-aborts"
  local seq="PASS"
  local tmp; tmp="$(mktemp -d -t pipeline-branch.XXXXXX)"
  setup_workspace "$tmp"
  local stub_dir="$tmp/stub-bin"
  local counter_file="$tmp/.codex-counter"
  write_stub_hspec "$stub_dir" "$counter_file" "$seq"
  local out_plan="$tmp/PLAN.md"
  local reviews_dir="$tmp/.hspec/tasks/stub-task/reviews"
  set +e
  (
    cd "$tmp"
    PATH="$stub_dir:$PATH" DEEPSEEK_API_KEY=stub STUB_PLAN_FIXTURE="$DEFAULT_PLAN_FIXTURE" STUB_CODEX_INVALID=1 \
      bash "$SHIM" "$out_plan" "$reviews_dir" \
      >"$tmp/stdout.txt" 2>"$tmp/stderr.txt"
  )
  local rc=$?
  set -e
  local ok=1
  [[ "$rc" -eq 6 ]] || { ok=0; echo "[FAIL] $name: exit=$rc"; }
  [[ ! -d "$reviews_dir/iter-2" ]] || { ok=0; echo "[FAIL] $name: iter-2 nao deveria existir"; }
  if [[ "$ok" -eq 1 ]]; then
    echo "[OK]   $name (exit=$rc strict abort ok)"
    PASSES=$((PASSES + 1))
  else
    FAILS=$((FAILS + 1))
    sed -n '1,60p' "$tmp/stderr.txt" >&2 || true
  fi
  rm -rf "$tmp"
}
run_case_6

# --- Caso 7: PLAN.md sem candidato valido vira REVISE sintetico e nao chama Codex ---
run_case_7() {
  local name="case-7-invalid-plan-synthetic-revise"
  local seq="PASS"
  local tmp; tmp="$(mktemp -d -t pipeline-branch.XXXXXX)"
  setup_workspace "$tmp"
  local stub_dir="$tmp/stub-bin"
  local counter_file="$tmp/.codex-counter"
  write_stub_hspec "$stub_dir" "$counter_file" "$seq"
  local out_plan="$tmp/PLAN.md"
  local reviews_dir="$tmp/.hspec/tasks/stub-task/reviews"
  set +e
  (
    cd "$tmp"
    PATH="$stub_dir:$PATH" DEEPSEEK_API_KEY=stub STUB_PLAN_FIXTURE="$FIXTURES/plan-raw-invalid.md" \
      bash "$SHIM" "$out_plan" "$reviews_dir" \
      >"$tmp/stdout.txt" 2>"$tmp/stderr.txt"
  )
  local rc=$?
  set -e
  local sentinel
  sentinel="$(tail -n1 "$tmp/stdout.txt" 2>/dev/null || true)"
  local ok=1
  [[ "$rc" -eq 8 ]] || { ok=0; echo "[FAIL] $name: exit=$rc"; }
  [[ "$sentinel" == "CAP_EXHAUSTED" ]] || { ok=0; echo "[FAIL] $name: sentinela=$sentinel"; }
  jq -e '.verdict == "REVISE" and (.issues[0].problem | contains("normalizacao PLAN.md"))' \
    "$reviews_dir/iter-1/review.json" >/dev/null || { ok=0; echo "[FAIL] $name: review sintetico invalido"; }
  [[ ! -f "$counter_file" ]] || { ok=0; echo "[FAIL] $name: Codex nao deveria ter sido chamado"; }
  if [[ "$ok" -eq 1 ]]; then
    echo "[OK]   $name (synthetic revise, no codex)"
    PASSES=$((PASSES + 1))
  else
    FAILS=$((FAILS + 1))
    sed -n '1,80p' "$tmp/stderr.txt" >&2 || true
  fi
  rm -rf "$tmp"
}
run_case_7

echo
echo "Resultado: $PASSES passou(aram), $FAILS falhou(aram)."
if [[ "$FAILS" -gt 0 ]]; then
  exit 1
fi
exit 0
