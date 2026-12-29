# 支持的 AI 智能体（16 种具名 + 1 个通用兜底）

`scripts/harness.sh` 自动检测当前 AI 编码智能体，生成对应的入口文件。
始终额外生成 `AGENTS.md` 作为跨平台兜底（但当检测到的智能体入口恰好为 `AGENTS.md`——如 Codex——时，二者合一，不重复生成）。

这是 **harness-init** 的核心能力之一：Harness Engineering "入口是力量的接口"——无论你用哪种 AI 编码工具，harness 都能自适应生成正确的入口文件，确保工程约束被读到。

## 检测顺序

1. **环境变量特征匹配**（`^` 锚定到行首，只匹配变量名避免误判）
2. **目标项目已有智能体配置目录或入口文件**
3. **当前工作目录已有智能体配置目录或入口文件**
4. **进程树检测**：向上遍历父进程，匹配已知 AI 工具进程名
5. **兜底：`generic` → `AGENTS.md`**

> ⚠️ 脚本的自动检测有局限性——某些智能体可能不设置环境变量、也没有配置目录。因此 **AI 在执行 SKILL.md 时应根据自身运行环境主动传递 `--agent` 参数**，不应盲目信任脚本自动检测。

## 完整列表

| 智能体             | 入口文件                            | --agent 参数    | 检测方式                                      |
| ------------------ | ----------------------------------- | --------------- | --------------------------------------------- |
| Claude Code        | `CLAUDE.md`                       | `claude-code` | `CLAUDE_CODE` 环境变量 / `.claude/` 目录  |
| Codex (OpenAI)     | `AGENTS.md`                       | `codex`       | `CODEX` 环境变量 / `.codex/` 目录         |
| Cursor             | `.cursorrules`                    | `cursor`      | `CURSOR` 环境变量 / `.cursor/` 目录       |
| Qoder              | `QODER.md`                        | `qoder`       | `QODER` 环境变量 / `.qoder/` 目录         |
| CodeBuddy          | `CODEBUDDY.md`                    | `codebuddy`   | `CODEBUDDY` 环境变量 / `.codebuddy/` 目录 |
| GitHub Copilot     | `.github/copilot-instructions.md` | `copilot`     | `COPILOT` 环境变量 / `.github/` 目录      |
| Windsurf           | `.windsurfrules`                  | `windsurf`    | `WINDSURF` 环境变量 / `.windsurf/` 目录   |
| Cline              | `.clinerules`                     | `cline`       | `CLINE` 环境变量 / `.cline/` 目录         |
| Aider              | `CONVENTIONS.md`                  | `aider`       | `AIDER` 环境变量 / `.aider/` 目录         |
| Continue           | `.continuerc.json`                | `continue`    | `CONTINUE` 环境变量 / `.continue/` 目录   |
| Cody (Sourcegraph) | `.cody/rules.md`                  | `cody`        | `CODY` 环境变量 / `.cody/` 目录           |
| Trae (ByteDance)   | `TRAE.md`                         | `trae`        | `TRAE` 环境变量 / `.trae/` 目录           |
| Amazon Q Developer | `.amazonq/rules.md`               | `amazon-q`    | `AMAZON_Q` 环境变量 / `.amazonq/` 目录    |
| Gemini Code Assist | `.gemini/rules.md`                | `gemini`      | `GEMINI` 环境变量 / `.gemini/` 目录       |
| Augment Code       | `.augment/rules.md`               | `augment`     | `AUGMENT` 环境变量 / `.augment/` 目录     |
| Replit             | `.replit`                         | `replit`      | `REPLIT` 环境变量 / `.replit/` 目录       |
| 通用（兜底）       | `AGENTS.md`                       | `generic`     | 无法识别时默认                                |

> 共 **16 种具名智能体** + 1 个通用兜底（generic）。
> ⚠️ Codex 的入口文件恰为 `AGENTS.md`（与兜底同名），当检测到 Codex 时二者合一，不重复生成。

## 手动指定

```bash
bash scripts/harness.sh init --agent cursor      # 生成 .cursorrules
bash scripts/harness.sh init --agent copilot     # 生成 .github/copilot-instructions.md
bash scripts/harness.sh init --agent claude-code # 生成 CLAUDE.md
bash scripts/harness.sh init --list-agents       # 查看全部
```

## 切换智能体

已初始化的项目可通过 `harness update` 切换：

```bash
bash scripts/harness.sh update --agent cursor --update-entry
```
