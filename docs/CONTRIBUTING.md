# 贡献指南（Contributing）

感谢你对 harness-init 的关注！欢迎贡献代码、文档、问题反馈或功能建议。

## 行为准则

- 保持专业与尊重
- 聚焦 AI 工程化领域，不跑题
- PR 关联现有 Issue 或新建 Issue 描述背景

## 如何贡献

### 报告问题

在 [GitHub Issues](https://github.com/itlad/harness-init/issues) 提交，包含：

1. harness-init 版本（`bash scripts/harness.sh --version`）
2. 操作系统与 shell 版本
3. 复现步骤与预期/实际行为
4. 如有条件，附上 `harness doctor --json` 输出

### 功能建议

在 Issue 中描述：

1. 希望解决的问题
2. 建议的实现方案
3. 对其他功能的影响

### 提交 PR

1. Fork 仓库并创建分支（命名 `feature-xxx` 或 `fix-xxx`）
2. 代码遵循项目既有风格（Bash 脚本用 `set -euo pipefail`）
3. 在本地验证：
   ```bash
   # 运行测试
   bats tests/

   # 校验 SKILL.md 符合 Agent Skills 开放标准
   skills-ref validate .
   ```
4. 提交 PR，关联对应 Issue

## 项目结构

```
harness-init/
├── SKILL.md              # AI skill 定义（触发场景 + 执行步骤）
├── README.md             # 面向人的使用手册
├── docs/                 # 详细文档
│   ├── troubleshooting.md
│   ├── examples.md
│   └── CONTRIBUTING.md   # 本文件
├── scripts/
│   ├── harness.sh             # CLI 统一入口（派发器）
│   ├── harness.bat / .ps1     # Windows 启动器
│   ├── lib/
│   │   └── harness-common.sh  # 公共函数库
│   └── libexec/               # 子命令实现（对标 pyenv/rbenv）
│       ├── harness-init.sh
│       ├── harness-status.sh
│       ├── harness-validate.sh
│       ├── harness-doctor.sh
│       ├── harness-update.sh
│       └── harness-uninstall.sh
├── references/           # 按需加载的参考文档
│   ├── agents.md         # 16 种智能体详情
│   └── language-baselines.md  # 语言/框架/构建系统映射
└── assets/               # 输出到目标项目的模板文件
    ├── analysis/
    ├── requirements/
    ├── scripts/
    └── standards/
```

## 如何添加新的智能体

1. 在 `scripts/lib/harness-common.sh` 中新增条目：
   - `list_agents()` — 添加显示行
   - `get_entry_file()` — 添加 case 分支
   - `is_valid_agent()` — 添加名称
   - `detect_agent()` — 添加环境变量和目录检测
   - `get_agent_from_entry()` — 添加反向映射
2. 在 `get_all_entry_patterns()` 或 `get_all_dir_entry_patterns()` 中补充入口文件模式
3. 在 `references/agents.md` 中新增一行表记录
4. 在 README.md 智能体列表中补充
5. 在 `tests/test_agents.bats` 中新增该智能体的单元测试

## 如何添加新的语言/框架检测

1. 在 `references/language-baselines.md` 中添加对应的映射表条目
2. 在 SKILL.md §2.1 中引用（如需变更检测逻辑）
3. 如果涉及新的构建系统，更新「构建系统 → 常用命令」表
4. 在 `assets/standards/team-standard.md` 中评估是否需要新项目类型子章节

## 脚本约定

- 所有 Bash 脚本以 `#!/usr/bin/env bash` 开头
- 使用 `set -euo pipefail`
- 颜色和智能体操作通过 `source scripts/lib/harness-common.sh` 引入
- 幂等：重复操作安全
- 用户可见消息使用中文
- 尽量避免外部依赖（保持"零依赖"原则）
- 所有脚本配套 `.bat` 和 `.ps1` Windows 启动器（使用 `gen_windows_launcher` 或手动维护）

## Commit 约定

遵循 [Conventional Commits](https://www.conventionalcommits.org/)：

- `feat:` — 新功能
- `fix:` — 问题修复
- `docs:` — 文档变更
- `refactor:` — 重构
- `test:` — 测试变更
- `chore:` — 构建/工具链变更

## 发布流程

1. 确保所有变更已合入 `main` 分支
2. 更新 `CHANGELOG.md`
3. 更新 `HARNESS_VERSION` 常量（`scripts/lib/harness-common.sh`）
4. 打 annotated tag：`git tag -a vX.Y.Z -m "vX.Y.Z: 简要摘要"`
5. Push tag：`git push origin vX.Y.Z`（GitHub Actions 自动创建 Release）

## 许可证

贡献的代码遵循 [Apache License 2.0](LICENSE).
