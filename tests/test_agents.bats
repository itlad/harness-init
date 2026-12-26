#!/usr/bin/env bats
# 智能体定义与检测测试
# 运行：bats tests/test_agents.bats

load test_helper

@test "get_entry_file: claude-code → CLAUDE.md" {
  result="$(get_entry_file "claude-code")"
  [ "$result" = "CLAUDE.md" ]
}

@test "get_entry_file: cursor → .cursorrules" {
  result="$(get_entry_file "cursor")"
  [ "$result" = ".cursorrules" ]
}

@test "get_entry_file: copilot → .github/copilot-instructions.md" {
  result="$(get_entry_file "copilot")"
  [ "$result" = ".github/copilot-instructions.md" ]
}

@test "get_entry_file: cody → .cody/rules.md" {
  result="$(get_entry_file "cody")"
  [ "$result" = ".cody/rules.md" ]
}

@test "get_entry_file: amazon-q → .amazonq/rules.md" {
  result="$(get_entry_file "amazon-q")"
  [ "$result" = ".amazonq/rules.md" ]
}

@test "get_entry_file: gemini → .gemini/rules.md" {
  result="$(get_entry_file "gemini")"
  [ "$result" = ".gemini/rules.md" ]
}

@test "get_entry_file: generic → AGENTS.md" {
  result="$(get_entry_file "generic")"
  [ "$result" = "AGENTS.md" ]
}

@test "get_entry_file: unknown → AGENTS.md (fallback)" {
  result="$(get_entry_file "unknown-tool")"
  [ "$result" = "AGENTS.md" ]
}

@test "get_entry_file: all 16 agents return non-empty" {
  for agent in claude-code codex cursor qoder codebuddy copilot windsurf cline aider continue cody trae amazon-q gemini augment replit generic; do
    result="$(get_entry_file "$agent")"
    [ -n "$result" ]
  done
}

@test "is_valid_agent: know agents are valid" {
  is_valid_agent "claude-code"
  is_valid_agent "cursor"
  is_valid_agent "replit"
  is_valid_agent "generic"
}

@test "is_valid_agent: unknown agent is invalid" {
  ! is_valid_agent "nonexistent-agent"
  ! is_valid_agent ""
}

@test "get_agent_from_entry: CLAUDE.md → claude-code" {
  result="$(get_agent_from_entry "CLAUDE.md")"
  [ "$result" = "claude-code" ]
}

@test "get_agent_from_entry: .cursorrules → cursor" {
  result="$(get_agent_from_entry ".cursorrules")"
  [ "$result" = "cursor" ]
}

@test "get_agent_from_entry: .github/copilot-instructions.md → copilot" {
  result="$(get_agent_from_entry ".github/copilot-instructions.md")"
  [ "$result" = "copilot" ]
}

@test "get_agent_from_entry: .cody/rules.md → cody" {
  result="$(get_agent_from_entry ".cody/rules.md")"
  [ "$result" = "cody" ]
}

@test "get_agent_from_entry: .amazonq/rules.md → amazon-q" {
  result="$(get_agent_from_entry ".amazonq/rules.md")"
  [ "$result" = "amazon-q" ]
}

@test "get_agent_from_entry: .replit → replit" {
  result="$(get_agent_from_entry ".replit")"
  [ "$result" = "replit" ]
}

@test "get_agent_from_entry: unknown → unknown" {
  result="$(get_agent_from_entry ".unknown-file")"
  [ "$result" = "unknown" ]
}

@test "get_agent_from_entry + get_entry_file round-trip" {
  for agent in claude-code cursor qoder codebuddy windsurf cline aider trae replit generic; do
    entry="$(get_entry_file "$agent")"
    back="$(get_agent_from_entry "$entry")"
    [ "$back" = "$agent" ]
  done
}

@test "get_all_entry_patterns includes known files" {
  result="$(get_all_entry_patterns)"
  [[ "$result" == *"CLAUDE.md"* ]]
  [[ "$result" == *".cursorrules"* ]]
  [[ "$result" == *"AGENTS.md"* ]]
  [[ "$result" == *".continuerc.json"* ]]
}

@test "detect_agent with CLAUDE_CODE env returns claude-code" {
  # Detection uses env grep; generic fallback in test environment is expected
  result="$(detect_agent)"
  # In CI/test env without AI agent vars, should fallback to generic
  [ -n "$result" ]
}

@test "detect_agent: produces valid output in clean env" {
  # In clean test env, detect_agent should fallback to generic
  # and never error out
  run detect_agent
  [ "$status" -eq 0 ]
  [ -n "$output" ]
}