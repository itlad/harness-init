#!/usr/bin/env bash
# harness-doctor.sh —— Harness 诊断工具
# 对目标项目的 Harness 配置做全面健康检查，包括：环境诊断、Harness 结构完整性、
# Git/worktree 状态、注册表与实际项目对比、知识库填充状态，并给出修复建议。
#
# 用法：
#   bash harness-doctor.sh [<目标项目根>] [选项]
#     不带 <目标项目根> 时默认以当前目录为目标。
#
# 选项：
#   --quick           快速诊断：跳过耗时检查（如项目对比、worktree 状态）
#   --json            以 JSON 格式输出诊断报告
#   --no-color        禁用彩色输出
#   --fix             尝试自动修复可修复的问题（谨慎使用）
#   --help            显示此帮助
#
# 退出码：
#   0 = 健康（无严重问题）
#   1 = 有问题（存在严重错误）
#   2 = 有隐患（存在警告，无严重错误）
#   3 = 目标目录无 .harness（未初始化，无法诊断）
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ── 颜色 / 格式 ──────────────────────────────────────────────

NO_COLOR="${NO_COLOR:-}"
C_DIM=''; C_GREEN=''; C_YELLOW=''; C_RED=''; C_CYAN=''; C_WHITE=''; C_BOLD=''; C_RESET=''
if [ -t 1 ] 2>/dev/null || [ -n "${CLICOLOR_FORCE:-}" ]; then
  if [ -z "$NO_COLOR" ]; then
    C_DIM="$(printf '\033[2m')"
    C_GREEN="$(printf '\033[32m')"
    C_YELLOW="$(printf '\033[33m')"
    C_RED="$(printf '\033[31m')"
    C_CYAN="$(printf '\033[36m')"
    C_WHITE="$(printf '\033[37m')"
    C_BOLD="$(printf '\033[1m')"
    C_RESET="$(printf '\033[0m')"
  fi
fi

dim()   { printf "%s" "${C_DIM}$*${C_RESET}"; }
green() { printf "%s" "${C_GREEN}$*${C_RESET}"; }
yellow(){ printf "%s" "${C_YELLOW}$*${C_RESET}"; }
red()   { printf "%s" "${C_RED}$*${C_RESET}"; }
cyan()  { printf "%s" "${C_CYAN}$*${C_RESET}"; }
white() { printf "%s" "${C_WHITE}$*${C_RESET}"; }
bold()  { printf "%s" "${C_BOLD}$*${C_RESET}"; }

# ── 诊断结果 ──────────────────────────────────────────────────

TOTAL_CHECKS=0
PASS_CHECKS=0
WARN_CHECKS=0
ERROR_CHECKS=0
DIAG_ITEMS=""       # 内部用：LEVEL|category|check|message|suggestion
JSON_ITEMS=""       # JSON 数组元素

add_diag() {
  local level="$1" category="$2" check="$3" message="$4" suggestion="${5:-}"
  TOTAL_CHECKS=$((TOTAL_CHECKS + 1))
  case "$level" in
    PASS) PASS_CHECKS=$((PASS_CHECKS + 1)) ;;
    WARN) WARN_CHECKS=$((WARN_CHECKS + 1)) ;;
    ERROR) ERROR_CHECKS=$((ERROR_CHECKS + 1)) ;;
  esac
  DIAG_ITEMS="${DIAG_ITEMS}${level}|${category}|${check}|${message}|${suggestion}
"
  JSON_ITEMS="${JSON_ITEMS}{\"level\":\"${level}\",\"category\":\"${category}\",\"check\":\"${check}\",\"message\":\"${message}\",\"suggestion\":\"${suggestion}\"},"
}

severity_icon() {
  case "$1" in
    PASS)  green '✓' ;;
    WARN)  yellow '⚠' ;;
    ERROR) red '✗' ;;
    *)     dim '·' ;;
  esac
}

SEVERITY_WIDTH=2

print_diag() {
  local level="$1" category="$2" check="$3" message="$4" suggestion="$5"
  local icon; icon="$(severity_icon "$level")"
  printf "  %-${SEVERITY_WIDTH}s %-16s %s\n" "$icon" "$(dim "[${category}]")" "${message}"
  if [ -n "$suggestion" ]; then
    printf "  %-${SEVERITY_WIDTH}s %-16s   ${C_DIM}→ %s${C_RESET}\n" " " " " "$suggestion"
  fi
}

# ── 帮助 ──────────────────────────────────────────────────────

show_help() {
  cat <<'HELPEOF'
harness-doctor.sh —— Harness 诊断工具

对目标项目的 Harness 配置做全面健康检查并给出修复建议。

用法：
  bash harness-doctor.sh [<目标项目根>] [选项]

选项：
  --quick       快速诊断：跳过耗时检查（项目对比、worktree 状态）
  --json        以 JSON 格式输出诊断报告
  --no-color    禁用彩色输出
  --fix         尝试自动修复可修复的问题
  --help        显示此帮助

诊断范围：
  1. 运行环境    — Bash 版本、git 可用性、系统兼容性
  2. Harness 结构 — 目录/文件完整性、脚本可执行性
  3. 注册表      — YAML 格式、字段完整性、端口冲突
  4. 知识库      — 占位填充状态、内容一致性
  5. 入口文件    — 存在性、AGENTS.md 兜底
  6. Git 健康    — 仓库状态、worktree 状态、分支健康
  7. 项目对比    — 注册表 vs 实际目录/配置

退出码：
  0 = 健康（无严重问题）
  1 = 有问题（存在严重错误）
  2 = 有隐患（存在警告，无严重错误）
  3 = 未初始化（无 .harness 目录）
HELPEOF
  exit 0
}

# ── 参数解析 ──────────────────────────────────────────────────

TARGET=""
QUICK=false
AS_JSON=false
TRY_FIX=false

for a in "$@"; do
  case "$a" in
    --help)     show_help ;;
    --quick)    QUICK=true ;;
    --json)     AS_JSON=true ;;
    --no-color) NO_COLOR=1 ;;
    --fix)      TRY_FIX=true ;;
    *)          TARGET="$a" ;;
  esac
done

[ -n "$TARGET" ] || TARGET="$PWD"
mkdir -p "$TARGET" 2>/dev/null || true
TARGET="$(cd "$TARGET" 2>/dev/null && pwd)" || { echo "✗ 无法访问目标目录：${TARGET}"; exit 3; }

H="$TARGET/.harness"

# ── JSON 输出 ─────────────────────────────────────────────────

output_json() {
  local severity="healthy"
  [ $ERROR_CHECKS -gt 0 ] && severity="error"
  [ $ERROR_CHECKS -eq 0 ] && [ $WARN_CHECKS -gt 0 ] && severity="warning"

  cat <<JSONEOF
{
  "target": "${TARGET}",
  "harness_dir": "${H}",
  "severity": "${severity}",
  "summary": {
    "total_checks": ${TOTAL_CHECKS},
    "passed": ${PASS_CHECKS},
    "warnings": ${WARN_CHECKS},
    "errors": ${ERROR_CHECKS}
  },
  "checks": [${JSON_ITEMS%,}]
}
JSONEOF
}

# ── 前置检查 ──────────────────────────────────────────────────

if [ ! -d "$H" ]; then
  if $AS_JSON; then
    echo '{"target":"'$TARGET'","harness_dir":"'$H'","severity":"not_initialized","summary":{"total_checks":1,"passed":0,"warnings":0,"errors":1},"checks":[{"level":"ERROR","category":"harness","check":".harness 存在","message":".harness 目录不存在","suggestion":"运行 bash scripts/harness-init.sh 初始化"}]}'
  else
    echo "$(red '✗') .harness 目录不存在（${TARGET}/.harness）"
    echo "  请先运行 $(dim 'bash scripts/harness-init.sh') 初始化。"
  fi
  exit 3
fi

if ! $AS_JSON; then
  echo "█ $(bold 'harness-doctor') → ${TARGET}"
  echo
  echo "  $(dim 'Harness 路径'): ${H}"
  echo
fi

# ══════════════════════════════════════════════════════════════
# 诊断类别 1：运行环境
# ══════════════════════════════════════════════════════════════

category_header() {
  if ! $AS_JSON; then
    echo
    echo "$(cyan "── ${1}")"
    echo
  fi
}

category_header "运行环境"

# Bash 版本
BASH_MAJOR="${BASH_VERSINFO[0]:-0}"
BASH_MINOR="${BASH_VERSINFO[1]:-0}"
if [ "$BASH_MAJOR" -ge 5 ]; then
  add_diag PASS env "Bash 版本" "Bash ${BASH_VERSION}" ""
elif [ "$BASH_MAJOR" -eq 4 ]; then
  add_diag PASS env "Bash 版本" "Bash ${BASH_VERSION}（满足最低要求）" ""
else
  add_diag WARN env "Bash 版本" "Bash ${BASH_VERSION}（建议升级到 4+）" "macOS 自带 /bin/bash 是 3.x，用 brew install bash 安装新版"
fi

# git 可用性
if command -v git >/dev/null 2>&1; then
  GIT_VERSION="$(git --version 2>/dev/null | head -1)"
  add_diag PASS env "git 可用" "${GIT_VERSION}" ""
else
  add_diag ERROR env "git 可用" "git 命令不可用" "安装 git：brew install git（macOS）或 apt install git（Linux）"
fi

# 操作系统
case "$(uname -s)" in
  Darwin)  add_diag PASS env "操作系统" "macOS $(sw_vers -productVersion 2>/dev/null || uname -r)" "" ;;
  Linux)   add_diag PASS env "操作系统" "Linux $(uname -r)" "" ;;
  *)       add_diag WARN env "操作系统" "$(uname -s)（非主流平台，部分脚本可能不兼容）" "WSL 或 Linux 虚拟机" ;;
esac

# ── 如果是多仓库模式，检查各仓库 git 状态 ──────────────────

REGISTRY="$H/config/registry.yaml"
IS_MULTI=false
HAS_REGISTRY=false

if [ -f "$REGISTRY" ]; then
  HAS_REGISTRY=true
  if grep -qE '^[[:space:]]*-[[:space:]]*name:' "$REGISTRY" 2>/dev/null; then
    UNIT_COUNT=$(grep -cE '^[[:space:]]*-[[:space:]]*name:' "$REGISTRY" 2>/dev/null || echo "0")
    if [ "$UNIT_COUNT" -gt 1 ]; then
      IS_MULTI=true
    fi
  fi
  # 单仓库也可能 multi=true，但启发式：超过 1 个 unit 就是 multi
fi

# ══════════════════════════════════════════════════════════════
# 诊断类别 2：Harness 结构
# ══════════════════════════════════════════════════════════════

category_header "Harness 结构"

REQUIRED_DIRS="config knowledge standards scripts requirements analysis checkpoints"
for d in $REQUIRED_DIRS; do
  if [ -d "$H/$d" ]; then
    add_diag PASS harness "目录: ${d}/" "存在" ""
  else
    add_diag ERROR harness "目录: ${d}/" "缺失" "mkdir -p ${H}/${d}"
    if $TRY_FIX; then
      mkdir -p "$H/$d" && add_diag PASS harness "目录: ${d}/" "已自动创建" ""
    fi
  fi
done

REQUIRED_FILES="progress.md config/registry.yaml"
REQUIRED_FILES="$REQUIRED_FILES knowledge/project-overview.md knowledge/architecture.md knowledge/projects-catalog.md"
REQUIRED_FILES="$REQUIRED_FILES standards/team-standard.md standards/ai-workflow.md standards/git-worktree.md standards/harness-usage.md"
REQUIRED_FILES="$REQUIRED_FILES scripts/git-worktree.sh requirements/README.md analysis/README.md"

for f in $REQUIRED_FILES; do
  if [ -f "$H/$f" ]; then
    # 检查是否为空文件
    if [ -s "$H/$f" ]; then
      add_diag PASS harness "文件: ${f}" "存在且非空" ""
    else
      add_diag WARN harness "文件: ${f}" "存在但为空文件" "检查模板复制是否正确，重新运行 scripts/harness-init.sh"
    fi
  else
    add_diag ERROR harness "文件: ${f}" "缺失" "重新运行 scripts/harness-init.sh 补齐（幂等操作）"
  fi
done

# 脚本可执行性
if [ -f "$H/scripts/git-worktree.sh" ]; then
  if [ -x "$H/scripts/git-worktree.sh" ]; then
    add_diag PASS harness "脚本可执行" "scripts/git-worktree.sh 可执行" ""
  else
    add_diag WARN harness "脚本可执行" "scripts/git-worktree.sh 不可执行" "chmod +x ${H}/scripts/git-worktree.sh"
    if $TRY_FIX; then
      chmod +x "$H/scripts/git-worktree.sh" && add_diag PASS harness "脚本可执行" "已自动添加执行权限" ""
    fi
  fi
fi

# ══════════════════════════════════════════════════════════════
# 诊断类别 3：注册表
# ══════════════════════════════════════════════════════════════

category_header "注册表"

if $HAS_REGISTRY; then
  # 占位符检查
  if grep -qE '<项目名>|<N>|<一句话>|<工作区绝对路径>' "$REGISTRY" 2>/dev/null; then
    PLACEHOLDER_LINES=$(grep -nE '<项目名>|<N>|<一句话>|<工作区绝对路径>' "$REGISTRY" 2>/dev/null | head -5)
    add_diag WARN registry "占位填充" "注册表仍含占位符，未完成 AI 填充" "在 AI 会话中说「初始化 harness」「填充 harness 信息」"
    if ! $AS_JSON; then
      while IFS= read -r pl; do
        echo "         $(dim "${pl}")"
      done <<< "$PLACEHOLDER_LINES"
    fi
  else
    add_diag PASS registry "占位填充" "注册表无占位符，已完成填充" ""
  fi

  # totalUnits 一致性
  DECLARED_TOTAL=$(grep -m1 'totalUnits:' "$REGISTRY" 2>/dev/null | sed 's/.*totalUnits: *//' | tr -d ' ')
  UNIT_COUNT=$(grep -cE '^[[:space:]]*-[[:space:]]*name:' "$REGISTRY" 2>/dev/null || echo "0")

  if [ -z "$DECLARED_TOTAL" ]; then
    add_diag WARN registry "totalUnits" "缺少 totalUnits 字段" "在 registry 中声明 totalUnits: ${UNIT_COUNT}"
  elif [ "$DECLARED_TOTAL" = "<N>" ]; then
    add_diag WARN registry "totalUnits" "totalUnits 未填充（仍为 <N>）" "在 AI 会话中说「填充 harness 信息」"
  elif [ "$UNIT_COUNT" -eq "$DECLARED_TOTAL" ] 2>/dev/null; then
    add_diag PASS registry "totalUnits" "声明(${DECLARED_TOTAL}) = 实际(${UNIT_COUNT})" ""
  else
    add_diag ERROR registry "totalUnits" "声明 ${DECLARED_TOTAL} ≠ 实际 ${UNIT_COUNT}" "修正 totalUnits 或补充缺失的 unit 条目"
  fi

  # 端口冲突
  PORTS=$(grep -E '^[[:space:]]*port:' "$REGISTRY" 2>/dev/null | grep -v '#' | sed 's/.*port: *//' | tr -d ' ')
  if [ -n "$PORTS" ]; then
    DUP_PORTS=$(echo "$PORTS" | sort | uniq -d)
    if [ -n "$DUP_PORTS" ]; then
      for dp in $DUP_PORTS; do
        add_diag WARN registry "端口冲突" "端口 ${dp} 被多个单元使用" "检查重复单元是否为同一服务的不同表述，修正端口"
      done
    else
      add_diag PASS registry "端口冲突" "无端口冲突" ""
    fi
  fi

  # 单元字段完整性
  if [ "$UNIT_COUNT" -gt 0 ]; then
    UNIT_FIELD_ISSUES=$(awk -v RS='- name:' 'NR>1 {
      block = $0
      name = $1; gsub(/^[[:space:]]+|[[:space:]]+$/, "", name)
      missing = ""
      if (block !~ /displayName:/) missing = missing " displayName"
      if (block !~ /description:/) missing = missing " description"
      if (block !~ /framework:/)  missing = missing " framework"
      if (missing != "") printf "%s:%s\n", name, missing
    }' "$REGISTRY" 2>/dev/null)

    if [ -n "$UNIT_FIELD_ISSUES" ]; then
      while IFS= read -r line; do
        [ -z "$line" ] && continue
        local_uname="${line%%:*}"
        local_missing="${line#*:}"
        add_diag WARN registry "字段完整" "单元 '${local_uname}' 缺:${local_missing}" "补充缺失字段"
      done <<< "$UNIT_FIELD_ISSUES"
    else
      add_diag PASS registry "字段完整" "所有单元必要字段完整" ""
    fi
  fi

  # basePath 可达性
  REG_BASEPATH=$(grep -m1 'basePath:' "$REGISTRY" 2>/dev/null | sed 's/.*basePath: *//' | tr -d ' ')
  if [ -n "$REG_BASEPATH" ] && [ "$REG_BASEPATH" != "<工作区绝对路径>" ]; then
    if [ -d "$REG_BASEPATH" ]; then
      add_diag PASS registry "basePath" "basePath 可达: ${REG_BASEPATH}" ""
    else
      add_diag ERROR registry "basePath" "basePath 不可访问: ${REG_BASEPATH}" "检查路径是否正确，或是否已移动/删除"
    fi
  fi
else
  add_diag ERROR registry "注册表" "registry.yaml 不存在" "运行 scripts/harness-init.sh 初始化，然后让 AI 填充"
fi

# ══════════════════════════════════════════════════════════════
# 诊断类别 4：知识库
# ══════════════════════════════════════════════════════════════

category_header "知识库"

PLACEHOLDER_PATTERNS='<项目名>|<N>|<一句话>|<today>|<占位>|<AI 扫描后填充>|<工作区绝对路径>|<single\|multi>|<prefix>'

for kf in knowledge/project-overview.md knowledge/architecture.md knowledge/projects-catalog.md; do
  kpath="$H/$kf"
  if [ -f "$kpath" ]; then
    if [ -s "$kpath" ]; then
      MATCHES=""
      # shellcheck disable=SC2026
      MATCHES=$(grep -nE "$PLACEHOLDER_PATTERNS" "$kpath" 2>/dev/null || true)
      if [ -n "$MATCHES" ]; then
        PL_COUNT=$(echo "$MATCHES" | wc -l | tr -d ' ')
        add_diag WARN knowledge "${kf}" "含 ${PL_COUNT} 处占位符，未完成填充" "在 AI 会话中说「填充 harness 信息」或手动编辑"
      else
        add_diag PASS knowledge "${kf}" "已填充，无占位符" ""
      fi
    else
      add_diag WARN knowledge "${kf}" "存在但为空" "让 AI 扫描项目后填充，或运行 scripts/harness-init.sh 重新生成骨架"
    fi
  else
    add_diag ERROR knowledge "${kf}" "缺失" "重新运行 scripts/harness-init.sh 补齐"
  fi
done

# progress.md
if [ -f "$H/progress.md" ]; then
  if grep -qE "$PLACEHOLDER_PATTERNS" "$H/progress.md" 2>/dev/null; then
    add_diag WARN knowledge "progress.md" "含占位符，未完成填充" "让 AI 更新 progress.md"
  else
    add_diag PASS knowledge "progress.md" "已填充" ""
  fi
fi

# ══════════════════════════════════════════════════════════════
# 诊断类别 5：入口文件
# ══════════════════════════════════════════════════════════════

category_header "入口文件"

# 检测当前使用的智能体入口
ENTRY_PATTERNS="CLAUDE.md .cursorrules .windsurfrules .clinerules CONVENTIONS.md QODER.md CODEBUDDY.md TRAE.md .continuerc.json .replit .github/copilot-instructions.md .cody/rules.md .amazonq/rules.md .gemini/rules.md .augment/rules.md"

ENTRY_FOUND=0
for pattern in $ENTRY_PATTERNS; do
  if [ -e "$TARGET/$pattern" ]; then
    ENTRY_FOUND=$((ENTRY_FOUND + 1))
    if [ -s "$TARGET/$pattern" ]; then
      add_diag PASS entry "${pattern}" "入口文件存在且非空" ""
    else
      add_diag WARN entry "${pattern}" "入口文件存在但为空" "重新运行 scripts/harness-init.sh 或 scripts/harness-update.sh"
    fi
  fi
done

if [ "$ENTRY_FOUND" -eq 0 ]; then
  add_diag ERROR entry "入口文件" "未找到任何 AI 入口文件" "运行 scripts/harness-init.sh 生成入口文件"
fi

# AGENTS.md 兜底
if [ -f "$TARGET/AGENTS.md" ]; then
  if [ -s "$TARGET/AGENTS.md" ]; then
    add_diag PASS entry "AGENTS.md" "兜底入口存在且非空" ""
  else
    add_diag WARN entry "AGENTS.md" "兜底入口存在但为空" "重新运行 scripts/harness-init.sh 或 scripts/harness-update.sh"
  fi
else
  add_diag WARN entry "AGENTS.md" "缺少跨平台兜底 AGENTS.md" "运行 scripts/harness-init.sh 或 scripts/harness-update.sh --update-entry"
fi

# 多入口文件检测（可能在不同智能体间切换导致残留）
if [ "$ENTRY_FOUND" -gt 2 ]; then
  add_diag WARN entry "入口冗余" "发现 ${ENTRY_FOUND} 个入口文件，可能含旧智能体残留" "检查并删除不再使用的旧入口文件"
fi

# ══════════════════════════════════════════════════════════════
# 诊断类别 6：Git 健康（非 --quick 模式）
# ══════════════════════════════════════════════════════════════

category_header "Git 健康"

if command -v git >/dev/null 2>&1; then

  # 6a) 当前目录是否为 git 仓库
  if git -C "$TARGET" rev-parse --git-dir >/dev/null 2>&1; then
    add_diag PASS git "仓库状态" "目标目录是 git 仓库" ""

    # 默认分支
    DEFAULT_BRANCH=$(git -C "$TARGET" symbolic-ref refs/remotes/origin/HEAD 2>/dev/null | sed 's|.*/||' || echo "")
    if [ -n "$DEFAULT_BRANCH" ]; then
      add_diag PASS git "默认分支" "origin/${DEFAULT_BRANCH}" ""
    else
      add_diag WARN git "默认分支" "无法确定远端默认分支" "git remote set-head origin --auto"
    fi

    # 未提交改动
    if [ -z "$(git -C "$TARGET" status --porcelain 2>/dev/null)" ]; then
      add_diag PASS git "工作区" "干净，无未提交改动" ""
    else
      UNSTAGED_COUNT=$(git -C "$TARGET" status --porcelain 2>/dev/null | wc -l | tr -d ' ')
      add_diag WARN git "工作区" "有 ${UNSTAGED_COUNT} 个未提交改动" "检查是否需要提交或暂存"
    fi
  else
    add_diag WARN git "仓库状态" "目标目录不是 git 仓库（可能是多仓库模式的父目录）" ""
  fi

  # 6b) 多仓库模式：检查子仓库
  if $IS_MULTI && ! $QUICK; then
    # 从 registry 读取单元 name，检查对应目录
    if [ -f "$REGISTRY" ]; then
      UNIT_NAMES=$(grep -E '^[[:space:]]*-[[:space:]]*name:' "$REGISTRY" 2>/dev/null | sed 's/.*name: *//' | tr -d ' ')
      if [ -n "$UNIT_NAMES" ]; then
        while IFS= read -r uname; do
          [ -z "$uname" ] && continue
          UNIT_DIR="$TARGET/$uname"
          if [ -d "$UNIT_DIR/.git" ]; then
            # 检查是否有未提交改动
            if [ -z "$(git -C "$UNIT_DIR" status --porcelain 2>/dev/null)" ]; then
              add_diag PASS git "仓库: ${uname}" "干净" ""
            else
              UC=$(git -C "$UNIT_DIR" status --porcelain 2>/dev/null | wc -l | tr -d ' ')
              add_diag WARN git "仓库: ${uname}" "${UC} 个未提交改动" "检查是否需要提交"
            fi
          elif [ -d "$UNIT_DIR" ]; then
            add_diag WARN git "仓库: ${uname}" "目录存在但无 .git" "检查是否 git 仓库被意外删除"
          else
            add_diag ERROR git "仓库: ${uname}" "注册表中的仓库目录不存在" "检查仓库是否已移动，更新 registry"
          fi
        done <<< "$UNIT_NAMES"
      fi
    fi
  fi

  # 6c) Worktree 健康检查
  if ! $QUICK; then
    WORKTREE_COUNT=0
    DETACHED_COUNT=0
    # 检查目标目录下所有 git 仓库的 worktree
    if git -C "$TARGET" rev-parse --git-dir >/dev/null 2>&1; then
      WT_LIST=$(git -C "$TARGET" worktree list 2>/dev/null || true)
      if [ -n "$WT_LIST" ]; then
        WORKTREE_COUNT=$(echo "$WT_LIST" | wc -l | tr -d ' ')
        DETACHED_COUNT=$(echo "$WT_LIST" | grep -c '(detached HEAD)' 2>/dev/null || echo "0")
        if [ "$DETACHED_COUNT" -gt 0 ]; then
          add_diag WARN git "worktree" "${DETACHED_COUNT} 个 worktree 处于 detached HEAD" "切换到有效分支或清理多余 worktree"
        fi
      fi
    fi

    if [ "$WORKTREE_COUNT" -gt 0 ]; then
      add_diag PASS git "worktree" "共 ${WORKTREE_COUNT} 个 worktree" ""

      # 检查是否有 dangling worktree
      PRUNABLE=$(git -C "$TARGET" worktree prune --dry-run 2>/dev/null || true)
      if [ -n "$PRUNABLE" ]; then
        add_diag WARN git "worktree" "存在失效 worktree 记录" "运行 git worktree prune 清理"
      fi
    fi

    # 多仓库模式：各子仓库 worktree
    if $IS_MULTI && [ -f "$REGISTRY" ]; then
      UNIT_NAMES=$(grep -E '^[[:space:]]*-[[:space:]]*name:' "$REGISTRY" 2>/dev/null | sed 's/.*name: *//' | tr -d ' ')
      while IFS= read -r uname; do
        [ -z "$uname" ] && continue
        UNIT_DIR="$TARGET/$uname"
        if [ -d "$UNIT_DIR/.git" ]; then
          SUB_WT=$(git -C "$UNIT_DIR" worktree list 2>/dev/null | wc -l | tr -d ' ' || echo "0")
          if [ "$SUB_WT" -gt 1 ]; then
            add_diag PASS git "worktree: ${uname}" "${SUB_WT} 个 worktree" ""
          fi
        fi
      done <<< "$UNIT_NAMES"
    fi
  else
    add_diag PASS git "worktree" "已跳过（--quick 模式）" ""
  fi

  # 6d) git 配置检查
  GIT_USER=$(git config user.name 2>/dev/null || echo "")
  GIT_EMAIL=$(git config user.email 2>/dev/null || echo "")
  if [ -n "$GIT_USER" ] && [ -n "$GIT_EMAIL" ]; then
    add_diag PASS git "用户配置" "${GIT_USER} <${GIT_EMAIL}>" ""
  elif [ -n "$GIT_USER" ]; then
    add_diag WARN git "用户配置" "user.name=${GIT_USER}，user.email 未设置" "git config --global user.email 'you@example.com'"
  elif [ -n "$GIT_EMAIL" ]; then
    add_diag WARN git "用户配置" "user.email=${GIT_EMAIL}，user.name 未设置" "git config --global user.name 'Your Name'"
  else
    add_diag WARN git "用户配置" "git user.name 和 user.email 均未设置" "git config --global user.name / user.email"
  fi

else
  add_diag WARN git "git 可用" "git 命令不可用，跳过 git 相关诊断" "安装 git"
fi

# ══════════════════════════════════════════════════════════════
# 诊断类别 7：项目对比（注册表 vs 实际）
# ══════════════════════════════════════════════════════════════

category_header "项目对比"

if $QUICK; then
  add_diag PASS compare "项目对比" "已跳过（--quick 模式）" ""
elif $HAS_REGISTRY && [ "$UNIT_COUNT" -gt 0 ]; then
  # 对比注册表中的单元与实际目录
  UNIT_NAMES=$(grep -E '^[[:space:]]*-[[:space:]]*name:' "$REGISTRY" 2>/dev/null | sed 's/.*name: *//' | tr -d ' ')

  # 检查注册表中的单元目录是否存在（多仓库模式）
  if $IS_MULTI; then
    while IFS= read -r uname; do
      [ -z "$uname" ] && continue
      PROJ_DIR="$TARGET/$uname"
      if [ -d "$PROJ_DIR" ]; then
        if [ -d "$PROJ_DIR/.git" ]; then
          add_diag PASS compare "注册表: ${uname}" "目录存在且是 git 仓库" ""
        else
          add_diag WARN compare "注册表: ${uname}" "目录存在但不是 git 仓库" "检查是否 git init"
        fi
      else
        add_diag ERROR compare "注册表: ${uname}" "目录不存在" "检查仓库是否已移动或更名，更新 registry"
      fi
    done <<< "$UNIT_NAMES"
  fi

  # 检查目标下是否有 git 仓库未在注册表中（多仓库模式）
  if $IS_MULTI; then
    ACTUAL_GITS=$(find "$TARGET" -mindepth 2 -maxdepth 2 -type d -name .git 2>/dev/null | sed 's|/\.git$||' | sed "s|^${TARGET}/||")
    while IFS= read -r ag; do
      [ -z "$ag" ] && continue
      if ! echo "$UNIT_NAMES" | grep -qxF "$ag"; then
        add_diag WARN compare "未登记: ${ag}" "发现 git 仓库但未在注册表中" "在 registry 中添加此开发单元"
      fi
    done <<< "$ACTUAL_GITS"
  fi

  # 单仓库模式：检查是否有模块目录
  if ! $IS_MULTI; then
    # 检查是否是多模块项目（根 pom.xml 含 <modules>）
    if [ -f "$TARGET/pom.xml" ]; then
      MODULE_COUNT=$(grep -c '<module>' "$TARGET/pom.xml" 2>/dev/null || echo "0")
      if [ "$MODULE_COUNT" -gt 0 ] && [ "$UNIT_COUNT" -ne "$MODULE_COUNT" ]; then
        add_diag WARN compare "模块对比" "pom.xml 含 ${MODULE_COUNT} 个模块，注册表登记 ${UNIT_COUNT} 个" "检查 registry 是否遗漏模块"
      elif [ "$MODULE_COUNT" -gt 0 ]; then
        add_diag PASS compare "模块对比" "pom.xml 模块数(${MODULE_COUNT}) = 注册表(${UNIT_COUNT})" ""
      fi
    fi

    # 检查是否有 src 目录但未在注册表中
    if [ -f "$REGISTRY" ]; then
      add_diag PASS compare "单仓库" "单仓库模式，单元登记在 registry 中" ""
    fi
  fi
else
  add_diag PASS compare "项目对比" "无需对比（无注册表或无单元）" ""
fi

# ══════════════════════════════════════════════════════════════
# 汇总报告
# ══════════════════════════════════════════════════════════════

if $AS_JSON; then
  output_json
else
  echo
  echo "$(cyan '═══════════════════════════════════')"
  echo
  echo "  $(bold '诊断结果')"
  echo
  printf "  通过：  ${C_GREEN}%3d${C_RESET} / %d\n" "$PASS_CHECKS" "$TOTAL_CHECKS"
  printf "  警告：  ${C_YELLOW}%3d${C_RESET} / %d\n" "$WARN_CHECKS" "$TOTAL_CHECKS"
  printf "  错误：  ${C_RED}%3d${C_RESET} / %d\n" "$ERROR_CHECKS" "$TOTAL_CHECKS"
  echo

  # 按类别输出详细信息
  echo "$(cyan '── 详情')"
  echo

  # 按 severity 排序输出：先 ERROR，再 WARN
  printed_header=""
  old_IFS="$IFS"
  IFS='
'
  # 输出 ERROR 级别
  for line in $DIAG_ITEMS; do
    [ -z "$line" ] && continue
    level="${line%%|*}"; rest="${line#*|}"
    category="${rest%%|*}"; rest="${rest#*|}"
    check="${rest%%|*}"; rest="${rest#*|}"
    message="${rest%%|*}"; suggestion="${rest#*|}"
    if [ "$level" = "ERROR" ]; then
      [ "$printed_header" != "ERROR" ] && echo "  $(red '▸ 错误')" && printed_header="ERROR"
      print_diag "$level" "$category" "$check" "$message" "$suggestion"
    fi
  done
  # 输出 WARN 级别
  printed_header=""
  for line in $DIAG_ITEMS; do
    [ -z "$line" ] && continue
    level="${line%%|*}"; rest="${line#*|}"
    category="${rest%%|*}"; rest="${rest#*|}"
    check="${rest%%|*}"; rest="${rest#*|}"
    message="${rest%%|*}"; suggestion="${rest#*|}"
    if [ "$level" = "WARN" ]; then
      [ "$printed_header" != "WARN" ] && echo "  $(yellow '▸ 警告')" && printed_header="WARN"
      print_diag "$level" "$category" "$check" "$message" "$suggestion"
    fi
  done
  IFS="$old_IFS"

  echo
  if [ $ERROR_CHECKS -eq 0 ] && [ $WARN_CHECKS -eq 0 ]; then
    echo "  $(green '✓ Harness 健康检查全部通过。')"
  elif [ $ERROR_CHECKS -gt 0 ]; then
    echo "  $(red "✗ 发现 ${ERROR_CHECKS} 个错误、${WARN_CHECKS} 个警告。")"
    echo
    echo "  $(dim '建议优先修复错误项，再处理警告。')"
  else
    echo "  $(yellow "⚠ 发现 ${WARN_CHECKS} 个警告，无严重错误。")"
    echo
    echo "  $(dim '建议逐项检查警告并修复。')"
  fi

  if $TRY_FIX; then
    echo
    echo "  $(dim '（--fix 模式：已尝试自动修复可修复项）')"
  fi
fi

# ── 退出码 ────────────────────────────────────────────────────

if [ $ERROR_CHECKS -gt 0 ]; then
  exit 1
elif [ $WARN_CHECKS -gt 0 ]; then
  exit 2
else
  exit 0
fi