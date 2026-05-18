#!/usr/bin/env bats
# cmd-commit.bats — Wave 2 / T-06 namespace coverage for `hspec commit`.
#
# Contract: the SDK namespace MUST preserve byte-for-byte behavior of the
# legacy script plugins/engineering/scripts/commit-task-impl.sh. The namespace
# owns --help + unknown-subcommand; everything else shells out verbatim.
#
# Pins:
#   - --help renders cmd_commit_usage with key legacy flags listed.
#   - No-args returns exit 2 with usage.
#   - Unknown subcommand returns exit 2 with error.
#   - `commit run` forwards flags to legacy (forbidden-flag check exits 2).
#   - End-to-end: `commit run --stage <s> --subject ...` actually creates a
#     git commit inside a tempdir with a minimal .hspec/ + git repo.

load test_helper

# --- helpers ----------------------------------------------------------------

_seed_git_and_hspec() {
  local slug="${1:-test-slug}"
  local status="${2:-implementing}"
  cd "${HSPEC_TEST_TMPDIR}"
  git init -q -b main .
  git config user.email "test@example.com"
  git config user.name  "Test User"
  git config commit.gpgsign false
  mkdir -p ".hspec/tasks/${slug}"
  cat > ".hspec/state.json" <<EOF
{ "active_task": "${slug}" }
EOF
  cat > ".hspec/tasks/${slug}/state.json" <<EOF
{ "status": "${status}", "updated_at": "1970-01-01T00:00:00Z" }
EOF
}

# --- --help -----------------------------------------------------------------

@test "commit --help exits 0 and lists key legacy flags" {
  run hspec commit --help
  assert_success
  assert_output --partial "hspec commit"
  assert_output --partial "--stage"
  assert_output --partial "--subject"
}

@test "commit with no args prints usage and exits 2" {
  run hspec commit
  [ "$status" -eq 2 ]
}

# --- unknown subcommand -----------------------------------------------------

@test "commit <bogus-subcommand> exits 2 with error" {
  run hspec commit definitely-not-a-subcommand
  [ "$status" -eq 2 ]
  assert_output --partial "unknown subcommand"
}

# --- forbidden-flag forwarding ---------------------------------------------

@test "commit run --amend forwarded to legacy returns exit 2" {
  run hspec commit run --amend --stage grill --subject "feat(x): y"
  [ "$status" -eq 2 ]
}

@test "commit run with empty index exits 24 with staging guidance" {
  _seed_git_and_hspec "test-slug" "implementing"
  run hspec commit run \
    --stage implement \
    --subject "feat(core): add hello file"
  [ "$status" -eq 24 ]
  assert_output --partial "nenhum arquivo staged"
  assert_output --partial "git add <paths>"
}

# --- end-to-end commit through dispatch ------------------------------------

@test "commit run --stage + --subject produces a real git commit" {
  _seed_git_and_hspec "test-slug" "implementing"
  echo "hello" > file.txt
  git add file.txt
  run hspec commit run \
    --stage implement \
    --subject "feat(core): add hello file" \
    --body "Test body line."
  assert_success
  # Validate commit landed with the expected subject.
  run git log -1 --pretty=%s
  assert_output "feat(core): add hello file"
}

# --- direct flag passthrough (no 'run' subcommand) -------------------------
#
# Per task spec, the namespace MAY accept legacy flags directly (1:1 map).
# This test pins that `hspec commit --stage ...` also works, mirroring how
# commit-task-impl.sh is invoked today.

# --- shared/COMMIT-TYPES.md per-stage type whitelist (T-12) ----------------
#
# The dispatcher must reject `--type X --stage Y` pairs that violate the
# whitelist in plugins/engineering/shared/COMMIT-TYPES.md, BEFORE any
# forwarding to the legacy backend. Error message must reference the
# whitelist file and contain the literal substring 'disallowed type'.

@test "commit --type perf --stage grill is rejected as disallowed type" {
  run hspec commit run \
    --stage grill \
    --type perf \
    --subject "perf(x): bogus pairing"
  [ "$status" -ne 0 ]
  # Plan criterion 5: grep -q 'disallowed type'.
  echo "$output" | grep -q 'disallowed type'
  assert_output --partial "COMMIT-TYPES.md"
}

@test "commit --type feat --stage audit is rejected as disallowed type" {
  run hspec commit run \
    --stage audit \
    --type feat \
    --subject "feat(x): bogus audit pairing"
  [ "$status" -ne 0 ]
  echo "$output" | grep -q 'disallowed type'
}

@test "commit --type feat --stage implement passes the whitelist (positive)" {
  _seed_git_and_hspec "test-slug" "implementing"
  echo "hello3" > file3.txt
  git add file3.txt
  run hspec commit run \
    --stage implement \
    --type feat \
    --subject "feat(core): add third file" \
    --body "Third body."
  assert_success
}

@test "commit --stage + --subject (no 'run') also produces a commit" {
  _seed_git_and_hspec "test-slug" "implementing"
  echo "hello2" > file2.txt
  git add file2.txt
  run hspec commit \
    --stage implement \
    --subject "feat(core): add second file" \
    --body "Second body."
  assert_success
  run git log -1 --pretty=%s
  assert_output "feat(core): add second file"
}
