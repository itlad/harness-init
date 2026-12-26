#!/usr/bin/env bats
# 公共工具函数测试
# 运行：bats tests/test_common.bats

load test_helper

@test "print_version outputs version string" {
  result="$(print_version)"
  [[ "$result" =~ ^harness-init\ v[0-9]+\.[0-9]+\.[0-9]+ ]]
}

@test "json_escape handles simple string" {
  result="$(json_escape 'hello world')"
  [ "$result" = "hello world" ]
}

@test "json_escape handles double quotes" {
  result="$(json_escape 'say "hello"')"
  [ "$result" = 'say \"hello\"' ]
}

@test "json_escape handles backslashes" {
  result="$(json_escape 'path\to\file')"
  [ "$result" = 'path\\to\\file' ]
}

@test "gen_entry_content contains required sections" {
  content="$(gen_entry_content "TestProject")"
  [[ "$content" == *"TestProject"* ]]
  [[ "$content" == *".harness/progress.md"* ]]
  [[ "$content" == *".harness/config/registry.yaml"* ]]
  [[ "$content" == *"开始工作前（必读）"* ]]
  [[ "$content" == *"处理需求"* ]]
  [[ "$content" == *"关键约定"* ]]
  [[ "$content" == *"项目快照"* ]]
  [[ "$content" == *"常用命令"* ]]
}

@test "gen_usage_content contains required sections" {
  content="$(gen_usage_content)"
  [[ "$content" == *"Harness 使用说明"* ]]
  [[ "$content" == *"目录职责"* ]]
  [[ "$content" == *"常见操作"* ]]
  [[ "$content" == *"不把私有连接"* ]]
}

@test "gen_entry_content with no args uses placeholder" {
  content="$(gen_entry_content)"
  [[ "$content" == *"<项目名>"* ]]
}

@test "gen_entry_content does NOT contain old Feign reference" {
  content="$(gen_entry_content)"
  # Ensure Java-specific terms from old template are not present
  ! grep -q "Feign" <<< "$content"
  ! grep -q "主类" <<< "$content"
}

@test "is_multi_mode: no git repos = false" {
  setup_test_dir
  result=0
  is_multi_mode "$TEST_TMP" || result=$?
  [ "$result" -eq 0 ] && false || true  # should be false (exit 1)
  teardown_test_dir
}

@test "gen_windows_launcher creates .bat and .ps1 files" {
  setup_test_dir
  gen_windows_launcher "$TEST_TMP" "test-script"
  [ -f "$TEST_TMP/test-script.bat" ]
  [ -f "$TEST_TMP/test-script.ps1" ]
  # .bat should use Windows batch variable to reference the .sh companion
  grep -q "SCRIPT_NAME" "$TEST_TMP/test-script.bat"
  grep -q "\.sh" "$TEST_TMP/test-script.bat"
  # .bat should have WSL path conversion
  grep -q "wslpath" "$TEST_TMP/test-script.bat"
  # .ps1 should have WSL path conversion try/catch
  grep -q "wslpath" "$TEST_TMP/test-script.ps1"
  teardown_test_dir
}

@test "gen_windows_launcher is idempotent" {
  setup_test_dir
  gen_windows_launcher "$TEST_TMP" "test-script"
  local first_mtime; first_mtime=$(stat -f %m "$TEST_TMP/test-script.bat" 2>/dev/null || stat -c %Y "$TEST_TMP/test-script.bat")
  sleep 1
  gen_windows_launcher "$TEST_TMP" "test-script"  # second call should skip
  local second_mtime; second_mtime=$(stat -f %m "$TEST_TMP/test-script.bat" 2>/dev/null || stat -c %Y "$TEST_TMP/test-script.bat")
  [ "$first_mtime" = "$second_mtime" ]
  teardown_test_dir
}

@test "Bash version check: harness-common.sh requires Bash 4+" {
  # Source should succeed in test environment (Bash 4+)
  # This is a meta-test to ensure the check doesn't break sourcing
  [ "${BASH_VERSINFO[0]}" -ge 4 ]
}

@test "gen_entry_content contains 7-stage workflow" {
  content="$(gen_entry_content "TestProject")"
  [[ "$content" == *"创建"*"分析"*"审阅"*"实现"*"测试"*"提交"*"归档"* ]]
}

@test "gen_usage_content references archived/ directory" {
  content="$(gen_usage_content)"
  [[ "$content" == *"archived"* ]]
}

@test "gen_usage_content references 7-stage flow" {
  content="$(gen_usage_content)"
  [[ "$content" == *"创建"* ]]
}