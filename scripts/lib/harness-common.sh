#!/usr/bin/env bash
# harness-common.sh —— Harness 公共函数库
# 所有 harness-*.sh 脚本共享的基础定义和工具函数。
# 用法：source "${SCRIPT_DIR}/lib/harness-common.sh"
#
# 提供：
#   - 颜色/格式化输出
#   - 16 种智能体定义与检测
#   - 入口文件内容生成
#   - 公共工具函数

set -euo pipefail

# ── Bash 版本前置检查 ──────────────────────────────────────

if [ "${BASH_VERSINFO[0]:-0}" -lt 4 ]; then
  echo "✗ 需要 Bash 4+，当前版本：${BASH_VERSION:-unknown}" >&2
  echo "  macOS 用户请用 brew install bash 安装新版：" >&2
  echo "    brew install bash" >&2
  echo "  然后重新执行脚本。" >&2
  exit 1
fi

# ── 颜色 / 格式（终端自适应）──────────────────────────────────

C_DIM=''; C_GREEN=''; C_YELLOW=''; C_RED=''; C_CYAN=''; C_BLUE=''; C_MAGENTA=''; C_WHITE=''; C_BOLD=''; C_RESET=''
if [ -t 1 ] 2>/dev/null || [ -n "${CLICOLOR_FORCE:-}" ]; then
  if [ -z "${NO_COLOR:-}" ]; then
    C_DIM="$(printf '\033[2m')"
    C_GREEN="$(printf '\033[32m')"
    C_YELLOW="$(printf '\033[33m')"
    C_RED="$(printf '\033[31m')"
    C_CYAN="$(printf '\033[36m')"
    C_BLUE="$(printf '\033[34m')"
    C_MAGENTA="$(printf '\033[35m')"
    C_WHITE="$(printf '\033[37m')"
    C_BOLD="$(printf '\033[1m')"
    C_RESET="$(printf '\033[0m')"
  fi
fi

dim()     { printf "%s" "${C_DIM}$*${C_RESET}"; }
green()   { printf "%s" "${C_GREEN}$*${C_RESET}"; }
yellow()  { printf "%s" "${C_YELLOW}$*${C_RESET}"; }
red()     { printf "%s" "${C_RED}$*${C_RESET}"; }
cyan()    { printf "%s" "${C_CYAN}$*${C_RESET}"; }
blue()    { printf "%s" "${C_BLUE}$*${C_RESET}"; }
magenta() { printf "%s" "${C_MAGENTA}$*${C_RESET}"; }
white()   { printf "%s" "${C_WHITE}$*${C_RESET}"; }
bold()    { printf "%s" "${C_BOLD}$*${C_RESET}"; }

# ── 智能体统一注册表（17 个条目：16 具名 + 1 通用兜底）──────────
# 这是智能体信息的「Single Source of Truth」。
# 新增智能体时按以下清单同步修改：
#   1. ALL_NAMED_AGENTS 数组（本块）
#   2. get_entry_file() case
#   3. get_agent_env_pattern() case
#   4. get_agent_config_dir() case
#   5. get_agent_process_pattern() case
#   6. get_agent_display_name() case
#   7. get_agent_content_type() case
#   8. get_agent_from_entry() case（反向映射，独立维护入口文件名→智能体）
#   9. references/agents.md 完整列表

HARNESS_VERSION="${HARNESS_VERSION:-1.1.0}"

# 所有具名智能体键值（不含 generic——generic 由 is_valid_agent 单独处理）
# 完整对照表见 references/agents.md，便于交叉维护
ALL_NAMED_AGENTS=(
  claude-code codebuddy cursor windsurf qoder cline aider trae codex
  copilot cody amazon-q gemini augment continue replit
)

# ── 智能体属性 dispatch 函数（从 ALL_NAMED_AGENTS 驱动的 case 分派）──

# 智能体 → 入口文件名
get_entry_file() {
  case "$1" in
    claude-code) echo "CLAUDE.md" ;;
    codex)       echo "AGENTS.md" ;;
    cursor)      echo ".cursorrules" ;;
    qoder)       echo "QODER.md" ;;
    codebuddy)   echo "CODEBUDDY.md" ;;
    copilot)     echo ".github/copilot-instructions.md" ;;
    windsurf)    echo ".windsurfrules" ;;
    cline)       echo ".clinerules" ;;
    aider)       echo "CONVENTIONS.md" ;;
    continue)    echo ".continuerc.json" ;;
    cody)        echo ".cody/rules.md" ;;
    trae)        echo "TRAE.md" ;;
    amazon-q)    echo ".amazonq/rules.md" ;;
    gemini)      echo ".gemini/rules.md" ;;
    augment)     echo ".augment/rules.md" ;;
    replit)      echo ".replit" ;;
    generic|*)   echo "AGENTS.md" ;;
  esac
}

# 智能体 → 环境变量匹配模式（用于 detect_agent step 1；^ 锚定到行首=只匹配变量名）
get_agent_env_pattern() {
  case "$1" in
    claude-code) echo '^CLAUDE_CODE' ;;
    codex)       echo '^CODEX\|^OPENAI_CODEX' ;;
    cursor)      echo '^CURSOR' ;;
    qoder)       echo '^QODER' ;;
    codebuddy)   echo '^CODEBUDDY' ;;
    copilot)     echo '^COPILOT' ;;
    windsurf)    echo '^WINDSURF' ;;
    cline)       echo '^CLINE' ;;
    aider)       echo '^AIDER' ;;
    continue)    echo '^CONTINUE' ;;
    cody)        echo '^CODY\|^SOURCEGRAPH' ;;
    trae)        echo '^TRAE' ;;
    amazon-q)    echo '^AMAZON_Q\|^AWS_CODEWHISPERER' ;;
    gemini)      echo '^GEMINI' ;;
    augment)     echo '^AUGMENT' ;;
    replit)      echo '^REPLIT' ;;
    *)           echo '' ;;
  esac
}

# 智能体 → 配置目录名（用于 detect_agent step 2-3）
get_agent_config_dir() {
  case "$1" in
    claude-code) echo '.claude' ;;
    codex)       echo '.codex' ;;
    cursor)      echo '.cursor' ;;
    qoder)       echo '.qoder' ;;
    codebuddy)   echo '.codebuddy' ;;
    copilot)     echo '' ;;  # 特例：检查 .github + copilot-instructions.md
    windsurf)    echo '.windsurf' ;;
    cline)       echo '.cline' ;;
    aider)       echo '.aider' ;;
    continue)    echo '.continue' ;;
    cody)        echo '.cody' ;;
    trae)        echo '.trae' ;;
    amazon-q)    echo '.amazonq' ;;
    gemini)      echo '.gemini' ;;
    augment)     echo '.augment' ;;
    replit)      echo '.replit' ;;
    *)           echo '' ;;
  esac
}

# 智能体 → 进程名匹配模式（用于 detect_agent step 3.5）
get_agent_process_pattern() {
  case "$1" in
    claude-code) echo '*claude*' ;;
    codex)       echo '*codex*' ;;
    cursor)      echo '*cursor*' ;;
    qoder)       echo '*qoder*' ;;
    codebuddy)   echo '*codebuddy*' ;;
    copilot)     echo '*copilot*' ;;
    windsurf)    echo '*windsurf*' ;;
    cline)       echo '*cline*' ;;
    aider)       echo '*aider*' ;;
    continue)    echo '*continue*' ;;
    cody)        echo '*cody*' ;;
    trae)        echo '*trae*' ;;
    amazon-q)    echo '*amazon*' ;;
    gemini)      echo '*gemini*' ;;
    augment)     echo '*augment*' ;;
    replit)      echo '*replit*' ;;
    *)           echo '' ;;
  esac
}

# 智能体 → 显示名称
get_agent_display_name() {
  case "$1" in
    claude-code) echo 'Claude Code' ;;
    codex)       echo 'Codex (OpenAI)' ;;
    cursor)      echo 'Cursor' ;;
    qoder)       echo 'Qoder' ;;
    codebuddy)   echo 'CodeBuddy' ;;
    copilot)     echo 'GitHub Copilot' ;;
    windsurf)    echo 'Windsurf' ;;
    cline)       echo 'Cline' ;;
    aider)       echo 'Aider' ;;
    continue)    echo 'Continue' ;;
    cody)        echo 'Cody (Sourcegraph)' ;;
    trae)        echo 'Trae (ByteDance)' ;;
    amazon-q)    echo 'Amazon Q Developer' ;;
    gemini)      echo 'Gemini Code Assist' ;;
    augment)     echo 'Augment Code' ;;
    replit)      echo 'Replit' ;;
    *)           echo "$1" ;;
  esac
}

# 智能体 → 入口内容类型（markdown | json | toml）
get_agent_content_type() {
  case "$1" in
    continue) echo 'json' ;;
    replit)   echo 'toml' ;;
    *)        echo 'markdown' ;;
  esac
}

# 入口文件 → 智能体名（反向映射，用于 status.sh / validate.sh 等场景）
# $1: 入口文件名，$2 (可选): 项目根目录路径（用于区分 Codex vs generic）
# ⚠ 此函数独立维护——key 是文件名而非智能体键值，无法从 ALL_NAMED_AGENTS 派生
get_agent_from_entry() {
  case "$1" in
    CLAUDE.md)                         echo "claude-code" ;;
    .cursorrules)                      echo "cursor" ;;
    QODER.md)                          echo "qoder" ;;
    CODEBUDDY.md)                      echo "codebuddy" ;;
    .windsurfrules)                    echo "windsurf" ;;
    .clinerules)                       echo "cline" ;;
    CONVENTIONS.md)                    echo "aider" ;;
    TRAE.md)                           echo "trae" ;;
    .continuerc.json)                  echo "continue" ;;
    .replit)                           echo "replit" ;;
    .github/copilot-instructions.md)   echo "copilot" ;;
    .cody/rules.md)                    echo "cody" ;;
    .amazonq/rules.md)                 echo "amazon-q" ;;
    .gemini/rules.md)                  echo "gemini" ;;
    .augment/rules.md)                 echo "augment" ;;
    AGENTS.md)
      # Codex 与 generic 共用 AGENTS.md，通过 .codex/ 配置目录区分
      if [ -n "${2:-}" ] && [ -d "$2/.codex" ]; then
        echo "codex"
      else
        echo "generic"
      fi
      ;;
    *)                                 echo "unknown" ;;
  esac
}

# ── 派生函数（从上述 dispatch 派生，不维护独立数据）─────────────

# 列出所有支持的智能体（由 ALL_NAMED_AGENTS + dispatch 派生）
list_agents() {
  local ag entry disp
  echo "支持的 AI 智能体（--agent <名称>）："
  echo
  for ag in "${ALL_NAMED_AGENTS[@]}"; do
    entry="$(get_entry_file "$ag")"
    disp="$(get_agent_display_name "$ag")"
    printf "  %-16s → %-35s (%s)\n" "$ag" "$entry" "$disp"
  done
  printf "  %-16s → %-35s (%s)\n" "generic" "AGENTS.md" "通用兜底"
  echo
  echo "不带 --agent 时自动检测当前环境。"
}

# 验证智能体名称是否合法（由 ALL_NAMED_AGENTS + generic 派生）
is_valid_agent() {
  local ag
  [ "$1" = "generic" ] && return 0
  for ag in "${ALL_NAMED_AGENTS[@]}"; do
    [ "$ag" = "$1" ] && return 0
  done
  return 1
}

# 所有已知的入口文件模式（由 get_entry_file 派生）
get_all_entry_patterns() {
  local ag entry
  for ag in "${ALL_NAMED_AGENTS[@]}"; do
    entry="$(get_entry_file "$ag")"
    case "$entry" in */*) ;; *) printf '%s ' "$entry" ;; esac
  done
  # codex 的入口恰为 AGENTS.md，已在上方循环覆盖，无需额外追加
  echo
}

# 所有已知的目录形态入口模式（由 get_entry_file 派生）
get_all_dir_entry_patterns() {
  local ag entry
  for ag in "${ALL_NAMED_AGENTS[@]}"; do
    entry="$(get_entry_file "$ag")"
    case "$entry" in */*) printf '%s ' "$entry" ;; *) ;; esac
  done
}

# ── 智能体检测 ──────────────────────────────────────────────

# Internal: 在指定路径前缀下检测所有智能体的配置目录和入口文件
# $1: 路径前缀（如 "$target/" 或 "" 表示 cwd）
# 返回 0 时输出智能体名
_check_agent_dirs_and_files() {
  local base="$1"
  local ag dir entry

  for ag in "${ALL_NAMED_AGENTS[@]}"; do
    dir="$(get_agent_config_dir "$ag")"
    # 目录检测
    if [ -n "$dir" ] && [ -d "${base}${dir}" ]; then
      echo "$ag"; return 0
    fi
    # 入口文件检测
    entry="$(get_entry_file "$ag")"
    [ -n "$entry" ] && [ -f "${base}${entry}" ] && { echo "$ag"; return 0; }
  done

  # copilot 特殊处理：.github 目录 + copilot-instructions.md 文件双重检查
  if [ -d "${base}.github" ] && [ -f "${base}.github/copilot-instructions.md" ]; then
    echo "copilot"; return 0
  fi

  return 1
}

# 自动检测当前 AI 编码智能体
# 返回智能体名称（claude-code / cursor / ... / generic）
detect_agent() {
  local target="${1:-}"
  local ag pattern

  # 1) 环境变量特征匹配（^ 锚定到行首 = 只匹配变量名，避免误判变量值）
  #    ⚠ 禁止模糊匹配：ANTHROPIC_API_KEY 是 API 密钥不是智能体标识，GOOGLE_CLOUD 是
  #       GCP 平台变量不是 Gemini 标识——这些都不应出现在 agent 检测中。
  for ag in "${ALL_NAMED_AGENTS[@]}"; do
    pattern="$(get_agent_env_pattern "$ag")"
    [ -n "$pattern" ] && env | grep -qi "$pattern" && { echo "$ag"; return 0; }
  done

  # 2) 目标项目已有智能体配置目录 / 入口文件
  if [ -n "$target" ]; then
    _check_agent_dirs_and_files "$target/" && return 0
  fi

  # 3) 当前工作目录已有智能体配置
  _check_agent_dirs_and_files "" && return 0

  # 3.5) 当前进程树检测（检查父进程/调用链中是否有已知 AI 工具）
  local _ppid="$PPID"
  local _pname=""
  local _ppattern=""
  for _ in 1 2 3 4 5; do
    _pname="$(ps -o comm= -p "$_ppid" 2>/dev/null || true)"
    for ag in "${ALL_NAMED_AGENTS[@]}"; do
      _ppattern="$(get_agent_process_pattern "$ag")"
      [ -n "$_ppattern" ] && eval "case \"\$_pname\" in $_ppattern) echo \"\$ag\"; return 0 ;; esac"
    done
    _ppid="$(ps -o ppid= -p "$_ppid" 2>/dev/null || true)"
    [ -n "$_ppid" ] && [ "$_ppid" -gt 1 ] || break
  done

  # 4) 兜底
  echo "generic"
}

# ── 统一的 AI 入口文件内容 ────────────────────────────────────

# 生成入口文件内容（用于项目根目录的 CLAUDE.md / .cursorrules 等）
# 参数（可选）：$1 = 项目名
gen_entry_content() {
  local proj_name="${1:-<项目名>}"
  cat <<ENTRYEOF
# ${proj_name} 统一工作区

本工作区以仓库根目录为工作区，统一承载 **<N> 个开发单元**（多仓库项目：各独立 git 仓库；
单仓库项目：仓库内模块/分包），支持跨单元统筹开发。

## 项目快照（AI 初始化填充）

| 单元 | 项目类型 | 语言/框架 | 构建系统 |
|------|---------|----------|---------|
| \`<单元目录名>\` | \`<backend/frontend>\` | \`<TypeScript 5.x + React 18>\` | \`<Vite>\` |
<!-- AI 初始化时按实际单元数填充多行，每个开发单元一行 -->

> 完整信息见 \`.harness/config/registry.yaml\`。

**常用命令**（AI 按检测到的构建系统填入）：
- 构建：\`<npm run build / mvn compile / go build / ...>\`
- 测试：\`<npm test / mvn test / go test ./... / ...>\`
- 启动：\`<npm run dev / mvn spring-boot:run / go run . / ...>\`
- 代码检查：\`<npm run lint / mvn checkstyle:check / golangci-lint run / ...>\`

## 开始工作前（必读）

1. 先读 \`.harness/progress.md\` —— 当前状态、进行中任务、下一步。
2. 定位开发单元：读 \`.harness/config/registry.yaml\`（项目类型/语言/框架/入口/依赖）。
3. 了解架构：读 \`.harness/knowledge/architecture.md\`（拓扑/通讯方式/典型链路/版本特例）。
4. 遵循规范：先读 \`.harness/standards/team-standard.md\` §0 了解项目技术栈与规范基线；
   单单元开发遵循 §1-§11；跨单元需求按 \`.harness/standards/ai-workflow.md\` 推进；
   涉及 git 分支/并行开发先看 \`.harness/standards/git-worktree.md\`。

## 处理需求

需求按「创建 → 分析 → 审阅 → 实现 → 测试 → 提交 → 归档」七阶段推进，每阶段由**触发语**开启（\`standards/ai-workflow.md\` §1.5）：

- **跨单元需求**：需求原文放入 \`.harness/requirements/\`（命名 \`YYYYMMDD-<slug>.md\`，**含「分支名称」字段**，依赖其它需求时另加**「依赖分支」**字段）；
  说「**创建需求**」→ 按模板生成需求文件；说「**分析**」→ 产出 \`.harness/analysis/<需求名>/\`（\`00-总览与任务拆解.md\` + 子任务文件，
  必须含「项目拆解」，复杂需求自动拆分）；**人工审阅**「分析」能否定稿（有问题改需求文件再分析）；
  说「**实现**」→ 先 \`setup\` 建 worktree（\`standards/git-worktree.md\` 或 \`scripts/git-worktree.sh\`），
  再按拆解无依赖并行、有依赖串行实现；需要时（按原「测试流程」）说「**测试**」；
  实现完成说「**提交**」→ \`git-worktree.sh submit\` 提交本需求涉及的各 worktree 仓库、生成 commit message 并 push 到需求分支；
  结束说「**归档**」→ 删除远程分支 → 移除 worktree → 归档需求文档到 \`archived/\`，并更新 \`progress.md\`。
- **单单元需求**：直接进入对应开发目录，同样遵守上述阶段顺序。

## 关键约定

- 新增/下线开发单元须更新 \`registry.yaml\` 并重生成 catalog。
- 共享设施（网关、中心化服务、公共模块等）改动需评估影响面。
- **端口统一分配于一个小段区间**（按项目约定），新增服务不得随意占用。
- 不做超出需求原文的扩展与重构；遗留版本、非标准结构单元改动前先看特例清单
  （\`team-standard.md\` §9 和 \`knowledge/architecture.md\` 版本特例）。
ENTRYEOF
}

# ── Continue (.continuerc.json) 专用 JSON 入口内容 ────────────

gen_entry_content_json() {
  local proj_name="${1:-<项目名>}"
  # 生成合法的 .continuerc.json（Continue 配置格式）
  cat <<JSONEOF
{
  "name": "${proj_name}",
  "version": "1.0.0",
  "systemMessage": "${proj_name} 统一工作区 —— 见 .harness/ 下的 progress.md、registry.yaml 与 standards/ 规范。\\n\\n开始工作前先读 .harness/progress.md，定位开发单元读 .harness/config/registry.yaml，了解架构读 .harness/knowledge/architecture.md，遵循规范读 .harness/standards/team-standard.md。\\n\\n需求按「创建→分析→审阅→实现→测试→提交→归档」七阶段推进，触发语见 .harness/standards/ai-workflow.md §1.5。\\n\\n常用命令（AI 初始化后替换为实际命令）：\\n- 构建：<npm run build / mvn compile / go build / ...>\\n- 测试：<npm test / mvn test / go test ./... / ...>\\n- 启动：<npm run dev / mvn spring-boot:run / go run . / ...>\\n- 代码检查：<npm run lint / mvn checkstyle:check / golangci-lint run / ...>",
  "slashCommands": [
    {
      "name": "progress",
      "description": "Read .harness/progress.md for current project status"
    }
  ]
}
JSONEOF
}

# ── Replit (.replit) 专用 TOML 入口内容 ────────────────────────

gen_entry_content_toml() {
  local proj_name="${1:-<项目名>}"
  cat <<TOMLEOF
# ${proj_name} 统一工作区
# AI 入口（Replit 格式）—— 完整工程约束见 .harness/ 目录
#
# 开始工作前（必读）：
# 1. 先读 .harness/progress.md —— 当前状态、进行中任务、下一步
# 2. 定位开发单元：读 .harness/config/registry.yaml
# 3. 了解架构：读 .harness/knowledge/architecture.md
# 4. 遵循规范：.harness/standards/team-standard.md + .harness/standards/ai-workflow.md
#
# 需求按「创建→分析→审阅→实现→测试→提交→归档」七阶段推进
# 常用命令（AI 初始化后替换）：
#   build = "<npm run build / mvn compile / go build / ...>"
#   test  = "<npm test / mvn test / go test ./... / ...>"
#   run   = "<npm run dev / mvn spring-boot:run / go run . / ...>"

hidden = [".harness/"]
TOMLEOF
}

# 按智能体分发生成对应的入口文件内容
# 用法：gen_entry_for_agent <agent_key> [project_name]
gen_entry_for_agent() {
  local agent="${1:-generic}" proj_name="${2:-}"
  case "$(get_agent_content_type "$agent")" in
    json) gen_entry_content_json "$proj_name" ;;
    toml) gen_entry_content_toml "$proj_name" ;;
    *)    gen_entry_content "$proj_name" ;;
  esac
}

# ── 统一的 harness-usage.md 内容 ─────────────────────────────

gen_usage_content() {
  cat <<'USAGEEOF'
# Harness 使用说明（Harness Usage）

> Harness 是工作区的「AI 工程化中枢」，由**一份根级 `.harness/`** 承载。

## 目录职责

| 目录/文件 | 职责 | 何时更新 |
| --- | --- | --- |
| 根级 AI 入口文件 | 工作区入口：先读 progress → registry → 规范（依智能体自动生成） | 结构变化时 |
| `.harness/progress.md` | 活文档：当前状态/进行中/待办/下一步/索引 | 每个开发阶段结束 |
| `.harness/config/registry.yaml` | 开发单元机器可读注册表（项目类型/语言/框架/入口/依赖） | 新增/下线/变更 |
| `.harness/knowledge/project-overview.md` | 一句话总览 + 业务域 + 技术栈 | 大版本演进时 |
| `.harness/knowledge/architecture.md` | 拓扑、通讯方式、典型链路、特例 | 链路/架构变化 |
| `.harness/knowledge/projects-catalog.md` | 按域分组的开发单元清单 | 随 registry 重新生成 |
| `.harness/standards/team-standard.md` | §0 项目约定 + §§1-10 通用工程原则 + §11 项目类型专项约定 | 规范调整 / 技术栈变更 |
| `.harness/standards/ai-workflow.md` | AI 需求处理流程（创建→分析→审阅→实现→测试→提交→归档） | 流程调整 |
| `.harness/standards/git-worktree.md` | 需求分支 + worktree 并行开发约定 | 仓库/流程调整 |
| `.harness/standards/harness-usage.md` | 本文件 | 目录变化 |
| `.harness/scripts/git-worktree.sh` | 一键为需求涉及单元建分支 + worktree | 新增时使用 |
| `.harness/requirements/` | 原始需求文档（只增不改） | 新需求进来 |
| `.harness/analysis/<需求名>/` | 分析：`00-总览与任务拆解.md` + `01..NN` | 每次开发前 |
| `.harness/archived/` | 已归档需求（需求文件 + 分析产出） | 需求归档后 |
| `.harness/checkpoints/` | 阶段存档 `YYYYMMDD-<阶段>.md` | 每阶段结束 |

## 常见操作

- **接新需求**：需求文档放 `requirements/YYYYMMDD-xxx.md`，按七阶段触发语走（`ai-workflow.md` §1.5）：创建 → 分析 → 审阅 → 实现 → 测试 → 提交 → 归档。
- **改开发单元**：先读 registry 对应条目，到对应目录开发。
- **新增/下线单元**：改 `registry.yaml`，重生成 catalog，更新 project-overview 数量。
- **找链路**：查 `knowledge/architecture.md` 典型链路，或按服务间调用/消息/路由反查。
- **并行需求开发**：多仓库场景用「需求分支 + worktree」（`standards/git-worktree.md`）。

## 约定

- 目录名英文 kebab，内容中文为主。
- registry 的派生描述以源码为准；发现偏差即修正 registry。
- `projects-catalog.md` 由 registry 生成，一般无需手改。
- 不把私有连接、密钥、内网地址写进任何 harness 文档。
USAGEEOF
}

# ── 公共工具函数 ──────────────────────────────────────────────

# 幂等生成：目标已存在则跳过，否则写内容
# 用法：gen_if_absent "相对路径" "目标绝对路径" < content
gen_if_absent() {
  local name="$1" dst="${2:-}"
  if [ -e "$dst" ]; then
    echo "  · 已有 ${name}（跳过）"
    cat >/dev/null
    return 0
  fi
  mkdir -p "$(dirname "$dst")"
  cat > "$dst"
  echo "  ✓ 生成骨架 $name"
}

# 为脚本生成 Windows 启动器（.bat / .ps1）
# 用法：gen_windows_launcher <目录> <基础名>
gen_windows_launcher() {
  local dir="$1" base="$2"
  local bat="$dir/${base}.bat" ps1="$dir/${base}.ps1"

  if [ ! -f "$bat" ]; then
    cat > "$bat" <<'BATEOF'
@echo off
setlocal
set "SCRIPT_DIR=%~dp0"
set "SCRIPT_NAME=%~n0"
where bash >nul 2>&1 && (bash "%SCRIPT_DIR%%SCRIPT_NAME%.sh" %* & exit /b %ERRORLEVEL%)
where wsl  >nul 2>&1 && (
    for /f "delims=" %%i in ('wsl wslpath "%SCRIPT_DIR%%SCRIPT_NAME%.sh" 2^>nul') do set "WSL_SCRIPT=%%i"
    if defined WSL_SCRIPT (wsl bash "%WSL_SCRIPT%" %*) else (wsl bash "%SCRIPT_DIR%%SCRIPT_NAME%.sh" %*)
    exit /b %ERRORLEVEL%
)
echo [harness] 未找到 bash 环境。请安装 Git for Windows（https://git-scm.com）或启用 WSL。
exit /b 1
BATEOF
    echo "  ✓ 生成 Windows 启动器 ${base}.bat"
  else
    echo "  · 已有 ${base}.bat（跳过）"
  fi

  if [ ! -f "$ps1" ]; then
    cat > "$ps1" <<'PS1EOF'
$d = Split-Path -Parent $MyInvocation.MyCommand.Path
$n = [IO.Path]::GetFileNameWithoutExtension($MyInvocation.MyCommand.Name)
$sp = "$d/$n.sh"
if (Get-Command bash -ea 0) { & bash $sp @args; exit $LASTEXITCODE }
if (Get-Command wsl  -ea 0) {
    try { $wp = (& wsl wslpath $sp 2>$null) -replace "`r`n|`n|`r","" } catch { $wp = $null }
    if ($wp) { & wsl bash $wp @args } else { & wsl bash $sp @args }
    exit $LASTEXITCODE
}
Write-Error "[harness] 未找到 bash。请安装 Git for Windows 或启用 WSL。"; exit 1
PS1EOF
    echo "  ✓ 生成 PowerShell 启动器 ${base}.ps1"
  else
    echo "  · 已有 ${base}.ps1（跳过）"
  fi
}

# 检测多仓库模式：目标目录下是否存在含 .git 的子目录（可配置递归深度）
# 用法：is_multi_mode_depth <target_dir> [max_depth=3]
is_multi_mode_depth() {
  local target="$1" depth="${2:-3}"
  local subs
  subs="$(find "$target" -mindepth 1 -maxdepth "$depth" -type d -name .git 2>/dev/null | wc -l | tr -d ' ')"
  [ "$subs" -ge 1 ]
}

# 兼容旧接口：默认 depth=3
is_multi_mode() {
  is_multi_mode_depth "$1" 3
}

# 复制模板文件（幂等：目标已存在则跳过）
# 用法：cp_if_absent <模板源路径> <目标路径> <显示名>
cp_if_absent() {
  local src="$1" dst="$2" name="${3:-$(basename "$dst")}"
  if [ -e "$dst" ]; then
    echo "  · 已有 ${name}（跳过）"
    return 0
  fi
  [ -e "$src" ] || { echo "  · 模板源缺 ${name}（跳过）"; return 0; }
  cp "$src" "$dst" && echo "  ✓ 复制 $name"
}

# 转义 JSON 字符串（处理 " 和 \）
json_escape() {
  local s="$1"
  s="${s//\\/\\\\}"
  s="${s//\"/\\\"}"
  printf '%s' "$s"
}

# 打印版本号
print_version() {
  echo "harness-init v${HARNESS_VERSION}"
}