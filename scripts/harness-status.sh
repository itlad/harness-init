#!/usr/bin/env bash
# harness-status.sh —— Harness 状态查看
# 一目了然地展示 Harness 工作区当前状态：概览、进度、需求列表及状态、
# 分析产出、活跃 worktree、各仓库 git 状态、最近存档。
#
# 用法：
#   bash harness-status.sh [<目标项目根>] [选项]
#     不带 <目标项目根> 时默认以当前目录为目标。
#
# 选项：
#   --short, -s       精简模式：每节只输出一行摘要
#   --json            以 JSON 格式输出状态
#   --no-color        禁用彩色输出
#   --requirements    只显示需求状态
#   --worktrees       只显示 worktree 状态
#   --git             只显示 git 状态
#   --checkpoints     只显示最近存档
#   --help            显示此帮助
#
# 退出码：
#   0 = 正常
#   3 = 目标目录无 .harness（未初始化）
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ── UTF-8 / 终端能力检测（必须在 LC_ALL=C 之前）─────────────

# 检测终端是否支持 Unicode 图标
_USE_EMOJI=true
if [ -n "${NO_EMOJI:-}" ]; then
  _USE_EMOJI=false
elif ! locale charmap 2>/dev/null | grep -qi 'utf-\?8'; then
  _USE_EMOJI=false
elif [ -z "${TERM:-}" ] && [ ! -t 1 ] 2>/dev/null; then
  # 非终端输出（管道/重定向），不强制用 emoji（CLICOLOR_FORCE 可覆盖）
  _USE_EMOJI=false
fi

# 设 LC_ALL=C 避免 macOS sed 对多字节 UTF-8 报 "illegal byte sequence"
# （sed 切片操作不依赖 locale，设为 C 更安全）
export LC_ALL=C

# ── 颜色 / 格式 ──────────────────────────────────────────────

NO_COLOR="${NO_COLOR:-}"
C_DIM=''; C_GREEN=''; C_YELLOW=''; C_RED=''; C_CYAN=''; C_BLUE=''; C_MAGENTA=''; C_WHITE=''; C_BOLD=''; C_RESET=''
if [ -t 1 ] 2>/dev/null || [ -n "${CLICOLOR_FORCE:-}" ]; then
  if [ -z "$NO_COLOR" ]; then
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

# ── 状态图标（兼容性；终端不支持的用 ASCII）─────────────────

ICON_OK="✓"
ICON_PENDING="○"
ICON_ACTIVE="◉"
ICON_DONE="✓"
ICON_WARN="⚠"
ICON_BRANCH="⑂"
ICON_DOC="📄"
ICON_FOLDER="📁"
ICON_ANALYSIS="🔍"
ICON_WORKTREE="🌿"
ICON_GIT="⑆"
ICON_CHECKPOINT="📌"
ICON_CLOCK="🕐"

# 降级到纯 ASCII
if ! $_USE_EMOJI; then
  ICON_OK="*"
  ICON_PENDING="o"
  ICON_ACTIVE="@"
  ICON_DONE="+"
  ICON_WARN="!"
  ICON_BRANCH=">"
  ICON_DOC="f"
  ICON_FOLDER="d"
  ICON_ANALYSIS="a"
  ICON_WORKTREE="t"
  ICON_GIT="g"
  ICON_CHECKPOINT="c"
  ICON_CLOCK="T"
fi

# ── 帮助 ──────────────────────────────────────────────────────

show_help() {
  cat <<'HELPEOF'
harness-status.sh —— Harness 状态查看

一目了然地展示 Harness 工作区当前状态。

用法：
  bash harness-status.sh [<目标项目根>] [选项]

选项：
  --short, -s        精简模式：每节一行摘要
  --json             以 JSON 格式输出
  --no-color         禁用彩色输出
  --no-emoji         禁用 emoji 图标，用纯 ASCII
  --requirements     只显示需求状态
  --worktrees        只显示 worktree 状态
  --git              只显示 git 状态
  --checkpoints      只显示最近存档
  --help             显示此帮助

输出区域（默认全部显示）：
  概览  — 项目名、形态、智能体、单元数
  进度  — 当前状态 + 进行中任务（来自 progress.md）
  需求  — 所有需求及状态（待处理 → 分析中 → 实现中 → 已完成）
  分析  — 分析产出状态
  工作树— 各仓库活跃 worktree
  Git   — 各仓库分支 / 未提交改动
  存档  — 最近 checkpoint

退出码：
  0 = 正常
  3 = 未初始化（无 .harness 目录）
HELPEOF
  exit 0
}

# ── 参数解析 ──────────────────────────────────────────────────

TARGET=""
SHORT=false
AS_JSON=false
ONLY_REQUIREMENTS=false
ONLY_WORKTREES=false
ONLY_GIT=false
ONLY_CHECKPOINTS=false
HAS_FILTER=false

for a in "$@"; do
  case "$a" in
    --help)           show_help ;;
    --short|-s)       SHORT=true ;;
    --json)           AS_JSON=true; SHORT=false ;;  # JSON 不受 --short 影响
    --no-color)       NO_COLOR=1 ;;
    --no-emoji)       NO_EMOJI=1 ;;
    --requirements)   ONLY_REQUIREMENTS=true; HAS_FILTER=true ;;
    --worktrees)      ONLY_WORKTREES=true; HAS_FILTER=true ;;
    --git)            ONLY_GIT=true; HAS_FILTER=true ;;
    --checkpoints)    ONLY_CHECKPOINTS=true; HAS_FILTER=true ;;
    *)                TARGET="$a" ;;
  esac
done

[ -n "$TARGET" ] || TARGET="$PWD"
mkdir -p "$TARGET" 2>/dev/null || true
TARGET="$(cd "$TARGET" 2>/dev/null && pwd)" || { echo "✗ 无法访问目标目录：${TARGET}"; exit 3; }

H="$TARGET/.harness"

if [ ! -d "$H" ]; then
  if $AS_JSON; then
    echo '{"status":"not_initialized","harness_dir":"'$H'","message":".harness 目录不存在，请先运行 scripts/harness-init.sh"}'
  else
    echo "$(red '✗') .harness 目录不存在（${TARGET}/.harness）"
    echo "  请先运行 $(dim 'bash scripts/harness-init.sh') 初始化。"
  fi
  exit 3
fi

# ── 辅助：提取占位外的有效值 ──────────────────────────────────

# 从 registry 提取字段（简单 grep，不解析完整 YAML）
registry_field() {
  local field="$1" default="${2:-}"
  local val
  val=$(grep -m1 "^  ${field}:" "$H/config/registry.yaml" 2>/dev/null | sed "s/^  ${field}: *//" | tr -d ' ')
  if [ -z "$val" ] || echo "$val" | grep -qE '^<.*>$'; then
    echo "$default"
  else
    echo "$val"
  fi
}

# 从 progress.md 提取段落内容（§ 标记到空行/下一 § 之间）
progress_section() {
  local heading="$1"
  sed -n "/^## ${heading}/,/^## /p" "$H/progress.md" 2>/dev/null | sed '1d;$d' | sed '/^$/d' || true
}

# ── JSON 状态收集 ─────────────────────────────────────────────

JSON_PARTS=""

json_field() {
  local key="$1" val="$2"
  if [ -n "$JSON_PARTS" ]; then JSON_PARTS="${JSON_PARTS},"; fi
  JSON_PARTS="${JSON_PARTS}\"${key}\":${val}"
}

json_str() {
  # 安全转义字符串中的 " 和 \
  local s="$1"
  s="${s//\\/\\\\}"
  s="${s//\"/\\\"}"
  printf '"%s"' "$s"
}

# ══════════════════════════════════════════════════════════════
# 0. 概览信息（Overview）
# ══════════════════════════════════════════════════════════════

collect_overview() {
  local proj_name mode agent_name units_count init_date

  # 项目名
  proj_name=$(registry_field "name" "$(basename "$TARGET")")
  # 形态判断
  subs=$(find "$TARGET" -mindepth 2 -maxdepth 2 -type d -name .git 2>/dev/null | wc -l | tr -d ' ')
  if [ "$subs" -ge 1 ] 2>/dev/null; then mode="multi"; else mode="single"; fi

  # 智能体（从入口文件反推）
  agent_name="unknown"
  for candidate in "CLAUDE.md" ".cursorrules" "QODER.md" "CODEBUDDY.md" \
                   ".windsurfrules" ".clinerules" "CONVENTIONS.md" "TRAE.md"; do
    if [ -f "$TARGET/$candidate" ]; then
      case "$candidate" in
        CLAUDE.md)      agent_name="claude-code" ;;
        .cursorrules)   agent_name="cursor" ;;
        QODER.md)       agent_name="qoder" ;;
        CODEBUDDY.md)   agent_name="codebuddy" ;;
        .windsurfrules) agent_name="windsurf" ;;
        .clinerules)    agent_name="cline" ;;
        CONVENTIONS.md) agent_name="aider" ;;
        TRAE.md)        agent_name="trae" ;;
      esac
      break
    fi
  done
  [ "$agent_name" = "unknown" ] && [ -f "$TARGET/AGENTS.md" ] && agent_name="generic"

  # 单元数
  units_count=$(grep -cE '^[[:space:]]*-[[:space:]]*name:' "$H/config/registry.yaml" 2>/dev/null || echo "0")

  # 初始化时间
  init_date=""
  local cp_dir="$H/checkpoints"
  if [ -d "$cp_dir" ]; then
    init_date=$(ls "$cp_dir"/*-harness-init.md 2>/dev/null | head -1 | sed 's/.*\///' | sed 's/-harness-init.md//')
  fi
  [ -z "$init_date" ] && init_date="unknown"

  OVERVIEW_NAME="$proj_name"
  OVERVIEW_MODE="$mode"
  OVERVIEW_AGENT="$agent_name"
  OVERVIEW_UNITS="$units_count"
  OVERVIEW_INIT="$init_date"

  if $AS_JSON; then
    json_field "project" "$(json_str "$proj_name")"
    json_field "mode" "$(json_str "$mode")"
    json_field "agent" "$(json_str "$agent_name")"
    json_field "units" "$units_count"
    json_field "initialized" "$(json_str "$init_date")"
  fi
}

print_overview() {
  if $SHORT; then
    echo "  $(bold "${OVERVIEW_NAME}")  $(dim "${OVERVIEW_MODE}")  $(dim "·")  ${OVERVIEW_AGENT}  $(dim "·")  ${OVERVIEW_UNITS} units  $(dim "·")  init ${OVERVIEW_INIT}"
    return
  fi

  local mode_label
  if [ "$OVERVIEW_MODE" = "multi" ]; then mode_label="多仓库"; else mode_label="单仓库"; fi

  printf "  %-12s %s\n" "$(dim '项目')" "$(bold "${OVERVIEW_NAME}")"
  printf "  %-12s %s\n" "$(dim '形态')" "${mode_label}（${OVERVIEW_MODE}）"
  printf "  %-12s %s\n" "$(dim '智能体')" "${OVERVIEW_AGENT}"
  printf "  %-12s %s\n" "$(dim '开发单元')" "${OVERVIEW_UNITS} 个"
  printf "  %-12s %s\n" "$(dim '初始化')" "${OVERVIEW_INIT}"
}

# ══════════════════════════════════════════════════════════════
# 1. 进度（来自 progress.md）
# ══════════════════════════════════════════════════════════════

collect_progress() {
  PROGRESS_CURRENT=""
  PROGRESS_ACTIVE=""
  PROGRESS_NEXT=""

  if [ -f "$H/progress.md" ]; then
    # 当前状态（## 当前状态 下第一行有效内容）
    PROGRESS_CURRENT=$(sed -n '/^## 当前状态/,/^## /p' "$H/progress.md" 2>/dev/null | sed '1d;$d' | grep -v '^$' | grep -v '^>' | head -1 | sed 's/^[- ]*//' || true)
    [ -z "$PROGRESS_CURRENT" ] && PROGRESS_CURRENT="（未填写）"

    # 进行中任务
    PROGRESS_ACTIVE=$(sed -n '/^## 进行中任务/,/^## /p' "$H/progress.md" 2>/dev/null | sed '1d;$d' | grep -v '^$' | grep -v '^>' | grep -v '^- 无' | sed 's/^[- ]*//' || true)
    [ -z "$PROGRESS_ACTIVE" ] && PROGRESS_ACTIVE=""

    # 下一步
    PROGRESS_NEXT=$(sed -n '/^## 下一步/,/^## /p' "$H/progress.md" 2>/dev/null | sed '1d;$d' | grep -v '^$' | grep -v '^>' | head -1 | sed 's/^[- ]*//' || true)
    [ -z "$PROGRESS_NEXT" ] && PROGRESS_NEXT="（未填写）"
  else
    PROGRESS_CURRENT="（progress.md 不存在）"
    PROGRESS_NEXT="（progress.md 不存在）"
  fi

  if $AS_JSON; then
    json_field "progress_current" "$(json_str "$PROGRESS_CURRENT")"
    if [ -n "$PROGRESS_ACTIVE" ]; then
      json_field "progress_active" "$(json_str "$PROGRESS_ACTIVE")"
    fi
    json_field "progress_next" "$(json_str "$PROGRESS_NEXT")"
  fi
}

print_progress() {
  if $SHORT; then
    local active_short="${PROGRESS_CURRENT:0:60}"
    [ ${#PROGRESS_CURRENT} -gt 60 ] && active_short="${active_short}…"
    echo "  $(dim '状态:') ${active_short}"
    if [ -n "$PROGRESS_ACTIVE" ]; then
      echo "  $(dim '进行:') $(yellow "${PROGRESS_ACTIVE}")"
    fi
    return
  fi

  echo "  $(dim '当前状态')    ${C_CYAN}${PROGRESS_CURRENT}${C_RESET}"
  if [ -n "$PROGRESS_ACTIVE" ]; then
    echo "  $(dim '进行中任务')  $(yellow "${PROGRESS_ACTIVE}")"
  else
    echo "  $(dim '进行中任务')  ${C_DIM}— 无 —${C_RESET}"
  fi
  echo "  $(dim '下一步')      ${PROGRESS_NEXT}"
}

# ══════════════════════════════════════════════════════════════
# 2. 需求状态（Requirements）
# ══════════════════════════════════════════════════════════════

collect_requirements() {
  REQ_ITEMS=""        # 内部用：slug|date|branch|deps|status|has_analysis|has_checkpoint
  REQ_COUNT_TOTAL=0
  REQ_COUNT_PENDING=0
  REQ_COUNT_ANALYZING=0
  REQ_COUNT_IMPLEMENTING=0
  REQ_COUNT_DONE=0

  local req_dir="$H/requirements"
  if [ ! -d "$req_dir" ]; then
    REQ_COUNT_TOTAL=0
    if $AS_JSON; then json_field "requirements" "[]"; fi
    return
  fi

  # 枚举需求：单文件 YYYYMMDD-slug.md + 目录 YYYYMMDD-slug/README.md
  for req_path in "$req_dir"/*; do
    [ -e "$req_path" ] || continue
    local slug="" date="" branch="" deps="" status="pending" has_analysis="no" has_checkpoint="no"

    if [ -f "$req_path" ] && [[ "$(basename "$req_path")" =~ ^[0-9]{8}-.*\.md$ ]]; then
      # 单文件需求（排除 README.md）
      [ "$(basename "$req_path")" = "README.md" ] && continue
      slug=$(basename "$req_path" .md)
      date="${slug:0:8}"
    elif [ -d "$req_path" ] && [ -f "$req_path/README.md" ]; then
      slug=$(basename "$req_path")
      date="${slug:0:8}"
    else
      continue
    fi

    REQ_COUNT_TOTAL=$((REQ_COUNT_TOTAL + 1))

    # 读取需求文件中的分支名称和依赖
    local req_file="$req_path"
    [ -d "$req_path" ] && req_file="$req_path/README.md"

    branch=$(grep -iE '^[-*]\s*分支名称[：:]' "$req_file" 2>/dev/null | head -1 | sed 's/.*[:：] *//' | tr -d ' ')
    [ -z "$branch" ] && branch="（未指定）"
    deps=$(grep -iE '^[-*]\s*依赖需求[：:]' "$req_file" 2>/dev/null | head -1 | sed 's/.*[:：] *//' | tr -d ' ' || true)
    [ -z "$deps" ] && deps="—"

    # 状态检测
    # done: checkpoint 存在
    if ls "$H/checkpoints/"*"-${slug#*-}"*.md >/dev/null 2>&1; then
      status="done"
      has_checkpoint="yes"
      REQ_COUNT_DONE=$((REQ_COUNT_DONE + 1))
    # implementing: analysis 存在 + worktree 检测（粗略）
    elif [ -d "$H/analysis/$slug" ]; then
      has_analysis="yes"
      # 检查是否有活跃 worktree（穿透到各仓库）
      local has_wt="no"
      if [ -n "$branch" ] && [ "$branch" != "（未指定）" ]; then
        # 在目标下各 git 仓库中查找该分支的 worktree
        if git -C "$TARGET" worktree list 2>/dev/null | grep -qF "[$branch]" 2>/dev/null; then
          has_wt="yes"
        fi
      fi
      if [ "$has_wt" = "yes" ]; then
        status="implementing"
        REQ_COUNT_IMPLEMENTING=$((REQ_COUNT_IMPLEMENTING + 1))
      else
        status="analyzing"
        REQ_COUNT_ANALYZING=$((REQ_COUNT_ANALYZING + 1))
      fi
    else
      REQ_COUNT_PENDING=$((REQ_COUNT_PENDING + 1))
    fi

    REQ_ITEMS="${REQ_ITEMS}${slug}|${date}|${branch}|${deps}|${status}|${has_analysis}|${has_checkpoint}
"
  done

  if $AS_JSON; then
    local req_json="["
    local first=true
    old_IFS="$IFS"; IFS='
'
    for line in $REQ_ITEMS; do
      [ -z "$line" ] && continue
      local r_slug="${line%%|*}"; local r_rest="${line#*|}"
      local r_date="${r_rest%%|*}"; r_rest="${r_rest#*|}"
      local r_branch="${r_rest%%|*}"; r_rest="${r_rest#*|}"
      local r_deps="${r_rest%%|*}"; r_rest="${r_rest#*|}"
      local r_status="${r_rest%%|*}"; r_rest="${r_rest#*|}"
      # 剩下的两个字段不导出到 JSON（内部用）
      $first || req_json="${req_json},"
      first=false
      req_json="${req_json}{\"slug\":$(json_str "$r_slug"),\"date\":$(json_str "$r_date"),\"branch\":$(json_str "$r_branch"),\"deps\":$(json_str "$r_deps"),\"status\":$(json_str "$r_status")}"
    done
    IFS="$old_IFS"
    req_json="${req_json}]"
    json_field "requirements" "$req_json"
    json_field "requirement_counts" "{\"total\":${REQ_COUNT_TOTAL},\"pending\":${REQ_COUNT_PENDING},\"analyzing\":${REQ_COUNT_ANALYZING},\"implementing\":${REQ_COUNT_IMPLEMENTING},\"done\":${REQ_COUNT_DONE}}"
  fi
}

print_requirements() {
  if [ "$REQ_COUNT_TOTAL" -eq 0 ]; then
    echo "  $(dim '（暂无需求）')"
    echo
    return
  fi

  if $SHORT; then
    echo "  ${REQ_COUNT_TOTAL} 个需求: $(dim "待处理 ${REQ_COUNT_PENDING}") · $(blue "分析中 ${REQ_COUNT_ANALYZING}") · $(yellow "实现中 ${REQ_COUNT_IMPLEMENTING}") · $(green "已完成 ${REQ_COUNT_DONE}")"
    return
  fi

  # 表头
  printf "  $(dim '%-32s %-10s %-12s %-10s %s' '需求' '日期' '状态' '分支' '依赖')\n"
  echo "  $(dim '──────────────────────────────────────────────────────────────────────────────')"

  old_IFS="$IFS"; IFS='
'
  for line in $REQ_ITEMS; do
    [ -z "$line" ] && continue
    local r_slug="${line%%|*}"; local r_rest="${line#*|}"
    local r_date="${r_rest%%|*}"; r_rest="${r_rest#*|}"
    local r_branch="${r_rest%%|*}"; r_rest="${r_rest#*|}"
    local r_deps="${r_rest%%|*}"; r_rest="${r_rest#*|}"
    local r_status="${r_rest%%|*}"

    local status_icon="" status_color=""
    case "$r_status" in
      pending)       status_icon="${ICON_PENDING} 待处理"; status_color="${C_DIM}" ;;
      analyzing)     status_icon="${ICON_ACTIVE} 分析中"; status_color="${C_BLUE}" ;;
      implementing)  status_icon="${ICON_ACTIVE} 实现中"; status_color="${C_YELLOW}" ;;
      done)          status_icon="${ICON_DONE} 已完成"; status_color="${C_GREEN}" ;;
    esac

    # 需求名截断
    local r_display="$r_slug"
    if [ ${#r_display} -gt 30 ]; then
      r_display="${r_display:0:29}…"
    fi

    # 分支名截断
    local b_display="$r_branch"
    if [ ${#b_display} -gt 10 ]; then
      b_display="${b_display:0:9}…"
    fi

    printf "  ${status_color}%-30s${C_RESET}  %-10s  ${status_color}%-12s${C_RESET}  $(dim '%-10s')  %s\n" \
      "${r_display}" "${r_date}" "${status_icon}" "${b_display}" "$(dim "${r_deps}")"
  done
  IFS="$old_IFS"

  echo
  printf "  $(dim '小计：')${REQ_COUNT_TOTAL} 个  $(dim "·")  "
  [ $REQ_COUNT_PENDING -gt 0 ]     && printf "$(dim '待处理 %s')  " "${REQ_COUNT_PENDING}"
  [ $REQ_COUNT_ANALYZING -gt 0 ]   && printf "$(blue '分析中 %s')  " "${REQ_COUNT_ANALYZING}"
  [ $REQ_COUNT_IMPLEMENTING -gt 0 ] && printf "$(yellow '实现中 %s')  " "${REQ_COUNT_IMPLEMENTING}"
  [ $REQ_COUNT_DONE -gt 0 ]         && printf "$(green '已完成 %s')  " "${REQ_COUNT_DONE}"
  echo
}

# ══════════════════════════════════════════════════════════════
# 3. 分析状态（Analysis）
# ══════════════════════════════════════════════════════════════

collect_analysis() {
  ANALYSIS_ITEMS=""     # slug|file_count
  ANALYSIS_COUNT=0

  local analysis_dir="$H/analysis"
  if [ ! -d "$analysis_dir" ]; then
    if $AS_JSON; then json_field "analysis_count" 0; fi
    return
  fi

  for ad in "$analysis_dir"/*/; do
    [ -d "$ad" ] || continue
    local a_slug; a_slug=$(basename "$ad")
    local a_count; a_count=$(find "$ad" -maxdepth 1 -type f -name '*.md' 2>/dev/null | wc -l | tr -d ' ')
    ANALYSIS_COUNT=$((ANALYSIS_COUNT + 1))
    ANALYSIS_ITEMS="${ANALYSIS_ITEMS}${a_slug}|${a_count}
"
  done

  if $AS_JSON; then
    json_field "analysis_count" "$ANALYSIS_COUNT"
    local ana_json="["
    local first=true
    old_IFS="$IFS"; IFS='
'
    for line in $ANALYSIS_ITEMS; do
      [ -z "$line" ] && continue
      local a_slug="${line%%|*}"; local a_count="${line#*|}"
      $first || ana_json="${ana_json},"
      first=false
      ana_json="${ana_json}{\"slug\":$(json_str "$a_slug"),\"files\":${a_count}}"
    done
    IFS="$old_IFS"
    ana_json="${ana_json}]"
    json_field "analysis" "$ana_json"
  fi
}

print_analysis() {
  if [ "$ANALYSIS_COUNT" -eq 0 ]; then
    echo "  $(dim '（暂无分析产出）')"
    return
  fi

  if $SHORT; then
    echo "  ${ANALYSIS_COUNT} 个需求已有分析"
    return
  fi

  old_IFS="$IFS"; IFS='
'
  for line in $ANALYSIS_ITEMS; do
    [ -z "$line" ] && continue
    local a_slug="${line%%|*}"; local a_count="${line#*|}"
    printf "  ${ICON_ANALYSIS}  $(dim '%-30s')  %s 个文件\n" "$a_slug" "$a_count"
  done
  IFS="$old_IFS"
}

# ══════════════════════════════════════════════════════════════
# 4. Worktree 状态
# ══════════════════════════════════════════════════════════════

collect_worktrees() {
  WT_ITEMS=""       # project|branch|path|detached
  WT_COUNT=0

  if ! command -v git >/dev/null 2>&1; then
    if $AS_JSON; then json_field "worktree_count" 0; json_field "worktrees" "[]"; fi
    return
  fi

  # 多仓库：遍历各子仓库
  local subs; subs=$(find "$TARGET" -mindepth 2 -maxdepth 2 -type d -name .git 2>/dev/null | sed 's|/\.git$||' | sed "s|^${TARGET}/||")
  local has_subs=false
  [ -n "$subs" ] && has_subs=true

  if $has_subs; then
    while IFS= read -r sub; do
      [ -z "$sub" ] && continue
      local sub_dir="$TARGET/$sub"
      [ ! -d "$sub_dir/.git" ] && continue
      local wt_list; wt_list=$(git -C "$sub_dir" worktree list 2>/dev/null || true)
      local wt_count; wt_count=$(echo "$wt_list" | wc -l | tr -d ' ')
      if [ "$wt_count" -gt 1 ]; then
        # 有附加 worktree
        while IFS= read -r wt_line; do
          [ -z "$wt_line" ] && continue
          local wt_path; wt_path=$(echo "$wt_line" | awk '{print $1}')
          local wt_branch; wt_branch=$(echo "$wt_line" | awk '{print $3}' | tr -d '[]')
          local wt_detached="no"
          echo "$wt_line" | grep -q 'detached HEAD' && wt_detached="yes"
          # 跳过主 worktree
          [ "$wt_path" = "$sub_dir" ] && continue
          WT_COUNT=$((WT_COUNT + 1))
          WT_ITEMS="${WT_ITEMS}${sub}|${wt_branch}|${wt_path}|${wt_detached}
"
        done <<< "$wt_list"
      fi
    done <<< "$subs"
  elif git -C "$TARGET" rev-parse --git-dir >/dev/null 2>&1; then
    # 单仓库
    local wt_list; wt_list=$(git -C "$TARGET" worktree list 2>/dev/null || true)
    local wt_count; wt_count=$(echo "$wt_list" | wc -l | tr -d ' ')
    if [ "$wt_count" -gt 1 ]; then
      while IFS= read -r wt_line; do
        [ -z "$wt_line" ] && continue
        local wt_path; wt_path=$(echo "$wt_line" | awk '{print $1}')
        local wt_branch; wt_branch=$(echo "$wt_line" | awk '{print $3}' | tr -d '[]')
        local wt_detached="no"
        echo "$wt_line" | grep -q 'detached HEAD' && wt_detached="yes"
        [ "$wt_path" = "$TARGET" ] && continue
        WT_COUNT=$((WT_COUNT + 1))
        WT_ITEMS="${WT_ITEMS}($(basename "$TARGET"))|${wt_branch}|${wt_path}|${wt_detached}
"
      done <<< "$wt_list"
    fi
  fi

  if $AS_JSON; then
    json_field "worktree_count" "$WT_COUNT"
    local wt_json="["
    local first=true
    old_IFS="$IFS"; IFS='
'
    for line in $WT_ITEMS; do
      [ -z "$line" ] && continue
      local w_project="${line%%|*}"; local w_rest="${line#*|}"
      local w_branch="${w_rest%%|*}"; w_rest="${w_rest#*|}"
      local w_path="${w_rest%%|*}"; local w_detached="${w_rest#*|}"
      $first || wt_json="${wt_json},"
      first=false
      wt_json="${wt_json}{\"project\":$(json_str "$w_project"),\"branch\":$(json_str "$w_branch"),\"path\":$(json_str "$w_path"),\"detached\":$([ "$w_detached" = "yes" ] && echo "true" || echo "false")}"
    done
    IFS="$old_IFS"
    wt_json="${wt_json}]"
    json_field "worktrees" "$wt_json"
  fi
}

print_worktrees() {
  if [ "$WT_COUNT" -eq 0 ]; then
    echo "  $(dim '（无活跃 worktree）')"
    return
  fi

  if $SHORT; then
    echo "  $(green "${ICON_WORKTREE}") ${WT_COUNT} 个活跃 worktree"
    return
  fi

  printf "  $(dim '%-18s %-28s %s' '项目' '分支' '路径')\n"
  echo "  $(dim '──────────────────────────────────────────────────────────────────────────────')"

  old_IFS="$IFS"; IFS='
'
  for line in $WT_ITEMS; do
    [ -z "$line" ] && continue
    local w_project="${line%%|*}"; local w_rest="${line#*|}"
    local w_branch="${w_rest%%|*}"; w_rest="${w_rest#*|}"
    local w_path="${w_rest%%|*}"; local w_detached="${w_rest#*|}"

    local branch_display="$w_branch"
    local branch_color="${C_GREEN}"
    if [ "$w_detached" = "yes" ]; then
      branch_display="(detached)"
      branch_color="${C_RED}"
    fi

    # 截断路径
    local path_display="$w_path"
    if [ ${#path_display} -gt 50 ]; then
      path_display="…${path_display: -49}"
    fi

    printf "  $(dim '%-18s') ${branch_color}%-28s${C_RESET} $(dim '%s')\n" \
      "$w_project" "${ICON_BRANCH} ${branch_display}" "$path_display"
  done
  IFS="$old_IFS"
}

# ══════════════════════════════════════════════════════════════
# 5. Git 状态
# ══════════════════════════════════════════════════════════════

collect_git() {
  GIT_ITEMS=""       # project|branch|uncommitted_count|status
  GIT_DIRTY_COUNT=0

  if ! command -v git >/dev/null 2>&1; then
    if $AS_JSON; then json_field "git_status" "[]"; fi
    return
  fi

  # 多仓库
  local subs; subs=$(find "$TARGET" -mindepth 2 -maxdepth 2 -type d -name .git 2>/dev/null | sed 's|/\.git$||' | sed "s|^${TARGET}/||")
  if [ -n "$subs" ]; then
    while IFS= read -r sub; do
      [ -z "$sub" ] && continue
      collect_one_git "$sub" "$TARGET/$sub"
    done <<< "$subs"
  elif git -C "$TARGET" rev-parse --git-dir >/dev/null 2>&1; then
    collect_one_git "$(basename "$TARGET")" "$TARGET"
  fi

  if $AS_JSON; then
    local git_json="["
    local first=true
    old_IFS="$IFS"; IFS='
'
    for line in $GIT_ITEMS; do
      [ -z "$line" ] && continue
      local g_project="${line%%|*}"; local g_rest="${line#*|}"
      local g_branch="${g_rest%%|*}"; g_rest="${g_rest#*|}"
      local g_count="${g_rest%%|*}"; local g_status="${g_rest#*|}"
      $first || git_json="${git_json},"
      first=false
      git_json="${git_json}{\"project\":$(json_str "$g_project"),\"branch\":$(json_str "$g_branch"),\"uncommitted\":${g_count},\"status\":$(json_str "$g_status")}"
    done
    IFS="$old_IFS"
    git_json="${git_json}]"
    json_field "git_status" "$git_json"
    json_field "git_dirty_count" "$GIT_DIRTY_COUNT"
  fi
}

collect_one_git() {
  local proj="$1" dir="$2"
  [ ! -d "$dir/.git" ] && return

  local br; br=$(git -C "$dir" branch --show-current 2>/dev/null || echo "???")
  local uc; uc=$(git -C "$dir" status --porcelain 2>/dev/null | wc -l | tr -d ' ')
  local status="clean"
  [ "$uc" -gt 0 ] 2>/dev/null && { status="dirty"; GIT_DIRTY_COUNT=$((GIT_DIRTY_COUNT + 1)); }

  GIT_ITEMS="${GIT_ITEMS}${proj}|${br}|${uc}|${status}
"
}

print_git() {
  if [ -z "$GIT_ITEMS" ]; then
    echo "  $(dim '（无 git 仓库）')"
    return
  fi

  if $SHORT; then
    local total; total=$(echo "$GIT_ITEMS" | grep -c '|' 2>/dev/null || echo "0")
    local dirty_info=""
    [ "$GIT_DIRTY_COUNT" -gt 0 ] && dirty_info="$(yellow "${GIT_DIRTY_COUNT} 个有改动")"
    [ "$GIT_DIRTY_COUNT" -eq 0 ] && dirty_info="$(green '全部干净')"
    echo "  ${total} 个仓库 · ${dirty_info}"
    return
  fi

  printf "  $(dim '%-20s %-28s %s' '仓库' '分支' '状态')\n"
  echo "  $(dim '──────────────────────────────────────────────────────────────────────────────')"

  old_IFS="$IFS"; IFS='
'
  for line in $GIT_ITEMS; do
    [ -z "$line" ] && continue
    local g_project="${line%%|*}"; local g_rest="${line#*|}"
    local g_branch="${g_rest%%|*}"; g_rest="${g_rest#*|}"
    local g_count="${g_rest%%|*}"; local g_status="${g_rest#*|}"

    local status_display=""
    if [ "$g_status" = "clean" ]; then
      status_display="$(green "${ICON_OK} clean")"
    else
      status_display="$(yellow "${ICON_WARN} ${g_count} 个改动")"
    fi

    printf "  $(dim '%-20s') ${ICON_BRANCH} $(cyan '%-26s') %s\n" \
      "$g_project" "$g_branch" "$status_display"
  done
  IFS="$old_IFS"
}

# ══════════════════════════════════════════════════════════════
# 6. 最近存档（Checkpoints）
# ══════════════════════════════════════════════════════════════

collect_checkpoints() {
  CP_ITEMS=""        # filename|timestamp
  CP_COUNT=0

  local cp_dir="$H/checkpoints"
  if [ ! -d "$cp_dir" ]; then
    if $AS_JSON; then json_field "checkpoint_count" 0; json_field "checkpoints" "[]"; fi
    return
  fi

  # 按时间倒序取最近 5 条
  local cps
  cps=$(ls -1t "$cp_dir"/*.md 2>/dev/null | head -5 || true)
  if [ -z "$cps" ]; then
    if $AS_JSON; then json_field "checkpoint_count" 0; json_field "checkpoints" "[]"; fi
    return
  fi

  while IFS= read -r cp_path; do
    [ -z "$cp_path" ] && continue
    local cp_fname; cp_fname=$(basename "$cp_path")
    CP_COUNT=$((CP_COUNT + 1))

    # 尝试从文件第一行提取时间
    local cp_time=""
    cp_time=$(head -3 "$cp_path" 2>/dev/null | grep -oE '[0-9]{4}-[0-9]{2}-[0-9]{2}' | head -1 || echo "")
    [ -z "$cp_time" ] && cp_time="—"

    CP_ITEMS="${CP_ITEMS}${cp_fname}|${cp_time}
"
  done <<< "$cps"

  if $AS_JSON; then
    json_field "checkpoint_count" "$CP_COUNT"
    local cp_json="["
    local first=true
    old_IFS="$IFS"; IFS='
'
    for line in $CP_ITEMS; do
      [ -z "$line" ] && continue
      local c_name="${line%%|*}"; local c_time="${line#*|}"
      $first || cp_json="${cp_json},"
      first=false
      cp_json="${cp_json}{\"file\":$(json_str "$c_name"),\"date\":$(json_str "$c_time")}"
    done
    IFS="$old_IFS"
    cp_json="${cp_json}]"
    json_field "checkpoints" "$cp_json"
  fi
}

print_checkpoints() {
  if [ "$CP_COUNT" -eq 0 ]; then
    echo "  $(dim '（暂无存档）')"
    return
  fi

  if $SHORT; then
    local latest; latest=$(echo "$CP_ITEMS" | head -1)
    local latest_name="${latest%%|*}"
    echo "  ${CP_COUNT} 个存档 · 最近: $(dim "${latest_name}")"
    return
  fi

  old_IFS="$IFS"; IFS='
'
  for line in $CP_ITEMS; do
    [ -z "$line" ] && continue
    local c_name="${line%%|*}"; local c_time="${line#*|}"
    printf "  ${ICON_CHECKPOINT}  $(dim '%-45s')  %s\n" "$c_name" "$(dim "${c_time}")"
  done
  IFS="$old_IFS"
}

# ══════════════════════════════════════════════════════════════
# 主流程
# ══════════════════════════════════════════════════════════════

collect_overview
collect_progress
collect_requirements
collect_analysis
collect_worktrees
collect_git
collect_checkpoints

# ── JSON 输出 ─────────────────────────────────────────────────

if $AS_JSON; then
  printf '{%s}\n' "$JSON_PARTS"
  exit 0
fi

# ── 终端输出 ──────────────────────────────────────────────────

# 过滤模式：只显示指定区域
if $HAS_FILTER; then
  if $ONLY_REQUIREMENTS; then
    echo "$(cyan '── 需求状态')"
    echo
    print_requirements
  elif $ONLY_WORKTREES; then
    echo "$(cyan '── 工作树')"
    echo
    print_worktrees
  elif $ONLY_GIT; then
    echo "$(cyan '── Git 状态')"
    echo
    print_git
  elif $ONLY_CHECKPOINTS; then
    echo "$(cyan '── 最近存档')"
    echo
    print_checkpoints
  fi
  exit 0
fi

# 完整输出
echo "█ $(bold 'harness-status') → ${TARGET}"
echo

# 概览
echo "$(cyan '── 概览')"
echo
print_overview
echo

# 进度
echo "$(cyan '── 进度')"
echo
print_progress
echo

# 需求
echo "$(cyan '── 需求状态')"
echo
print_requirements
echo

# 分析
echo "$(cyan '── 分析产出')"
echo
print_analysis
echo

# Worktree
echo "$(cyan '── 工作树')"
echo
print_worktrees
echo

# Git
echo "$(cyan '── Git 状态')"
echo
print_git
echo

# 存档
echo "$(cyan '── 最近存档')"
echo
print_checkpoints
echo

# 一条汇总线
echo "$(dim '──────────────────────────────────────────────────────────────────────────────')"
printf "  $(bold '汇总')  $(dim '·')  "
printf "$(dim '需求:') ${REQ_COUNT_TOTAL}  $(dim '·')  "
printf "$(dim '分析:') ${ANALYSIS_COUNT}  $(dim '·')  "
printf "$(dim 'Worktree:') ${WT_COUNT}  $(dim '·')  "
printf "$(dim '脏仓库:') ${GIT_DIRTY_COUNT}  $(dim '·')  "
printf "$(dim '存档:') ${CP_COUNT}"
echo
echo

exit 0