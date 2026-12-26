# Changelog

本项目的所有重要变更均记录在本文件中。

格式基于 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/)，
版本号遵循 [Semantic Versioning](https://semver.org/lang/zh-CN/)。

## [Unreleased]

### 🐛 Bug 修复

- **验证脚本 --quiet 模式修复**：修复 `harness-validate.sh` 在 `--quiet` 模式下因 `set -e` 触发误退出的问题（`log_*` 函数中 `&&` 链在条件为假时返回非零退出码）
- **占位检查正则修复**：移除 `harness-validate.sh` 和 `harness-doctor.sh` 中 `<single|multi>` 模式，避免 `|` 被 grep -E 解释为正则"或"导致误匹配
- **智能体检测精度提升**：环境变量匹配改用 `^VARNAME=` 锚定模式（如 `^CLAUDE_CODE=`），避免 `ANTHROPIC_API_KEY` 等相似环境变量导致误判

### 🔧 工程优化

- **新增卸载功能**：`harness-uninstall.sh`（含 .bat/.ps1 启动器），支持 `--dry-run`（默认预览）/`--force`（确认执行），自动备份非 harness 生成的入口文件
- **Bash 版本前置检查**：`harness-common.sh` 在脚本启动时检查 Bash 4+，不满足则给出明确提示和安装指导
- **脚本维护性提升**：`harness-validate.sh` 和 `harness-doctor.sh` 中硬编码的入口文件模式列表改为调用公共库函数 `get_all_entry_patterns()` / `get_all_dir_entry_patterns()`
- **敏感信息扫描**：`harness-validate.sh` 新增 `--secrets-scan` 选项，扫描 `.harness/` 下是否存在疑似密钥/内网地址

### 📝 文档与规范

- **SKILL.md frontmatter 规范化**：`description` 改为简洁摘要，新增独立 `trigger` 字段
- **智能体数量表述统一**：全文统一为"16 种具名智能体 + 1 个通用兜底（generic）"
- **七阶段流程统一**：入口文件模板、`progress.md`、`harness-usage.md` 从 5 阶段改为完整 7 阶段（创建→分析→审阅→实现→测试→提交→归档）
- **§8/§9 定制逻辑补充**：SKILL.md §4.2 增加对 `team-standard.md` §8（Git 分支名）和 §9（特例清单）的定制说明
- **mobile 项目字段补充**：SKILL.md §2.3 新增移动端项目类型字段（platform/minOSVersion/buildTool）
- **.harness/ git 管理建议**：SKILL.md 新增「版本管理建议」小节
- **Codex 与 AGENTS.md 关系说明**：`references/agents.md` 新增说明：Codex 入口与兜底入口同名时二者合一
- **新增使用示例文档**：`docs/examples.md`（4 个场景 walkthrough：后端 monorepo / 全栈项目集 / 老项目接入 / 卸载）
- README 补充 `examples.md` 链接和 `harness-uninstall.sh` 使用说明

### 🧪 测试

- 新增 7 阶段工作流测试（`gen_entry_content` / `gen_usage_content`）
- 新增智能体检测回退测试
- 新增卸载功能集成测试（dry-run / force / 未初始化）
- 新增 update --check / --force 集成测试
- 新增 --secrets-scan 不误报测试
- 新增占位正则回归测试

### 🎨 品牌与视觉

- 添加项目 icon（512×512 PNG），用于 README banner、社交媒体预览等场景

### 🔧 工程优化

- **代码去重**：提取公共逻辑到 `scripts/lib/harness-common.sh`，消除 6 个脚本间 ~200 行重复代码
- **统一入口模板**：`harness-init.sh` 和 `harness-update.sh` 共用 `gen_entry_content()`，消除两份不一致的入口文件内容
- **统一 usage 模板**：`harness-usage.md` 生成逻辑收归 `gen_usage_content()`
- **修复智能体检测**：`harness-status.sh` 智能体反向检测从 8 种补全到 16 种 + 目录形态入口
- **可配置多仓库深度**：多仓库扫描从固定 depth=2 改为可配置 depth=3 + `--multi-depth` 参数
- **改进 YAML 解析**：注册表校验跳过注释行，增加 `projectType` 字段检查
- **添加版本管理**：全部脚本新增 `--version`，`registry.yaml` 新增 `harnessVersion` 自动记录

### 📝 文档与体验

- **SKILL.md 精简**：304→194 行，拆分语言/框架映射表到 `references/language-baselines.md`
- **README.md 重构**：800→216 行，增加 logo banner，链接到详细文档
- **已有配置保护**：初始化时自动备份非 harness 生成的入口文件
- **待确认机制**：无法确定的字段标记 `<待确认>` 并在汇报中列出
- **保留规范框架**：`team-standard.md` 不适用章节改为保留框架+标注（不再删除）
- 新增 §11.5 移动端项目专项约定
- 新增 monorepo 工具（Nx/Turborepo/Lerna/pnpm）检测

### 🧪 测试与 CI

- 新增 Bats 自动化测试（4 个文件，40+ 用例）
- 新增 `ci-example.yml` GitHub Actions 集成示例

### 🖥️ Windows 改进

- `.bat` 和 `.ps1` 启动器增加 WSL 路径自动转换（`wslpath`）
- 全部 10 个启动器同步更新

### 📖 参考文档

- 新增 `docs/troubleshooting.md`（15+ 场景故障排除指南）
- 新增 `docs/CONTRIBUTING.md`（项目结构/添加智能体/脚本约定）
- 新增 `references/language-baselines.md`（语言→规范基线/构建命令/命名示例/目录结构完整映射）

---

## [1.0.0] — 2026-12-23

### 🚀 核心功能

- **一键骨架搭建**：`harness-init.sh` 在任何项目根目录执行，自动生成完整的 `.harness/` 工程化配置骨架
- **16 种 AI 智能体自适应**：自动检测当前 AI 编码智能体（Claude Code / Cursor / Codex / Qoder / CodeBuddy / Cline / Aider / Cody / GitHub Copilot / Windsurf / Trae / Amazon Q / Gemini / Augment / Continue / Replit），生成对应入口文件，同时生成 `AGENTS.md` 作为跨平台兜底
- **8 种语言/生态识别**：自动识别 Java/Kotlin、Node.js、Go、Rust、Python、Ruby、C/C++、C#/.NET，判定项目类型（backend / frontend / fullstack / mobile / library / CLI）
- **项目类型自适应收集**：按后端/前端/全栈/库/CLI 分类型收集开发单元信息（端口、ORM、数据库、MQ、缓存、devServer、UI 库等）
- **智能规范定制**：根据检测到的语言、框架、构建系统，自动将通用 `team-standard.md` 模板定制为项目专属规范——包括规范基线映射（8 种语言 → 权威参考）、常用命令推导（6 种构建系统 → 实际命令）、命名示例、标准目录结构、章节按类型剪裁

### 📋 七阶段开发流程

- **创建**（创建需求）：按模板生成需求文件，支持单文件/目录双格式，带图片/PDF 等资源放入目录
- **分析**（分析需求）：AI 拆解需求、规划子任务，无依赖并行、有依赖按拓扑序
- **审阅**（人工审阅）：确认分析结果，审阅通过前不动代码
- **实现**（代码实现）：建 worktree → 按拆解逐个实现，自动处理依赖分支 merge
- **测试**（需求测试）：按需求测试流程自测
- **提交**（提交代码）：一键 commit + push，自动生成 Conventional Commits message
- **归档**（归档清理）：删除远程分支 → 移除 worktree → 归档需求文档，含安全闸门（未合入拒绝删除）

### 🛠️ 五件套工具箱

- **harness-init**：一键建骨架（含智能体检测 + 项目类型识别）
- **harness-status**：状态查看（需求进度 / worktree 活跃状态 / git 状态 / 最近存档）
- **harness-validate**：完整性校验（7 大类校验：目录/文件/脚本/入口/注册表/知识库，退出码区分 4 级）
- **harness-doctor**：诊断修复（7 大诊断类别、37+ 项检查，支持 `--fix` 自动修复）
- **harness-update**：配置更新（模板同步 + 智能体切换，`--check`/`--diff` 预览后再更新）

### 🌿 并行开发机制

- **Git Worktree 支持**：每个需求 = 独立分支 + 独立 worktree，多需求并行推进互不干扰
- **一键 setup**：自动解析需求文件的「分支名称」+ 涉及项目，从远端默认分支建分支 + worktree，幂等安全
- **依赖需求管理**：依赖需求（流程级，需等前置完成）+ 依赖分支（代码级，自动 merge，不需完全完成）
- **需求依赖图拓扑排序**：多个需求有依赖时自动拓扑排序，分批并行/串行

### 🖥️ 跨平台支持

- **macOS / Linux**：Bash 4+ 原生支持，零外部依赖
- **Windows**：每个 `.sh` 脚本配套 `.bat`（cmd）和 `.ps1`（PowerShell）启动器，自动查找 Git Bash / WSL
- **幂等安全**：重复执行只补齐缺失文件，已存在的内容不覆盖
- **自包含分发**：skill 及其全部资产随 `assets/` 一起分发，复制整个目录即可开箱使用

### 🔧 CI/CD

- **GitHub Actions 自动发布**：推送语义化版本 tag（`v*.*.*`）自动创建 GitHub Release，支持 annotated tag message、Conventional Commits 变更日志自动生成、prerelease 自动检测

### 📦 项目资产

- `SKILL.md`：AI 技能定义（触发场景 + 完整 5 阶段执行步骤 + 16 种智能体检测逻辑 + 8 语言规范基线映射表 + 6 构建系统命令推导表）
- `README.md`：面向用户的使用手册（快速开始 + 使用方式 + 功能详解 + 场景对照）
- `references/agents.md`：16 种智能体的检测方式与入口文件对照
- `assets/`：通用规范（team-standard、ai-workflow、git-worktree）+ 脚本（git-worktree.sh）+ 模板（requirements/README、analysis/README）
- `LICENSE`：Apache License 2.0

---

## 版本号说明

- **MAJOR**（主版本号）：不兼容的 API/配置格式变更
- **MINOR**（次版本号）：向下兼容的功能新增
- **PATCH**（修订号）：向下兼容的问题修复

本项目的格式与约定基于：
- [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/)
- [Semantic Versioning](https://semver.org/lang/zh-CN/)
- [Conventional Commits](https://www.conventionalcommits.org/zh-Hans/)

[1.0.0]: https://github.com/itlad/harness-init/releases/tag/v1.0.0