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

# ── 智能体定义（16 种）─────────────────────────────────────────
# 每个智能体：入口文件名 + 检测方式

HARNESS_VERSION="${HARNESS_VERSION:-1.0.0}"

# 列出所有支持的智能体
list_agents() {
  echo "支持的 AI 智能体（--agent <名称>）："
  echo
  printf "  %-16s → %s\n" "claude-code" "CLAUDE.md"
  printf "  %-16s → %s\n" "codex"       "AGENTS.md"
  printf "  %-16s → %s\n" "cursor"      ".cursorrules"
  printf "  %-16s → %s\n" "qoder"       "QODER.md"
  printf "  %-16s → %s\n" "codebuddy"   "CODEBUDDY.md"
  printf "  %-16s → %s\n" "copilot"     ".github/copilot-instructions.md"
  printf "  %-16s → %s\n" "windsurf"    ".windsurfrules"
  printf "  %-16s → %s\n" "cline"       ".clinerules"
  printf "  %-16s → %s\n" "aider"       "CONVENTIONS.md"
  printf "  %-16s → %s\n" "continue"    ".continuerc.json"
  printf "  %-16s → %s\n" "cody"        ".cody/rules.md"
  printf "  %-16s → %s\n" "trae"        "TRAE.md"
  printf "  %-16s → %s\n" "amazon-q"    ".amazonq/rules.md"
  printf "  %-16s → %s\n" "gemini"      ".gemini/rules.md"
  printf "  %-16s → %s\n" "augment"     ".augment/rules.md"
  printf "  %-16s → %s\n" "replit"      ".replit"
  printf "  %-16s → %s\n" "generic"     "AGENTS.md（通用兜底）"
  echo
  echo "不带 --agent 时自动检测当前环境。"
}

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

# 入口文件 → 智能体名（反向映射，用于 status.sh 等场景）
# $1: 入口文件名，$2 (可选): 项目根目录路径（用于区分 Codex vs generic）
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

# 所有已知的入口文件模式（用于 status.sh / doctor.sh 检测）
get_all_entry_patterns() {
  echo "CLAUDE.md AGENTS.md .cursorrules .windsurfrules .clinerules CONVENTIONS.md QODER.md CODEBUDDY.md TRAE.md .continuerc.json .replit"
}

# 所有已知的目录形态入口模式
get_all_dir_entry_patterns() {
  echo ".github/copilot-instructions.md .cody/rules.md .amazonq/rules.md .gemini/rules.md .augment/rules.md"
}

# 验证智能体名称是否合法
is_valid_agent() {
  case "$1" in
    claude-code|codex|cursor|qoder|codebuddy|copilot|windsurf|cline|aider|continue|cody|trae|amazon-q|gemini|augment|replit|generic) return 0 ;;
    *) return 1 ;;
  esac
}

# 自动检测当前 AI 编码智能体
# 返回智能体名称（claude-code / cursor / ... / generic）
detect_agent() {
  local target="${1:-}"

  # 1) 环境变量特征匹配（^ 锚定到行首 = 只匹配变量名，避免误判变量值）
  #    ⚠ 禁止模糊匹配：ANTHROPIC_API_KEY 是 API 密钥不是智能体标识，GOOGLE_CLOUD 是
  #       GCP 平台变量不是 Gemini 标识——这些都不应出现在 agent 检测中。
  if env | grep -qi '^CLAUDE_CODE';           then echo "claude-code"; return 0; fi
  if env | grep -qi '^CURSOR';                then echo "cursor";      return 0; fi
  if env | grep -qi '^CODEX\|^OPENAI_CODEX';  then echo "codex";       return 0; fi
  if env | grep -qi '^WINDSURF';              then echo "windsurf";    return 0; fi
  if env | grep -qi '^CODEBUDDY';             then echo "codebuddy";   return 0; fi
  if env | grep -qi '^QODER';                 then echo "qoder";       return 0; fi
  if env | grep -qi '^COPILOT';               then echo "copilot";     return 0; fi
  if env | grep -qi '^CLINE';                 then echo "cline";       return 0; fi
  if env | grep -qi '^AIDER';                 then echo "aider";       return 0; fi
  if env | grep -qi '^CONTINUE';              then echo "continue";    return 0; fi
  if env | grep -qi '^CODY\|^SOURCEGRAPH';    then echo "cody";        return 0; fi
  if env | grep -qi '^TRAE';                  then echo "trae";        return 0; fi
  if env | grep -qi '^AMAZON_Q\|^AWS_CODEWHISPERER'; then echo "amazon-q"; return 0; fi
  if env | grep -qi '^GEMINI';                then echo "gemini";      return 0; fi
  if env | grep -qi '^AUGMENT';               then echo "augment";     return 0; fi
  if env | grep -qi '^REPLIT';                then echo "replit";      return 0; fi

  # 2) 目标项目已有智能体配置目录（如果提供了 target）
  if [ -n "$target" ]; then
    if [ -d "$target/.claude" ];    then echo "claude-code"; return 0; fi
    if [ -d "$target/.cursor" ];    then echo "cursor";      return 0; fi
    if [ -d "$target/.codex" ];     then echo "codex";       return 0; fi
    if [ -d "$target/.codebuddy" ]; then echo "codebuddy";   return 0; fi
    if [ -d "$target/.windsurf" ];  then echo "windsurf";    return 0; fi
    if [ -d "$target/.qoder" ];     then echo "qoder";       return 0; fi
    if [ -d "$target/.cline" ];     then echo "cline";       return 0; fi
    if [ -d "$target/.aider" ];     then echo "aider";       return 0; fi
    if [ -d "$target/.continue" ];  then echo "continue";    return 0; fi
    if [ -d "$target/.cody" ];      then echo "cody";        return 0; fi
    if [ -d "$target/.trae" ];      then echo "trae";        return 0; fi
    if [ -d "$target/.amazonq" ];   then echo "amazon-q";    return 0; fi
    if [ -d "$target/.gemini" ];    then echo "gemini";      return 0; fi
    if [ -d "$target/.augment" ];   then echo "augment";     return 0; fi
    if [ -d "$target/.replit" ];    then echo "replit";      return 0; fi
    # 检测已有入口文件（有些项目只创建入口文件，没有配置目录）
    if [ -f "$target/CLAUDE.md" ];       then echo "claude-code"; return 0; fi
    if [ -f "$target/.cursorrules" ];    then echo "cursor";      return 0; fi
    if [ -f "$target/.windsurfrules" ];  then echo "windsurf";    return 0; fi
    if [ -f "$target/.clinerules" ];     then echo "cline";       return 0; fi
    if [ -f "$target/CONVENTIONS.md" ];  then echo "aider";       return 0; fi
    if [ -f "$target/QODER.md" ];        then echo "qoder";       return 0; fi
    if [ -f "$target/CODEBUDDY.md" ];    then echo "codebuddy";   return 0; fi
    if [ -f "$target/TRAE.md" ];         then echo "trae";        return 0; fi
    if [ -f "$target/.continuerc.json" ];then echo "continue";    return 0; fi
    if [ -f "$target/.replit" ];         then echo "replit";      return 0; fi
    if [ -d "$target/.github" ] && [ -f "$target/.github/copilot-instructions.md" ]; then
      echo "copilot"; return 0
    fi
  fi

  # 3) 当前工作目录已有智能体配置
  if [ -d ".claude" ];    then echo "claude-code"; return 0; fi
  if [ -d ".cursor" ];    then echo "cursor";      return 0; fi
  if [ -d ".codex" ];     then echo "codex";       return 0; fi
  if [ -d ".codebuddy" ]; then echo "codebuddy";   return 0; fi
  if [ -d ".windsurf" ];  then echo "windsurf";    return 0; fi
  if [ -d ".qoder" ];     then echo "qoder";       return 0; fi
  if [ -d ".cline" ];     then echo "cline";       return 0; fi
  if [ -d ".aider" ];     then echo "aider";       return 0; fi
  if [ -d ".continue" ];  then echo "continue";    return 0; fi
  if [ -d ".cody" ];      then echo "cody";        return 0; fi
  if [ -d ".trae" ];      then echo "trae";        return 0; fi
  if [ -d ".amazonq" ];   then echo "amazon-q";    return 0; fi
  if [ -d ".gemini" ];    then echo "gemini";      return 0; fi
  if [ -d ".augment" ];   then echo "augment";     return 0; fi
  if [ -d ".replit" ];    then echo "replit";      return 0; fi
  if [ -d ".github" ] && [ -f ".github/copilot-instructions.md" ]; then
    echo "copilot"; return 0
  fi
  # 检测已有入口文件（有些项目只创建入口文件，没有配置目录）
  if [ -f "CLAUDE.md" ];       then echo "claude-code"; return 0; fi
  if [ -f ".cursorrules" ];    then echo "cursor";      return 0; fi
  if [ -f ".windsurfrules" ];  then echo "windsurf";    return 0; fi
  if [ -f ".clinerules" ];     then echo "cline";       return 0; fi
  if [ -f "CONVENTIONS.md" ];  then echo "aider";       return 0; fi
  if [ -f "QODER.md" ];        then echo "qoder";       return 0; fi
  if [ -f "CODEBUDDY.md" ];    then echo "codebuddy";   return 0; fi
  if [ -f "TRAE.md" ];         then echo "trae";        return 0; fi
  if [ -f ".continuerc.json" ];then echo "continue";    return 0; fi
  if [ -f ".replit" ];         then echo "replit";      return 0; fi

  # 3.5) 当前进程树检测（检查父进程/调用链中是否有已知 AI 工具）
  # ppid 链：对 bash/sh 脚本，$PPID 是调用脚本的进程；对直接调用，$$ 是当前进程
  local _ppid="$PPID"
  local _pname=""
  # 向上遍历最多 5 层父进程
  for _ in 1 2 3 4 5; do
    _pname="$(ps -o comm= -p "$_ppid" 2>/dev/null || true)"
    case "$_pname" in
      *claude*)      echo "claude-code"; return 0 ;;
      *codebuddy*)   echo "codebuddy";   return 0 ;;
      *cursor*)      echo "cursor";      return 0 ;;
      *windsurf*)    echo "windsurf";    return 0 ;;
      *qoder*)       echo "qoder";       return 0 ;;
      *cline*)       echo "cline";       return 0 ;;
      *aider*)       echo "aider";       return 0 ;;
      *continue*)    echo "continue";    return 0 ;;
      *copilot*)     echo "copilot";     return 0 ;;
      *cody*)        echo "cody";        return 0 ;;
      *trae*)        echo "trae";        return 0 ;;
      *gemini*)      echo "gemini";      return 0 ;;
      *augment*)     echo "augment";     return 0 ;;
      *replit*)      echo "replit";      return 0 ;;
    esac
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
4. 遵循规范：先读 \`standards/team-standard.md\` §0 了解项目技术栈与规范基线；
   单单元开发遵循 §1-§11；跨单元需求按 \`standards/ai-workflow.md\` 推进；
   涉及 git 分支/并行开发先看 \`standards/git-worktree.md\`。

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