#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
test_root="$(mktemp -d)"
workstation_root="$test_root/workstation"
legacy_target="$workstation_root/.codex/skills/production-release"

cleanup() {
  rm -rf "$test_root"
}
trap cleanup EXIT

mkdir -p "$legacy_target"
printf 'old installed skill\n' > "$legacy_target/SKILL.md"

run_manager() {
  env -u CODEX_HOME -u XDG_STATE_HOME \
    AI_BUILD_UP_HOME="$workstation_root" \
    bash "$repo_dir/scripts/configure-user-skill.sh" "$@"
}

run_manager --install
run_manager --check

user_target="$workstation_root/.agents/skills/production-release"
[ -L "$user_target" ]
[ "$(readlink "$user_target")" = "$repo_dir" ]
[ ! -e "$legacy_target" ]
[ ! -L "$legacy_target" ]

backup_file="$(find "$workstation_root/.local/state/ai-build-up/backups" -type f -path '*/legacy-codex-skill/SKILL.md' -print -quit)"
[ -n "$backup_file" ]
grep -F 'old installed skill' "$backup_file" >/dev/null

backup_count_before="$(find "$workstation_root/.local/state/ai-build-up/backups" -type f | wc -l)"
run_manager --install
backup_count_after="$(find "$workstation_root/.local/state/ai-build-up/backups" -type f | wc -l)"
[ "$backup_count_before" -eq "$backup_count_after" ]

printf 'PASS: user Skill link migrates legacy installs and remains idempotent\n'

expect_install_failure() {
  local output
  if output="$("$@" --install 2>&1)" ||
    grep -Eq '^\[(BACKUP|LINKED|OK)\]|Previous installations were preserved' <<< "$output"; then
    printf 'Expected installation to fail without reporting success:\n%s\n' "$output" >&2
    exit 1
  fi
}

backup_failure_root="$test_root/backup-failure"
backup_failure_target="$backup_failure_root/.agents/skills/production-release"
backup_failure_state="$backup_failure_root/state-file"
mkdir -p "$backup_failure_target"
printf 'existing user installation\n' > "$backup_failure_target/SKILL.md"
printf 'state path is intentionally a file\n' > "$backup_failure_state"

expect_install_failure env -u CODEX_HOME \
  AI_BUILD_UP_HOME="$backup_failure_root" \
  XDG_STATE_HOME="$backup_failure_state" \
  bash "$repo_dir/scripts/configure-user-skill.sh"
[ ! -L "$backup_failure_target" ]
grep -Fxq 'existing user installation' "$backup_failure_target/SKILL.md"
[ -z "$(find "$backup_failure_target" -type l -print -quit)" ]

printf 'PASS: failed backup preserves the existing user installation without linking\n'

for discovery_dir in .agents .codex; do
  physical_root="$test_root/physical-$discovery_dir"
  alias_root="$test_root/alias-$discovery_dir"
  source_dir="$physical_root/$discovery_dir/skills/production-release"
  mkdir -p "$source_dir/scripts"
  cp "$repo_dir/SKILL.md" "$source_dir/SKILL.md"
  cp "$repo_dir/scripts/configure-user-skill.sh" "$source_dir/scripts/configure-user-skill.sh"
  ln -s "$physical_root" "$alias_root"

  expect_install_failure env -u CODEX_HOME -u XDG_STATE_HOME \
    AI_BUILD_UP_HOME="$alias_root" \
    bash "$source_dir/scripts/configure-user-skill.sh"
  [ ! -L "$source_dir" ]
  cmp -s "$repo_dir/SKILL.md" "$source_dir/SKILL.md"
  cmp -s "$repo_dir/scripts/configure-user-skill.sh" "$source_dir/scripts/configure-user-skill.sh"
  [ ! -e "$physical_root/.local/state/ai-build-up/backups" ]
  [ ! -L "$physical_root/.agents/skills/production-release" ]
  printf 'PASS: aliased %s path preserves the source and creates no install link\n' "$discovery_dir"
done
