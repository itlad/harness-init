# Changelog

本项目的所有重要变更均记录在本文件中。

格式基于 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/)，
版本号遵循 [Semantic Versioning](https://semver.org/lang/zh-CN/)。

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