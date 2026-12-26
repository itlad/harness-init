# 使用示例（Examples）

本文档提供 harness-init 的典型使用场景 walkthrough。

## 场景 A：后端 Monorepo（Java Spring Boot）

### 背景
一个 Maven 多模块项目，结构如下：
```
my-backend/
├── pom.xml                    ← 父 POM
├── my-backend-api/            ← 接口定义模块
├── my-backend-biz/            ← 业务逻辑模块
└── my-backend-dal/            ← 数据访问模块
```

### 初始化
```bash
cd ~/projects/my-backend
bash ~/.claude/skills/harness-init/scripts/harness-init.sh
```

脚本输出：
```
· 自动检测到智能体：claude-code
█ harness-init v1.0.0 → ~/projects/my-backend（形态：single，入口：CLAUDE.md）
```

### AI 填充
在 Claude Code 中说「**初始化 harness**」，AI 会：
1. 扫描 `pom.xml` → 识别为 Java + Spring Boot + Maven
2. 检测到 3 个子模块（api/biz/dal）
3. 判定 projectType = backend
4. 从 pom.xml 提取依赖信息（数据库、ORM、缓存等）
5. 填充 registry.yaml 含 1 个单元（整个仓库作为一个单元）
6. 按 Java 规范基线定制 team-standard.md（阿里巴巴手册、命名示例、Spring Boot 目录结构）
7. 生成 knowledge/ 三件套

### 结果
```
my-backend/
├── CLAUDE.md                  ← Claude Code 入口
├── AGENTS.md                  ← 跨平台兜底
└── .harness/
    ├── config/registry.yaml   ← 1 个单元，projectType=backend
    ├── knowledge/             ← 已填充的项目总览/架构/模块目录
    ├── standards/             ← Java 专属规范（含命名示例/目录结构）
    └── ...
```

---

## 场景 B：多仓库全栈项目集（Go backend + React frontend）

### 背景
```
~/projects/my-platform/
├── backend/                   ← git 仓库（Go + Gin）
│   ├── .git/
│   ├── go.mod
│   └── cmd/server/main.go
└── frontend/                  ← git 仓库（TypeScript + React）
    ├── .git/
    ├── package.json
    └── src/App.tsx
```

### 初始化
```bash
cd ~/projects/my-platform
bash ~/.claude/skills/harness-init/scripts/harness-init.sh
```

脚本自动检测到 `backend/.git` 和 `frontend/.git` → 判定为 `multi` 模式。

### AI 填充
说「**初始化 harness**」，AI 会：
1. 扫描 `backend/go.mod` → Go + Gin → backend
2. 扫描 `frontend/package.json` → TypeScript + React + Vite → frontend
3. `registry.yaml` 登记 2 个单元（backend、frontend）
4. `team-standard.md` §11 同时保留 11.1（后端）+ 11.2（前端）+ 11.3（全栈）
5. 入口文件列出两个单元的技术栈摘要

> 示例日期 `20261226` 为演示占位，实际使用时取当天日期。
# 填写「分支名称」「预估涉及项目：backend frontend」

# 分析 → 实现 → 提交 → 归档
# 每个阶段一句话触发
分析
实现
提交
归档
```

---

## 场景 C：老项目接入——已有 CLAUDE.md 的备份与合并

### 背景
项目已有手写的 `CLAUDE.md`，内容为项目特定约定。

### 初始化
```bash
cd ~/projects/legacy-app
bash ~/.claude/skills/harness-init/scripts/harness-init.sh
```

脚本输出：
```
  ⚠ CLAUDE.md 在 harness-init 前已存在且非 harness 生成。
    原文件已备份至：CLAUDE.md.harness-backup-20261226-143025
    请将原文件中的项目约定合并到新的 CLAUDE.md 或 team-standard.md §0 中。
```

### 合并步骤
1. 打开备份文件 `CLAUDE.md.harness-backup-20261226-143025`，提取项目定制约定
2. 将约定写入 `.harness/standards/team-standard.md` §0（「其它专有约定」字段）
3. 删除备份文件（或在 `.gitignore` 中忽略）

---

## 场景 D：卸载 Harness

### 预览
```bash
bash scripts/harness-uninstall.sh
```
输出预览将要删除的内容。

### 确认卸载
```bash
bash scripts/harness-uninstall.sh --force
```
自动备份非 harness 生成的入口文件，删除 `.harness/` 目录和入口文件。`.worktrees/` 目录保留（需手动清理）。