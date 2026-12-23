---
name: harness-init
description: 借鉴 **Harness Engineering** 思想——用工程化的"缰绳"驾驭 AI 的强大能力——为「新项目」快速落地一套成熟的 AI 工程化配置（根级 .harness/ + AI 入口文件，含注册表/知识/规范/脚本）。自适应当前 AI 智能体（Claude Code / Codex / Cursor / Qoder / CodeBuddy / Cline / Aider 等 16 种）生成对应入口文件。适用于单 git 仓库或多 git 仓库（多模块项目集）项目。使用简单：一行命令建骨架，AI 自动扫描项目填充项目信息，无需多轮对话；默认以当前目录为目标，也可在触发语/命令参数中指定目录。触发场景：「初始化harness」「落地 AI 工程化配置」「为 <项目> 建 harness」「harness-init 一下 <目录>」「新项目/新仓库组上线前搭 AI 工作区」。
---

# harness-init —— Harness Engineering 的落地工具

> **Harness Engineering**：AI 是骏马，工程化的结构与约束是缰绳。用可复制的配置驾驭 AI，让它按七阶段流程精确地处理需求——不再是口头约定，而是刻在 `.harness/` 里的工程规范。

把一套已经跑通的 AI 工程化规范部署到任何新项目：
**一份根级 `.harness/` + 智能体对应入口文件**，让 AI 后续能统一
「**创建 → 分析 → 审阅 → 实现 → 测试 → 提交 → 归档**」地处理需求，
支持多 git 仓库并行开发（需求分支 + worktree）、需求间依赖管理、需求双格式（单文件/目录+资源）。

> **自包含**：skill 及其全部资产文件随 `assets/` 一起分发。复制整个 `harness-init` 目录到任何机器/路径即可开箱使用，不依赖外部 `.harness`。

## 目录结构

```
harness-init/
├── SKILL.md                    # 本文件：skill 定义 + AI 执行步骤
├── README.md                   # 面向人的介绍与使用方法
├── LICENSE
├── scripts/                    # 可执行脚本（harness 工具箱）
│   ├── harness-init.sh         #   一键建骨架（资产源 = ../assets/）
│   ├── harness-init.bat        #   Windows cmd 启动器
│   ├── harness-init.ps1        #   PowerShell 启动器
│   ├── harness-status.sh       #   状态查看
│   ├── harness-status.bat
│   ├── harness-status.ps1
│   ├── harness-validate.sh     #   完整性校验
│   ├── harness-validate.bat
│   ├── harness-validate.ps1
│   ├── harness-doctor.sh       #   诊断修复
│   ├── harness-doctor.bat
│   ├── harness-doctor.ps1
│   ├── harness-update.sh       #   配置更新
│   ├── harness-update.bat
│   └── harness-update.ps1
├── references/                 # 按需加载到上下文的参考文档
│   └── agents.md               #   16 种智能体详情（检测方式 + 入口文件）
└── assets/                     # 输出资产 —— 原样复制到目标项目
    ├── analysis/README.md
    ├── requirements/README.md
    ├── scripts/git-worktree.sh
    └── standards/
        ├── ai-workflow.md
        ├── git-worktree.md
        └── team-standard.md
```

## 智能体自适应

init 脚本自动检测当前 AI 编码智能体，生成对应的入口文件。始终额外生成 `AGENTS.md` 作为跨平台兜底。
16 种智能体的完整检测方式与入口文件对照见 [`references/agents.md`](references/agents.md)。

也可手动指定：`--agent claude-code`（用 `--list-agents` 查看全部）。

## 使用方式

```bash
# macOS / Linux / Windows (Git Bash)
bash <harness-init路径>/scripts/harness-init.sh [<目标项目根>] [--single|--multi] [--agent <智能体>]

# Windows (cmd)
<harness-init路径>\scripts\harness-init.bat [<目标项目根>] [--single|--multi] [--agent <智能体>]

# Windows (PowerShell)
.\<harness-init路径>\scripts\harness-init.ps1 [<目标项目根>] [--single|--multi] [--agent <智能体>]
```

> **Windows 用户**：使用 `.bat`（cmd）或 `.ps1`（PowerShell）启动器，自动查找 Git Bash 或 WSL 来执行脚本。
> 两种都未安装时输出安装指引。详见 [README.md §跨平台使用](README.md#-跨平台使用)。

建骨架后，让 AI 扫描填充：给 AI 一句「对 <目标项目> 执行 harness-init 的填充步骤」（skill 触发后由本说明驱动，无需手工）。

> **目标目录默认当前目录**：skill 触发后，若未在触发语中指定目录（如「为 <目录> 建 harness」），
> 一律以当前工作目录为目标，不要再询问用户。
> 形态参数可不带：脚本自动判断——目标下存在含 `.git` 的子目录即按多仓库（multi），否则单仓库（single）。
> 智能体参数可不带：脚本自动检测当前环境。
> 幂等：重复执行只补齐缺失文件，不覆盖已有内容。

## 落地后的开发流程（七阶段触发语）

AI 入口文件写入后，后续需求的完整开发流程由触发语驱动：

| 触发语 | 阶段 | 说明 |
| --- | --- | --- |
| `创建需求`（简写：`创建`） | 创建 | 按模板生成需求文件/目录；加 `多资源` 生成目录格式 |
| `分析` | 分析 | 无参数并行分析所有独立需求；有依赖按拓扑序；`分析 <slug>` 指定目标 |
| （无触发语） | 审阅 | 人审阅分析结果，有问题改需求文件再分析 |
| `实现` | 实现 | 无参数并行实现所有就绪需求；`实现 <slug>` 指定目标 |
| `测试` | 测试 | 按需求测试流程执行 |
| `提交` | 提交 | 一键提交本需求涉及的各仓库，自动生成 Conventional Commits message |
| `归档` | 归档 | 删除远程分支 → 移除 worktree → 归档需求文档（无参数扫描所有已完成需求） |

关键特性：
- **需求双格式**：简单需求用 `YYYYMMDD-<slug>.md`；含图片/PDF 等资源用 `YYYYMMDD-<slug>/README.md`
- **需求间依赖**：「依赖需求」字段 → 流程级约束，B 等 A 完成才能开始；「依赖分支」→ git 级代码合并
- **并行执行**：无依赖的多个需求同时推进，有依赖的按拓扑序分批
- **范围可控**：不带参数 = 所有就绪需求并行；带参数 = 只处理指定需求

## 形态判断

| 形态 | 场景 | registry 粒度 | 特点 |
| --- | --- | --- | --- |
| `single` | 单 git 仓库，仓库内多包/多模块 | 仓库内模块或启动单元 | worktree 并行收益小，写代码遵循 `team-standard.md` 即可 |
| `multi` | 多 git 仓库（项目集/仓库组） | 每个 git 仓库一个条目 | 核心场景，启用「需求分支 + worktree」并行 |

## AI 执行步骤（触发后按序执行，一次做完，不要中途停下来问）

### 1. 建骨架

判断当前智能体：
- Claude Code → `--agent claude-code`
- Cursor → `--agent cursor`
- Codex → `--agent codex`
- Qoder → `--agent qoder`
- CodeBuddy → `--agent codebuddy`
- 不确定 → 不带 `--agent`，让脚本自动检测

执行脚本（带检测到的 `--agent`），或确认目标已有骨架后跳过。
目标目录取当前工作目录（skill 触发时的 cwd）；
触发语中已指定目录（如「为 <目录> 建 harness」）时用指定目录，不再向用户确认。

> 脚本路径：取 SKILL.md 所在目录，拼接 `scripts/harness-init.sh`。

骨架含**可复制通用文件**（standards/team-standard、ai-workflow、git-worktree、
scripts/git-worktree.sh、requirements/README、analysis/README）与**待填充骨架**
（入口文件、progress.md、harness-usage、registry.yaml、knowledge/ 三件套、
checkpoints/YYYYMMDD-harness-init）。

### 2. 扫描目标项目，填充 `config/registry.yaml`

#### 2.1 检测项目类型

先扫描每个开发单元（multi：每个含 `.git` 的仓库；single：仓库内独立启动/部署单元），通过构建文件和目录结构判断项目类型：

| 检测依据 | 判定的语言/生态 |
|---------|-------------|
| `pom.xml` / `build.gradle*` / `build.gradle.kts` | Java / Kotlin（JVM） |
| `package.json` | Node.js（检查 dependencies 区分前端/后端/全栈） |
| `go.mod` | Go |
| `Cargo.toml` | Rust |
| `requirements*.txt` / `pyproject.toml` / `setup.py` / `setup.cfg` | Python |
| `Gemfile` | Ruby |
| `CMakeLists.txt` / `Makefile` | C / C++ |
| `mix.exs` | Elixir |
| `*.csproj` / `*.sln` | C# (.NET) |

**进一步确认项目类型**（backend / frontend / fullstack / mobile / library / cli）：
- `package.json` 含 `react`/`vue`/`angular`/`next`/`nuxt` 且无服务端框架 → frontend
- `package.json` 含 `express`/`koa`/`fastify`/`nestjs` → backend
- `package.json` 同时有前端框架 + 服务端框架 → fullstack
- `pom.xml` 含 `spring-boot-starter-web` → backend；含 `spring-boot-starter` 但无 web → 可能是 library
- `go.mod` 含 `gin`/`echo`/`fiber`/`chi` → backend；含 `cli` 相关 → cli
- 目录结构中同时含独立的前端和后端子目录 → fullstack（multi 模式）

#### 2.2 收集通用字段（每个开发单元必填）

- `name`（目录名）、`displayName`、`description`
- `projectType`：backend / frontend / fullstack / mobile / library / cli
- `language`：编程语言及版本（从构建文件/`package.json`/`go.mod`/`pom.xml` 等读取）
- `framework`：主要框架及版本（如 React 18、Spring Boot 3.2.x、Gin v1.9、Express 4.x）
- `buildSystem`：构建工具（npm / yarn / pnpm / Maven / Gradle / go mod / Cargo / pip / poetry）
- `testFramework`：测试框架（从构建文件 devDependencies/dependencies 推断）
- `businessDomain`：业务域（从目录名/模块名/包名推断）

#### 2.3 按项目类型收集条件字段

以下字段按 `projectType` **选填**，不适用项标注 `N/A` 或删除该行：

**后端项目 / 全栈项目的后端部分**：
- `port` — 从配置文件读取服务端口（Spring: `application*.yml` 的 `server.port`；Express: `app.listen()` 或环境变量 `PORT`；Go: 代码或配置中的监听端口；Python: `uvicorn`/`gunicorn` 配置）
- `entryPoint` — 入口文件/启动入口路径
- `namespace` — 包根/命名空间/模块根（如适用）
- `database` — 数据库类型与版本（从配置或依赖推断）
- `orm` — ORM/数据访问框架（从依赖推断）
- `cache` — 缓存中间件（从配置或依赖推断）
- `mq` — 消息队列（从配置或依赖推断）

**前端项目**：
- `devServer` — 开发服务器端口与地址（从 `vite.config.*` / `webpack.config.*` / `package.json` scripts 读取）
- `entryPoint` — 入口文件路径（如 `src/main.tsx`、`src/App.vue`）
- `buildOutputDir` — 构建产物目录（如 `dist/`、`build/`、`.next/`）
- `uiLibrary` — UI 组件库（如有，如 Ant Design、Element Plus、Material UI）

**库/CLI 项目**：
- `entryPoint` — 入口/导出文件
- `buildOutputDir` — 构建产物目录（如有）

#### 2.4 设置元数据

- `totalUnits` = 单元总数；`basePath` = 项目绝对路径

### 3. 生成 `knowledge/`

- 按 `projects-catalog.md` 骨架填表（按业务域分组；前端/后端项目混合时明确标注）
- 按 `architecture.md` 骨架填拓扑、通讯方式（服务间同步调用方式、异步消息机制、事件驱动）、典型链路（有跨服务调用就写明链路）、版本特例
- 按 `project-overview.md` 骨架填业务域与技术栈总览

### 4. 智能定制与收尾

#### 4.1 替换占位符

用扫描得到的实况替换所有待填充文件中的 `<占位>`：

- 入口文件（可能有多个——智能体专属文件 + `AGENTS.md` 兜底——需同步替换）
- `progress.md`
- `standards/team-standard.md` §0
- `standards/harness-usage.md`
- `checkpoints/<today>-harness-init.md`

`<N>` → 实际数量；`<today>` → 当天日期；`<项目名>` → 从目录/registry 推断。

#### 4.2 按项目类型智能定制 `team-standard.md`

这是关键步骤——根据 §2 检测到的项目类型、语言和框架，**让 team-standard.md 从通用模板变为项目专属规范**：

**§0「项目既有约定」** — 完整填写所有字段，**特别关注**：
- **「代码规范基线」** — 映射到语言生态的权威参考：

  | 检测到的语言 | 推荐的规范基线 |
  |------------|-------------|
  | Java / Kotlin | 《阿里巴巴 Java 开发手册》（p3c IDE 插件可实时提示） |
  | Python | PEP 8 + Black（格式化）/ Ruff（lint） |
  | TypeScript / JavaScript | Airbnb Style Guide 或 Standard JS |
  | Go | Effective Go + `gofmt` / `go vet` |
  | Rust | Rust API Guidelines + `rustfmt` / `clippy` |
  | Ruby | Ruby Style Guide + RuboCop |
  | C# | Microsoft C# Coding Conventions |
  | C / C++ | 项目既有风格（`clang-format` 配置） |
  | Elixir | Elixir Style Guide + `mix format` |

- **「常用命令」** — 填入构建/测试/启动的实际命令（从 §2.2 的 `buildSystem` 推导）：

  | 构建系统 | 命令示例 |
  |---------|---------|
  | npm / yarn / pnpm | `npm run build`、`npm test`、`npm run dev` |
  | Maven | `mvn compile`、`mvn test`、`mvn spring-boot:run` |
  | Gradle | `./gradlew build`、`./gradlew test`、`./gradlew bootRun` |
  | go mod | `go build`、`go test ./...`、`go run .` |
  | Cargo | `cargo build`、`cargo test`、`cargo run` |
  | pip / poetry | `pytest`、`python -m <module>` |

**§1「命名规约」** — 在通用原则之下，按检测到的语言**添加具体命名示例**（各 2-3 个）：

- Java/Kotlin: 类名 → `UserController`、`OrderServiceImpl`，方法名 → `getUserById`，常量 → `DEFAULT_PAGE_SIZE`，包名 → `com.company.project`
- Python: 类名 → `UserService`，函数 → `get_user_by_id`，常量 → `DEFAULT_TIMEOUT`，模块 → `user_service`
- TypeScript/JS: 接口/组件 → `UserProfile`、`OrderList`，函数 → `getUserById`，常量 → `API_BASE_URL`
- Go: 导出类型 → `UserService`，非导出函数 → `parseRequest`，常量 → `maxRetries`
- Rust: 类型 → `UserService`，函数 → `get_user`，常量 → `MAX_RETRIES`，crate → `user_service`

**§2「代码结构与分层」** — 在通用原则之下，按检测到的框架**添加标准目录结构**：

- Spring Boot: `controller/ → service/ → mapper/`，模块 `*-api` / `*-biz` / `*-dal`
- React: `components/` `hooks/` `pages/` `services/` `types/` `utils/`
- Vue: 单文件组件 `.vue`，`composables/`（Composition API）
- Express / NestJS: `controllers/` `services/` `middleware/` `routes/`
- Go: `cmd/` `internal/` `pkg/` `handler/` `service/` `repository/`（标准项目布局）
- Django: `views/` `models/` `serializers/` `urls/`

**§3-§7** — 按 §0 中标注的实际情况逐节判断：
- 标记为 `N/A` 的领域（如无数据库：§4；无消息队列：§5），标注**"本项目不适用"**后可删除该节正文
- 适用的领域，补充具体框架/工具名称（如日志门面 → `slf4j`/`winston`/`logrus`，鉴权中间件名称）

**§11「项目类型专项约定」** — 按 §0「项目类型」只保留适用的子节：
- `backend` → 保留 11.1
- `frontend` → 保留 11.2
- `fullstack` → 保留 11.1 + 11.2 + 11.3
- `library` / `cli` → 保留 11.4

#### 4.3 定制入口文件

入口文件（`CLAUDE.md` / `.cursorrules` 等 + `AGENTS.md` 兜底）在替换 `<占位>` 之外，按项目类型补充：

- **§0「常用命令」**写入入口文件的「关键约定」区域，让 AI 每次进入工作区即知构建/测试命令
- 多单元项目：在入口文件中列出各单元的项目类型和技术栈摘要（来自 registry）
- 前端项目：补充 devServer 地址、UI 组件库信息

#### 4.4 校验与收尾

- `checkpoints/<today>-harness-init.md` 补关键事实（共享设施、遗留特例、检测到的智能体、各单元项目类型）
- 校验：registry 单元数 == totalUnits；引用的路径/入口与源码一致；不把密钥、内网地址写入任何文件
- team-standard.md §0 不含有 `<占位>`（N/A 除外）；常用命令已填真实可执行命令
- 入口文件与 team-standard.md §0 信息一致（无矛盾）

### 5. 汇报

一句话告知：形态、智能体及入口文件、落了多少单元、关键共享设施，以及下一步（放需求文档说「分析」）。

## 场景对照

- 多仓库项目集接入 → 用默认 / `--multi`，逐仓库登记，worktree 并行规范直接生效
- 单个项目单独建 → `--single`
- 指定智能体 → `--agent cursor` 生成 `.cursorrules`；`--agent copilot` 生成 `.github/copilot-instructions.md`
- 查看支持的智能体 → `--list-agents`
- 更新资产模板 → 把新版规范（standards/*、git-worktree.sh、requirements/README、analysis/README）覆盖到本目录 `assets/` 对应位置，脚本自动取最新版

## 禁忌

- 不为「看起来更规整」顺手重构目标项目代码，只落 harness 配置
- 扫描阶段只读不改目标项目源码（骨架可改，代码不动）
- 不确定哪个目录是开发单元时：multi 看 `.git`，single 看项目入口/启动单元（看构建文件与入口文件判断），不要猜