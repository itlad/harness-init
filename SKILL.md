---
name: harness-init
description: 为项目快速落地 AI 工程化配置——生成 .harness/ 骨架、16 种智能体入口文件（CLAUDE.md/.cursorrules 等）与团队开发规范，支持单/多仓库。当用户说「初始化 harness」「落地 AI 工程化配置」「为 <项目> 建 harness」「harness-init 一下」「列出支持的智能体」「harness-init 版本」时触发。
license: Apache-2.0
compatibility: Designed for Claude Code（或兼容产品）。需要 bash 4+（macOS 建议 brew install bash）与 git；零外部依赖（无需 Python/Node.js）；提供 bash 与 PowerShell 两种 CLI 实现；Windows 需 Git Bash 或 WSL。
metadata:
  author: itlad/harness-init
  version: "1.1.0"
allowed-tools: Bash Read Write Edit
---
# harness-init

为「新项目」快速落地 AI 工程化配置：生成根级 `.harness/` + AI 入口文件（16 种具名智能体 + 1 个通用兜底），支持单/多仓库项目。
让 AI 后续按「创建 → 分析 → 审阅 → 实现 → 测试 → 提交 → 归档」七阶段统一处理需求。

> **自包含**：复制整个 `harness-init` 目录即可开箱使用，不依赖外部路径。

## 触发场景

当用户说以下任一触发语时，按本文 AI 执行步骤操作：

- **初始化 harness** / **落地 AI 工程化配置** / **为 `<项目>` 建 harness** / **harness-init 一下** / **新项目/新仓库组上线前搭 AI 工作区**
- 目标目录默认为当前工作目录，也可在触发语中直接指定（如"为 ~/my-project 落地 AI 工程化配置"）
- **如果目标目录已有 `.harness/` 目录，跳过第 1 步，直接从第 2 步（扫描填充）开始**
- 用户说「列出支持的智能体」时，执行 `bash scripts/harness.sh init --list-agents` 并展示结果，不需走完整初始化流程
- 用户询问版本时，执行 `bash scripts/harness.sh --version`

## 目录结构

- `SKILL.md` — 本文件；`README.md` — 面向人的使用手册
- `scripts/harness.sh` — CLI 统一入口（`harness init|status|validate|doctor|update|uninstall`）
- `scripts/lib/` — `harness-common.sh`（公共库）；`scripts/libexec/` — 子命令实现（对标 pyenv）
- `references/` — 按需加载的参考（`agents.md` / `language-baselines.md`）
- `assets/` — 输出资产（`standards/` + `analysis/` + `requirements/` + `assets/scripts/git-worktree.sh`），原样复制到目标项目
- `docs/` — 详细文档（`troubleshooting.md` / `examples.md` / `CONTRIBUTING.md`）

## 智能体自适应

脚本自动检测当前 AI 智能体（环境变量 → 配置目录/入口文件 → 当前目录配置 → 进程树 → 兜底），生成对应入口文件 + `AGENTS.md` 兜底。也可 `--agent` 手动指定。共支持 16 种具名智能体 + 1 个通用兜底（generic）。详见 [`references/agents.md`](references/agents.md)。

## 使用方式

> 本文件后续出现的 `scripts/harness.sh` 均相对本 skill 根目录（即 `SKILL.md` 所在目录）；执行时以该目录为基准解析为绝对路径。

```bash
bash scripts/harness.sh init [<目标项目根>] [--single|--multi] [--multi-depth <N>] [--agent <智能体>]
```

> 目标默认当前目录；形态/智能体参数可选（自动判断）；幂等安全。`--multi-depth` 仅接受正整数（1-99）。
> 其他子命令：`harness status|validate|doctor|update|uninstall`，均支持 `--help` 查看选项。

## 形态判断

| 形态       | 场景                       | 判定                                                                      |
| ---------- | -------------------------- | ------------------------------------------------------------------------- |
| `single` | 单 git 仓库（含 monorepo） | 目标下无含 `.git` 的子目录                                              |
| `multi`  | 多 git 仓库项目集          | 目标下存在含 `.git` 的子目录（默认深度 3，通过 `--multi-depth` 调整） |

## 落地后的开发流程

七阶段：`创建需求` → `分析` → （人工审阅）→ `实现` → `测试` → `提交` → `归档`。
每阶段由触发语开启，详细规则见生成后的 `standards/ai-workflow.md`。

---

## AI 执行步骤（触发后按序执行，一次做完，不要中途停下来问）

### 1. 建骨架

**智能体识别（关键）**：你（AI）需要根据当前运行环境判断自己是什么智能体，通过 `--agent` 参数传给脚本。不要盲目信任脚本的自动检测——脚本只能检测环境变量和已有配置目录，某些智能体可能不设置环境变量，导致检测失败。16 种具名智能体与通用兜底的完整对照表（含 `--agent` 参数、入口文件、检测方式与切换命令）见 [`references/agents.md`](references/agents.md)；无法确定时不传该参数，交由脚本自动检测。

如果用户在触发语中明确指定了智能体（如"用 Cursor 初始化 harness"），以用户指定的为准（`--agent cursor`）。
深嵌套多仓库项目（如 `group/subgroup/service/.git`）使用 `--multi-depth 4` 或更大值确保全部检测到。

执行脚本（默认：`bash scripts/harness.sh init`；指定目录：`bash scripts/harness.sh init <目标目录>`），或确认目标已有骨架（`.harness/` 存在）后跳过。目标目录取当前工作目录（skill 触发时的 cwd）；触发语中已指定目录时用指定目录。脚本路径：取 SKILL.md 所在目录，拼接 `scripts/harness.sh`（见「使用方式」的路径约定）。

**已有入口文件处理**：脚本会自动检测——如果项目已有自己写的 `CLAUDE.md` / `.cursorrules` 等入口文件（非 harness 生成），脚本将其备份为 `<原名>.harness-backup-<时间戳>`，并提示用户将原有约定合并到新入口或 `team-standard.md` §0。AGENTS.md 兜底则由 harness 直接生成。

骨架含**可复制通用文件**（standards/team-standard、ai-workflow、git-worktree、scripts/git-worktree.sh、requirements/README、analysis/README）与**待填充骨架**（入口文件、progress.md、harness-usage、registry.yaml、knowledge/ 三件套、checkpoints/YYYYMMDD-harness-init）。

### 2. 扫描目标项目，填充 `config/registry.yaml`

> **先加载** [`references/language-baselines.md`](references/language-baselines.md) 到上下文（含构建文件→语言生态、框架→目录结构、构建系统→常用命令、项目类型判定），再开始扫描。

#### 2.1 检测项目类型

先扫描每个开发单元（multi：每个含 `.git` 的仓库；single：仓库内独立启动/部署单元）。

**构建文件 → 语言生态映射**：参见 [`references/language-baselines.md`](references/language-baselines.md)。同时检查 monorepo 工具（`nx.json` → Nx / `turbo.json` → Turborepo / `lerna.json` → Lerna / `pnpm-workspace.yaml` → pnpm workspace）。

进一步确认 projectType（backend / frontend / fullstack / mobile / library / cli）的方法参见 [`references/language-baselines.md` §项目类型进一步确认](references/language-baselines.md)。

#### 2.2 收集通用字段

- `name`（目录名）、`displayName`、`description`
- `projectType`、`language`、`framework`、`buildSystem`、`testFramework`、`businessDomain`

#### 2.3 按项目类型收集条件字段

按 projectType 选填以下字段，**无法确定的字段标记 `<待确认>`（而非 N/A）**：

- **后端**：port、entryPoint、namespace、database、orm、cache、mq
- **前端**：devServer、entryPoint、buildOutputDir、uiLibrary
- **移动端**：platform（iOS/Android/Flutter/React Native）、minOSVersion、buildTool
- **库/CLI**：entryPoint、buildOutputDir
- **全栈**：合并后端 + 前端字段，各部分标注所属子项目

标记为 `<待确认>` 的字段将在汇报中列出，提示用户手动确认。确定为不适用的标记 `N/A`。

#### 2.4 设置元数据

- `totalUnits` = 单元总数；`basePath` = 项目绝对路径；`harnessVersion` 由脚本自动填入。

### 3. 生成 `knowledge/`

**数据来源**：`config/registry.yaml`（单元清单、技术栈、项目类型）+ 实际扫描源码目录结构 + 构建配置文件（`pom.xml` / `package.json` / `go.mod` / `Cargo.toml` 等）。

- 按 `projects-catalog.md` 骨架填表（按业务域分组；前端/后端混合时明确标注）
- 按 `architecture.md` 骨架填拓扑、通讯方式、典型链路、版本特例。**如果项目结构不标准**，在「版本特例/遗留」小节详细说明实际布局，不强行套用标准模板
- 按 `project-overview.md` 骨架填业务域与技术栈总览

### 4. 智能定制与收尾

#### 4.1 替换占位符

所有待填充文件中 `<N>` → 实际数量；`<today>` → 当天日期；`<项目名>` → 从目录/registry 推断。同步更新入口文件（按智能体格式：Markdown/JSON/TOML）与 AGENTS.md 兜底（始终 Markdown）。

#### 4.2 智能定制 `team-standard.md`

参照 [`references/language-baselines.md`](references/language-baselines.md) 中的映射表：

- **§0**：按「语言 → 规范基线」填代码规范基线；按「构建系统 → 常用命令」填实际命令；其余字段从 registry 读取
- **§1**：按「语言 → 命名示例」写入具体命名示例（各 2-3 个）
- **§2**：按「框架 → 标准目录结构」写入项目实际的标准目录结构
- **§3-§7**：按 registry 中的实际情况逐节判断——
  - 适用的领域：补充具体框架/工具名称（如日志门面名称、鉴权中间件名称）
  - 不适用的领域：标注 **"本项目当前不适用"** 并**保留正文框架**（不删除），以便后续项目演进时启用
- **§8**：按 registry 中各仓库实际默认分支（通过 `git symbolic-ref refs/remotes/origin/HEAD` 检测）替换「master 或 main」
- **§9**：如果项目存在非标准结构的单元（如遗留框架版本、非标准目录结构、共享核心模块），在此登记具体差异与处理要求；如无则标注「暂无特例」
- **§10**：无需定制（全项目通用默认禁止项）
- **§11**：按 projectType 保留适用子节：
  - `backend` → 保留 11.1
  - `frontend` → 保留 11.2
  - `fullstack` → 保留 11.1 + 11.2 + 11.3
  - `mobile` → 保留 11.5
  - `library` / `cli` → 保留 11.4

#### 4.3 定制入口文件

- **Markdown 入口**（CLAUDE.md / .cursorrules / CODEBUDDY.md …）：入口文件的「常用命令」区域填入构建/测试/启动的实际命令
- **JSON 入口**（`.continuerc.json`，Continue 智能体）：更新 `systemMessage` 字段中的命令段落（保持 JSON 结构完整）
- **TOML 入口**（`.replit`，Replit 智能体）：更新注释中的 `build`/`test`/`run` 行
- 多单元项目：列出各单元的项目类型和技术栈摘要（来自 registry）
- 前端项目：补充 devServer 地址、UI 组件库信息

#### 4.4 校验与收尾

- checkpoint 补关键事实（共享设施、遗留特例、检测到的智能体、各单元项目类型）
- 校验：registry 单元数 == totalUnits；引用的路径/入口与源码一致；不把密钥、内网地址写入任何文件
- team-standard.md §0 不含有 `<占位>`（N/A 除外）；常用命令已填真实可执行命令
- 入口文件与 team-standard.md §0 信息一致
- **自动校验**：运行 `bash scripts/harness.sh validate <目标>` 做完整性校验，运行 `bash scripts/harness.sh doctor <目标> --fix` 自动修复可修复项

### 5. 汇报

1. **一句话总结**：形态、智能体及入口文件、落了多少单元、harness-init 版本
2. **待确认项**（如有）：列出所有标记为 `<待确认>` 的字段，提示用户手动确认
3. **下一步**：放需求文档说「分析」

## 场景对照

- 多仓库项目集接入 → 默认 / `--multi`，逐仓库登记，worktree 并行规范直接生效
- 单个项目单独建 → `--single`
- 指定智能体 → `--agent cursor` 生成 `.cursorrules`
- 查看支持的智能体 → `--list-agents`
- 更新资产模板 → 覆盖 `assets/` 对应文件，脚本自动取最新版
- 已有 AI 配置的项目 → 脚本自动备份旧入口文件，提示用户合并
- 卸载 Harness 配置 → `harness uninstall`（默认预览，`--force` 确认执行）

更完整的端到端 walkthrough 见 `docs/examples.md`。

## 禁忌

- 不为「看起来更规整」顺手重构目标项目代码，只落 harness 配置
- 扫描阶段只读不改目标项目源码（骨架可改，代码不动）
- 不确定哪个目录是开发单元时：multi 看 `.git`，single 看项目入口/启动单元（看构建文件与入口文件判断），不要猜
- 不确定的字段标记 `<待确认>`，不得猜填
- 不主动删除已部署的 harness 配置，除非用户明确要求卸载（使用 `harness uninstall`）

## 遇到问题时

最高频问题的速查要点。完整排错手册见 `docs/troubleshooting.md`。

- **脚本执行失败**：检查 Bash 版本（需 4+，macOS 用 `brew install bash`）、git 是否安装、`assets/` 目录是否完整
- **目标目录不存在**：创建目录后再执行，或确认路径拼写
- **项目类型无法确定**：标记为 `<待确认>`，在汇报中列出，请用户确认
- **已有入口文件冲突**：脚本自动备份为 `<原名>.harness-backup-<时间戳>`，提示用户合并
- **多仓库检测不全**：使用 `--multi-depth` 增大扫描深度（默认 3）
- **已有 `.harness/` 但不完整**：重新运行 `harness init`（幂等，只补齐缺失文件）
