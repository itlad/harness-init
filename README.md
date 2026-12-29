<p align="center">
  <img src="icon.png" alt="harness-init logo" width="128" />
</p>

<h1 align="center">harness-init</h1>

<p align="center">
  <strong>AI 是骏马，工程化的结构是缰绳。</strong><br>
  一行命令，为任何项目落地一套成熟的 AI 工程化配置。
</p>

<p align="center">
  🎯 <strong>语言无关</strong>：自动识别 9 种语言生态 · 🤖 <strong>智能体无关</strong>：支持 16 种 AI 编码智能体 + 1 个通用兜底
</p>

<p align="center">
  <a href="https://www.gnu.org/software/bash/"><img src="https://img.shields.io/badge/bash-4%2B-blue" alt="Bash 4+" /></a>
  <a href="https://github.com"><img src="https://img.shields.io/badge/platform-macOS%20%7C%20Linux%20%7C%20Windows-lightgrey" alt="Platform" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-Apache%202.0-blue.svg" alt="License" /></a>
  <a href="#环境要求"><img src="https://img.shields.io/badge/deps-0-green" alt="Zero dependencies" /></a>
</p>

---

## 这是什么？

当你接手一个新项目，或者想给老项目接入 AI 辅助开发时，**harness-init** 一行命令帮你落地一套成熟的 AI 工程化配置——不再每次手动写入口文件、建规范目录、约定开发流程。

```
一行命令建骨架 → AI 自动识别项目类型 → 按类型扫描收集信息 → 生成知识库 + 专属规范
```

它是 **Harness Engineering** 方法论的落地工具——AI 是骏马，工程化的结构是缰绳。

| 没有它                       | 有了它                                   |
| ---------------------------- | ---------------------------------------- |
| 每次新项目手动写入口文件     | 自动检测智能体，生成对应入口文件         |
| AI 开发流程靠口头约定        | 七阶段流程固化在 `.harness/standards/` |
| 只适配一种语言/框架          | 自动识别 9 种生态，后端/前端/全栈通吃    |
| 多个需求并行容易冲突         | worktree 机制，需求间天然隔离            |
| 编码规范从旧项目拷贝或从头写 | AI 匹配语言社区基线，自动生成专属规范    |

---

## 一分钟体验

```bash
# 1. 初始化（自动检测你的 AI 智能体）
bash scripts/harness.sh init

# 2. 让 AI 扫描项目并填充项目信息
#    在 AI 会话里说：
#    "初始化 harness"
```

AI 会自动：识别项目类型 → 扫描框架/构建系统/依赖 → 生成注册表和知识库 → 匹配规范基线 → **智能定制专属规范** → 写入入口文件。

完成！试试在 AI 会话里说 `创建需求 测试一下`。

---

## 项目类型全覆盖

| 项目类型    | 举例                                                      | harness-init 自适应                             |
| ----------- | --------------------------------------------------------- | ----------------------------------------------- |
| ☕ 后端服务 | Java/Spring Boot、Go/Gin、Python/FastAPI、Node.js/Express | 自动识别语言/框架，收集端口、ORM、MQ、数据库等  |
| 🎨 前端应用 | React、Vue、Angular、Next.js、Nuxt                        | 自动识别框架，收集 devServer、构建工具、UI 库等 |
| 🔀 全栈项目 | Spring Boot + React、Express + Vue                        | 前后端分别识别，混合登记在一个 registry 中      |
| 📱 移动端   | React Native、Flutter、原生 iOS/Android                   | 识别平台与框架，登记平台版本基线                |
| 📦 库 / CLI | npm package、Go CLI、Python lib                           | 识别入口/导出，按库项目的标准登记               |

> 详细的语言→规范基线、构建系统→常用命令、框架→目录结构映射见 [`references/language-baselines.md`](references/language-baselines.md)。

---

## 使用方式

### 方式一：AI 会话触发（推荐 ⭐）

在 AI 编码助手里说：

| 你说                                   | AI 做什么                                                                                        |
| -------------------------------------- | ------------------------------------------------------------------------------------------------ |
| `初始化 harness`                     | 检测智能体 → 建骨架 → 识别项目类型 → 按类型扫描 → 填充注册表 → 智能定制规范 → 生成入口文件 |
| `为 ~/my-project 落地 AI 工程化配置` | 同上，以指定目录为目标                                                                           |
| `harness-init 一下`                  | 简写，目标 = 当前目录                                                                            |

> 💡 **目标目录默认当前目录**，AI 不会反复问你"在哪个目录"。

### 方式二：命令行

```bash
bash scripts/harness.sh init [目标目录] [选项]
```

| 选项                       | 说明                                |
| -------------------------- | ----------------------------------- |
| *(无)*                   | 自动判断单/多仓库，自动检测智能体   |
| `--single` / `--multi` | 强制指定形态                        |
| `--multi-depth <N>`      | 多仓库扫描深度（默认 3）            |
| `--agent <name>`         | 指定智能体（如 `--agent cursor`） |
| `--list-agents`          | 列出所有支持的智能体                |
| `--version`              | 显示版本号                          |

**幂等安全**：重复执行只补齐缺失文件。

### 日常维护命令

```bash
bash scripts/harness.sh status          # 查看状态（需求进度/worktree/git）
bash scripts/harness.sh validate        # 校验配置完整性
bash scripts/harness.sh doctor --quick  # 快速诊断
bash scripts/harness.sh update --check  # 检查模板更新
bash scripts/harness.sh uninstall       # 安全卸载（默认预览，--force 执行）
```

---

## 落地后怎么用？

初始化完成后，日常开发只需用触发语驱动七阶段流程：

```
创建需求 → 分析 → 人工审阅 → 实现 → 测试 → 提交 → 归档
```

| 触发语                  | 阶段 | 说明                                                                         |
| ----------------------- | ---- | ---------------------------------------------------------------------------- |
| `创建需求` / `创建` | 创建 | 按模板生成需求文件（AI 自动填入创建人/创建时间）；加 `多资源` 生成目录格式 |
| `分析`                | 分析 | 无参数并行分析所有独立需求；有依赖按拓扑序                                   |
| （人工审阅）            | 审阅 | 确认分析结果，审阅通过前不动代码                                             |
| `实现`                | 实现 | 建 worktree → 按拆解实现                                                    |
| `测试`                | 测试 | 按需求测试流程自测                                                           |
| `提交`                | 提交 | 一键提交 + push（Conventional Commits）                                      |
| `归档`                | 归档 | 删除远程分支 → 移除 worktree → 归档需求文档                                |

**典型场景**：接入新需求 / 多需求依赖 / 带资源文件（图片、PDF）/ 前后端混合项目集。

---

## 智能体自适应（16 种 + 1）

脚本自动检测当前 AI 编码智能体并生成对应入口文件，始终额外生成 `AGENTS.md` 作为跨平台兜底。

| 智能体         | 入口文件                            | 智能体   | 入口文件              |
| -------------- | ----------------------------------- | -------- | --------------------- |
| Claude Code    | `CLAUDE.md`                       | Qoder    | `QODER.md`          |
| Cursor         | `.cursorrules`                    | Cody     | `.cody/rules.md`    |
| GitHub Copilot | `.github/copilot-instructions.md` | Trae     | `TRAE.md`           |
| Windsurf       | `.windsurfrules`                  | Amazon Q | `.amazonq/rules.md` |
| Cline          | `.clinerules`                     | Gemini   | `.gemini/rules.md`  |
| Aider          | `CONVENTIONS.md`                  | Augment  | `.augment/rules.md` |
| Codex          | `AGENTS.md`                       | Continue | `.continuerc.json`  |
| CodeBuddy      | `CODEBUDDY.md`                    | Replit   | `.replit`           |

> 完整检测方式见 [`references/agents.md`](references/agents.md)。

---

## 生成物目录结构

```
<你的项目>/
├── <AI 入口文件>                    ← 依智能体自动检测（如 CLAUDE.md / .cursorrules / CODEBUDDY.md …）
├── AGENTS.md                          ← 跨平台兜底入口
└── .harness/
    ├── progress.md                    ← 活文档：进度/待办
    ├── config/
    │   └── registry.yaml              ← 机器可读注册表
    ├── knowledge/                     ← 项目总览/架构/模块清单
    ├── standards/
    │   ├── team-standard.md           ← 团队规范（AI 智能定制）
    │   ├── ai-workflow.md             ← 七阶段流程详解
    │   ├── git-worktree.md            ← 并行开发约定
    │   └── harness-usage.md           ← 使用说明
    ├── scripts/git-worktree.sh        ← worktree 一键管理
    ├── requirements/                  ← 原始需求
    ├── analysis/                      ← AI 分析产出
    └── checkpoints/                   ← 阶段存档
```

---

## 设计原则

- ✅ 只落地 AI 工程化配置，不改业务代码
- ✅ 扫描阶段只读项目源码
- ✅ 先检测后收集：识别项目类型 → 按类型收集 → 不适用标记 N/A
- ✅ 规范智能定制：语言 → 规范基线，框架 → 目录结构，构建系统 → 常用命令
- ✅ 不确定时标记 `<待确认>`，不猜填
- ✅ 不写入密钥、内网地址等敏感信息
- ❌ 不顺手重构、不扩展需求范围

### .harness/ 的版本管理

建议将 `.harness/` 提交到 git 仓库，作为项目工程化规范的一部分进行版本管理。
以下文件可选择性加入 `.gitignore`（运行时状态，非规范定义）：

- `.harness/progress.md` — 运行时进度，每个开发者状态不同
- `.harness/checkpoints/` — 阶段存档，频繁变更的历史记录

## 形态说明

| 形态             | 适用场景                | 例子                                               |
| ---------------- | ----------------------- | -------------------------------------------------- |
| **single** | 单 git 仓库，内部多模块 | 一个 monorepo，多个 package / module               |
| **multi**  | 多 git 仓库项目集       | `~/projects/` 下有 backend + frontend 等多个仓库 |

脚本自动判断：目标下含 `.git` 的子目录 → multi，否则 → single。

## 环境要求

| 平台                    | 需要                                                      | 说明                               |
| ----------------------- | --------------------------------------------------------- | ---------------------------------- |
| **macOS / Linux** | Bash 4+（macOS 需 `brew install bash`；Linux 系统自带） | 通过包管理器安装                   |
| **Windows**       | Git for Windows（推荐）或 WSL                             | 已安装 git 的用户通常已装 Git Bash |

- 零外部依赖，无需 Python / Node.js
- 无需网络（首次 clone 除外）

---

## 更多资源

| 文档                                                                    | 内容                         |
| ----------------------------------------------------------------------- | ---------------------------- |
| [`SKILL.md`](SKILL.md)                                                 | AI 执行步骤（给 AI 看的）    |
| [`references/language-baselines.md`](references/language-baselines.md) | 语言/框架/构建系统完整映射表 |
| [`references/agents.md`](references/agents.md)                         | 16 种智能体检测方式          |
| [`docs/troubleshooting.md`](docs/troubleshooting.md)                   | 故障排除指南                 |
| [`docs/CONTRIBUTING.md`](docs/CONTRIBUTING.md)                         | 贡献指南                     |
| [`docs/examples.md`](docs/examples.md)                                 | 使用示例（场景 walkthrough） |
| [`CHANGELOG.md`](CHANGELOG.md)                                         | 版本变更记录                 |

## 许可证

[Apache License 2.0](LICENSE)
