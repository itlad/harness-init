# 故障排除（Troubleshooting）

本文档汇总 harness-init 常见问题与解决方法，由简到难排列。

---

## 环境问题

### macOS 下 Bash 版本过低（3.x）

**症状**：运行脚本时出现语法错误（如 `declare -A`、`readarray` 等不可用）。

**原因**：macOS 自带的 `/bin/bash` 是 3.x 版本，harness-init 脚本需要 Bash 4+。

**解决**：

```bash
# 用 Homebrew 安装新版 Bash
brew install bash

# 验证版本
/opt/homebrew/bin/bash --version
# 或
/usr/local/bin/bash --version

# 确保 /bin/bash 指向新版（或直接用 homebrew 版 bash 执行脚本）
```

### Windows 下提示"未找到 bash 环境"

**症状**：运行 `.bat` 或 `.ps1` 启动器时提示安装 Git 或 WSL。

**解决**：

1. **推荐**：安装 [Git for Windows](https://git-scm.com)（自带 Git Bash，安装即用）
2. **备选**：启用 WSL —— PowerShell 管理员模式运行 `wsl --install`
3. **WSL 用户注意**：建议在 WSL 内部直接运行 `.sh` 脚本，避免路径转换问题

### git 命令不可用

**症状**：`harness init` 提示 git 未安装。

**解决**：安装 git —— macOS: `brew install git`，Linux: `apt install git` / `yum install git`

---

## 初始化问题

### 多仓库模式下部分仓库未被检测到

**症状**：项目有 `projects/groupA/service1/.git` 这样的三层结构，但 harness-init 只识别到 `projects/groupA/.git`。

**解决**：harness-init v1.0.0+ 默认扫描深度为 3 层，覆盖 `项目根/group/service/.git` 结构。
如果仍然未被检测到，可使用 `--multi-depth` 参数增加扫描深度：

```bash
bash scripts/harness.sh init --multi --multi-depth 4
```

### 智能体检测为 generic（未识别到当前 AI 工具）

**症状**：运行 `harness init` 后生成的入口文件为 `AGENTS.md`，而非当前 AI 工具对应的专属入口文件（如 Claude Code 应生成 `CLAUDE.md`）。

**原因**：脚本自动检测依赖环境变量、已有配置目录和进程树，当这些信号均缺失时回退到 `generic`。

**解决**：

1. **推荐**：在 AI 会话中触发初始化，AI 会自识别并自动传入 `--agent` 参数
2. **手动指定**：`bash scripts/harness.sh init --agent codebuddy`
3. **查看列表**：`bash scripts/harness.sh init --list-agents`

### 初始化后 AI 没有自动填充 registry

**症状**：运行 `harness init` 后，`registry.yaml` 中仍是 `<占位符>`。

**解决**：脚本只建骨架，填充由 AI 执行。在 AI 会话中说「初始化 harness」或「填充 harness 信息」触发 AI 扫描填充。

### 已有入口文件的冲突

**症状**：项目已有自己写的 `CLAUDE.md`，harness-init 后内容被覆盖。

**解决**：harness-init v1.0.0+ 会自动检测——如果已有入口文件不是 harness 生成的，会备份为 `<原名>.harness-backup-<时间戳>`，并提示用户将原有约定合并到 `team-standard.md` §0 或新入口文件中。

### 占位符未被替换

**症状**：`progress.md` 或 `knowledge/` 文件中仍有 `<项目名>`、`<N>` 等占位符。

**解决**：

1. 在 AI 会话中说「填充 harness 信息」让 AI 自动替换
2. 或运行 `bash scripts/harness.sh validate --skip-knowledge` 查看哪些文件仍有占位
3. 手动编辑对应文件填入实际内容

---

## Worktree 问题

### setup 时提示分支已存在

**症状**：`git worktree add` 失败，提示分支名已存在。

**解决**：这是幂等保护——同一需求的 `setup` 已执行过。用以下命令查看状态：

```bash
bash .harness/scripts/git-worktree.sh list    # 查看所有 worktree
bash .harness/scripts/git-worktree.sh status  # 总览
```

若确实需要重建，先 `remove` 再 `setup`。

### 合并依赖分支时冲突

**症状**：`setup` 中 merge 依赖分支时出现冲突。

**解决**：

1. 进入对应 worktree 目录
2. `git status` 查看冲突文件
3. 手动解决冲突后 `git add` + `git commit`
4. 或先确保被依赖分支的内容已提交/推送，再重跑 `setup`

### worktree 处于 detached HEAD

**症状**：`harness doctor` 提示 worktree 处于 detached HEAD。

**解决**：

```bash
cd <worktree目录>
git checkout -b <需求分支名>   # 基于当前 HEAD 创建分支
```

---

## 校验问题

### harness validate 报告 totalUnits 不一致

**症状**：`totalUnits 声明(3) ≠ 实际(2)`。

**解决**：编辑 `config/registry.yaml`，确保 `totalUnits` 值与 `units:` 下 `- name:` 条目数一致。

### harness validate 报告入口文件缺失

**症状**：校验报告"未找到任何 AI 入口文件"。

**解决**：重新运行 `harness init`（幂等，只补齐缺失）或 `harness update --update-entry`。

### harness validate 报告端口冲突

**症状**：同一个端口号被多个单元使用。

**解决**：检查是否为同一服务的不同表述（如别名），修正 `registry.yaml` 中的端口号。

---

## 更新问题

### 更新后入口文件没有刷新

**症状**：运行 `harness update` 后，入口文件仍然是旧版本。

**原因**：默认不更新入口文件（保护用户修改）。

**解决**：

```bash
bash scripts/harness.sh update --update-entry     # 刷新内容
bash scripts/harness.sh update --all              # 全部强制更新
```

### harness-usage.md 内容与 init 时不一致

**症状**：`harness-usage.md` 的内容与 init 时生成的不同（如 registry 字段说明不同）。

**解决**：v1.0.0+ 已统一 `harness-usage.md` 的生成模板。用以下命令更新：

```bash
bash scripts/harness.sh update --update-usage --force
```

---

## 通用排查流程

1. **运行诊断**：`bash scripts/harness.sh doctor` — 全面健康检查，覆盖环境/结构/注册表/知识库/入口/Git/项目对比
2. **运行校验**：`bash scripts/harness.sh validate` — 快速完整性检查，退出码区分 4 级
3. **查看状态**：`bash scripts/harness.sh status` — 概览全貌
4. **自动修复**：`bash scripts/harness.sh doctor --fix` — 尝试自动修复可修复的问题
5. **如仍无法解决**：请提交 [GitHub Issue](https://github.com/itlad/harness-init/issues)，附上以下信息：
   - 操作系统与版本
   - `harness-init --version` 输出
   - `harness doctor --json` 输出
   - 问题描述与复现步骤
