#!/usr/bin/env bash
# 需求分支 Worktree 管理脚本（结合 Harness）
# 用途：为 requirements/ 下一个需求所涉及的全部项目，从最新远端默认分支（origin/HEAD）创建同名需求分支 + 独立 worktree，
#       使多个需求可并行开发互不干扰。命令与禁忌约定见 .harness/standards/git-worktree.md。
#
# 用法：
#   bash .harness/scripts/git-worktree.sh setup <需求文件>    # 简单格式：requirements/20261216-xxx.md；目录格式：requirements/20261216-xxx 或 requirements/20261216-xxx/README.md
#   bash .harness/scripts/git-worktree.sh status               # 总览所有项目已挂载的 worktree 数量
#   bash .harness/scripts/git-worktree.sh list   [项目目录名]    # 查看指定项目（默认全部）的 worktree 明细
#   bash .harness/scripts/git-worktree.sh submit <需求文件>     # 逐个 worktree 仓库：add→生成 commit message→commit→push（分支名保持需求值）
#   bash .harness/scripts/git-worktree.sh archive <需求文件>    # 归档已完成需求：检查已合入远端默认分支 → 删除远程分支 → 移除 worktree（含本地分支）
#   bash .harness/scripts/git-worktree.sh remove [单元目录名]    # 移除所有 worktree（可指定单元目录名，只移除该单元的）
#   bash .harness/scripts/git-worktree.sh prune                  # 清理所有单元的失效 worktree 记录（等同 git worktree prune）
#
# 开发单元目录前缀：若各单元目录带统一前缀（如 <前缀>-<名>），可用环境变量 HARNESS_UNIT_PREFIX 声明
# （例如 HARNESS_UNIT_PREFIX=prefix- bash .../git-worktree.sh ...），需求文件里即可用短名引用；缺省不启用前缀补全。
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECTS_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"                # 工作区根（含全部开发单元目录）
WORKTREE_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)/.worktrees"  # 工作区根下（隐藏目录，与项目目录区分）
REGISTRY="$SCRIPT_DIR/../config/registry.yaml"
UNIT_PREFIX="${HARNESS_UNIT_PREFIX:-}"

# ── 检测远端默认分支（通过 origin/HEAD 自动确定，fallback 尝试常见名称）──
detect_default_branch() {
  local repo="$1" ref
  ref=$(git -C "$repo" symbolic-ref refs/remotes/origin/HEAD 2>/dev/null | sed 's|refs/remotes/origin/||')
  if [ -n "$ref" ]; then
    echo "$ref"
    return 0
  fi
  # fallback: origin/HEAD 未设置时尝试常见名称
  if git -C "$repo" show-ref --verify --quiet "refs/remotes/origin/main" 2>/dev/null; then
    echo "main"
  elif git -C "$repo" show-ref --verify --quiet "refs/remotes/origin/master" 2>/dev/null; then
    echo "master"
  else
    return 1
  fi
}

cmd="${1:-}"
if [ -z "$cmd" ]; then
  sed -n '/^用法：/,/约定见/p' "$0" | sed 's/^  //'
  exit 0
fi
shift || true

# ── 解析需求文件：分支名称 + 项目列表 ─────────────────────────────
# grab_vals：提取标记字段（key）的值，支持两种写法——
#   同行内联：`- 分支名称：feature-xxx`
#   下一行列表：`- 预估涉及项目：` 后跟 `  - 项目A` ...
grab_vals() {
  local key="$1" req="$2" line val started=0
  while IFS= read -r line || [ -n "$line" ]; do
    if [ "$started" = 1 ]; then
      # 值在后续行：遇空行 / 标题 / 新字段（含冒号）/ 纯中文行则停
      case "$line" in
        ''|'#'*|*'：'*|*':'*)            return ;;
      esac
      case "$line" in
        *[A-Za-z0-9]*)                   : ;;
        *)                               return ;;   # 无 ASCII → 视为字段名/说明，结束
      esac
      line="${line#"${line%%[![:space:]]*}"}"   # 去前导空白
      line="${line#- }"; line="${line#\* }"; line="${line#-}"
      [ -n "$line" ] && echo "$line"
      continue
    fi
    case "$line" in
      *"$key"*) started=1
        if [ "${line##*：}" != "$line" ] || [ "${line##*:}" != "$line" ]; then
          val="$(printf '%s' "$line" | sed -E 's/^.*[：:][[:space:]]*//')"
          [ -n "$val" ] && { echo "$val"; return; }
        fi
        ;;
    esac
  done < "$req"
}

parse_req() {
  local req="$1" s w
  # 支持两种格式：
  #   简单格式：requirements/20261216-xxx.md          → REQ_NAME = 20261216-xxx
  #   目录格式：requirements/20261216-xxx              → 自动定位 README.md
  #   目录格式：requirements/20261216-xxx/README.md   → REQ_NAME = 20261216-xxx
  if [ -d "$req" ]; then
    req="$req/README.md"
  fi
  [ -f "$req" ] || { echo "✗ 需求文件不存在：$req"; exit 1; }
  # 提取 slug：若父目录是 requirements（简单格式的 .md 直接放在 requirements/ 下），
  # 则用文件名去 .md；否则用父目录名（目录格式的 README.md）
  local parent_dir
  parent_dir="$(basename "$(dirname "$req")")"
  if [ "$parent_dir" = "requirements" ]; then
    REQ_NAME="$(basename "$req" .md)"
  else
    REQ_NAME="$parent_dir"
  fi
  BRANCH="$(grab_vals '分支名称' "$req" | head -1 | tr -d '[:space:]')"
  [ -n "$BRANCH" ] || { echo "✗ 需求文件缺少「分支名称」字段（模板见 requirements/README.md）"; exit 1; }
  PROJECTS=()
  while IFS= read -r s; do
    for w in $s; do PROJECTS+=("$w"); done
  done < <(grab_vals '预估涉及项目' "$req" | tr '、，,;/' ' ')
  [ "${#PROJECTS[@]}" -gt 0 ] || { echo "✗ 需求文件缺少「预估涉及项目」字段"; exit 1; }
  # 「依赖分支」可选：本需求依赖的其他需求分支名（可多个），建树后先 merge 其内容再开发
  DEPS=()
  while IFS= read -r s; do
    for w in $s; do DEPS+=("$w"); done
  done < <(grab_vals '依赖分支' "$req" | tr '、，,;；/' ' ')
}

# 项目别名 → 目录（registry 优先，其次按可选前缀直配）
resolve_dir() {
  local token="$1" hit
  [ -d "$PROJECTS_ROOT/$token" ] && { echo "$token"; return; }
  hit="$(grep -oE '^\s+- name: [^ ]+' "$REGISTRY" 2>/dev/null | sed -E 's/^\s+- name: //' | grep -E "(^$token$)|(^$token-)|(-$token$)" | head -1 || true)"
  [ -n "$hit" ] && [ -d "$PROJECTS_ROOT/$hit" ] && { echo "$hit"; return; }
  [ -n "$UNIT_PREFIX" ] && [ -d "$PROJECTS_ROOT/$UNIT_PREFIX$token" ] && { echo "$UNIT_PREFIX$token"; return; }
  echo ""
}

# 把需求文件「依赖分支」指定的分支内容 merge 进当前需求分支（从最新远端默认分支建分支后叠加依赖分支）
merge_deps() {
  local wt="$1" dep ref rc
  for dep in "${DEPS[@]:-}"; do
    [ -n "$dep" ] || continue
    if git -C "$wt" rev-parse --verify --quiet "refs/heads/$dep" >/dev/null 2>&1; then
      ref="$dep"
    elif git -C "$wt" rev-parse --verify --quiet "refs/remotes/origin/$dep" >/dev/null 2>&1; then
      ref="origin/$dep"
    else
      echo "  ⚠ 依赖分支「${dep}」不存在（本地/远程都没有），跳过合并——先为被依赖需求跑 setup 或确认其已提交/推送"
      continue
    fi
    echo "  ⟶ merge 依赖分支 ${ref} → ${BRANCH}"
    if git -C "$wt" merge --no-edit "$ref" >/dev/null 2>&1; then
      echo "     ✓ 合并完成（重复运行会提示 Already up to date，幂等）"
    else
      echo "  ✗ merge「${dep}」冲突/失败，请到工作树 ${wt} 手动解决（git status 查看冲突文件）后继续开发"
    fi
  done
}

setup() {
  local req="$1" d wt def_branch
  parse_req "$req"
  echo "█ 需求：$REQ_NAME ｜ 分支：$BRANCH ｜ 涉及项目：${#PROJECTS[@]}"
  if [ "${#DEPS[@]}" -gt 0 ]; then
    echo "  依赖分支：${DEPS[*]}（从最新远端默认分支建分支后将先 merge 依赖分支内容，再开始开发）"
  fi
  for token in "${PROJECTS[@]}"; do
    d="$(resolve_dir "$token")"
    [ -n "$d" ] || { echo "  ✗ 无法定位项目「${token}」，请核对 registry 或目录名"; continue; }
    wt="$WORKTREE_ROOT/$REQ_NAME/$d"
    if [ ! -e "$wt/.git" ]; then
      echo "—— ${d}：fetch origin + 建分支 $BRANCH + 加工作树"
      def_branch=$(detect_default_branch "$PROJECTS_ROOT/$d") || { echo "  ✗ 无法确定 ${d} 的远端默认分支（origin/HEAD 未设置且无 origin/main、origin/master）——跳过"; continue; }
      git -C "$PROJECTS_ROOT/$d" fetch origin --quiet || echo "  ⚠ fetch 失败，改用本地默认分支兜底"
      if git -C "$PROJECTS_ROOT/$d" show-ref --verify --quiet "refs/heads/$BRANCH"; then
        git -C "$PROJECTS_ROOT/$d" worktree add "$wt" "$BRANCH"        # 分支已存在：直接挂载
      else
        git -C "$PROJECTS_ROOT/$d" worktree add "$wt" -b "$BRANCH" "origin/$def_branch"
      fi
      echo "  ✓ $d → $BRANCH @ $wt"
    else
      echo "  ✓ $d 工作树已存在，复用：$wt"
    fi
    merge_deps "$wt"
  done
  echo
  echo '完成。开发请在各自 worktree 内进行（主 checkout 保持默认分支干净）。'
  echo '续做/复用：bash .harness/scripts/git-worktree.sh list 查看；重跑 setup 会自动跳过已挂项目。'
}

status() {
  local n=0
  for d in "$PROJECTS_ROOT"/*; do
    [ -d "$d/.git" ] || continue
    if [ "$(git -C "$d" worktree list | wc -l | tr -d ' ')" -gt 1 ]; then
      echo "  $(basename "$d")：$(git -C "$d" worktree list | sed 1d | wc -l | tr -d ' ') 个附加 worktree"
      n=$((n+1))
    fi
  done
  [ "$n" -gt 0 ] || echo "  当前无任何附加 worktree（全部项目仅主 checkout）。"
  echo '精确明细见：bash .harness/scripts/git-worktree.sh list'
}

list() {
  local target="${1:-}"
  if [ -n "$target" ]; then
    [ -d "$PROJECTS_ROOT/$target/.git" ] || { echo "✗ 无此项目仓库：$target"; exit 1; }
    git -C "$PROJECTS_ROOT/$target" worktree list
  else
    for d in "$PROJECTS_ROOT"/*; do
      [ -d "$d/.git" ] || continue
      git -C "$d" worktree list | sed -E "s|^$|  |" | sed "1s|^|== $(basename "$d") ==\n|"
    done
  fi
}

# 移除 worktree：可指定单元目录名（只移除该单元的），不加则移除所有 worktree
# 每个 worktree 先检查是否有未提交改动（有则跳过），再 git worktree remove + 删除本地分支
remove() {
  local target="${1:-}" req_name unit_name wt parent_repo branch n=0 skipped=0
  [ -d "$WORKTREE_ROOT" ] || { echo "（无 .worktrees 目录）"; return; }

  for req_dir in "$WORKTREE_ROOT"/*/ ; do
    [ -d "$req_dir" ] || continue
    req_name="$(basename "$req_dir")"

    for wt in "$req_dir"/*/; do
      [ -d "$wt" ] || continue
      unit_name="$(basename "$wt")"

      # 指定了单元名则只移除匹配的
      if [ -n "$target" ] && [ "$unit_name" != "$target" ]; then
        continue
      fi

      parent_repo="$PROJECTS_ROOT/$unit_name"
      [ -d "$parent_repo/.git" ] || { echo "  ✗ 仓库不存在：$unit_name ——跳过"; skipped=$((skipped+1)); continue; }

      # 获取当前分支名
      branch="$(git -C "$wt" branch --show-current 2>/dev/null || true)"
      [ -z "$branch" ] && branch="(detached)"

      # 检查是否有未提交改动
      if [ -n "$(git -C "$wt" status --porcelain 2>/dev/null)" ]; then
        echo "  ⚠ $req_name / $unit_name（$branch）：有未提交改动，跳过——请先提交或 git reset"
        skipped=$((skipped+1))
        continue
      fi

      echo "—— $req_name / $unit_name（$branch）：移除 worktree"
      if git -C "$parent_repo" worktree remove "$wt" 2>/dev/null; then
        echo "     ✓ worktree 已移除"
        # 删除本地分支（如果存在且不在其他 worktree 中）
        if [ -n "$branch" ] && [ "$branch" != "(detached)" ] && git -C "$parent_repo" show-ref --verify --quiet "refs/heads/$branch" 2>/dev/null; then
          git -C "$parent_repo" branch -d "$branch" 2>/dev/null && \
            echo "     ✓ 本地分支 $branch 已删除" || \
            echo "     ⚠ 本地分支 $branch 删除失败（可能含未推送提交，保留）"
        fi
        n=$((n+1))
      else
        echo "  ✗ 移除失败"
        skipped=$((skipped+1))
      fi
    done
  done

  [ "$n" -gt 0 ] && echo "完成：移除 $n 个 worktree"
  [ "$skipped" -gt 0 ] && echo "跳过 $skipped 个（有未提交改动或移除失败）"
  [ "$n" -eq 0 ] && [ "$skipped" -eq 0 ] && echo "（无 worktree 需移除）"
}

# 清理所有单元的失效 worktree 记录（等同 git worktree prune，目录已不存在的自动清理）
prune() {
  local d n=0
  for d in "$PROJECTS_ROOT"/*; do
    [ -d "$d/.git" ] || continue
    git -C "$d" worktree prune -v
    n=$((n+1))
  done
  [ "$n" -gt 0 ] && echo "完成：已对 $n 个单元执行 prune"
}

# Git Flow 分支前缀 → Conventional Commits type（默认 feat）
type_from_branch() {
  case "$1" in
    hotfix-*|fix-*|bugfix-*) echo "fix" ;;
    docs-*)                   echo "docs" ;;
    chore-*|build-*|ci-*)     echo "chore" ;;
    refactor-*)               echo "refactor" ;;
    perf-*)                   echo "perf" ;;
    test-*)                   echo "test" ;;
    style-*)                  echo "style" ;;
    *)                        echo "feat" ;;
  esac
}

# 生成 Conventional Commits 风格 message（Git Flow 标准）：
#   <type>(<scope>): <subject>`（type 取自需求分支前缀；scope=本项目的短名；subject=需求标题）
#   正文：需求/分支/仓库元信息 + 本仓库（本项目）改动的文件清单 + diff 统计。
# 多仓库时每个仓库独立生成，正文改动清单只含本仓库文件。
gen_commit_msg() {
  local req="$1" wt="$2" d="$3" token="$4" title files stat type
  title="$(grep -m1 '^# ' "$req" | sed -E 's/^#+[[:space:]]*//')"
  [ -n "$title" ] || title="$REQ_NAME"
  type="$(type_from_branch "$BRANCH")"
  files="$(git -C "$wt" status --porcelain | sed -E 's/^(...)[[:space:]]+/\1 /' | head -60)"
  stat="$(git -C "$wt" diff --stat HEAD 2>/dev/null | tail -1)"
  {
    printf '%s(%s): %s\n' "$type" "$token" "$title"
    printf '\n需求：%s ｜ 分支：%s ｜ 仓库：%s\n' "$REQ_NAME" "$BRANCH" "$d"
    printf '\n改动文件（%s）：\n' "$d"
    if [ -n "$files" ]; then
      printf '%s\n' "$files" | sed 's/^/  /'
    else
      printf '%s\n' '  （仅校验/无文件变更明细）'
    fi
    if [ -n "$stat" ]; then
      printf '\n%s\n' "$stat"
    fi
  }
}

# 提交需求：对每个涉及项目的 worktree 仓库 add→commit→push（分支保持与需求「分支名称」一致）
submit() {
  local req="$1" d wt msg cur n=0 rc
  parse_req "$req"
  echo "█ 提交需求：$REQ_NAME ｜ 分支 $BRANCH"
  for token in "${PROJECTS[@]}"; do
    d="$(resolve_dir "$token")"
    [ -n "$d" ] || { echo "  ✗ 无法定位项目「${token}」（不在 registry/目录）——跳过"; continue; }
    wt="$WORKTREE_ROOT/$REQ_NAME/$d"
    if [ ! -e "$wt/.git" ]; then   # worktree 的 .git 是文件而非目录，用 -e 判断
      echo "  — ${d}：无该需求 worktree（先跑 setup，或已清理）——跳过"
      continue
    fi
    cur="$(git -C "$wt" branch --show-current 2>/dev/null || true)"
    if [ -n "$cur" ] && [ "$cur" != "$BRANCH" ]; then
      echo "  ✗ ${d}：当前检出分支「${cur}」≠ 需求分支「${BRANCH}」，跳过（在 worktree 内切到 $BRANCH 或核对需求文件）"
      continue
    fi
    if [ -z "$(git -C "$wt" status --porcelain)" ]; then
      echo "  ✓ ${d}：工作区干净，无需提交"
      continue
    fi
    echo "—— ${d}：add 全部改动 → 生成 message → commit → push origin/$BRANCH"
    git -C "$wt" add -A
    msg="$(gen_commit_msg "$req" "$wt" "$d" "$token")"
    printf '%s\n' "$msg"
    rc=0; printf '%s\n' "$msg" | git -C "$wt" commit -F - || rc=$?
    if [ "$rc" -ne 0 ]; then
      echo "  ✗ ${d}：commit 失败（rc=${rc}），未推送"; continue
    fi
    git -C "$wt" push -u origin "$BRANCH"
    echo "  ✓ $d → 已推送 origin/$BRANCH"
    n=$((n+1))
  done
  if [ "$n" -eq 0 ]; then
    echo '（无任何仓库被提交）'
  else
    echo "完成：共提交 $n 个仓库。未覆盖的项目若本应改动，请核对需求「预估涉及项目」与 setup 是否齐全。"
  fi
}

# ── 归档已完成需求 ─────────────────────────────────────────────
# 前置条件（由 AI 在调用前检查，脚本也做 git 级兜底验证）：
#   1. 需求已走完「提交」阶段（分支已 push 到远程）
#   2. 分支已合入远端默认分支
# 操作：逐项目检查 → 删除远程分支 → 移除 worktree → 删除本地分支
# 未合入的分支拒绝删除（安全闸门），已合入但远程分支不存在的继续清理本地。
archive() {
  local req="$1" d wt branch default_branch all_merged=true n_deleted=0 n_skipped=0

  parse_req "$req"
  echo "█ 归档需求：$REQ_NAME ｜ 分支：$BRANCH"
  echo

  for token in "${PROJECTS[@]}"; do
    d="$(resolve_dir "$token")"
    [ -n "$d" ] || { echo "  ✗ 无法定位项目「${token}」——跳过"; n_skipped=$((n_skipped+1)); all_merged=false; continue; }

    # 检测远端默认分支（通过 origin/HEAD 自动确定）
    default_branch=$(detect_default_branch "$PROJECTS_ROOT/$d") || {
      echo "  ✗ ${d}：无法确定远端默认分支（origin/HEAD 未设置且无 origin/main 或 origin/master）——跳过"
      n_skipped=$((n_skipped+1)); all_merged=false
      continue
    }

    # 拉取最新远端状态
    git -C "$PROJECTS_ROOT/$d" fetch origin --quiet 2>/dev/null || true

    # 检查远程分支是否存在
    if ! git -C "$PROJECTS_ROOT/$d" ls-remote --heads origin "$BRANCH" 2>/dev/null | grep -q "refs/heads/$BRANCH"; then
      echo "  ⚠ ${d}：远程分支 origin/${BRANCH} 不存在（可能已被删除），仅清理本地"
      n_skipped=$((n_skipped+1))
      # 仍尝试清理本地 worktree 和分支
      wt="$WORKTREE_ROOT/$REQ_NAME/$d"
      if [ -e "$wt/.git" ]; then
        if git -C "$PROJECTS_ROOT/$d" worktree remove "$wt" 2>/dev/null; then
          echo "     ✓ worktree 已移除"
        else
          echo "     ⚠ worktree 移除失败（可能有未提交改动）"
        fi
      fi
      if git -C "$PROJECTS_ROOT/$d" show-ref --verify --quiet "refs/heads/$BRANCH" 2>/dev/null; then
        git -C "$PROJECTS_ROOT/$d" branch -d "$BRANCH" 2>/dev/null && \
          echo "     ✓ 本地分支 ${BRANCH} 已删除" || \
          echo "     ⚠ 本地分支删除失败（可手动 git branch -D ${BRANCH}）"
      fi
      echo
      continue
    fi

    # 🔒 安全闸门：检查分支是否已合入远端默认分支
    if ! git -C "$PROJECTS_ROOT/$d" branch -r --merged "origin/$default_branch" 2>/dev/null | grep -q "origin/$BRANCH"; then
      echo "  ✗ ${d}：origin/${BRANCH} 未合入 origin/${default_branch} ——拒绝归档，跳过"
      echo "     （请先合并该分支到 ${default_branch}，或确认已通过 PR/MR 合入）"
      n_skipped=$((n_skipped+1)); all_merged=false
      echo
      continue
    fi

    echo "  ✓ ${d}：origin/${BRANCH} 已合入 origin/${default_branch}"

    # 1) 删除远程分支
    echo -n "     ⟶ 删除远程分支 origin/${BRANCH} ... "
    if git -C "$PROJECTS_ROOT/$d" push origin --delete "$BRANCH" 2>/dev/null; then
      echo "✓"
      n_deleted=$((n_deleted+1))
    else
      echo "⚠ 失败（可能已被删除或权限不足）"
    fi

    # 2) 移除 worktree
    wt="$WORKTREE_ROOT/$REQ_NAME/$d"
    if [ -e "$wt/.git" ]; then
      echo -n "     ⟶ 移除 worktree ... "
      if git -C "$PROJECTS_ROOT/$d" worktree remove "$wt" 2>/dev/null; then
        echo "✓"
      else
        echo "⚠ 失败（可能有未提交改动，用 git -C ${PROJECTS_ROOT}/${d} worktree remove -f ${wt} 强制移除）"
      fi
    else
      echo "     （无 worktree，跳过）"
    fi

    # 3) 删除本地分支（仅当未被其他 worktree 检出时）
    if git -C "$PROJECTS_ROOT/$d" show-ref --verify --quiet "refs/heads/$BRANCH" 2>/dev/null; then
      echo -n "     ⟶ 删除本地分支 ${BRANCH} ... "
      if git -C "$PROJECTS_ROOT/$d" branch -d "$BRANCH" 2>/dev/null; then
        echo "✓"
      else
        echo "⚠ 删除失败（可手动 git -C ${PROJECTS_ROOT}/${d} branch -D ${BRANCH}）"
      fi
    fi
    echo
  done

  if [ "$all_merged" = true ]; then
    echo "✓ 归档完成：${REQ_NAME}（${n_deleted} 个远程分支已删除）"
    return 0
  elif [ "$n_deleted" -gt 0 ]; then
    echo "⚠ 部分归档：${REQ_NAME}（${n_deleted} 个远程分支已删除，${n_skipped} 个项目跳过）"
    return 0
  else
    echo "✗ 未执行任何归档操作：${REQ_NAME}（${n_skipped} 个项目均不满足归档条件）"
    return 1
  fi
}

case "$cmd" in
  setup)  [ $# -ge 1 ] && setup "$1" || { echo "需指定需求文件（简单格式：requirements/20261216-xxx.md；目录格式：requirements/20261216-xxx 或 requirements/20261216-xxx/README.md）"; exit 1; } ;;
  status) status ;;
  list)   list "${1:-}" ;;
  submit) [ $# -ge 1 ] && submit "$1" || { echo "需指定需求文件（简单格式：requirements/20261216-xxx.md；目录格式：requirements/20261216-xxx 或 requirements/20261216-xxx/README.md）"; exit 1; } ;;
  archive) [ $# -ge 1 ] && archive "$1" || { echo "需指定需求文件（简单格式：requirements/20261216-xxx.md；目录格式：requirements/20261216-xxx 或 requirements/20261216-xxx/README.md）"; exit 1; } ;;
  remove) remove "${1:-}" ;;
  prune)  prune ;;
  *) cat <<'EOF'
用法：
  bash .harness/scripts/git-worktree.sh setup <需求文件>     # 为涉及的每个开发单元从远端默认分支建同名分支 + worktree
  bash .harness/scripts/git-worktree.sh status                # 总览所有开发单元 worktree 装载情况
  bash .harness/scripts/git-worktree.sh list [单元目录名]       # 查看某开发单元（默认全部）的 worktree 明细
  bash .harness/scripts/git-worktree.sh submit <需求文件>      # 逐个 worktree 仓库提交并推送（分支名与需求一致）
  bash .harness/scripts/git-worktree.sh archive <需求文件>     # 归档已完成需求：检查已合入 → 删除远程分支 → 移除 worktree
  bash .harness/scripts/git-worktree.sh remove [单元目录名]    # 移除所有 worktree（可指定单元目录名，只移除该单元的）
  bash .harness/scripts/git-worktree.sh prune                  # 清理所有单元的失效 worktree 记录（等同 git worktree prune）
约定见 .harness/standards/git-worktree.md（分支命名、开发纪律、提交、收尾与清理）。
EOF
     ;;
esac