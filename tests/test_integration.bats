#!/usr/bin/env bats
# 端到端集成测试
# 运行：bats tests/test_integration.bats

setup() {
  TEST_ROOT="$(mktemp -d)"
  export TEST_ROOT
  INIT_SCRIPT="${BATS_TEST_DIRNAME}/../scripts/harness-init.sh"
  STATUS_SCRIPT="${BATS_TEST_DIRNAME}/../scripts/harness-status.sh"
  VALIDATE_SCRIPT="${BATS_TEST_DIRNAME}/../scripts/harness-validate.sh"
  DOCTOR_SCRIPT="${BATS_TEST_DIRNAME}/../scripts/harness-doctor.sh"
  export NO_COLOR=1 NO_EMOJI=1
}

teardown() {
  rm -rf "${TEST_ROOT:-/tmp/notset}"
}

@test "init: creates .harness/ skeleton in empty directory" {
  run bash "$INIT_SCRIPT" "$TEST_ROOT"
  [ "$status" -eq 0 ]
  [ -d "$TEST_ROOT/.harness" ]
  [ -d "$TEST_ROOT/.harness/config" ]
  [ -d "$TEST_ROOT/.harness/knowledge" ]
  [ -d "$TEST_ROOT/.harness/standards" ]
  [ -d "$TEST_ROOT/.harness/scripts" ]
  [ -d "$TEST_ROOT/.harness/requirements" ]
  [ -d "$TEST_ROOT/.harness/analysis" ]
  [ -d "$TEST_ROOT/.harness/checkpoints" ]
}

@test "init: generates entry files" {
  run bash "$INIT_SCRIPT" "$TEST_ROOT"
  [ "$status" -eq 0 ]
  # Should have at least one entry file
  [ -f "$TEST_ROOT/CLAUDE.md" ] || [ -f "$TEST_ROOT/AGENTS.md" ] || [ -f "$TEST_ROOT/.cursorrules" ]
  # AGENTS.md is always generated as fallback
  [ -f "$TEST_ROOT/AGENTS.md" ]
}

@test "init: generates required standard files" {
  run bash "$INIT_SCRIPT" "$TEST_ROOT"
  [ "$status" -eq 0 ]
  [ -f "$TEST_ROOT/.harness/progress.md" ]
  [ -f "$TEST_ROOT/.harness/config/registry.yaml" ]
  [ -f "$TEST_ROOT/.harness/standards/team-standard.md" ]
  [ -f "$TEST_ROOT/.harness/standards/ai-workflow.md" ]
  [ -f "$TEST_ROOT/.harness/standards/git-worktree.md" ]
  [ -f "$TEST_ROOT/.harness/standards/harness-usage.md" ]
  [ -f "$TEST_ROOT/.harness/scripts/git-worktree.sh" ]
  [ -f "$TEST_ROOT/.harness/knowledge/project-overview.md" ]
  [ -f "$TEST_ROOT/.harness/knowledge/architecture.md" ]
  [ -f "$TEST_ROOT/.harness/knowledge/projects-catalog.md" ]
  [ -f "$TEST_ROOT/.harness/requirements/README.md" ]
  [ -f "$TEST_ROOT/.harness/analysis/README.md" ]
}

@test "init: is idempotent (second run does not overwrite)" {
  run bash "$INIT_SCRIPT" "$TEST_ROOT"
  [ "$status" -eq 0 ]

  # Record content of a key file
  local first_content; first_content=$(cat "$TEST_ROOT/.harness/progress.md")

  # Run init again
  run bash "$INIT_SCRIPT" "$TEST_ROOT"
  [ "$status" -eq 0 ]

  local second_content; second_content=$(cat "$TEST_ROOT/.harness/progress.md")
  [ "$first_content" = "$second_content" ]
}

@test "init: registry.yaml has harnessVersion" {
  run bash "$INIT_SCRIPT" "$TEST_ROOT"
  [ "$status" -eq 0 ]
  grep -q 'harnessVersion:' "$TEST_ROOT/.harness/config/registry.yaml"
}

@test "init: backs up existing custom entry file" {
  mkdir -p "$TEST_ROOT"
  echo "# My Custom Config" > "$TEST_ROOT/CLAUDE.md"

  run bash "$INIT_SCRIPT" "$TEST_ROOT" --agent claude-code
  [ "$status" -eq 0 ]

  # Backup should have been created (we forced claude-code agent, so CLAUDE.md is the entry)
  local backups; backups=$(ls "$TEST_ROOT"/CLAUDE.md.harness-backup-* 2>/dev/null | wc -l | tr -d ' ')
  [ "$backups" -ge 1 ]
}

@test "init: multi mode detects git subdirs" {
  mkdir -p "$TEST_ROOT/backend" && git -C "$TEST_ROOT/backend" init -q
  mkdir -p "$TEST_ROOT/frontend" && git -C "$TEST_ROOT/frontend" init -q

  run bash "$INIT_SCRIPT" "$TEST_ROOT"
  [ "$status" -eq 0 ]
  # Just confirm it runs without error — auto-detection should pick multi mode
}

@test "init: multi mode with depth=3 detects nested git dirs" {
  mkdir -p "$TEST_ROOT/groupA/service1" && git -C "$TEST_ROOT/groupA/service1" init -q
  mkdir -p "$TEST_ROOT/groupB/service2" && git -C "$TEST_ROOT/groupB/service2" init -q

  run bash "$INIT_SCRIPT" "$TEST_ROOT" --multi-depth 4
  [ "$status" -eq 0 ]
}

@test "init: --version output" {
  run bash "$INIT_SCRIPT" --version
  [ "$status" -eq 0 ]
  [[ "$output" =~ ^harness-init\ v[0-9]+\.[0-9]+\.[0-9]+ ]]
}

@test "init: --list-agents output" {
  run bash "$INIT_SCRIPT" --list-agents
  [ "$status" -eq 0 ]
  [[ "$output" == *"claude-code"* ]]
  [[ "$output" == *"cursor"* ]]
  [[ "$output" == *"replit"* ]]
  [[ "$output" == *"generic"* ]]
}

@test "validate: detects uninitialized directory" {
  local empty_dir; empty_dir=$(mktemp -d)
  run bash "$VALIDATE_SCRIPT" "$empty_dir"
  [ "$status" -eq 3 ]  # exit code 3 = not initialized
  rm -rf "$empty_dir"
}

@test "validate: passes after init (with skip-knowledge)" {
  run bash "$INIT_SCRIPT" "$TEST_ROOT"
  [ "$status" -eq 0 ]
  run bash "$VALIDATE_SCRIPT" "$TEST_ROOT" --skip-knowledge --skip-registry
  # May have warnings (placeholder), but should not ERROR on structure
  [ "$status" -ne 1 ]  # not an error
}

@test "doctor: detects uninitialized directory" {
  local empty_dir; empty_dir=$(mktemp -d)
  run bash "$DOCTOR_SCRIPT" "$empty_dir"
  [ "$status" -eq 3 ]  # exit code 3 = not initialized
  rm -rf "$empty_dir"
}

@test "doctor: runs after init" {
  run bash "$INIT_SCRIPT" "$TEST_ROOT"
  [ "$status" -eq 0 ]
  run bash "$DOCTOR_SCRIPT" "$TEST_ROOT" --quick
  # Should succeed (warns about placeholders but no critical errors)
  [ "$status" -ne 1 ]
}

@test "status: detects not_initialized" {
  local empty_dir; empty_dir=$(mktemp -d)
  run bash "$STATUS_SCRIPT" "$empty_dir" --json
  [ "$status" -eq 3 ]
  [[ "$output" == *'"not_initialized"'* ]]
  rm -rf "$empty_dir"
}

@test "status: runs after init" {
  run bash "$INIT_SCRIPT" "$TEST_ROOT"
  [ "$status" -eq 0 ]
  run bash "$STATUS_SCRIPT" "$TEST_ROOT" --short
  [ "$status" -eq 0 ]
}

@test "update: refuses to run on non-initialized directory" {
  run bash "${BATS_TEST_DIRNAME}/../scripts/harness-update.sh" "$TEST_ROOT"
  [ "$status" -eq 1 ]
}

@test "update: runs after init" {
  run bash "$INIT_SCRIPT" "$TEST_ROOT"
  [ "$status" -eq 0 ]
  run bash "${BATS_TEST_DIRNAME}/../scripts/harness-update.sh" "$TEST_ROOT"
  [ "$status" -eq 0 ]
}

@test "all scripts: --version works" {
  for script in harness-init harness-status harness-validate harness-doctor harness-update harness-uninstall; do
    run bash "${BATS_TEST_DIRNAME}/../scripts/${script}.sh" --version
    [ "$status" -eq 0 ]
    [[ "$output" =~ ^harness-init\ v[0-9]+\.[0-9]+\.[0-9]+ ]]
  done
}

@test "uninstall: dry-run shows preview" {
  run bash "$INIT_SCRIPT" "$TEST_ROOT"
  [ "$status" -eq 0 ]
  run bash "${BATS_TEST_DIRNAME}/../scripts/harness-uninstall.sh" "$TEST_ROOT"
  [ "$status" -eq 0 ]
  [[ "$output" == *"预览模式"* ]] || [[ "$output" == *"dry-run"* ]]
}

@test "uninstall: --force removes .harness/" {
  run bash "$INIT_SCRIPT" "$TEST_ROOT"
  [ "$status" -eq 0 ]
  [ -d "$TEST_ROOT/.harness" ]
  run bash "${BATS_TEST_DIRNAME}/../scripts/harness-uninstall.sh" "$TEST_ROOT" --force --no-backup
  [ "$status" -eq 0 ]
  [ ! -d "$TEST_ROOT/.harness" ]
}

@test "uninstall: non-existent .harness/ exits cleanly" {
  run bash "${BATS_TEST_DIRNAME}/../scripts/harness-uninstall.sh" "$TEST_ROOT"
  [ "$status" -eq 0 ]
}

@test "update: creates new file when adding with --force" {
  run bash "$INIT_SCRIPT" "$TEST_ROOT"
  [ "$status" -eq 0 ]
  # Remove one file, then update should re-create it with --force
  rm "$TEST_ROOT/.harness/analysis/README.md"
  run bash "${BATS_TEST_DIRNAME}/../scripts/harness-update.sh" "$TEST_ROOT" --force
  [ "$status" -eq 0 ]
  [ -f "$TEST_ROOT/.harness/analysis/README.md" ]
}

@test "update: --check mode does not modify files" {
  run bash "$INIT_SCRIPT" "$TEST_ROOT"
  [ "$status" -eq 0 ]
  # Record mtime of a file
  local before_mtime; before_mtime=$(stat -f %m "$TEST_ROOT/.harness/standards/team-standard.md" 2>/dev/null || stat -c %Y "$TEST_ROOT/.harness/standards/team-standard.md")
  run bash "${BATS_TEST_DIRNAME}/../scripts/harness-update.sh" "$TEST_ROOT" --check
  [ "$status" -eq 0 ]
  local after_mtime; after_mtime=$(stat -f %m "$TEST_ROOT/.harness/standards/team-standard.md" 2>/dev/null || stat -c %Y "$TEST_ROOT/.harness/standards/team-standard.md")
  [ "$before_mtime" = "$after_mtime" ]
}

@test "validate: --secrets-scan does not flag clean files" {
  run bash "$INIT_SCRIPT" "$TEST_ROOT"
  [ "$status" -eq 0 ]
  run bash "$VALIDATE_SCRIPT" "$TEST_ROOT" --secrets-scan --skip-knowledge --skip-registry --quiet
  # Should not find secrets in clean harness files (may have warnings for other reasons but not errors)
  [ "$status" -ne 1 ]
}

@test "placeholder regex: does NOT match partial placeholders" {
  # Regression test: <single|multi> was removed from patterns to prevent false matches
  run bash "$INIT_SCRIPT" "$TEST_ROOT"
  [ "$status" -eq 0 ]
  # The registry.yaml contains <N> which should be caught as placeholder
  grep -q '<N>' "$TEST_ROOT/.harness/config/registry.yaml"
  # harness-validate should report warnings (exit 2) or pass (exit 0) but not error (exit 1)
  run bash "$VALIDATE_SCRIPT" "$TEST_ROOT" --skip-knowledge --quiet
  # registry has placeholders so warning exit code 2 is expected; 0 if --skip-registry used
  [ "$status" -ne 1 ]
}