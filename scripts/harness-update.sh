#!/usr/bin/env bash
# harness-update.sh —— 更新已有项目的 Harness 配置
# 将 harness-init 模板源中的最新版规范/脚本同步到目标项目的 .harness/，
# 支持增量更新、差异预览、强制覆盖，并可重新生成智能体入口文件。
#
# 用法：
#   bash harness-update.sh [<目标项目根>] [选项]
#     不带 <目标项目根> 时默认以当前目录为目标。
#     不带选项时：仅更新通用模板文件（standards/、scripts/、requirements/、analysis/），
#     已存在的文件默认跳过（幂等安全）。
#
# 选项：
#   --check           预览模式：只显示哪些文件会被更新，不实际写入
#   --diff            对比模式：对每个可更新的文件显示与模板的差异
#   --force           强制覆盖：覆盖目标中已存在的文件（默认跳过已有文件）
#   --agent <名称>    重新生成指定智能体的入口文件（如 claude-code、cursor）
#   --update-entry    同时更新入口文件内容（即使智能体未变，刷新入口文件骨架）
#   --update-usage    同时更新 harness-usage.md
#   --all             更新所有内容（= --force + --update-entry + --update-usage）
#   --list-agents     列出支持的智能体
#   --help            显示此帮助
#
# 默认行为（不带选项）：只更新模板通用文件（standards/*.md、scripts/git-worktree.sh、
#   requirements/README.md、analysis/README.md），已存在则跳过。
# 入口文件（CLAUDE.md 等）和 harness-usage.md 默认不更新，需显式指定。
set -euo pipefail

SELF_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TPL="${SELF_DIR}/../assets"
[ -d "$TPL/standards" ] || { echo "✗ assets/ 缺失：请完整复制 harness-init 目录（含 assets/）"; exit 1; }

# ── 颜色输出 ──────────────────────────────────────────────────
C_DIM=''; C_GREEN=''; C_YELLOW=''; C_RED=''; C_CYAN=''; C_RESET=''
if [ -t 1 ] 2>/dev/null || [ -n "${CLICOLOR_FORCE:-}" ]; then
  C_DIM="$(printf '\033[2m')"
  C_GREEN="$(printf '\033[32m')"
  C_YELLOW="$(printf '\033[33m')"
  C_RED="$(printf '\033[31m')"
  C_CYAN="$(printf '\033[36m')"
  C_RESET="$(printf '\033[0m')"
fi

dim()   { printf "%s" "${C_DIM}$*${C_RESET}"; }
green() { printf "%s" "${C_GREEN}$*${C_RESET}"; }
yellow(){ printf "%s" "${C_YELLOW}$*${C_RESET}"; }
red()   { printf "%s" "${C_RED}$*${C_RESET}"; }
cyan()  { printf "%s" "${C_CYAN}$*${C_RESET}"; }

# ── 智能体定义（与 harness-init.sh 保持一致）─────────────────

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
  exit 0
}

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

is_valid_agent() {
  case "$1" in
    claude-code|codex|cursor|qoder|codebuddy|copilot|windsurf|cline|aider|continue|cody|trae|amazon-q|gemini|augment|replit|generic) return 0 ;;
    *) return 1 ;;
  esac
}

detect_agent() {
  if env | grep -qi 'CLAUDE_CODE\|ANTHROPIC'; then echo "claude-code"; return 0; fi
  if env | grep -qi 'CURSOR';                  then echo "cursor";      return 0; fi
  if env | grep -qi 'CODEX\|OPENAI_CODEX';     then echo "codex";       return 0; fi
  if env | grep -qi 'WINDSURF';                then echo "windsurf";    return 0; fi
  if env | grep -qi 'CODEBUDDY';               then echo "codebuddy";   return 0; fi
  if env | grep -qi 'QODER';                   then echo "qoder";       return 0; fi
  if env | grep -qi 'COPILOT';                 then echo "copilot";     return 0; fi
  if env | grep -qi 'CLINE';                   then echo "cline";       return 0; fi
  if env | grep -qi 'AIDER';                   then echo "aider";       return 0; fi
  if env | grep -qi 'CONTINUE';                then echo "continue";    return 0; fi
  if env | grep -qi 'CODY\|SOURCEGRAPH';       then echo "cody";        return 0; fi
  if env | grep -qi 'TRAE';                    then echo "trae";        return 0; fi
  if env | grep -qi 'AMAZON_Q\|AWS_CODEWHISPERER'; then echo "amazon-q"; return 0; fi
  if env | grep -qi 'GEMINI\|GOOGLE_CLOUD';    then echo "gemini";      return 0; fi
  if env | grep -qi 'AUGMENT';                 then echo "augment";     return 0; fi
  if env | grep -qi 'REPLIT';                  then echo "replit";      return 0; fi

  if [ -d "$TARGET/.claude" ];    then echo "claude-code"; return 0; fi
  if [ -d "$TARGET/.cursor" ];    then echo "cursor";      return 0; fi
  if [ -d "$TARGET/.codex" ];     then echo "codex";       return 0; fi
  if [ -d "$TARGET/.codebuddy" ]; then echo "codebuddy";   return 0; fi
  if [ -d "$TARGET/.windsurf" ];  then echo "windsurf";    return 0; fi
  if [ -d "$TARGET/.qoder" ];     then echo "qoder";       return 0; fi
  if [ -d "$TARGET/.cline" ];     then echo "cline";       return 0; fi
  if [ -d "$TARGET/.aider" ];     then echo "aider";       return 0; fi
  if [ -d "$TARGET/.continue" ];  then echo "continue";    return 0; fi
  if [ -d "$TARGET/.cody" ];      then echo "cody";        return 0; fi
  if [ -d "$TARGET/.trae" ];      then echo "trae";        return 0; fi
  if [ -d "$TARGET/.amazonq" ];   then echo "amazon-q";    return 0; fi
  if [ -d "$TARGET/.gemini" ];    then echo "gemini";      return 0; fi
  if [ -d "$TARGET/.augment" ];   then echo "augment";     return 0; fi
  if [ -d "$TARGET/.replit" ];    then echo "replit";      return 0; fi
  if [ -d "$TARGET/.github" ] && [ -f "$TARGET/.github/copilot-instructions.md" ]; then
    echo "copilot"; return 0
  fi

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

  echo "generic"
}

# ── 帮助信息 ──────────────────────────────────────────────────

show_help() {
  cat <<'HELP'
harness-update.sh —— 更新已有项目的 Harness 配置

将 harness-init 模板源中的最新版规范/脚本同步到目标项目的 .harness/。

用法：
  bash harness-update.sh [<目标项目根>] [选项]

选项：
  --check            预览模式：只显示哪些文件会被更新，不实际写入
  --diff             对比模式：对每个可更新文件显示与模板的差异
  --force            强制覆盖：覆盖目标中已存在的文件（默认跳过）
  --agent <名称>     重新生成指定智能体的入口文件
  --update-entry     同时刷新入口文件（即使智能体未变）
  --update-usage     同时更新 harness-usage.md
  --all              全部更新 = --force + --update-entry + --update-usage
  --list-agents      列出支持的智能体
  --help             显示此帮助

默认行为（不带选项）：仅更新通用模板文件（standards/*.md、
scripts/git-worktree.sh、requirements/README.md、analysis/README.md），
已存在则跳过。入口文件和 harness-usage.md 默认不更新。

目标目录默认当前目录。不存在 .harness/ 时自动退出（请先 harness-init）。
HELP
  exit 0
}

# ── 参数解析 ──────────────────────────────────────────────────

TARGET=""
AGENT=""
CHECK=false
DIFF=false
FORCE=false
UPDATE_ENTRY=false
UPDATE_USAGE=false

for a in "$@"; do
  case "$a" in
    --help)         show_help ;;
    --list-agents)  list_agents ;;
    --check)        CHECK=true ;;
    --diff)         DIFF=true ;;
    --force)        FORCE=true ;;
    --all)          FORCE=true; UPDATE_ENTRY=true; UPDATE_USAGE=true ;;
    --update-entry) UPDATE_ENTRY=true ;;
    --update-usage) UPDATE_USAGE=true ;;
    --agent)
      AGENT="__next__"
      ;;
    *)
      if [ "$AGENT" = "__next__" ]; then
        AGENT="$a"
      else
        TARGET="$a"
      fi
      ;;
  esac
done
[ "$AGENT" = "__next__" ] && { echo "✗ --agent 需要指定智能体名称（用 --list-agents 查看支持的智能体）"; exit 1; }

[ -n "$TARGET" ] || TARGET="$PWD"
mkdir -p "$TARGET" 2>/dev/null || true
TARGET="$(cd "$TARGET" 2>/dev/null && pwd)" || { echo "✗ 无法访问目标目录：${TARGET}"; exit 1; }

H="$TARGET/.harness"
if [ ! -d "$H" ]; then
  echo "✗ 目标目录没有 .harness/（请先运行 harness-init.sh 初始化）"
  exit 1
fi

# 智能体检测
if [ -n "$AGENT" ]; then
  if ! is_valid_agent "$AGENT"; then
    echo "✗ 未知智能体：${AGENT}（用 --list-agents 查看支持的智能体）"
    exit 1
  fi
  echo "· 指定智能体：${AGENT}"
else
  AGENT="$(detect_agent)"
  echo "· 自动检测到智能体：${AGENT}"
fi

ENTRY_FILE="$(get_entry_file "$AGENT")"

if $CHECK; then
  echo "· 预览模式（--check）：只显示变更，不写入"
fi
if $DIFF; then
  echo "· 对比模式（--diff）：显示文件差异"
fi

echo "█ harness-update → ${TARGET}（入口：${ENTRY_FILE}）"
echo

# ── 计数器 ────────────────────────────────────────────────────

UPDATED=0
SKIPPED=0
CONFLICTS=0
NEW_AGENT_FILES=0

# ── 1) 更新通用模板文件 ──────────────────────────────────────

echo "$(cyan '── 通用模板文件')"
echo

update_common() {
  local rel="$1"                         # 模板源中的相对路径
  local src="$TPL/$rel"
  local dst="$H/$rel"
  local dir; dir="$(dirname "$dst")"

  if [ ! -e "$src" ]; then
    echo "  $(dim '○') $(dim "${rel}（模板源缺此文件，跳过）")"
    SKIPPED=$((SKIPPED + 1))
    return 0
  fi

  mkdir -p "$dir"

  if [ ! -e "$dst" ]; then
    # 目标不存在 —— 直接新增
    if $CHECK; then
      echo "  $(green '+') ${C_GREEN}${rel}${C_RESET} $(dim '（新增）')"
    else
      cp "$src" "$dst"
      echo "  $(green '✓') ${C_GREEN}${rel}${C_RESET} $(dim '（新增）')"
    fi
    UPDATED=$((UPDATED + 1))
    return 0
  fi

  # 目标存在
  if cmp -s "$src" "$dst" 2>/dev/null; then
    echo "  $(dim '○') ${rel} $(dim '（内容相同，跳过）')"
    SKIPPED=$((SKIPPED + 1))
    return 0
  fi

  if $DIFF; then
    echo "  $(yellow '~') ${C_YELLOW}${rel}${C_RESET} $(yellow '（有差异）'):"
    diff -u "$dst" "$src" | sed 's/^/      /' || true
    echo
  fi

  if $FORCE; then
    if $CHECK; then
      echo "  $(yellow '~') ${C_YELLOW}${rel}${C_RESET} $(dim '（将覆盖）')"
    else
      cp "$src" "$dst"
      echo "  $(yellow '~') ${C_YELLOW}${rel}${C_RESET} $(dim '（已覆盖）')"
    fi
    UPDATED=$((UPDATED + 1))
  else
    echo "  $(yellow '⚠') ${C_YELLOW}${rel}${C_RESET} $(dim '（有差异但跳过，用 --force 覆盖）')"
    CONFLICTS=$((CONFLICTS + 1))
  fi
}

for f in standards/team-standard.md standards/ai-workflow.md standards/git-worktree.md \
         scripts/git-worktree.sh requirements/README.md analysis/README.md; do
  update_common "$f"
done

# ── 2) 更新 harness-usage.md ─────────────────────────────────

echo
echo "$(cyan '── 使用说明文件')"
echo

USAGE_DST="$H/standards/harness-usage.md"

if $UPDATE_USAGE; then
  # 重新生成 harness-usage.md（内容同 harness-init.sh）
  gen_usage() {
    cat <<'USAGEEOF'
# Harness 使用说明（Harness Usage）

> Harness 是工作区的「AI 工程化中枢」，由**一份根级 `.harness/`** 承载。

## 目录职责

| 目录/文件 | 职责 | 何时更新 |
| --- | --- | --- |
| 根级 AI 入口文件 | 工作区入口：先读 progress → registry → 规范（依智能体自动生成） | 结构变化时 |
| `.harness/progress.md` | 活文档：当前状态/进行中/待办/下一步/索引 | 每个开发阶段结束 |
| `.harness/config/registry.yaml` | 开发单元机器可读注册表（端口/主类/分层/依赖/模块） | 新增/下线/变更 |
| `.harness/knowledge/project-overview.md` | 一句话总览 + 业务域 + 技术栈 | 大版本演进时 |
| `.harness/knowledge/architecture.md` | 拓扑、通讯方式、典型链路、特例 | 链路/架构变化 |
| `.harness/knowledge/projects-catalog.md` | 按域分组的开发单元清单 | 随 registry 重新生成 |
| `.harness/standards/team-standard.md` | 编码/命名/接口/数据/消息/安全/Git 规范 | 规范调整 |
| `.harness/standards/ai-workflow.md` | AI 需求处理流程（分析→审阅→实现→存档） | 流程调整 |
| `.harness/standards/git-worktree.md` | 需求分支 + worktree 并行开发约定 | 仓库/流程调整 |
| `.harness/standards/harness-usage.md` | 本文件 | 目录变化 |
| `.harness/scripts/git-worktree.sh` | 一键为需求涉及单元建分支 + worktree | 新增时使用 |
| `.harness/requirements/` | 原始需求文档（只增不改） | 新需求进来 |
| `.harness/analysis/<需求名>/` | 分析：`00-总览与任务拆解.md` + `01..NN` | 每次开发前 |
| `.harness/checkpoints/` | 阶段存档 `YYYYMMDD-<阶段>.md` | 每阶段结束 |

## 常见操作

- **接新需求**：需求文档放 `requirements/20261216-xxx.md`，按阶段触发语走（`ai-workflow.md` §1.5）。
- **改开发单元**：先读 registry 对应条目，到对应目录开发。
- **新增/下线单元**：改 `registry.yaml`，重生成 catalog，更新 project-overview 数量。
- **找链路**：查 `knowledge/architecture.md` 典型链路，或按 Feign/RabbitMQ/网关路由反查。
- **并行需求开发**：多仓库场景用「需求分支 + worktree」（`standards/git-worktree.md`）。

## 约定

- 目录名英文 kebab，内容中文为主。
- registry 的派生描述以源码为准；发现偏差即修正 registry。
- `projects-catalog.md` 由 registry 生成，一般无需手改。
- 不把私有连接、密钥、内网地址写进任何 harness 文档。
USAGEEOF
  }

  if $CHECK; then
    if [ -e "$USAGE_DST" ]; then
      echo "  $(yellow '~') ${C_YELLOW}standards/harness-usage.md${C_RESET} $(dim '（将覆盖更新）')"
    else
      echo "  $(green '+') ${C_GREEN}standards/harness-usage.md${C_RESET} $(dim '（将新增）')"
    fi
    UPDATED=$((UPDATED + 1))
  else
    gen_usage > "$USAGE_DST"
    echo "  $(green '✓') ${C_GREEN}standards/harness-usage.md${C_RESET} $(dim '（已更新）')"
    UPDATED=$((UPDATED + 1))
  fi
else
  echo "  $(dim '○') standards/harness-usage.md $(dim '（默认不更新，用 --update-usage 启用）')"
fi

# ── 3) 入口文件 ──────────────────────────────────────────────

echo
echo "$(cyan '── 入口文件')"
echo

# 检查目标中已有的入口文件（可能是之前用不同智能体生成的）
# 列出目标中所有已知形态的入口文件
known_entry_files() {
  # 返回目标目录下所有已知智能体入口文件（如果存在）
  for agent_name in claude-code codex cursor qoder codebuddy copilot windsurf cline aider continue cody trae amazon-q gemini augment replit generic; do
    local ef; ef="$(get_entry_file "$agent_name")"
    local full="$TARGET/$ef"
    if [ -e "$full" ]; then
      echo "$agent_name:$ef"
    fi
  done
}

detect_existing_agent() {
  # 从目标中已有的入口文件反推之前使用的智能体
  # 优先检测非 AGENTS.md 的入口（因为 AGENTS.md 总是生成）
  local found=""
  local found_ef=""
  while IFS=: read -r an ef; do
    if [ "$ef" != "AGENTS.md" ]; then
      found="$an"; found_ef="$ef"
      break
    fi
  done < <(known_entry_files)
  if [ -n "$found" ]; then
    echo "$found:$found_ef"
  elif [ -f "$TARGET/AGENTS.md" ]; then
    echo "generic:AGENTS.md"
  else
    echo "none:"
  fi
}

EXISTING_INFO="$(detect_existing_agent)"
EXISTING_AGENT="${EXISTING_INFO%%:*}"
EXISTING_EF="${EXISTING_INFO#*:}"

if [ -z "$EXISTING_EF" ] || [ "$EXISTING_AGENT" = "none" ]; then
  echo "  $(dim '○') 未检测到现有入口文件"
fi

if [ "$EXISTING_AGENT" != "$AGENT" ] && [ "$EXISTING_AGENT" != "none" ]; then
  echo "  $(yellow 'ℹ') 当前智能体（${AGENT}）与已有入口（${EXISTING_AGENT}）不同"
  echo "    已有入口：${TARGET}/${EXISTING_EF}"
  echo "    新入口：  ${TARGET}/${ENTRY_FILE}"
fi

gen_entry_content() {
  cat <<'ENTRYEOF'
# <项目名> 统一工作区

本工作区以仓库根目录为工作区，统一承载 **<N> 个开发单元**（多仓库项目：`<prefix>-*` 项目；
单仓库项目：仓库内模块/分包），支持跨单元统筹开发。

## 开始工作前（必读）

1. 先读 `.harness/progress.md` —— 当前状态、进行中任务、下一步。
2. 定位开发单元：读 `.harness/config/registry.yaml`（端口/主类/分层/依赖/是否多模块）。
3. 了解链路：读 `.harness/knowledge/architecture.md`（拓扑/通讯方式/典型链路/版本特例）。
4. 遵循规范：单单元开发 `standards/team-standard.md`；跨单元需求 `standards/ai-workflow.md`；
   涉及 git 分支/并行开发先看 `standards/git-worktree.md`。

## 处理需求

需求按「分析 → 审阅 → 实现 → 测试 → 提交」阶段推进，每阶段由**触发语**开启（`standards/ai-workflow.md` §1.5）：

- **跨单元需求**：需求原文放入 `.harness/requirements/`（命名 `YYYYMMDD-<slug>.md`，**含「分支名称」字段**，依赖其它需求时另加**「依赖分支」**字段）；
  说「**分析**」→ 产出 `.harness/analysis/<需求名>/`（`00-总览与任务拆解.md` + 子任务文件，
  必须含「项目拆解」，复杂需求自动拆分）；**人工审阅**「分析」能否定稿（有问题改需求文件再分析）；
  说「**实现**」→ 先 `setup` 建 worktree（`standards/git-worktree.md` 或 `scripts/git-worktree.sh`），
  再按拆解无依赖并行、有依赖串行实现；需要时（按原「测试流程」）说「**测试**」；
  实现完成说「**提交**」→ `git-worktree.sh submit` 提交本需求涉及的各 worktree 仓库、生成 commit message 并 push 到需求分支；
  结束归档到 `checkpoints/` 并更新 `progress.md`。
- **单单元需求**：直接进入对应开发目录，同样遵守上述阶段顺序。

## 关键约定

- 端口统一分配于一个小段区间（按项目约定，如 8000-8099）；新增/下线开发单元须更新注册表并重生成目录。
- 共享设施（网关、支付等中心化项目）改动需评估调用方。
- 不做超出需求原文的扩展与重构；遗留版本、多模块单元改动前先看特例清单
  （扫描后补充在 `knowledge/architecture.md` 或 <项目特有约定>）。
ENTRYEOF
}

do_update_entry() {
  local ef="$1" label="$2"
  local full="$TARGET/$ef"

  if [ -e "$full" ] && ! $FORCE && ! $UPDATE_ENTRY; then
    echo "  $(dim '○') ${ef} $(dim '（已有，默认不更新。用 --update-entry 或 --force 更新）')"
    SKIPPED=$((SKIPPED + 1))
    return 0
  fi

  if $CHECK; then
    if [ -e "$full" ]; then
      echo "  $(yellow '~') ${C_YELLOW}${ef}${C_RESET} $(dim '（将覆盖更新）')"
    else
      echo "  $(green '+') ${C_GREEN}${ef}${C_RESET} $(dim '（将新增）')"
    fi
    NEW_AGENT_FILES=$((NEW_AGENT_FILES + 1))
    return 0
  fi

  mkdir -p "$(dirname "$full")" 2>/dev/null || true
  gen_entry_content > "$full"
  if [ -e "$full" ]; then
    echo "  $(green '✓') ${C_GREEN}${ef}${C_RESET} ${label}"
    NEW_AGENT_FILES=$((NEW_AGENT_FILES + 1))
  fi
}

if [ "$AGENT" != "$EXISTING_AGENT" ] || $UPDATE_ENTRY || $FORCE; then
  # 生成/更新主入口文件
  do_update_entry "$ENTRY_FILE" "$(dim '（已更新/新增）')"

  # AGENTS.md 兜底
  if [ "$ENTRY_FILE" != "AGENTS.md" ]; then
    do_update_entry "AGENTS.md" "$(dim '（兜底，已更新/新增）')"
  fi
else
  echo "  $(dim '○') ${ENTRY_FILE} $(dim '（智能体未变，默认不更新。用 --update-entry 刷新内容）')"
  echo "  $(dim '○') AGENTS.md $(dim '（兜底，默认不更新）')"
fi

# ── 4) 汇报 ──────────────────────────────────────────────────

echo
echo "$(cyan '── 更新汇总')"
echo
echo "  更新/新增：$(green $UPDATED)  跳过：$(dim $SKIPPED)  冲突（需 --force）：$(yellow $CONFLICTS)"

if [ "$AGENT" != "$EXISTING_AGENT" ] && [ "$EXISTING_AGENT" != "none" ] && ! $CHECK && [ $NEW_AGENT_FILES -gt 0 ]; then
  echo
  echo "  $(yellow 'ℹ') 智能体入口已变（${EXISTING_AGENT} → ${AGENT}），旧入口文件保留："
  echo "     ${TARGET}/${EXISTING_EF}（可手动删除）"
fi

if $CHECK; then
  echo
  echo "  $(dim '（预览模式，未实际写入。去掉 --check 执行更新。）')"
fi

if [ $CONFLICTS -gt 0 ]; then
  echo
  echo "  $(yellow '提示')：有 ${CONFLICTS} 个文件与模板不同但未更新。"
  echo "    用 $(dim '--diff') 查看差异，$(dim '--force') 强制覆盖。"
fi

echo
echo "完成。"