#!/usr/bin/env bash
# harness —— Harness Engineering CLI 统一入口
#
# 用法：bash harness.sh <子命令> [选项] [目标目录]
#       bash harness.sh --version | --help
#
# 每个子命令对应一个独立的可执行脚本，位于 libexec/ 下。
# 派发模式参考 pyenv/rbenv/nodenv 的 libexec 设计。
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/lib/harness-common.sh"

CMD="${1:-}"
shift 2>/dev/null || true

# ── 内置命令 ──
case "$CMD" in
  ""|--help|-h)
    cat <<HELP
█ harness v${HARNESS_VERSION}

用法: harness.sh <子命令> [选项] [目标目录]

子命令:
  init       初始化 AI 工程化配置
  status     查看工作区状态
  validate   校验配置完整性
  doctor     诊断与修复
  update     更新模板资产
  uninstall  安全卸载配置

全局选项:
  --version   显示版本号
  --help      显示此帮助

运行 harness.sh <子命令> --help 查看子命令详细选项。

示例:
  harness.sh init                              # 当前目录初始化
  harness.sh init ~/my-project --multi         # 指定目录，多仓库
  harness.sh status --short                    # 精简状态
  harness.sh validate --strict                 # 严格校验
  harness.sh doctor --fix                      # 诊断并自动修复
  harness.sh update --check                    # 预览更新
  harness.sh uninstall                         # 预览卸载（需 --force 确认）
HELP
    exit 0
    ;;
  --version|-V)
    print_version
    exit 0
    ;;
esac

# ── 派发到 libexec ──
CMD_PATH="${SCRIPT_DIR}/libexec/harness-${CMD}.sh"
if [ -x "$CMD_PATH" ]; then
  exec "$CMD_PATH" "$@"
elif [ -f "$CMD_PATH" ]; then
  exec bash "$CMD_PATH" "$@"
else
  echo "✗ 未知子命令：${CMD}" >&2
  echo "  运行 harness.sh --help 查看可用命令。" >&2
  exit 1
fi
