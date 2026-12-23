#!/usr/bin/env bash
# harness-init 初始化脚本
#
# Harness Engineering 落地工具：为新项目快速部署「一套通用 .harness 规范 + AI 入口文件」的 AI 工程化配置。
# 思想：AI 是骏马，工程化的结构与约束是缰绳——让 AI 后续按七阶段流程精确地处理需求，
# 而非每次靠口头约定。
#
# （单 git 仓库或多 git 仓库）。
# 自包含：所有模板文件随 skill 一起分发在 assets/ 下，复制整个 harness-init 目录即可开箱使用，不依赖外部路径。
#
# 做法：以本目录下 assets/ 为「模板源」——
#   - 通用文件（团队标准 standards/、git-worktree.sh、需求/分析 README）直接复制；
#   - 需按项目定制的文件（AI 入口文件 / progress.md / harness-usage / registry.yaml /
#     knowledge 三件套 / checkpoints/YYYYMMDD-harness-init.md）由脚本生成含 <占位符> 的骨架，
#     AI 随后按同目录 SKILL.md 的步骤扫描目标项目、填充定制内容。
#
# 用法：
#   bash harness-init.sh [<目标项目根>] [--single|--multi] [--agent <智能体>] [--list-agents]
#     不带 <目标项目根> 时默认以「当前目录」为目标项目根（以参数指定其它目录亦可）。
#     --single  单 git 仓库（仓库内部按模块/分包组织）
#     --multi   多 git 仓库（每仓库一个开发单元，用于多模块项目/项目集）
#     不带形态参数则自动判断：目标下存在含 .git 的子目录 → multi，否则 single。
#     --agent   指定目标 AI 智能体（用 --list-agents 查看全部 16 种）
#               不带则自动检测当前环境。
#     --list-agents  列出支持的智能体及其入口文件。
# 幂等：重复执行只补齐缺失文件，不覆盖已存在内容。
set -euo pipefail

SELF_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TPL="${SELF_DIR}/../assets"                                   # 模板源（随 skill 自包含）
[ -d "$TPL/standards" ] || { echo "✗ assets/ 缺失：请完整复制 harness-init 目录（含 assets/）"; exit 1; }

# ── 智能体定义（bash 3.2 兼容，用函数代替关联数组）──────
# 每个智能体：入口文件名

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
  # 1) 环境变量特征匹配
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

  # 2) 目标项目已有智能体配置目录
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

  # 4) 兜底
  echo "generic"
}

# ── 参数解析 ────────────────────────────────────────────────
MODE=""; TARGET=""; AGENT=""
for a in "$@"; do
  case "$a" in
    --single)      MODE="single" ;;
    --multi)       MODE="multi"  ;;
    --list-agents) list_agents   ;;
    --agent)
      # 下一个参数是 agent 名，在循环中特殊处理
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

[ -n "$TARGET" ] || { TARGET="$PWD"; echo "· 未指定目录，默认以当前目录为目标：$TARGET"; }
mkdir -p "$TARGET"; TARGET="$(cd "$TARGET" && pwd)"

if [ -z "$MODE" ]; then
  subs="$(find "$TARGET" -mindepth 2 -maxdepth 2 -type d -name .git 2>/dev/null | wc -l | tr -d ' ')"
  MODE="single"; [ "$subs" -ge 1 ] && MODE="multi"
fi

# 智能体检测
if [ -z "$AGENT" ]; then
  AGENT="$(detect_agent)"
  echo "· 自动检测到智能体：${AGENT}"
else
  # 验证智能体名称
  if ! is_valid_agent "$AGENT"; then
    echo "✗ 未知智能体：${AGENT}（用 --list-agents 查看支持的智能体）"
    exit 1
  fi
  echo "· 指定智能体：${AGENT}"
fi

ENTRY_FILE="$(get_entry_file "$AGENT")"

echo "█ harness-init → ${TARGET}（形态：${MODE}，入口：${ENTRY_FILE}）"

H="$TARGET/.harness"
for d in config knowledge standards scripts requirements analysis checkpoints; do
  mkdir -p "$H/$d"
done

# ── 1) 复制通用文件（模板源 assets/，目标已存在则跳过）──────────
cp_common() {
  local src="$TPL/$1" dst="$H/$1"
  if [ -e "$dst" ]; then echo "  · 已有 ${1}（跳过）"; return 0; fi
  [ -e "$src" ] || { echo "  · 模板源缺 ${1}（跳过）"; return 0; }
  cp "$src" "$dst" && echo "  ✓ 复制 $1"
}
for f in standards/team-standard.md standards/ai-workflow.md standards/git-worktree.md \
         scripts/git-worktree.sh requirements/README.md analysis/README.md; do
  cp_common "$f"
done

# ── 1b) 为部署到项目的脚本生成 Windows 启动器（.bat / .ps1）─────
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
where wsl  >nul 2>&1 && (wsl bash "%SCRIPT_DIR%%SCRIPT_NAME%.sh" %* & exit /b %ERRORLEVEL%)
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
if (Get-Command bash -ea 0) { & bash "$d/$n.sh" @args; exit $LASTEXITCODE }
if (Get-Command wsl  -ea 0) { & wsl bash "$d/$n.sh" @args; exit $LASTEXITCODE }
Write-Error "[harness] 未找到 bash。请安装 Git for Windows 或启用 WSL。"; exit 1
PS1EOF
    echo "  ✓ 生成 PowerShell 启动器 ${base}.ps1"
  else
    echo "  · 已有 ${base}.ps1（跳过）"
  fi
}

gen_windows_launcher "$H/scripts" "git-worktree"

# ── 2) 生成需定制骨架（目标已存在则跳过）────────────────────────────
gen_if_absent() { # gen_if_absent <相对路径> [目标绝对路径，缺省 .harness/ 内]
  local name="$1" dst="${2:-$H/$1}"
  if [ -e "$dst" ]; then echo "  · 已有 ${name}（跳过）"; cat >/dev/null; return 0; fi
  mkdir -p "$(dirname "$dst")"
  cat > "$dst"
  echo "  ✓ 生成骨架 $name"
}

# 入口文件内容生成函数（主入口 + AGENTS.md 兜底共用）
gen_entry_content() {
  cat <<'EOF'
# <项目名> 统一工作区

本工作区以仓库根目录为工作区，统一承载 **<N> 个开发单元**（多仓库项目：各独立 git 仓库；
单仓库项目：仓库内模块/分包），支持跨单元统筹开发。

## 项目快照（AI 初始化填充）

| 单元 | 项目类型 | 语言/框架 | 构建系统 |
|------|---------|----------|---------|
| `<单元目录名>` | `<backend/frontend>` | `<TypeScript 5.x + React 18>` | `<Vite>` |

> 完整信息见 `.harness/config/registry.yaml`。

**常用命令**（AI 按检测到的构建系统填入）：
- 构建：`<npm run build / mvn compile / go build / ...>`
- 测试：`<npm test / mvn test / go test ./... / ...>`
- 启动：`<npm run dev / mvn spring-boot:run / go run . / ...>`
- 代码检查：`<npm run lint / mvn checkstyle:check / golangci-lint run / ...>`

## 开始工作前（必读）

1. 先读 `.harness/progress.md` —— 当前状态、进行中任务、下一步。
2. 定位开发单元：读 `.harness/config/registry.yaml`（项目类型/语言/框架/入口/依赖）。
3. 了解架构：读 `.harness/knowledge/architecture.md`（拓扑/通讯方式/典型链路/版本特例）。
4. 遵循规范：先读 `standards/team-standard.md` §0 了解项目技术栈与规范基线；
   单单元开发遵循 §1-§11；跨单元需求按 `standards/ai-workflow.md` 推进；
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

- 新增/下线开发单元须更新 `registry.yaml` 并重生成 catalog。
- 共享设施（网关、中心化服务、公共模块等）改动需评估影响面。
- 不做超出需求原文的扩展与重构；遗留版本、非标准结构单元改动前先看特例清单
  （`team-standard.md` §9 和 `knowledge/architecture.md` 版本特例）。
EOF
}

# 1) 生成主入口文件
gen_if_absent "$ENTRY_FILE" "$TARGET/$ENTRY_FILE" < <(gen_entry_content)

# 2) 如果主入口不是 AGENTS.md，也生成 AGENTS.md 作为跨平台兜底
if [ "$ENTRY_FILE" != "AGENTS.md" ]; then
  gen_if_absent "AGENTS.md" "$TARGET/AGENTS.md" < <(gen_entry_content)
fi

gen_if_absent progress.md <<'EOF'
# 当前进度（活文档）

> **用法**：每次进入工作区先读本文件。日常用 `[ ]` / `[x]` 勾选标记进度；
> 每个开发阶段结束时，清除已完成项、将摘要写入 `checkpoints/`、更新「最新存档」。

## 当前状态

统一 Harness 已落地（根级 `.harness/`）。已扫描登记 **<N> 个**开发单元
（`config/registry.yaml`），等待首次需求接入。← 由 AI 扫描填充 N 与说明。

## 最新存档

- `checkpoints/<today>-harness-init.md`（<today>，Harness 初始化）

## 进行中任务

> 格式：`YYYYMMDD-<slug>` → 当前阶段（分析/实现/审阅/测试），分支名。

- [ ] 无。（需求接入后按 `requirements/YYYYMMDD-<slug>.md` 登记）

## 待办

> **日常**：`- [ ]` 待办 / `- [x]` 已完成，随时勾选。
> **🟢 自动清理**：每个开发阶段（分析/实现/审阅/测试/提交）结束时，AI 自动：
>   1. 收集**当前需求**小节下所有 `[x]` 项
>   2. 写入 `checkpoints/YYYYMMDD-<slug>-<阶段>.md`
>   3. 清除 `[x]` 项，更新「最新存档」
> **🔵 手动清理**：对 AI 说 **"归档已完成的待办"**，AI 收集**所有需求**的 `[x]` 项，
>   按需求分组写入 checkpoint 后清除。适用于上线收尾、定期整理等非阶段结束场景。
> 待办项按需求分组，以 `YYYYMMDD-<slug>` 标识来源需求，便于多需求并行时区分。

### 初始化收尾
- [ ] AI 按 SKILL.md 补扫 `config/registry.yaml` 与 `knowledge/`，核对数量/项目类型/形态。
- [ ] <项目特有待办>

### YYYYMMDD-<slug>（示例需求名称）
- [ ] [待办示例] 按 `standards/ai-workflow.md` §1.5 推进：分析 → 审阅 → 实现 → （测试）→ 提交。
- [x] [已完成示例] 阶段结束后清除此项，摘要写入 `checkpoints/`。

## 下一步

- 跨单元需求接入：需求文档放 `requirements/YYYYMMDD-<slug>.md`（含「分支名称」），按阶段触发语推进
  （`standards/ai-workflow.md` §1.5）：分析 → 审阅 → 实现 → （测试）→ 提交。
- 单单元需求：进入对应目录开发，遵循 `standards/team-standard.md`。

## 目录索引

- 入口：根级 AI 入口文件（依智能体自动生成）
- 规范：`.harness/standards/`（team-standard / ai-workflow / git-worktree / harness-usage）
- 辅助脚本：`.harness/scripts/`（如 `git-worktree.sh`）
- 知识：`.harness/knowledge/`（project-overview / architecture / projects-catalog）
- 开发单元注册表：`.harness/config/registry.yaml`
- 原始需求：`.harness/requirements/`（人放入，只增不改）
- 分析：`.harness/analysis/<需求名>/`（AI 产出）
- 存档：`.harness/checkpoints/`
EOF

gen_if_absent standards/harness-usage.md <<'EOF'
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
- **找链路**：查 `knowledge/architecture.md` 典型链路，或按服务间调用/消息/路由反查。
- **并行需求开发**：多仓库场景用「需求分支 + worktree」（`standards/git-worktree.md`）。

## 约定

- 目录名英文 kebab，内容中文为主。
- registry 的派生描述以源码为准；发现偏差即修正 registry。
- `projects-catalog.md` 由 registry 生成，一般无需手改。
- 不把私有连接、密钥、内网地址写进任何 harness 文档。
EOF

gen_if_absent config/registry.yaml <<'EOF'
# <项目名> 开发单元注册表（projects registry）
# 用途：机器可读的开发单元清单（多仓库项目 = 每个 git 仓库一个条目；单仓库项目 = 仓库内模块/启动单元）。
# AI 初始化时自动检测项目类型，按类型填写对应字段，不适用字段标记 N/A 或删除该行。
# ── 多仓库：每仓库一个条目，name=目录名；不同仓库类型可不同（如同时含后端+前端项目）。
# ── 单仓库：按仓库内模块/启动单元粒度登记。

registry:
  name: <项目名>
  description: <一句话>
  basePath: <工作区绝对路径>
  totalUnits: <N>

  units:
    - name: <单元目录名>
      displayName: <开发单元显示名>
      description: <一句话职责>
      projectType: <backend | frontend | fullstack | mobile | library | cli>
      language: <语言及版本，如 TypeScript 5.x / Java 17 / Python 3.12 / Go 1.22>
      framework: <框架及版本，如 React 18 / Spring Boot 3.2 / Gin v1.9>
      buildSystem: <构建工具，如 Vite / Maven / Gradle / npm / go mod>
      # ── 以下字段按 projectType 选填，不适用标记 N/A ──
      # 后端 / 全栈后端部分：
      port: <服务端口 | N/A>
      entryPoint: <入口文件/启动入口路径 | N/A>
      namespace: <包根/命名空间/模块根 | N/A>
      database: <MySQL 8.x | PostgreSQL 15 | MongoDB 7 | N/A>
      orm: <Prisma | MyBatis | JPA | SQLAlchemy | GORM | N/A>
      cache: <Redis | Memcached | N/A>
      mq: <RabbitMQ | Kafka | RocketMQ | N/A>
      # 前端：
      # port 改用 devServer，如 devServer: { port: 3000 }
      # entryPoint: <src/main.tsx | src/App.vue | N/A>
      # buildOutputDir: <dist/ | build/ | .next/ | N/A>
      # uiLibrary: <Ant Design | Element Plus | Material UI | N/A>
      # 通用：
      testFramework: <Jest | JUnit 5 | pytest | Go testing | N/A>
      businessDomain: <业务域>
      keyDependencies: [<关键依赖>]
EOF

gen_if_absent knowledge/projects-catalog.md <<'EOF'
# 开发单元目录（projects catalog）

> 由 `config/registry.yaml` 生成，一般无需手改；AI 初始化时按域分组列出全部单元。
> 多仓库项目按业务域分组；单仓库项目按模块/包分组。

<AI 扫描后填充：表格 | 业务域 | 单元 | 项目类型 | 语言/框架 | 说明 |>
EOF

gen_if_absent knowledge/architecture.md <<'EOF'
# 架构（architecture）

<AI 扫描后填充以下小节，保持与现状一致；删除不适用的>

## 拓扑
- 入口/网关：……
- 主要中间件/基础设施：……

## 通讯方式
- 同步调用（服务间/模块间 API 通讯）：……
- 异步消息（如有，含消息中间件及 topic/队列典型命名）：……
- 事件驱动（如有）：……

## 典型链路
1. <用户动作 → 单元A → 调用/消息 → 单元B → …>（标注同步/异步）

## 版本特例 / 遗留
- 遗留版本单元、非标准结构单元、共享设施（改动需评估影响面）清单。
EOF

gen_if_absent knowledge/project-overview.md <<'EOF'
# <项目名> 总览（project overview）

## 一句话
`<工作区>` 承载 <N> 个开发单元（多仓库：各独立 git 仓库；单仓库：仓库内模块），覆盖 <业务域>。

## 业务域与负责单元
<AI 扫描后填充：| 业务域 | 说明 | 负责单元 | 项目类型 |>

## 技术栈总览
<AI 扫描后填充：各单元的语言/构建/框架/数据库/中间件/基础设施>

## 开发环境（如有）
<AI 扫描后填充：各单元的开发服务器地址/端口、构建命令>

## 跨单元需求开发流程
按 `standards/ai-workflow.md` §1.5 阶段触发语：分析 → 审阅 → 实现 →（测试）→ 提交。
EOF

CHECKPOINT_DATE=$(date +%Y%m%d)
gen_if_absent "checkpoints/${CHECKPOINT_DATE}-harness-init.md" <<EOF
# Checkpoint ${CHECKPOINT_DATE} — Harness 初始化

- **时间**：<today>
- **状态**：已完成
- **内容**：为 <项目名> 落地根级 \`.harness/\`（形态：<single|multi>，智能体：<agent>），脚手架由 harness-init skill 生成。

## 做了什么
1. 以 skill 自带的 \`assets/\` 为模板源复制通用规范/脚本，生成待定制骨架。
2. 检测当前智能体并生成对应入口文件 + AGENTS.md 兜底。
3. 扫描并登记开发单元（见 \`config/registry.yaml\`，共 <N> 个）。
4. 生成 \`knowledge/\` 三件套。

## 关键事实（后续 AI 依赖）
- 共享设施：<如有，需评估调用方>
- 遗留 / 特例：<如有>

## 遗留 / 后续
- 首次需求接入时验证一整套（分析→审阅→实现→测试→提交）。
EOF

echo
echo "完成。骨架已生成于：${H}"
echo "  智能体：${AGENT}  →  入口文件：${ENTRY_FILE}"
if [ "$ENTRY_FILE" != "AGENTS.md" ]; then
  echo "  + 通用兜底：AGENTS.md"
fi
echo "下一步：由 AI 按本目录 SKILL.md 的步骤扫描项目、填充 registry.yaml 与 knowledge/，并据实更新入口文件/progress.md 的 <占位>。"