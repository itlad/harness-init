# Git 工作树（Git Worktree）开发约定

> 目的：**一个需求可能涉及多个开发单元、多个需求可能同时在推进**——
> 这是 Harness Engineering "约束是可复制的" 在 git 层面的体现：
> 把并行开发的隔离规则、分支命名、worktree 生命周期写成可复制的约定和脚本，
> 新项目无需重新摸索，一行 `setup` 就绪。
>
> 约定：每个被涉及的开发单元都从「最新远端默认分支」建一个**需求分支**，并用独立 **worktree** 承载开发，
> 主 checkout（各开发单元目录，如 `<项目根>/<单元A>`）保持默认分支干净，从而互不干扰。
> 本文件是开发前的必读规范（`ai-workflow.md` 引用）；所有 git 操作命令以本文件为准。

## 机制与事实

- 工作区根目录**本身不是** git 仓库；**每个 `<开发单元>` 是独立 git 仓库**（remote=`origin`）。
- **默认分支**：由 `git symbolic-ref refs/remotes/origin/HEAD` 自动检测（各仓库以既有为准，通常是 `master` 或 `main`）；需求分支一律基于**最新远端默认分支**创建（先 `git fetch origin`）。
- worktree 集中放在项目根下的独立目录（`.` 开头为**隐藏目录**，与项目目录区分）：
  ```
  <项目根>/.worktrees/<需求名>/
    ├── <单元A>/            ← 该需求在单元A仓库中的工作树
    └── <单元B>/            ← 该需求在单元B仓库中的工作树
  ```
  - `<需求名>` = 需求的 slug（简单格式 `YYYYMMDD-<slug>.md` 去 `.md`；目录格式取目录名），与分析目录 `analysis/<需求名>/` 对齐，方便对照。
  - 相对关系：开发单元目录位于 `<项目根>/<单元>`，故 worktree 路径取 `../.worktrees/<需求名>/<单元>`
    （在单元目录内执行时）；也可用脚本一键生成，见下。

## 分支命名

- **分支名称在需求文档中显式指定**（需求文件中的「分支名称」字段，见 `requirements/README.md`），以文档为准。
- 建议既有风格（连字符）：`feature-<YYYYMMDD>-<简述>`，如 `feature-20261216-order-status`。
- **同一需求涉及的所有开发单元使用同名分支**；不同需求分支名不同。

## 依赖需求（叠加分支 Stacked Branches）

- **场景**：需求 B 依赖需求 A，但 A 开发完成**不会立即发布、合并默认分支**（如等验收 / 等排期），B 又必须等 A 完成后才能开始——此时让 B 直接建立在 A 的代码上即可并行衔接。
- **机制**：在 B 的需求文件里加**「依赖分支」（可选，可多个，逗号/空格分隔）**，填被依赖需求的分支名（如 `- 依赖分支：feature-20261216-a`）。
  `setup` 仍**从最新远端默认分支建 B 的需求分支**，建好后**自动把依赖分支内容 merge 进 B 分支**，随后再开始开发：
  ```bash
  bash .harness/scripts/git-worktree.sh setup requirements/20261216-b.md
  # 目录格式也可：bash .harness/scripts/git-worktree.sh setup requirements/20261216-b
  # 输出会显示：依赖分支：feature-20261216-a（建分支后将先 merge 依赖分支内容）
  ```
  合并命令等价于：`git merge --no-edit <被依赖分支>`（叠加后 B 的分支历史同时含 A 的提交）。
- **四个注意点**：
  1. **被依赖分支必须先存在**：至少先为其执行过 `setup`（本地建了该分支），或已提交/推送；缺失时遍历到该依赖会警告并跳过合并（不会中断其它开发单元）。
  2. **merge 只取「已提交」内容**：A 的改动在其 worktree 里还是未提交状态时不会被带过来；开发中的部分先 commit 一次（B 里先拿到已提交的那部分，其余等 A 后续提交后再重跑 setup 同步）。
  3. **幂等可同步**：重复跑 `setup` 会再次尝试 merge，已合并则提示 `Already up to date`；被依赖分支出新提交后重跑 setup 即可把新内容合并进来。
  4. **冲突需人工解决**：merge 冲突时 `setup` 会提示，到 B 的工作树用 `git status` 查看冲突文件手解后继续开发。
- **提交/合并顺序**：B 的需求分支历史已含 A 的提交，但两个需求仍各走各的「提交」；合并到默认分支时**先合 A 再合 B**（若 A 被要求 rebase 或改动后，B 相应重跑 setup 合并同步）。

## 建工作树（进入开发前，每个被涉及的开发单元各执行一次）

> **推荐用脚本一行搞定**（自动解析需求文件的分支名+单元列表，幂等可重复执行）：
> ```bash
> bash .harness/scripts/git-worktree.sh setup requirements/20261216-订单状态优化.md
> # 目录格式也可：bash .harness/scripts/git-worktree.sh setup requirements/20261216-订单状态优化
> ```
> 手工命令见下，主要用于脚本异常或需要精确控制时。

在主 checkout 内执行：

```bash
cd <项目根>/<单元A>
git fetch origin
git worktree add ../.worktrees/<需求名>/<单元A> -b <需求分支名> origin/<默认分支>
```

- 该命令会同时：基于最新远端默认分支（通过 origin/HEAD 自动确定）创建 `<需求分支名>`，并把新工作树切到该分支。
- **幂等复用**（换会话/续做时先查再建）：
  ```bash
  bash .harness/scripts/git-worktree.sh status   # 总览：哪些单元已挂附加 worktree
  bash .harness/scripts/git-worktree.sh list     # 明细：每个单元的 worktree 与分支
  git -C <项目根>/<单元A> worktree add ../.worktrees/<需求名>/<单元A> <需求分支名>   # 分支已存在时省略 -b
  ```

## 开发纪律

- 该需求的所有代码改动**只在对应 worktree 内进行**；主 checkout（`<项目根>/<单元A>`）保持在默认分支干净，不做改动。
- harness 文档（`analysis/`、`progress.md`、`checkpoints/` 等）在 `<项目根>/.harness/` 主工作区编辑（不在任何 git 仓库内），各需求共享；需求分支只承载代码。
- 同一开发单元可**同时挂多个需求 worktree**（不同需求分支），互不影响。唯一限制：**同一仓库的两个工作树不能同时检出同一分支**——因各需求分支名不同，天然满足；不得手动把 worktree 切到默认分支或其他需求分支。

## 提交 / 推送 / 收尾

> **推荐用脚本一行搞定**：对需求涉及的每个 worktree 仓库，`add` 全部改动 → 按「需求内容 + 改动文件」
> 自动生成 commit message → `commit` → `push` 到需求分支（分支名 = 需求「分支名称」），未覆盖的单元会提示跳过：
> ```bash
> bash .harness/scripts/git-worktree.sh submit requirements/20261216-订单状态优化.md
> # 目录格式也可：bash .harness/scripts/git-worktree.sh submit requirements/20261216-订单状态优化
> ```
> **自动 commit message 格式（Conventional Commits 行业标准）**：
> 每个仓库独立生成，`<type>(<scope>): <需求标题>`，正文含 需求/分支/仓库 元信息 + **本仓库**改动清单 + diff 统计。
> - `type` 按需求分支前缀自动映射（Git Flow 语义）：`feature-*→feat`、`hotfix-*/fix-*/bugfix-*→fix`、`docs-*→docs`、`refactor-*→refactor`、`perf-*→perf`、`test-*→test`、`chore-*/build-*/ci-*→chore`、`style-*→style`，其余默认 `feat`。
> - `scope` = 开发单元短名（如 `user-center`）；多仓库需求中各仓库各自 commit，正文只列本项目改动文件。
> 手工命令见下，主要用于需要分段提交或精确控制 message 时。

```bash
# 在每个需求 worktree 内提交（why 优先）：
cd ../.worktrees/<需求名>/<单元A>
git add <files>
git commit -m "<干什么、为什么>"
git push origin <需求分支名>

# 评审与合并由人或 CI 完成；确认合入后清理（在主 checkout 内执行）：
git -C <项目根>/<单元A> worktree remove ../.worktrees/<需求名>/<单元A>
git -C <项目根>/<单元A> branch -d <需求分支名>
```

## 归档（需求合入主分支后的最终收尾）

> **推荐用脚本一行搞定**：对合入主分支的已完成需求，检查各项目分支已合入 → 删除远程分支（`git push origin --delete <分支>`）→ 移除 worktree → 删除本地分支。安全闸门：**未合入远端默认分支的分支拒绝删除**。
> ```bash
> bash .harness/scripts/git-worktree.sh archive requirements/20261216-订单状态优化.md
> # 目录格式也可：bash .harness/scripts/git-worktree.sh archive requirements/20261216-订单状态优化
> ```
> 归档成功后，AI 将需求文件和分析产出移入 `.harness/archived/`（参见 `ai-workflow.md` §2.7）。

## 安全与禁忌

- **不为回收而丢弃未提交工作**：`worktree remove` 前若有未提交改动先提交/暂存；必要时用 `-f` 前先确认。
- 创建分支必须基于远端最新默认分支（先 fetch），**不基于本地陈旧的默认分支**。
- 破坏性 git 操作（删除分支、强制推送、`git reset --hard` 等）执行前先向用户报备确认。
- 不在 worktree 里交叉操作其他需求分支；一个 worktree 只在创建它的那个需求分支上工作。
- 提交前自查：不误提交密钥/IP、不夹带大二进制；`requirements/` 原始需求文档属于主工作区，不随代码提交。