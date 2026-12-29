#!/usr/bin/env bash
# harness update —— 更新已有项目的 Harness 配置
# 将 harness-init 模板源中的最新版规范/脚本同步到目标项目的 .harness/，
# 支持增量更新、差异预览、强制覆盖，并可重新生成智能体入口文件。
#
# 用法：
#   bash harness.sh update [<目标项目根>] [选项]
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
#   --version         输出版本号
#   --help            显示此帮助
#
# 默认行为（不带选项）：只更新模板通用文件（standards/*.md、scripts/git-worktree.sh、
#   requirements/README.md、analysis/README.md），已存在则跳过。
# 入口文件（CLAUDE.md 等）和 harness-usage.md 默认不更新，需显式指定。
set -euo pipefail

CMD_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${CMD_DIR}/../lib/harness-common.sh"

TPL="${CMD_DIR}/../../assets"
[ -d "$TPL/standards" ] || { echo "✗ assets/ 缺失：请完整复制 harness-init 目录（含 assets/）"; exit 1; }

# ── 帮助信息 ──────────────────────────────────────────────────

show_help() {
  cat <<'HELP'
harness update —— 更新已有项目的 Harness 配置

将 harness-init 模板源中的最新版规范/脚本同步到目标项目的 .harness/。

用法：
  bash harness.sh update [<目标项目根>] [选项]

选项：
  --check            预览模式：只显示哪些文件会被更新，不实际写入
  --diff             对比模式：对每个可更新文件显示与模板的差异
  --force            强制覆盖：覆盖目标中已存在的文件（默认跳过）
  --agent <名称>     重新生成指定智能体的入口文件
  --update-entry     同时刷新入口文件（即使智能体未变）
  --update-usage     同时更新 harness-usage.md
  --all              全部更新 = --force + --update-entry + --update-usage
  --list-agents      列出支持的智能体
  --version          输出版本号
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
    --list-agents)  list_agents; exit 0 ;;
    --version)      print_version; exit 0 ;;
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
  echo "✗ 目标目录没有 .harness/（请先运行 harness init 初始化）"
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
  AGENT="$(detect_agent "$TARGET")"
  echo "· 自动检测到智能体：${AGENT}"
fi

ENTRY_FILE="$(get_entry_file "$AGENT")"

if $CHECK; then
  echo "· 预览模式（--check）：只显示变更，不写入"
fi
if $DIFF; then
  echo "· 对比模式（--diff）：显示文件差异"
fi

echo "█ harness-update v${HARNESS_VERSION} → ${TARGET}（入口：${ENTRY_FILE}）"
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
  local rel="$1"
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
    if $CHECK; then
      echo "  $(green '+') ${C_GREEN}${rel}${C_RESET} $(dim '（新增）')"
    else
      cp "$src" "$dst"
      echo "  $(green '✓') ${C_GREEN}${rel}${C_RESET} $(dim '（新增）')"
    fi
    UPDATED=$((UPDATED + 1))
    return 0
  fi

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

# ── 2) 更新 harness-usage.md（使用公共库统一模板）────────────

echo
echo "$(cyan '── 使用说明文件')"
echo

USAGE_DST="$H/standards/harness-usage.md"

if $UPDATE_USAGE; then
  if $CHECK; then
    if [ -e "$USAGE_DST" ]; then
      echo "  $(yellow '~') ${C_YELLOW}standards/harness-usage.md${C_RESET} $(dim '（将覆盖更新）')"
    else
      echo "  $(green '+') ${C_GREEN}standards/harness-usage.md${C_RESET} $(dim '（将新增）')"
    fi
    UPDATED=$((UPDATED + 1))
  else
    gen_usage_content > "$USAGE_DST"
    echo "  $(green '✓') ${C_GREEN}standards/harness-usage.md${C_RESET} $(dim '（已更新）')"
    UPDATED=$((UPDATED + 1))
  fi
else
  echo "  $(dim '○') standards/harness-usage.md $(dim '（默认不更新，用 --update-usage 启用）')"
fi

# ── 3) 入口文件（使用公共库统一模板）─────────────────────────

echo
echo "$(cyan '── 入口文件')"
echo

# 从目标中反推现有智能体（使用公共库函数）
detect_existing_agent_info() {
  local found_an="" found_ef=""
  # 遍历所有已知入口模式
  for pattern in $(get_all_entry_patterns); do
    local full="$TARGET/$pattern"
    if [ -f "$full" ] && [ "$pattern" != "AGENTS.md" ]; then
      found_ef="$pattern"
      found_an="$(get_agent_from_entry "$pattern")"
      break
    fi
  done
  # 检查目录形态入口
  if [ -z "$found_an" ]; then
    for pattern in $(get_all_dir_entry_patterns); do
      local full="$TARGET/$pattern"
      if [ -f "$full" ]; then
        found_ef="$pattern"
        found_an="$(get_agent_from_entry "$pattern")"
        break
      fi
    done
  fi
  if [ -z "$found_an" ] && [ -f "$TARGET/AGENTS.md" ]; then
    found_an="generic"; found_ef="AGENTS.md"
  fi
  if [ -z "$found_an" ]; then
    echo "none:"
  else
    echo "${found_an}:${found_ef}"
  fi
}

EXISTING_INFO="$(detect_existing_agent_info)"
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
  # 按智能体类型分发对应的入口内容
  gen_entry_for_agent "${AGENT:-generic}" > "$full"
  if [ -e "$full" ]; then
    echo "  $(green '✓') ${C_GREEN}${ef}${C_RESET} ${label}"
    NEW_AGENT_FILES=$((NEW_AGENT_FILES + 1))
  fi
}

if [ "$AGENT" != "$EXISTING_AGENT" ] || $UPDATE_ENTRY || $FORCE; then
  do_update_entry "$ENTRY_FILE" "$(dim '（已更新/新增）')"

  if [ "$ENTRY_FILE" != "AGENTS.md" ]; then
    do_update_entry "AGENTS.md" "$(dim '（兜底，已更新/新增）')"
  fi
else
  echo "  $(dim '○') ${ENTRY_FILE} $(dim '（智能体未变，默认不更新。用 --update-entry 刷新内容）')"
  echo "  $(dim '○') AGENTS.md $(dim '（兜底，默认不更新）')"
fi

# ── 4) 更新 registry 中的 harnessVersion ─────────────────────

REGISTRY="$H/config/registry.yaml"
if [ -f "$REGISTRY" ]; then
  if grep -q 'harnessVersion:' "$REGISTRY" 2>/dev/null; then
    # 更新已有版本号
    if ! $CHECK; then
      sed -i.bak "s/^  harnessVersion:.*/  harnessVersion: \"${HARNESS_VERSION}\"/" "$REGISTRY"
      rm -f "${REGISTRY}.bak"
    fi
  fi
fi

# ── 5) 汇报 ──────────────────────────────────────────────────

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