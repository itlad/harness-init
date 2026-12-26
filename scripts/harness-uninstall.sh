#!/usr/bin/env bash
# harness-uninstall.sh —— 移除 Harness 配置
# 从目标项目移除 .harness/ 目录及相关 AI 入口文件。
# 默认安全模式：仅预览，需 --force 确认执行。
#
# 用法：
#   bash harness-uninstall.sh [<目标项目根>] [选项]
#     不带 <目标项目根> 时默认以当前目录为目标。
#
# 选项：
#   --dry-run         预览模式：只显示将要删除的内容，不实际执行（默认行为）
#   --force           确认卸载：实际删除 .harness/ 目录和入口文件
#   --keep-backup     保留入口文件备份（默认在 --force 下自动备份）
#   --no-backup       不备份入口文件，直接删除
#   --help            显示此帮助
#   --version         输出版本号
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/lib/harness-common.sh"

show_help() {
  cat <<'HELPEOF'
harness-uninstall.sh —— 移除 Harness 配置

从目标项目移除 .harness/ 目录及相关 AI 入口文件。

用法：
  bash harness-uninstall.sh [<目标项目根>] [选项]

选项：
  --dry-run     预览模式：只显示将要删除的内容（默认行为）
  --force       确认卸载：实际执行删除操作
  --no-backup   不备份入口文件，直接删除
  --help        显示此帮助
  --version     输出版本号

安全机制：
  - 默认 --dry-run，不传 --force 不会删除任何内容
  - --force 下自动备份非 harness 生成的入口文件（加 .harness-backup-<时间戳> 后缀）
  - 用 --no-backup 跳过备份
HELPEOF
  exit 0
}

TARGET=""
DRY_RUN=true
FORCE=false
NO_BACKUP=false

for a in "$@"; do
  case "$a" in
    --help)      show_help ;;
    --version)   print_version; exit 0 ;;
    --dry-run)   DRY_RUN=true ;;
    --force)     FORCE=true; DRY_RUN=false ;;
    --no-backup) NO_BACKUP=true ;;
    *)           TARGET="$a" ;;
  esac
done

[ -n "$TARGET" ] || TARGET="$PWD"
mkdir -p "$TARGET" 2>/dev/null || true
TARGET="$(cd "$TARGET" 2>/dev/null && pwd)" || { echo "✗ 无法访问目标目录：${TARGET}"; exit 1; }

H="$TARGET/.harness"

if [ ! -d "$H" ]; then
  echo "· 目标目录没有 .harness/（无需卸载）"
  exit 0
fi

# ── 收集所有入口文件 ──────────────────────────────────────────

collect_entries() {
  ENTRIES_TO_REMOVE=""
  # 文件形态入口
  for pattern in $(get_all_entry_patterns); do
    if [ -f "$TARGET/$pattern" ]; then
      ENTRIES_TO_REMOVE="${ENTRIES_TO_REMOVE}${pattern}
"
    fi
  done
  # 目录形态入口
  for pattern in $(get_all_dir_entry_patterns); do
    if [ -f "$TARGET/$pattern" ]; then
      ENTRIES_TO_REMOVE="${ENTRIES_TO_REMOVE}${pattern}
"
    fi
  done
  # 去重
  ENTRIES_TO_REMOVE="$(echo "$ENTRIES_TO_REMOVE" | sort -u | sed '/^$/d')"
}

collect_entries

# ── 计算大小 ──────────────────────────────────────────────────

HARNESS_SIZE=""
if command -v du >/dev/null 2>&1; then
  HARNESS_SIZE=$(du -sh "$H" 2>/dev/null | awk '{print $1}')
fi

# ── 预览 / 执行 ──────────────────────────────────────────────

echo "█ harness-uninstall v${HARNESS_VERSION} → ${TARGET}"
echo

if $DRY_RUN; then
  echo "$(yellow '── 预览模式（--dry-run）—— 以下内容将被删除：')"
  echo
  echo "  $(red '✗') .harness/ 目录 ${HARNESS_SIZE:+(${HARNESS_SIZE})}"
  echo "          → ${H}"

  if [ -n "$ENTRIES_TO_REMOVE" ]; then
    echo
    echo "  $(yellow '⚠') AI 入口文件："
    while IFS= read -r ef; do
      [ -z "$ef" ] && continue
      echo "          → ${TARGET}/${ef}"
    done <<< "$ENTRIES_TO_REMOVE"
  fi

  # 检查是否有 .worktrees 目录
  if [ -d "$TARGET/.worktrees" ]; then
    echo
    echo "  $(yellow '⚠') .worktrees/ 目录存在（含活跃 worktree）："
    echo "          → ${TARGET}/.worktrees"
    echo "          $(dim '（请先归档或手动清理 worktree 后再卸载）')"
  fi

  echo
  echo "  $(dim '以上为预览。确认无误后执行：')"
  echo "  $(bold 'bash scripts/harness-uninstall.sh --force')"
  echo
  exit 0
fi

if $FORCE; then
  # ── 安全检查：有活跃 worktree 时警告 ──────────────────────
  SKIP_WORKTREE_CHECK=false
  if [ -d "$TARGET/.worktrees" ]; then
    WT_COUNT=$(find "$TARGET/.worktrees" -type d -name '.git' 2>/dev/null | wc -l | tr -d ' ')
    if [ "$WT_COUNT" -gt 0 ]; then
      echo "$(yellow '⚠ 警告')：检测到 ${WT_COUNT} 个活跃 worktree（${TARGET}/.worktrees）"
      echo "  建议先归档活跃需求或手动清理 worktree 后再卸载。"
      echo "  继续卸载不会删除 .worktrees/，但 .harness/ 中的引用将丢失。"
      echo
    fi
  fi

  # ── 备份入口文件 ──────────────────────────────────────────
  BACKUP_TS=$(date +%Y%m%d-%H%M%S)
  BACKUP_COUNT=0

  if [ -n "$ENTRIES_TO_REMOVE" ] && ! $NO_BACKUP; then
    echo "$(cyan '── 备份入口文件')"
    echo
    while IFS= read -r ef; do
      [ -z "$ef" ] && continue
      local full="$TARGET/$ef"
      # 检查是否 harne 生成的（含"统一工作区"特征）
      if [ -f "$full" ] && ! grep -q '统一工作区' "$full" 2>/dev/null; then
        cp "$full" "${full}.harness-backup-${BACKUP_TS}"
        echo "  $(green '✓') 已备份 ${ef} → ${ef}.harness-backup-${BACKUP_TS}"
        BACKUP_COUNT=$((BACKUP_COUNT + 1))
      fi
    done <<< "$ENTRIES_TO_REMOVE"
    [ "$BACKUP_COUNT" -eq 0 ] && echo "  $(dim '·') 入口文件均为 harness 生成，无需备份"
    echo
  fi

  # ── 删除入口文件 ──────────────────────────────────────────
  echo "$(cyan '── 移除入口文件')"
  echo
  ENTRY_REMOVED=0
  if [ -n "$ENTRIES_TO_REMOVE" ]; then
    while IFS= read -r ef; do
      [ -z "$ef" ] && continue
      rm -f "$TARGET/$ef"
      echo "  $(green '✓') 已移除 ${ef}"
      ENTRY_REMOVED=$((ENTRY_REMOVED + 1))
    done <<< "$ENTRIES_TO_REMOVE"
  fi
  [ "$ENTRY_REMOVED" -eq 0 ] && echo "  $(dim '·') 无入口文件需移除"
  echo

  # ── 删除 .harness/ ────────────────────────────────────────
  echo "$(cyan '── 移除 .harness/')"
  echo
  rm -rf "$H"
  echo "  $(green '✓') 已移除 .harness/ 目录 ${HARNESS_SIZE:+(${HARNESS_SIZE})}"
  echo

  echo "$(green '✓ 卸载完成。')"
  if [ "$BACKUP_COUNT" -gt 0 ]; then
    echo "  已备份 ${BACKUP_COUNT} 个非 harness 生成的入口文件（后缀 .harness-backup-${BACKUP_TS}）"
  fi
  if [ -d "$TARGET/.worktrees" ]; then
    echo "  $(yellow '⚠') .worktrees/ 目录保留，请手动清理：rm -rf ${TARGET}/.worktrees"
  fi
  echo
fi