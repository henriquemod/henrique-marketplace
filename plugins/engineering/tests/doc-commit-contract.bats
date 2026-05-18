#!/usr/bin/env bats

load test_helper

_doc() {
  printf '%s/%s' "${HSPEC_ROOT}" "$1"
}

@test "new-task doc uses repo-root bootstrap, explicit staging, and slug-free subject" {
  local doc
  doc="$(_doc skills/hspec-new-task/SKILL.md)"
  grep -Fq 'git rev-parse --show-toplevel' "${doc}"
  grep -Fq 'git add .hspec/state.json .hspec/config.json' "${doc}"
  grep -Fq -- '--subject="chore(task): scaffold intake artifacts"' "${doc}"
  ! grep -Fq '# new-task: <slug>' "${doc}"
  ! grep -Fq '## Files created' "${doc}"
}

@test "open-ticket doc stages renamed state and uses a slug-free subject" {
  local doc
  doc="$(_doc skills/hspec-open-ticket/SKILL.md)"
  grep -Fq 'git add .hspec/tasks/<NEW>/state.json' "${doc}"
  grep -Fq -- '--subject "chore(jira): link active task to ticket"' "${doc}"
  ! grep -Fq 'link ticket <TICKET> for <NEW>' "${doc}"
}

@test "update-ticket doc uses stage-named body path and bullet-only body template" {
  local doc
  doc="$(_doc skills/hspec-update-ticket/SKILL.md)"
  grep -Fq '.commit-bodies/update-ticket.md' "${doc}"
  grep -Fq 'git add .hspec/tasks/<slug>/.commit-bodies/update-ticket.md' "${doc}"
  grep -Fq -- '--subject="chore(jira): sync shipped status to linked ticket"' "${doc}"
  ! grep -Fq '## Ticket reference' "${doc}"
  ! grep -Fq '## Sync summary' "${doc}"
  ! grep -Fq '## Local artifacts touched' "${doc}"
}

@test "nuke doc uses inline prose bullets and ends with clean-tree assertion" {
  local doc
  doc="$(_doc skills/hspec-nuke/SKILL.md)"
  grep -Fq -- '--subject "chore(task): remove abandoned task scaffold"' "${doc}"
  grep -Fq "hspec tree assert-clean" "${doc}"
  ! grep -Fq '.commit-bodies/nuke.md' "${doc}"
}

@test "archive companion stages the moved body file and avoids H2 body sections" {
  local doc
  doc="$(_doc skills/hspec-audit/ARCHIVE-COMMIT.md)"
  grep -Fq 'git add .hspec/tasks/archived/${SLUG}/.commit-bodies/archive.md' "${doc}"
  ! grep -Fq '## Final disposition' "${doc}"
  ! grep -Fq '## Pointer' "${doc}"
}

@test "shared docs document explicit staging and the new empty-index behavior" {
  local protocol readme smoke
  protocol="$(_doc shared/COMMIT-PROTOCOL.md)"
  readme="$(_doc scripts/README.md)"
  smoke="$(_doc tests/smoke-cases.yml)"
  grep -Fq 'git add <paths>' "${protocol}"
  grep -Fq 'exits `24`' "${protocol}"
  grep -Fq 'Nenhum arquivo staged' "${readme}"
  grep -Fq 'invocation: bin/hspec commit --help' "${smoke}"
}
