#!/usr/bin/env bash
# harness init —— 初始化 AI 工程化配置
# 可独立执行：bash libexec/harness-init.sh [选项]
# 也可通过派发器：harness.sh init [选项]
#
# 用法：
#   harness.sh init [<目标项目根>] [--single|--multi] [--agent <智能体>] [--list-agents]
#     不带 <目标项目根> 时默认以「当前目录」为目标项目根。
#     --single  单 git 仓库（仓库内部按模块/分包组织）
#     --multi   多 git 仓库（每仓库一个开发单元；可配合 --multi-depth 设置扫描深度）
#     --multi-depth <N>  多仓库扫描的最大深度（默认 3）
#     --agent   指定目标 AI 智能体（用 --list-agents 查看）
#     --list-agents  列出支持的智能体及其入口文件。
# 幂等：重复执行只补齐缺失文件，不覆盖已存在内容。
set -euo pipefail

CMD_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${CMD_DIR}/../lib/harness-common.sh"

# ── 帮助 ──
if [[ "${1:-}" == "--help" || "${1:-}" == "-h" ]]; then
  cat <<HELP
harness init —— 初始化 AI 工程化配置

用法: harness.sh init [目标目录] [选项]

选项:
  --single            单仓库模式（仓库内多个模块/分包）
  --multi             多仓库模式（每个仓库一个开发单元）
  --multi-depth <N>   多仓库扫描深度（默认 3）
  --agent <name>      指定 AI 智能体（用 --list-agents 查看）
  --list-agents       列出所有支持的智能体

示例:
  harness.sh init                              # 当前目录，自动检测
  harness.sh init ~/my-project --multi         # 指定目录，多仓库
  harness.sh init ~/my-project --agent cursor  # 指定智能体
  harness.sh init --list-agents                # 查看智能体列表
HELP
  exit 0
fi

TPL="${CMD_DIR}/../../assets"
[ -d "$TPL/standards" ] || { echo "✗ assets/ 缺失：请完整复制 harness-init 目录（含 assets/）"; exit 1; }

# ── 参数解析 ──
MODE=""; TARGET=""; AGENT=""; MULTI_DEPTH=3
for a in "$@"; do
  case "$a" in
    --single)      MODE="single" ;;
    --multi)       MODE="multi"  ;;
    --list-agents) list_agents; exit 0 ;;
    --version)     print_version; exit 0 ;;
    --multi-depth) MULTI_DEPTH="__next_depth__" ;;
    --agent)       AGENT="__next__" ;;
    *)
      if [ "$AGENT" = "__next__" ]; then AGENT="$a"
      elif [ "$MULTI_DEPTH" = "__next_depth__" ]; then MULTI_DEPTH="$a"
      else TARGET="$a"; fi
      ;;
  esac
done
[ "$AGENT" = "__next__" ] && { echo "✗ --agent 需要指定智能体名称（用 --list-agents 查看支持的智能体）"; exit 1; }
[ "$MULTI_DEPTH" = "__next_depth__" ] && { echo "✗ --multi-depth 需要指定一个数字"; exit 1; }
# 验证 --multi-depth 的值是正整数
[[ "$MULTI_DEPTH" =~ ^[1-9][0-9]*$ ]] || { echo "✗ --multi-depth 需要一个正整数（1-99），不支持: ${MULTI_DEPTH}"; exit 1; }

[ -n "$TARGET" ] || { TARGET="$PWD"; echo "· 未指定目录，默认以当前目录为目标：$TARGET"; }
mkdir -p "$TARGET"; TARGET="$(cd "$TARGET" && pwd)"

if [ -z "$MODE" ]; then
  if is_multi_mode_depth "$TARGET" "$MULTI_DEPTH"; then MODE="multi"; else MODE="single"; fi
fi

# 智能体检测
if [ -z "$AGENT" ]; then
  AGENT="$(detect_agent "$TARGET")"
  echo "· 自动检测到智能体：${AGENT}"
else
  if ! is_valid_agent "$AGENT"; then
    echo "✗ 未知智能体：${AGENT}（用 --list-agents 查看支持的智能体）"
    exit 1
  fi
  echo "· 指定智能体：${AGENT}"
fi

ENTRY_FILE="$(get_entry_file "$AGENT")"

echo "█ harness v${HARNESS_VERSION} → ${TARGET}（形态：${MODE}，入口：${ENTRY_FILE}）"

H="$TARGET/.harness"
for d in config knowledge standards scripts requirements analysis checkpoints; do mkdir -p "$H/$d"; done

# ── 1) 复制通用文件 ──
for f in standards/team-standard.md standards/ai-workflow.md standards/git-worktree.md \
         scripts/git-worktree.sh requirements/README.md analysis/README.md; do
  cp_if_absent "$TPL/$f" "$H/$f" "$f"
done

# ── 1b) Windows 启动器 ──
gen_windows_launcher "$H/scripts" "git-worktree"

# ── 2) 生成需定制骨架 ──

# 入口文件（按智能体类型分发到对应的内容生成器）
gen_if_absent "$ENTRY_FILE" "$TARGET/$ENTRY_FILE" < <(gen_entry_for_agent "$AGENT")

# AGENTS.md 兜底（始终使用 Markdown 格式）
if [ "$ENTRY_FILE" != "AGENTS.md" ]; then
  gen_if_absent "AGENTS.md" "$TARGET/AGENTS.md" < <(gen_entry_content)
fi

# progress.md
gen_if_absent progress.md "$H/progress.md" <<'PROGEOF'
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
> **🟢 自动清理**：每个开发阶段（创建/分析/审阅/实现/测试/提交/归档）结束时，AI 自动：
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
- [ ] [待办示例] 按 `standards/ai-workflow.md` §1.5 推进：创建 → 分析 → 审阅 → 实现 → 测试 → 提交 → 归档。
- [x] [已完成示例] 阶段结束后清除此项，摘要写入 `checkpoints/`。

## 下一步

- 跨单元需求接入：需求文档放 `requirements/YYYYMMDD-<slug>.md`（含「分支名称」），按七阶段触发语推进
  （`standards/ai-workflow.md` §1.5）：创建 → 分析 → 审阅 → 实现 → 测试 → 提交 → 归档。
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
PROGEOF

# harness-usage.md
gen_if_absent "standards/harness-usage.md" "$H/standards/harness-usage.md" < <(gen_usage_content)

# config/registry.yaml
gen_if_absent config/registry.yaml "$H/config/registry.yaml" <<REGEOF
# <项目名> 开发单元注册表（projects registry）
# harnessVersion: <由 harness-init 自动填入>
# 用途：机器可读的开发单元清单（多仓库项目 = 每个 git 仓库一个条目；单仓库项目 = 仓库内模块/启动单元）。
# AI 初始化时自动检测项目类型，按类型填写对应字段，不适用字段标记 N/A 或删除该行。
# ── 多仓库：每仓库一个条目，name=目录名；不同仓库类型可不同（如同时含后端+前端项目）。
# ── 单仓库：按仓库内模块/启动单元粒度登记。

registry:
  harnessVersion: "${HARNESS_VERSION}"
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
      # 移动端：
      # platform: <iOS | Android | Flutter | React Native>
      # minOSVersion: <iOS 15.0 | Android API 26 | N/A>
      # buildTool: <Xcode | Android Studio | fastlane | N/A>
      # 通用：
      testFramework: <Jest | JUnit 5 | pytest | Go testing | N/A>
      businessDomain: <业务域>
      keyDependencies: [<关键依赖>]
REGEOF

# knowledge/ 三件套骨架
gen_if_absent knowledge/projects-catalog.md "$H/knowledge/projects-catalog.md" <<'CATALOGEOF'
# 开发单元目录（projects catalog）

> 由 `config/registry.yaml` 生成，一般无需手改；AI 初始化时按域分组列出全部单元。
> 多仓库项目按业务域分组；单仓库项目按模块/包分组。

<AI 扫描后填充：表格 | 业务域 | 单元 | 项目类型 | 语言/框架 | 说明 |>
CATALOGEOF

gen_if_absent knowledge/architecture.md "$H/knowledge/architecture.md" <<'ARCHEOF'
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
ARCHEOF

gen_if_absent knowledge/project-overview.md "$H/knowledge/project-overview.md" <<'OVERVIEWEOF'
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
按 `standards/ai-workflow.md` §1.5 七阶段触发语：创建 → 分析 → 审阅 → 实现 → 测试 → 提交 → 归档。
OVERVIEWEOF

CHECKPOINT_DATE=$(date +%Y%m%d)
gen_if_absent "checkpoints/${CHECKPOINT_DATE}-harness-init.md" "$H/checkpoints/${CHECKPOINT_DATE}-harness-init.md" <<CPEOF
# Checkpoint ${CHECKPOINT_DATE} — Harness 初始化

- **时间**：<today>
- **harness-init 版本**：${HARNESS_VERSION}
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
- 首次需求接入时验证一整套（创建→分析→审阅→实现→测试→提交→归档）。
CPEOF

echo
echo "完成。骨架已生成于：${H}"
echo "  版本：${HARNESS_VERSION}  智能体：${AGENT}  →  入口文件：${ENTRY_FILE}"
if [ "$ENTRY_FILE" != "AGENTS.md" ]; then
  echo "  + 通用兜底：AGENTS.md"
fi
echo "下一步：由 AI 按本目录 SKILL.md 的步骤扫描项目、填充 registry.yaml 与 knowledge/，并据实更新入口文件/progress.md 的 <占位>。"

# ── 如果目标项目已有自己写的入口文件，备份并提示 ──
check_existing_entry() {
  local ef="${1:-}"
  [ -z "$ef" ] && return
  local full="$TARGET/$ef"
  [ "$ef" = "AGENTS.md" ] && return
  if [ -f "$full" ] && [ -s "$full" ]; then
    if ! grep -q '统一工作区' "$full" 2>/dev/null; then
      local backup="${full}.harness-backup-$(date +%Y%m%d-%H%M%S)"
      cp "$full" "$backup"
      echo
      echo "  ⚠ ${ef} 在 harness-init 前已存在且非 harness 生成。"
      echo "    原文件已备份至：${backup}"
      echo "    请将原文件中的项目约定合并到新的 ${ef} 或 team-standard.md §0 中。"
    fi
  fi
}
check_existing_entry "$ENTRY_FILE"