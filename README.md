# harness-init

> 一行命令，为任何项目落地一套成熟的 AI 工程化配置。
>
> 🎯 **语言无关**：自动识别项目类型（后端 / 前端 / 全栈 / 移动端 / 库 / CLI），自适应收集项目信息。
> 🤖 **智能体无关**：支持 **16 种** AI 编码智能体，自动检测并生成对应入口文件。

[![Bash 4+](https://img.shields.io/badge/bash-4%2B-blue)](https://www.gnu.org/software/bash/)
[![Platform](https://img.shields.io/badge/platform-macOS%20%7C%20Linux%20%7C%20Windows-lightgrey)](https://github.com)
[![License](https://img.shields.io/badge/License-Apache%202.0-blue.svg)](https://www.apache.org/licenses/LICENSE-2.0)
[![Self-contained](https://img.shields.io/badge/deps-0-green)](#环境要求)

---

## 这是什么？

当你接手一个新项目，或者想给老项目接入 AI 辅助开发时，需要做一堆准备工作：写入口文件、建规范目录、约定开发流程、配置并行开发机制……每次从头来一遍，费时且容易漏。

**harness-init** 把这一切打包成了**自包含的模板 + 一键脚本**——它是 **Harness Engineering** 方法论的落地工具。

```
一行命令建骨架 → AI 自动识别项目类型 → 按类型扫描收集信息 → 生成知识库
```

不再需要跟 AI "多轮沟通约定"——规则已经刻在 `.harness/` 里了。

### 你的项目是什么技术栈？

| 项目类型 | 举例 | harness-init 自适应 |
|---------|------|----------------------|
| ☕ 后端服务 | Java/Spring Boot、Go/Gin、Python/FastAPI、Node.js/Express | 自动识别语言/框架，收集端口、ORM、MQ、数据库等 |
| 🎨 前端应用 | React、Vue、Angular、Next.js、Nuxt | 自动识别框架，收集 devServer、构建工具、UI 库等 |
| 🔀 全栈项目 | Spring Boot + React、Express + Vue | 前后端分别识别，混合登记在一个 registry 中 |
| 📦 库 / CLI | npm package、Go CLI、Python lib | 识别入口/导出，按库项目的标准登记 |

### 核心价值

| 没有它 | 有了它 |
|--------|--------|
| 每次新项目手动写入口文件 | 自动检测智能体，生成对应入口文件 |
| AI 开发流程靠口头约定 | 七阶段流程固化在 `.harness/standards/` |
| 只适配一种语言/框架 | 自动识别 8 种生态，后端/前端/全栈通吃 |
| 多个需求并行容易冲突 | worktree 机制，需求间天然隔离 |
| 编码规范从旧项目拷贝或从头写 | AI 匹配语言社区基线，自动生成专属规范 |
| 需求 A 依赖 B 时不知道谁先谁后 | 依赖图 + 拓扑序自动调度 |
| 需求带图片/PDF 无处放 | 支持目录格式，资源文件一起管理 |

> **Harness Engineering**：用工程化的"缰绳"驾驭 AI 的强大能力——不是靠口头约定，而是靠可复制的结构、规范与流程。harness-init 是这套方法论的落地工具。

---

## 快速开始

### 一分钟体验

```bash
# 1. 初始化（自动检测你的 AI 智能体）
bash scripts/harness-init.sh

# 2. 让 AI 扫描项目并填充项目信息
#    在 AI 会话里说：
#    "初始化 harness"
```

AI 会自动：
1. 识别你的项目类型（后端？前端？全栈？库？CLI？）
2. 扫描每个开发单元的框架、构建系统、依赖
3. 生成注册表 `registry.yaml` 和知识库文档
4. 匹配语言对应的社区规范基线，填入 `team-standard.md` §0
5. 按项目类型智能定制 `team-standard.md`：只保留适用的章节，写入语言/框架具体示例
6. 在入口文件中补充项目快照和常用命令（构建/测试/启动）

完成！现在试试在 AI 会话里说 `创建需求 测试一下`。

### 更多示例

```bash
# 指定目标目录
bash scripts/harness-init.sh ~/my-new-project

# 前端项目
bash scripts/harness-init.sh ~/my-react-app

# 多 git 仓库项目集（如 backend + frontend 混合）
bash scripts/harness-init.sh ~/projects --multi

# 指定智能体（比如用 Cursor）
bash scripts/harness-init.sh --agent cursor

# 看看支持哪些智能体
bash scripts/harness-init.sh --list-agents
```

### 环境要求

| 平台 | 需要 | 说明 |
|------|------|------|
| **macOS** | 无 | Bash 4+ 系统自带 |
| **Linux** | 无 | Bash 4+ 系统自带 |
| **Windows** | **Git for Windows**（推荐）或 **WSL** | 已安装 git 的用户通常已装 Git Bash |

- 零外部依赖，无需 Python / Node.js
- 无需网络（首次 clone 除外）
- 不写入任何外部路径或注册表

---

## 使用方式

### 方式一：AI 会话触发（推荐 ⭐）

在 AI 编码助手里说这些触发语：

| 你说 | AI 做什么 |
|------|-----------|
| `初始化 harness` | 检测智能体 → 建骨架 → 识别项目类型 → 按类型扫描 → 填充注册表 → **智能定制规范** → 生成入口文件 |
| `为 ~/my-project 落地 AI 工程化配置` | 同上，以指定目录为目标 |
| `harness-init 一下` | 简写，目标 = 当前目录 |

> 💡 **目标目录默认当前目录**，AI 不会反复问你"在哪个目录"。

### 方式二：命令行

```bash
bash scripts/harness-init.sh [目标目录] [选项]
```

| 选项 | 说明 |
|------|------|
| *(无)* | 自动判断单/多仓库，自动检测智能体 |
| `--single` | 强制单仓库模式 |
| `--multi` | 强制多仓库模式（多项目集） |
| `--agent <name>` | 指定智能体（如 `--agent cursor`） |
| `--list-agents` | 列出所有支持的智能体 |

**幂等安全**：重复执行只补齐缺失文件，已存在的内容不会被覆盖。

> 💡 **日常维护**：初始化后，用以下命令查看状态、校验完整性、诊断问题：
> ```bash
> bash scripts/harness-status.sh          # 查看当前状态（需求进度、worktree、git）
> bash scripts/harness-validate.sh        # 校验配置完整性
> bash scripts/harness-doctor.sh --quick  # 快速诊断
> bash scripts/harness-update.sh --check  # 检查模板是否有更新
> ```

---

## 落地后怎么用？

初始化完成后，`.harness/` 里已经有完整的规范和脚本。日常开发只需用触发语驱动七阶段流程：

```
创建需求 → 分析 → 人工审阅 → 实现 → 测试 → 提交 → 归档
```

### 典型场景

**场景 1：接入一个新需求**

```
👤 你说：创建需求 权益发放优化
🤖 AI：已创建 requirements/20261219-权益发放优化.md，请编辑填写需求内容。

👤 （编辑需求文件，填写背景、功能点、涉及项目……）

👤 你说：分析
🤖 AI：产出 analysis/20261219-权益发放优化/00-总览与任务拆解.md

👤 （审阅分析结果，确认无误）

👤 你说：实现
🤖 AI：setup worktree → 按拆解实现

👤 你说：测试
🤖 AI：按需求测试流程自测

👤 你说：提交
🤖 AI：生成 commit message → commit → push

👤 你说：归档
🤖 AI：删除远程分支 → 移除 worktree → 归档需求文档
```

**场景 2：多需求有依赖关系**

```
需求 A：权益发放优化
需求 B：权益发放开放 API（依赖需求：20261219-权益发放优化）

👤 你说：分析
🤖 AI：发现 2 个需求，B 依赖 A。先分析 A……
        A 分析完成 → A 审阅通过 → B 解除阻塞，开始分析 B……
```

**场景 3：需求带资源文件（设计图、PDF 等）**

```
👤 你说：创建需求 权益发放设计文档 多资源
🤖 AI：已创建 requirements/20261219-权益发放设计文档/README.md
        （目录格式，你可以把设计图、PDF 等放入该目录）
```

**场景 4：前后端混合项目集**

```
项目集：backend/（Spring Boot） + frontend/（React）

👤 你说：初始化 harness
🤖 AI：
  · multi 模式，发现 2 个开发单元
  · backend → Java 17 + Spring Boot 3.2（backend）
  · frontend → TypeScript 5.x + React 18（frontend）
  · team-standard.md §0 分别填写了两套约定（代码规范基线/常用命令/ORM等）
  · §11 保留了 11.1（后端）+ 11.2（前端）+ 11.3（全栈协调）
  · 入口文件填入项目快照表和各单元构建命令
```

**场景 5：智能规范定制——看看 team-standard.md 变成了什么样**

以 React 前端项目为例，AI 初始化后的 `team-standard.md` 不是通用模板，而是：

```markdown
# §0 项目既有约定
| 项目类型 | frontend |
| 语言 / 运行时 | TypeScript 5.x |
| 代码规范基线 | Airbnb Style Guide + Prettier |
| 常用命令 | 构建：npm run build / 测试：npm test / 启动：npm run dev / Lint：npm run lint |

# §1 命名规约
组件 PascalCase：UserProfile、OrderList
Hook camelCase + use 前缀：useUserData、useFetchOrders
常量全大写：API_BASE_URL、MAX_PAGE_SIZE

# §2 代码结构与分层
src/
├── components/    ← 可复用组件
├── pages/         ← 页面级组件（路由入口）
├── hooks/         ← 自定义 Hook
├── services/      ← API 调用封装
├── stores/        ← 状态管理
└── utils/         ← 工具函数

# §3 接口/API 规约  →  标注"本项目为前端，接口规约参照后端相关文档"
# §4 数据访问规约   →  标注"本项目不适用，已删除"
# §5 消息与异步      →  标注"本项目不适用，已删除"
# §11 项目类型专项约定 → 仅保留 11.2（前端项目）
```

Go 后端项目的 `team-standard.md` 则是另一副模样：

```markdown
# §0 项目既有约定
| 代码规范基线 | Effective Go + gofmt + golangci-lint |
| 常用命令 | 构建：go build / 测试：go test ./... / 启动：go run ./cmd/server |

# §1 命名规约
导出类型 PascalCase：UserService
非导出函数 camelCase：parseRequest

# §2 代码结构与分层
cmd/server/  internal/handler/  internal/service/  internal/repository/

# §11 → 仅保留 11.1（后端项目）
```

### 生成物目录结构

```
<你的项目>/
├── CLAUDE.md                          ← AI 入口（七阶段触发语 + 项目总览）
├── AGENTS.md                          ← 跨平台兜底入口
└── .harness/
    ├── progress.md                    ← 活文档：进度/待办（checkbox + 双轨归档）
    ├── config/
    │   └── registry.yaml              ← 机器可读注册表（项目类型/语言/框架/入口/依赖）
    ├── knowledge/
    │   ├── project-overview.md        ← 项目总览 + 业务域 + 技术栈
    │   ├── architecture.md            ← 架构拓扑 & 通讯方式 & 典型链路
    │   └── projects-catalog.md        ← 按业务域分组的项目清单
    ├── standards/
    │   ├── team-standard.md           ← 团队开发规范（§0 总控 + §§1-10 通用原则 + §11 类型专项约定，AI 智能定制）
    │   ├── ai-workflow.md             ← AI 需求处理流程（七阶段详解）
    │   ├── git-worktree.md            ← 并行开发约定（分支 + worktree）
    │   └── harness-usage.md           ← harness 使用说明
    ├── scripts/
    │   └── git-worktree.sh            ← worktree 一键管理（setup/submit/archive）
    ├── requirements/                  ← 原始需求（单文件 / 目录双格式）
    ├── analysis/                      ← AI 分析产出（拆解 + 子任务）
    └── checkpoints/                   ← 阶段存档
```

---

## 功能详解

### 哲学理念：Harness Engineering

**Harness**（马具/缰绳）的核心隐喻是**驾驭强大但原始的力量**。一匹骏马有惊人的速度和力量，但没有缰绳和马具就只是一匹野马——你骑不上去，跑不远，方向也不可控。

AI 编码智能体也是如此。它们有非凡的代码理解和生成能力，但：

- **没有约定时**，每次都要跟 AI 多轮沟通，重复建立上下文
- **没有结构时**，AI 在项目里乱翻、修改范围溢出、埋下隐藏 bug
- **没有流程时**，多个需求互相踩脚、依赖关系混乱、归档无处可查
- **没有约束时**，AI 凭"感觉"写的代码风格各异，技术债务偷偷堆积

**Harness Engineering** 的思想就是：**用工程化的结构和约束给 AI "上缰绳"**，不是为了限制它，而是为了让它的力量能被精确地引导到正确的地方——就像缰绳不是限制马的力量，而是让骑手能驾驭它跑完整个赛程。

| 主张 | 含义 |
|------|------|
| **力量需要约束** | AI 越强，越需要清晰的边界和规范。无约束的能力 = 不可控的风险 |
| **约束是可复制的** | 不是每次口头告诉 AI "你要这样做"，而是把约束写成可复制的文件——新项目跑一行命令，约束就落地了 |
| **流程是力量的轨道** | 把"创建 → 分析 → 审阅 → 实现 → 测试 → 提交 → 归档"固化在 `.harness/` 里——AI 顺着轨道走，不会走偏 |
| **知识是力量的上下文** | 把项目总览、架构拓扑、模块清单写成结构化的知识库——AI 不再靠猜，每次都有完整上下文 |
| **入口是力量的接口** | 16 种 AI 智能体各有各的入口文件格式——harness 自适应生成，确保无论用什么工具，约束都能被读到 |

**harness-init 在 Harness Engineering 中的角色：**

```
Harness Engineering（方法论）
        │
        ▼
harness-init（落地工具：一键部署 .harness/ 骨架）
        │
        ▼
.harness/（物理载体：注册表 + 知识库 + 规范 + 脚本 + 入口文件）
        │
        ▼
AI 智能体（被 harness 引导：按七阶段流程处理需求）
```

| 概念 | 类比 |
|------|------|
| Harness Engineering | Kubernetes 的容器编排思想 |
| harness-init | `kubeadm init`（一键搭建集群控制面） |
| `.harness/` | 集群的 control plane（kube-system namespace） |
| 七阶段工作流 | Pod 生命周期管理 |
| 16 种智能体入口 | 不同 CNI 插件的适配层 |

> **Important**：Harness Engineering 和 [Harness.io](https://harness.io)（一家 CI/CD 商业公司）**没有关系**。两者共享了 "harness" 这个英文单词，但 Harness Engineering 取的是"马具/驾驭/引导"的原始语义，与 CI/CD 产品无关。`ai-` 前缀也进一步明确了本 skill 的领域归属：AI 工程化脚手架，不是 CI/CD 工具。

> **一句话总结**：AI 是骏马，Harness Engineering 是给它上缰绳的方法。harness-init 是一键把缰绳安到新马厩里的工具。

---

### 🎯 智能体自适应（16 种）

脚本自动检测当前 AI 编码智能体，生成对应入口文件。始终额外生成 `AGENTS.md` 跨平台兜底。

| 智能体 | 入口文件 | 智能体 | 入口文件 |
|--------|----------|--------|----------|
| Claude Code | `CLAUDE.md` | Qoder | `QODER.md` |
| Cursor | `.cursorrules` | Cody | `.cody/rules.md` |
| GitHub Copilot | `.github/copilot-instructions.md` | Trae | `TRAE.md` |
| Windsurf | `.windsurfrules` | Amazon Q | `.amazonq/rules.md` |
| Cline | `.clinerules` | Gemini | `.gemini/rules.md` |
| Aider | `CONVENTIONS.md` | Augment | `.augment/rules.md` |
| Codex | `AGENTS.md` | Continue | `.continuerc.json` |
| CodeBuddy | `CODEBUDDY.md` | Replit | `.replit` |

---

### 🔍 项目类型自动识别

这是 harness-init 区别于其他脚手架的核心能力：**不是假设你的项目是什么，而是检测你的项目实际是什么**。

AI 初始化时，先通过构建文件判定语言生态：

| 检测到 | 判定为 | 进一步确认 |
|--------|--------|-----------|
| `pom.xml` / `build.gradle` | Java / Kotlin（JVM） | 检查依赖 → Spring Boot？微服务？库？ |
| `package.json` | Node.js | 有 `react`/`vue` → frontend；有 `express`/`nestjs` → backend；两者都有 → fullstack |
| `go.mod` | Go | 有 `gin`/`echo` → backend；有 `cobra` → CLI |
| `Cargo.toml` | Rust | 检查依赖 → Web 服务？CLI 工具？ |
| `pyproject.toml` / `setup.py` | Python | 有 `fastapi`/`django` → backend；有 `click`/`typer` → CLI |
| `*.csproj` / `*.sln` | C# (.NET) | ASP.NET → backend |
| `CMakeLists.txt` | C / C++ | — |
| `mix.exs` | Elixir | Phoenix → backend |

确认项目类型后，AI **按类型**收集信息：

- **后端项目** → 收集服务端口、入口文件、数据库、ORM、缓存、消息队列
- **前端项目** → 收集 devServer、入口文件、构建输出目录、UI 组件库
- **全栈项目** → 后端部分 + 前端部分分别收集
- **库 / CLI** → 收集入口/导出文件、构建产物目录

所有信息汇入 `config/registry.yaml`，不适用字段标记 N/A，禁止猜测填入。

---

### 🧠 智能规范定制（team-standard.md）

这是 harness-init 最深层的智能——**不只是替换占位符，而是根据项目类型把通用模板变成项目专属规范**。

#### 如何工作

`team-standard.md` 有一个明确的**三层结构**：

```
§0「项目既有约定」（总控）
  ├── 项目类型、语言、框架、构建系统
  ├── 代码规范基线 ← AI 从语言映射到权威参考
  └── 常用命令 ← AI 从构建系统推导实际命令
        │
        ├── §1「命名规约」── AI 按语言写入具体示例
        ├── §2「代码结构与分层」── AI 按框架写入标准目录
        ├── §3-§7 ── AI 按实际判断适用性，删除不适用的
        ├── §8「Git 与提交」── 通用，无需适配
        ├── §9「特例清单」── AI 记录不遵循标准的地方
        ├── §10「默认禁止」── 通用
        └── §11「项目类型专项约定」── 按 backend/frontend/CLI 保留适用子节
```

每个章节都有一个 `> **AI 适配**：...` 标记，告诉 AI 初始化时应在此填入什么。

#### 语言 → 规范基线自动映射

| 检测到的语言 | AI 写入 §0 的规范基线 |
|------------|-------------------|
| Java / Kotlin | 《阿里巴巴 Java 开发手册》（p3c IDE 插件） |
| Python | PEP 8 + Black / Ruff |
| TypeScript / JavaScript | Airbnb Style Guide 或 Standard JS |
| Go | Effective Go + `gofmt` / `go vet` |
| Rust | Rust API Guidelines + `rustfmt` / `clippy` |
| Ruby | Ruby Style Guide + RuboCop |
| C# | Microsoft C# Coding Conventions |
| C / C++ | 项目既有 `.clang-format` 配置 |

#### 构建系统 → 常用命令自动推导

| 构建系统 | 生成的常用命令 |
|---------|------------|
| npm / yarn / pnpm | `npm run build` / `npm test` / `npm run dev` |
| Maven | `mvn compile` / `mvn test` / `mvn spring-boot:run` |
| Gradle | `./gradlew build` / `./gradlew test` |
| go mod | `go build` / `go test ./...` / `go run .` |
| Cargo | `cargo build` / `cargo test` / `cargo run` |

#### 效果：React 前端 vs Go 后端

初始化后，同一个 `team-standard.md` 模板变成两份**完全不同的专属规范**：

| | React 前端项目 | Go 后端项目 |
|------|-----------|----------|
| §0 规范基线 | Airbnb Style Guide + Prettier | Effective Go + golangci-lint |
| §0 常用命令 | `npm run build` / `npm test` / `npm run dev` | `go build` / `go test ./...` / `go run ./cmd/server` |
| §1 命名示例 | `UserProfile`（组件）、`useUserData`（Hook） | `UserService`（导出）、`parseRequest`（非导出） |
| §2 目录结构 | `components/` `pages/` `hooks/` `services/` | `cmd/server/` `internal/handler/` `internal/service/` |
| §3 接口规约 | 标注"本项目为前端，参照后端文档" | 保留完整的 REST API 规约 |
| §4 数据访问 | 标注"本项目不适用，已删除" | 保留（含具体 ORM 事务管理方式） |
| §5 消息异步 | 标注"本项目不适用，已删除" | 按实际保留或删除 |
| §11 专项约定 | 仅保留 11.2（前端项目） | 仅保留 11.1（后端项目） |

---

### 📋 七阶段需求开发流程

| 触发语 | 简写 | 做什么 |
|--------|------|--------|
| `创建需求` | `创建` | 按模板生成需求文件/目录 |
| `分析` | — | AI 拆解需求、规划子任务（复杂需求自动拆分并行子任务） |
| （人工审阅） | — | 确认分析结果，审阅通过前不动代码 |
| `实现` | — | 建 worktree → 按拆解实现（无依赖并行、有依赖串行） |
| `测试` | `测试` | 按测试流程自测 |
| `提交` | `提交` | 一键 commit + push（自动生成 Conventional Commits message） |
| `归档` | `归档` | 删除远程分支 → 移除 worktree → 归档需求文档 |

> 💡 **分支名称**可以是任意合法名称（如 `feature-1037179`），直接在需求文件中指定；**不填或留空**时 AI 在「分析」阶段自动生成（模板 `feature-<YYYYMMDD>`）。

---

### 📝 进度管理（progress.md）

`.harness/progress.md` 是活文档，记录当前状态、进行中任务和待办清单。每个待办项按需求分组（`YYYYMMDD-<slug>` 小节），用 checkbox 标记进度：

```markdown
### 20261219-权益发放优化
- [ ] 对接前端接口约定
- [x] 梳理接口依赖清单
- [ ] 生产环境执行 DDL
```

**双轨清理机制**：

| 机制 | 触发方式 | 清理范围 | 适用场景 |
|------|---------|---------|---------|
| 🟢 自动 | 阶段结束 AI 自动执行 | 当前需求 `[x]` 项 | 常规流程，无需人记住任何指令 |
| 🔵 手动 | 对 AI 说 **"归档已完成的待办"** | 所有需求 `[x]` 项 | 上线收尾、攒了一堆 `[x]`、定期整理 |

> **`[ ]` 不打勾就不删**：需要跨阶段存活的待办一直保持 `[ ]`，自然从一个阶段滚到下一个阶段，直到真正完成才打 `[x]`。

---

### 🔗 需求间依赖管理

**① 依赖需求（流程级）**：B 必须等 A **完全完成**才能开始。

```markdown
依赖需求：20261216-订单状态优化
```

AI 自动构建依赖图，按拓扑序分批处理——无依赖需求并行推进，有依赖的串行解锁。

**② 依赖分支（代码级）**：B 需要 A 的代码，但**不要求 A 完全完成**。

```markdown
依赖分支：feature-20261216-订单状态
```

`setup` 建分支时自动从远端默认分支建 B 分支，然后 merge A 分支代码。适用于 A 已开发但未合入主干，B 急需引用其代码的场景。

---

### 📁 需求双格式

```
# 简单需求（纯文字）
requirements/20261216-权益发放优化.md

# 复杂需求（带图片、PDF 等资源）
requirements/20261216-权益发放优化/
├── README.md        ← 需求正文（模板同单文件）
├── design.png
└── api-doc.pdf
```

**模板字段一览**（由 AI 按 `requirements/README.md` 模板生成）：

```markdown
# 一句话标题（YYYYMMDD）
- 提出方 / 期望时间
- 分支名称：<留空则分析时自动生成 feature-YYYYMMDD>
- 依赖需求（可选，可多个）：<被依赖需求 slug>
- 依赖分支（可选，可多个）：<被依赖需求分支名称>
- 背景与目标
- 需求描述（功能点清单，可含流程）
- 涉及端：小程序 / APP / 管理后台 / 开放平台
- 预估涉及项目（供 AI 拆解对照，不必完整）
- 验收标准
- 测试流程（非必须）：测试环境 / 数据准备 / 验证步骤 / 回归指引
```

---

### 🌿 Git Worktree 并行开发

每个需求 = 独立分支 + 独立 worktree。多个需求同时在推进，互不干扰。

`git-worktree.sh` 提供完整的 worktree 生命周期管理：

```bash
# ========== 创建 worktree ==========
# 自动解析需求文件的「分支名称」+ 涉及项目，从远端默认分支建同名分支 + worktree
bash .harness/scripts/git-worktree.sh setup requirements/20261216-xxx.md

# ========== 查看状态 ==========
bash .harness/scripts/git-worktree.sh status      # 总览：哪些项目挂有 worktree
bash .harness/scripts/git-worktree.sh list         # 全文列出每个 worktree 的分支与路径
bash .harness/scripts/git-worktree.sh list example # 只查某个项目

# ========== 提交 ==========
# 对需求涉及的每个 worktree 仓库 add → commit → push，自动生成 Conventional Commits
bash .harness/scripts/git-worktree.sh submit requirements/20261216-xxx.md

# ========== 清理 ==========
bash .harness/scripts/git-worktree.sh remove       # 移除所有 worktree + 删除本地分支
bash .harness/scripts/git-worktree.sh remove example
bash .harness/scripts/git-worktree.sh prune        # 清理失效 worktree 记录

# ========== 归档 ==========
# 检查分支已合入 → 删除远程分支 → 移除 worktree，安全闸门：未合入拒绝删除
bash .harness/scripts/git-worktree.sh archive requirements/20261216-xxx.md
```

> **`setup` 幂等安全**：重复执行自动跳过已挂载项目。含「依赖分支」时自动 merge 依赖分支内容。
> **`archive` 安全闸门**：逐项目检查远程分支是否已合入，未合入拒绝删除。

---

### 📊 项目自动扫描与定制

AI 初始化时按四个阶段逐步深入：

**阶段一：类型检测** — 识别每个开发单元的项目类型（backend / frontend / fullstack / mobile / library / cli），判定语言、框架、构建系统。

**阶段二：按类型收集** —

| 项目类型 | 收集内容 |
|---------|---------|
| 后端 | 服务端口、入口文件、命名空间、数据库、ORM、缓存、消息队列 |
| 前端 | 开发服务器、入口文件、构建目录、UI 组件库 |
| 全栈 | 后端字段 + 前端字段分别收集 |
| 库/CLI | 入口文件、构建产物目录 |

收集结果写入 `config/registry.yaml`。

**阶段三：生成知识库** — 生成 `knowledge/` 三件套：`project-overview.md`（总览）、`architecture.md`（架构拓扑与通讯方式）、`projects-catalog.md`（按业务域分组清单）。

**阶段四：智能定制规范** — 根据阶段一/二的检测结果，将通用 `team-standard.md` 模板定制为项目专属规范（详见 [🧠 智能规范定制](#-智能规范定制team-standardmd)），同时定制入口文件（写入项目快照和常用命令）。

---

### 🛠️ 五件套工具箱

| 脚本 | 做什么 | 类比 | 常用场景 |
|------|--------|------|----------|
| `harness-init.sh` | 🚀 初始化 | `git init` | 新项目落地 AI 工程化配置 |
| `harness-status.sh` | 📊 状态查看 | `git status` | 查看需求进度、worktree、git 状态 |
| `harness-validate.sh` | ✅ 完整性校验 | `npm audit` | 检查 harness 是否完整、占位是否填充 |
| `harness-doctor.sh` | 🩺 诊断修复 | `brew doctor` | 排查问题、自动修复权限/缺失目录 |
| `harness-update.sh` | 🔄 更新配置 | `brew upgrade` | 模板升级后同步到已有项目 |

#### 📊 `harness-status.sh` — 状态查看

一目了然地展示工作区当前全貌：

```
── 概览       项目名、形态（单/多仓库）、智能体、单元数、初始化时间
── 进度       当前状态 → 进行中任务 → 下一步（来自 progress.md）
── 需求状态   表格：slug · 日期 · 状态（待处理→分析中→实现中→已完成）· 分支 · 依赖
── 分析产出   每个需求产出几个分析文件
── 工作树     各仓库活跃 worktree（分支 + 路径）
── Git 状态   各仓库当前分支 + 未提交改动数
── 最近存档   最近 5 条 checkpoint
```

需求状态自动检测：有文件无分析 → `待处理`；有分析无 worktree → `分析中`；有 worktree → `实现中`；有 checkpoint → `已完成`。

```bash
bash scripts/harness-status.sh                  # 完整状态面板
bash scripts/harness-status.sh --requirements   # 只看需求
bash scripts/harness-status.sh --short          # 精简模式（每区一行）
bash scripts/harness-status.sh --json           # 机器可读
```

#### ✅ `harness-validate.sh` — 完整性校验

校验 7 大类，确保 harness 配置无遗漏：

1. **目录结构** — 8 个必要目录是否齐全
2. **必要文件** — 13 个文件存在且非空
3. **脚本权限** — `git-worktree.sh` 是否可执行
4. **入口文件** — AI 入口 + `AGENTS.md` 兜底是否存在
5. **注册表** — totalUnits 一致性、占位填充、字段完整、basePath 可达
6. **知识库** — 占位符是否已替换（`<N>`、`<项目名>` 等）
7. **退出码区分**：0=通过，1=有错误，2=有警告，3=未初始化

```bash
bash scripts/harness-validate.sh                      # 完整校验
bash scripts/harness-validate.sh --quiet              # 安静模式（只报错）
bash scripts/harness-validate.sh --skip-knowledge --skip-registry  # 跳过未填充项
bash scripts/harness-validate.sh --strict             # 严格模式
bash scripts/harness-validate.sh --json               # JSON 输出（可接入 CI）
```

#### 🩺 `harness-doctor.sh` — 诊断修复

比 validate 更深层：7 大诊断类别、37+ 项检查，**每项问题附带修复建议**：

1. **运行环境** — Bash 版本、git 可用性、操作系统
2. **Harness 结构** — 目录/文件完整性、空文件检测、脚本权限
3. **注册表** — 占位符（给出具体行号）、totalUnits 一致性、字段缺失
4. **知识库** — 逐文件占位符统计
5. **入口文件** — 存在性 + 冗余检测（多智能体切换残留）
6. **Git 健康** — 仓库状态、未提交改动、worktree detached HEAD、dangling worktree
7. **项目对比** — 注册表 ↔ 实际目录交叉验证（未登记的仓库、失踪的注册表项）

```bash
bash scripts/harness-doctor.sh           # 完整诊断
bash scripts/harness-doctor.sh --quick   # 快速诊断（跳过耗时检查）
bash scripts/harness-doctor.sh --fix     # 尝试自动修复
bash scripts/harness-doctor.sh --json    # JSON 输出
```

#### 🔄 `harness-update.sh` — 更新配置

模板源更新后，将最新版规范/脚本同步到已有项目：

```bash
bash scripts/harness-update.sh --check   # 预览哪些文件会被更新
bash scripts/harness-update.sh --diff    # 对比差异
bash scripts/harness-update.sh           # 执行更新（已存在文件跳过，安全）
bash scripts/harness-update.sh --all     # 强制覆盖 + 刷新入口文件
bash scripts/harness-update.sh --agent claude-code --update-entry  # 切换智能体
```

- 默认**只更新通用模板文件**（standards/、scripts/、requirements/、analysis/）
- 入口文件默认不更新，需 `--update-entry`
- 所有操作**幂等安全**

---

### 🖥️ 跨平台支持

harness-init 原生支持 **macOS**、**Linux** 和 **Windows**。所有脚本核心逻辑用 Bash 编写，Windows 用户通过 `.bat` 或 `.ps1` 启动器透明调用。

| 平台 | 终端 | 命令示例 |
|------|------|----------|
| **macOS / Linux** | 任意终端 | `bash scripts/harness-init.sh` |
| **Windows (cmd)** | 命令提示符 | `scripts\harness-init.bat` |
| **Windows (PowerShell)** | PowerShell 5+ | `.\scripts\harness-init.ps1` |
| **Windows (Git Bash)** | Git Bash | `bash scripts/harness-init.sh` |

每个 `.sh` 脚本都配有同名的 `.bat` 和 `.ps1` 启动器：

```
scripts/
├── harness-init.sh          ← Bash 脚本（核心逻辑）
├── harness-init.bat         ← Windows cmd 启动器
├── harness-init.ps1         ← PowerShell 启动器
├── harness-status.sh / .bat / .ps1
├── harness-validate.sh / .bat / .ps1
├── harness-doctor.sh / .bat / .ps1
└── harness-update.sh / .bat / .ps1
```

启动器按顺序查找运行环境：**Git Bash** → **WSL**。两者都没有时输出清晰的安装指引。

部署到项目的 `git-worktree.sh` 也会**自动生成** `.bat` 和 `.ps1` 启动器。

> 💡 bash 是 git 的传递依赖——Windows 开发者装了 git 就自动拥有 bash。harness-init 没有引入任何新依赖。

---

### 设计原则

- ✅ 只落地 AI 工程化配置，不改业务代码
- ✅ 扫描阶段只读项目源码
- ✅ 先检测后收集：识别项目类型 → 按类型收集 → 不适用标记 N/A，不猜
- ✅ 规范智能定制：语言 → 规范基线，框架 → 目录结构，构建系统 → 常用命令，按类型删减不适用章节
- ✅ 不确定时不猜，标记占位让用户确认
- ✅ 不写入密钥、内网地址等敏感信息
- ✅ 团队规范定义通用工程原则，§0 为总控，AI 按项目类型落地具体约定
- ❌ 不顺手重构、不扩展需求范围
- ❌ 不把 harness 配置分散到每个项目目录

---

### 形态说明

| 形态 | 适用场景 | 例子 |
|------|---------|------|
| **single** | 单 git 仓库，内部多模块 | 一个 monorepo，多个 package / module |
| **multi** | 多 git 仓库项目集 | `~/projects/` 下有 backend + frontend 等多个仓库 |

脚本自动判断：目标目录下存在含 `.git` 的子目录 → multi，否则 → single。

---

### 模板更新

本 skill 的规范和脚本会持续迭代。要升级已有项目的 harness 配置：

```bash
# 方式一：更新模板源，然后同步到项目（推荐 ⭐）
# 把新版模板覆盖到 harness-init/assets/
cp .harness/standards/ai-workflow.md harness-init/assets/standards/

# 用 harness-update.sh 同步到已有项目（安全，默认只补不覆盖）
bash scripts/harness-update.sh [目标项目]

# 预览差异再决定
bash scripts/harness-update.sh --diff
bash scripts/harness-update.sh --check

# 强制全部更新
bash scripts/harness-update.sh --all
```

```bash
# 方式二：已有项目直接重新跑 init（幂等，只补齐缺失文件）
bash scripts/harness-init.sh
```

---

### 文件清单

| 文件 | 读者 | 内容 |
|------|------|------|
| `README.md` | 👤 人 | 本文件：完整介绍与使用手册 |
| `SKILL.md` | 🤖 AI | Skill 定义：触发场景 + AI 执行步骤 |
| `scripts/harness-init.sh` | 🖥️ 脚本 | 🚀 一键建骨架（含智能体检测 + 项目类型识别） |
| `scripts/harness-init.bat` | 🖥️ 脚本 | 🪟 Windows cmd 启动器 |
| `scripts/harness-init.ps1` | 🖥️ 脚本 | 🪟 PowerShell 启动器 |
| `scripts/harness-status.sh` | 🖥️ 脚本 | 📊 状态查看（需求进度 / worktree / git） |
| `scripts/harness-status.bat` | 🖥️ 脚本 | 🪟 Windows cmd 启动器 |
| `scripts/harness-status.ps1` | 🖥️ 脚本 | 🪟 PowerShell 启动器 |
| `scripts/harness-validate.sh` | 🖥️ 脚本 | ✅ 完整性校验（目录/文件/占位/注册表） |
| `scripts/harness-validate.bat` | 🖥️ 脚本 | 🪟 Windows cmd 启动器 |
| `scripts/harness-validate.ps1` | 🖥️ 脚本 | 🪟 PowerShell 启动器 |
| `scripts/harness-doctor.sh` | 🖥️ 脚本 | 🩺 诊断修复（环境/git/项目对比 + 自动修复） |
| `scripts/harness-doctor.bat` | 🖥️ 脚本 | 🪟 Windows cmd 启动器 |
| `scripts/harness-doctor.ps1` | 🖥️ 脚本 | 🪟 PowerShell 启动器 |
| `scripts/harness-update.sh` | 🖥️ 脚本 | 🔄 更新配置（模板同步 + 智能体切换） |
| `scripts/harness-update.bat` | 🖥️ 脚本 | 🪟 Windows cmd 启动器 |
| `scripts/harness-update.ps1` | 🖥️ 脚本 | 🪟 PowerShell 启动器 |
| `references/agents.md` | 📖 参考 | 16 种智能体支持详情 |
| `assets/` | 📦 模板 | 随 skill 分发的通用规范与脚本 |