#!/usr/bin/env bash
# harness-validate.sh —— 校验 Harness 配置完整性
# 对目标项目的 .harness/ 做结构化校验，确保所有文件存在、占位已填充、
# 注册表一致、脚本可执行，并在发现问题时以非 0 退出码退出。
#
# 用法：
#   bash harness-validate.sh [<目标项目根>] [选项]
#     不带 <目标项目根> 时默认以当前目录为目标。
#
# 选项：
#   --quiet           安静模式：只输出错误，校验通过则不输出
#   --json            以 JSON 格式输出校验结果
#   --skip-knowledge  跳过 knowledge/ 占位检查（尚未执行 AI 填充步骤时使用）
#   --skip-registry   跳过注册表校验
#   --skip-entry      跳过入口文件校验
#   --secrets-scan    检查是否误写入疑似密钥/内网地址等敏感信息
#   --strict          严格模式：警告也视为失败
#   --help            显示此帮助
#
# 退出码：
#   0 = 全部通过
#   1 = 有错误（结构性问题）
#   2 = 有警告（建议修复，--strict 下同错误）
#   3 = 目标目录无 .harness（未初始化）
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/lib/harness-common.sh"
# 不依赖 assets/ —— 本脚本纯校验，不需要模板

# (颜色和格式化函数由 harness-common.sh 提供)

# ── 校验结果收集 ──────────────────────────────────────────────

ERRORS=0
WARNINGS=0
PASSES=0
ISSUES=""          # 多行，每行一条：LEVEL|file|message
JSON_ISSUES=""     # JSON 数组元素（逗号分隔）

add_error() {
  local file="$1" msg="$2"
  ERRORS=$((ERRORS + 1))
  ISSUES="${ISSUES}ERROR|${file}|${msg}
"
  JSON_ISSUES="${JSON_ISSUES}{\"severity\":\"error\",\"file\":\"${file}\",\"message\":\"${msg}\"},"
}

add_warning() {
  local file="$1" msg="$2"
  WARNINGS=$((WARNINGS + 1))
  ISSUES="${ISSUES}WARN|${file}|${msg}
"
  JSON_ISSUES="${JSON_ISSUES}{\"severity\":\"warning\",\"file\":\"${file}\",\"message\":\"${msg}\"},"
}

add_pass() {
  PASSES=$((PASSES + 1))
}

# ── 帮助 ──────────────────────────────────────────────────────

show_help() {
  cat <<'HELPEOF'
harness-validate.sh —— 校验 Harness 配置完整性

用法：
  bash harness-validate.sh [<目标项目根>] [选项]

选项：
  --quiet            安静模式：只输出错误，校验通过则不输出
  --json             以 JSON 格式输出校验结果
  --skip-knowledge   跳过 knowledge/ 占位检查（AI 尚未填充时使用）
  --skip-registry    跳过注册表校验
  --skip-entry       跳过入口文件校验
  --strict           严格模式：警告也视为失败
  --help             显示此帮助

退出码：
  0 = 全部通过
  1 = 有错误
  2 = 有警告（--strict 下视为错误，退 1）
  3 = 目标目录无 .harness（未初始化）
HELPEOF
  exit 0
}

# ── 参数解析 ──────────────────────────────────────────────────

TARGET=""
QUIET=false
AS_JSON=false
SKIP_KNOWLEDGE=false
SKIP_REGISTRY=false
SKIP_ENTRY=false
SKIP_SECRETS=false
SECRETS_SCAN=false
STRICT=false

for a in "$@"; do
  case "$a" in
    --help)            show_help ;;
    --version)         print_version; exit 0 ;;
    --quiet)           QUIET=true ;;
    --json)            AS_JSON=true ;;
    --skip-knowledge)  SKIP_KNOWLEDGE=true ;;
    --skip-registry)   SKIP_REGISTRY=true ;;
    --skip-entry)      SKIP_ENTRY=true ;;
    --secrets-scan)    SECRETS_SCAN=true ;;
    --strict)          STRICT=true ;;
    *)                 TARGET="$a" ;;
  esac
done

[ -n "$TARGET" ] || TARGET="$PWD"
mkdir -p "$TARGET" 2>/dev/null || true
TARGET="$(cd "$TARGET" 2>/dev/null && pwd)" || { echo "✗ 无法访问目标目录：${TARGET}"; exit 3; }

H="$TARGET/.harness"

# ── 输出辅助 ──────────────────────────────────────────────────

log_error()   { local f="$1" m="$2"; if [ "$AS_JSON" = false ] && ! $QUIET; then echo "  $(red '✗') ${C_RED}${m}${C_RESET}  $(dim "[${f}]")"; fi; }
log_warning() { local f="$1" m="$2"; if [ "$AS_JSON" = false ] && ! $QUIET; then echo "  $(yellow '⚠') ${C_YELLOW}${m}${C_RESET}  $(dim "[${f}]")"; fi; }
log_pass()    { local f="$1" m="$2"; if [ "$AS_JSON" = false ] && ! $QUIET; then echo "  $(green '✓') ${m}  $(dim "[${f}]")"; fi; }

# ── 入口 ──────────────────────────────────────────────────────

if [ ! -d "$H" ]; then
  if $AS_JSON; then
    echo '{"status":"not_initialized","harness_dir":"'$H'","errors":[{"severity":"error","file":"N/A","message":".harness 目录不存在，请先运行 scripts/harness-init.sh 初始化"}]}'
  else
    echo "✗ .harness 目录不存在（${TARGET}/.harness）"
    echo "  请先运行 scripts/harness-init.sh 初始化。"
  fi
  exit 3
fi

if ! $AS_JSON; then
  echo "█ harness-validate → ${TARGET}"
  echo
fi

# ══════════════════════════════════════════════════════════════
# 1. 目录结构校验
# ══════════════════════════════════════════════════════════════

if ! $AS_JSON && ! $QUIET; then echo "$(cyan '── 目录结构')"; fi

REQUIRED_DIRS="config knowledge standards scripts requirements analysis checkpoints"
for d in $REQUIRED_DIRS; do
  if [ -d "$H/$d" ]; then
    add_pass
    log_pass "$H/$d/" "目录存在"
  else
    add_error "$H/$d/" "目录缺失"
    log_error "$H/$d/" "目录缺失"
  fi
done

# ══════════════════════════════════════════════════════════════
# 2. 必要文件校验
# ══════════════════════════════════════════════════════════════

REQUIRED_FILES="progress.md config/registry.yaml"
REQUIRED_FILES="$REQUIRED_FILES knowledge/project-overview.md knowledge/architecture.md knowledge/projects-catalog.md"
REQUIRED_FILES="$REQUIRED_FILES standards/team-standard.md standards/ai-workflow.md standards/git-worktree.md standards/harness-usage.md"
REQUIRED_FILES="$REQUIRED_FILES scripts/git-worktree.sh"
REQUIRED_FILES="$REQUIRED_FILES requirements/README.md analysis/README.md"

if ! $AS_JSON && ! $QUIET; then
  echo
  echo "$(cyan '── 必要文件')"
fi

for f in $REQUIRED_FILES; do
  if [ -f "$H/$f" ]; then
    add_pass
    log_pass "$f" "文件存在"
  else
    add_error "$f" "文件缺失"
    log_error "$f" "文件缺失"
  fi
done

# ══════════════════════════════════════════════════════════════
# 3. 脚本可执行校验
# ══════════════════════════════════════════════════════════════

if ! $AS_JSON && ! $QUIET; then
  echo
  echo "$(cyan '── 脚本可执行')"
fi

if [ -f "$H/scripts/git-worktree.sh" ]; then
  if [ -x "$H/scripts/git-worktree.sh" ]; then
    add_pass
    log_pass "scripts/git-worktree.sh" "可执行"
  else
    add_warning "scripts/git-worktree.sh" "存在但不可执行（chmod +x）"
    log_warning "scripts/git-worktree.sh" "存在但不可执行"
  fi
fi

# ══════════════════════════════════════════════════════════════
# 4. 入口文件校验
# ══════════════════════════════════════════════════════════════

if ! $SKIP_ENTRY; then
  if ! $AS_JSON && ! $QUIET; then
    echo
    echo "$(cyan '── 入口文件')"
  fi

  # 检查是否有至少一个 AI 入口文件存在
  ENTRY_PATTERNS="$(get_all_entry_patterns) $(get_all_dir_entry_patterns)"
  ENTRY_FOUND=false

  for pattern in $ENTRY_PATTERNS; do
    if [ -e "$TARGET/$pattern" ]; then
      ENTRY_FOUND=true
      if [ -f "$TARGET/$pattern" ]; then
        add_pass
        log_pass "$pattern" "入口文件存在"
      elif [ -d "$TARGET/$pattern" ]; then
        # 某些入口可能是目录（如 .replit、.github）
        add_pass
        log_pass "$pattern" "入口文件（目录）存在"
      fi
    fi
  done

  if ! $ENTRY_FOUND; then
    add_error "根目录" "未找到任何 AI 入口文件"
    log_error "根目录" "未找到任何 AI 入口文件"
  fi

  # AGENTS.md 兜底检查
  if [ ! -f "$TARGET/AGENTS.md" ]; then
    add_warning "AGENTS.md" "缺少跨平台兜底入口文件 AGENTS.md"
    log_warning "AGENTS.md" "缺少跨平台兜底入口文件"
  fi
else
  if ! $AS_JSON && ! $QUIET; then
    echo
    echo "$(cyan '── 入口文件') $(dim '（--skip-entry，跳过）')"
  fi
fi

# ══════════════════════════════════════════════════════════════
# 5. 注册表校验（registry.yaml）
# ══════════════════════════════════════════════════════════════

if ! $SKIP_REGISTRY; then
  if ! $AS_JSON && ! $QUIET; then
    echo
    echo "$(cyan '── 注册表（registry.yaml）')"
  fi

  REGISTRY="$H/config/registry.yaml"

  if [ -f "$REGISTRY" ]; then
    # 5a) 基本 YAML 语法检查 —— 用 grep 做启发式校验
    # 检查是否有单位声明
    if grep -q 'totalUnits:' "$REGISTRY" 2>/dev/null; then
      DECLARED_TOTAL=$(grep -m1 'totalUnits:' "$REGISTRY" 2>/dev/null | sed 's/.*totalUnits: *//' | tr -d ' ')
      add_pass
      log_pass "config/registry.yaml" "totalUnits 已声明"
    else
      add_warning "config/registry.yaml" "缺少 totalUnits 字段"
      log_warning "config/registry.yaml" "缺少 totalUnits 字段"
      DECLARED_TOTAL=""
    fi

    # 5b) 检查是否仍为占位（未填充）
    if grep -qE '<项目名>|<N>|<一句话>' "$REGISTRY" 2>/dev/null; then
      add_warning "config/registry.yaml" "仍含占位符（<项目名>/<N>/<一句话>），可能未完成 AI 填充"
      log_warning "config/registry.yaml" "仍含占位符，可能未完成 AI 填充"
    fi

    # 5c) 统计 units 条目数并与 totalUnits 比对
    UNIT_COUNT=$(grep -cE '^[[:space:]]*-[[:space:]]*name:' "$REGISTRY" 2>/dev/null || echo "0")
    if [ -n "$DECLARED_TOTAL" ] && [ "$DECLARED_TOTAL" != "<N>" ]; then
      if [ "$UNIT_COUNT" -eq "$DECLARED_TOTAL" ] 2>/dev/null; then
        add_pass
        log_pass "config/registry.yaml" "单元数一致（totalUnits=${DECLARED_TOTAL}，实际 ${UNIT_COUNT} 条）"
      else
        add_error "config/registry.yaml" "totalUnits=${DECLARED_TOTAL} 但实际有 ${UNIT_COUNT} 条 name 条目"
        log_error "config/registry.yaml" "totalUnits(${DECLARED_TOTAL}) ≠ 实际条目(${UNIT_COUNT})"
      fi
    fi

    # 5d) 检查每个 unit 的必要字段
    if [ "$UNIT_COUNT" -gt 0 ]; then
      # 提取每个 unit name
      UNIT_NAMES=$(grep -E '^[[:space:]]*-[[:space:]]*name:' "$REGISTRY" 2>/dev/null | sed 's/.*name: *//' | tr -d ' ')
      REQUIRED_UNIT_FIELDS="displayName description framework orm cache mq config layers businessDomain keyDependencies"
      while IFS= read -r uname; do
        [ -z "$uname" ] && continue
        for field in $REQUIRED_UNIT_FIELDS; do
          # 简单检查：在同一个 unit 块内是否有该字段
          # 方法：从 name: xxx 行到下个 name: 或文件结尾之间搜索
          # 这很启发式但实用 —— 用 awk 提取 unit 块
          true
        done
      done <<< "$UNIT_NAMES"

      # 用 awk 提取每个 unit 块，检查字段完整性
      # 增强健壮性：先过滤注释行再解析，避免注释中的 '- name:' 被误解析
      UNIT_FIELD_ISSUES=$(grep -v '^\s*#' "$REGISTRY" 2>/dev/null | awk -v RS='- name:' 'NR>1 {
        block = $0
        # 跳过注释行中的 name（二次保险）
        if (block ~ /^\s*#/) next
        name = $1; gsub(/^[[:space:]]+|[[:space:]]+$/, "", name)
        # 跳过空 name
        if (name == "") next
        missing = ""
        if (block !~ /displayName:/) missing = missing " displayName"
        if (block !~ /description:/) missing = missing " description"
        if (block !~ /framework:/)  missing = missing " framework"
        if (block !~ /projectType:/) missing = missing " projectType"
        if (missing != "") printf "%s:%s\n", name, missing
      }' 2>/dev/null)

      if [ -n "$UNIT_FIELD_ISSUES" ]; then
        while IFS= read -r line; do
          [ -z "$line" ] && continue
          local_uname="${line%%:*}"
          local_missing="${line#*:}"
          add_warning "config/registry.yaml" "单元 '${local_uname}' 缺字段:${local_missing}"
          log_warning "config/registry.yaml" "单元 '${local_uname}' 缺字段:${local_missing}"
        done <<< "$UNIT_FIELD_ISSUES"
      else
        add_pass
        log_pass "config/registry.yaml" "所有单元必要字段完整"
      fi

      # 5e) 端口冲突检查
      PORTS=$(grep -E '^[[:space:]]*port:' "$REGISTRY" 2>/dev/null | grep -v '#' | sed 's/.*port: *//' | tr -d ' ')
      if [ -n "$PORTS" ]; then
        DUP_PORTS=$(echo "$PORTS" | sort | uniq -d)
        if [ -n "$DUP_PORTS" ]; then
          for dp in $DUP_PORTS; do
            add_warning "config/registry.yaml" "端口 ${dp} 被多个单元使用"
            log_warning "config/registry.yaml" "端口 ${dp} 重复"
          done
        else
          add_pass
          log_pass "config/registry.yaml" "端口无冲突"
        fi
      fi
    fi

    # 5f) basePath 校验
    REG_BASEPATH=$(grep -m1 'basePath:' "$REGISTRY" 2>/dev/null | sed 's/.*basePath: *//' | tr -d ' ')
    if [ -n "$REG_BASEPATH" ] && [ "$REG_BASEPATH" != "<工作区绝对路径>" ]; then
      if [ -d "$REG_BASEPATH" ]; then
        add_pass
        log_pass "config/registry.yaml" "basePath 可达"
      else
        add_warning "config/registry.yaml" "basePath (${REG_BASEPATH}) 不可访问"
        log_warning "config/registry.yaml" "basePath 不可访问"
      fi
    fi
  else
    add_error "config/registry.yaml" "注册表文件不存在"
    log_error "config/registry.yaml" "注册表文件不存在"
  fi
else
  if ! $AS_JSON && ! $QUIET; then
    echo
    echo "$(cyan '── 注册表') $(dim '（--skip-registry，跳过）')"
  fi
fi

# ══════════════════════════════════════════════════════════════
# 6. knowledge/ 占位检查
# ══════════════════════════════════════════════════════════════

if ! $SKIP_KNOWLEDGE; then
  if ! $AS_JSON && ! $QUIET; then
    echo
    echo "$(cyan '── knowledge/ 占位检查')"
  fi

  KNOWLEDGE_FILES="knowledge/project-overview.md knowledge/architecture.md knowledge/projects-catalog.md"

  PLACEHOLDER_PATTERNS="<项目名>|<N>|<一句话>|<today>|<占位>|<AI 扫描后填充>|<工作区绝对路径>|<agent>|<prefix>"

  ANY_PLACEHOLDER=false
  for kf in $KNOWLEDGE_FILES; do
    if [ -f "$H/$kf" ]; then
      if echo "$PLACEHOLDER_PATTERNS" | grep -q '|'; then
        MATCHES=$(grep -nE "$(echo "$PLACEHOLDER_PATTERNS" | sed 's/|/|/g')" "$H/$kf" 2>/dev/null || true)
        if [ -n "$MATCHES" ]; then
          ANY_PLACEHOLDER=true
          add_warning "$kf" "仍含占位符，可能未完成 AI 填充"
          log_warning "$kf" "仍含占位符"
        else
          add_pass
          log_pass "$kf" "无占位符，已填充"
        fi
      fi
    fi
  done

  # progress.md 占位检查
  if [ -f "$H/progress.md" ]; then
    PROG_MATCHES=$(grep -nE "$(echo "$PLACEHOLDER_PATTERNS" | sed 's/|/|/g')" "$H/progress.md" 2>/dev/null || true)
    if [ -n "$PROG_MATCHES" ]; then
      add_warning "progress.md" "仍含占位符，可能未完成 AI 填充"
      log_warning "progress.md" "仍含占位符"
    else
      add_pass
      log_pass "progress.md" "无占位符，已填充"
    fi
  fi

  if ! $ANY_PLACEHOLDER; then
    add_pass
  fi
else
  if ! $AS_JSON && ! $QUIET; then
    echo
    echo "$(cyan '── knowledge/ 占位检查') $(dim '（--skip-knowledge，跳过）')"
  fi
fi

# ══════════════════════════════════════════════════════════════
# 8. 敏感信息扫描（可选 --secrets-scan）
# ══════════════════════════════════════════════════════════════

if $SECRETS_SCAN; then
  if ! $AS_JSON && ! $QUIET; then
    echo
    echo "$(cyan '── 敏感信息扫描')"
  fi

  # 常见敏感模式：AWS Key / OpenAI Key / GitHub Token / 内网 IP / 密码特征
  SECRET_PATTERNS='(AKIA[0-9A-Z]{16})|(sk-[a-zA-Z0-9]{32})|(ghp_[a-zA-Z0-9]{36})|(api_key\s*[:=]\s*["'\''][a-zA-Z0-9_-]{20,})|(password\s*[:=]\s*["'\''][^"'\'']{4,}["'\''])|(10\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3})|(192\.168\.[0-9]{1,3}\.[0-9]{1,3})'

  SECRET_HITS=$(grep -rnE "$SECRET_PATTERNS" "$H/" 2>/dev/null | grep -v '.bak$' | grep -v '.harness-backup-' || true)

  if [ -n "$SECRET_HITS" ]; then
    SECRET_COUNT=$(echo "$SECRET_HITS" | wc -l | tr -d ' ')
    while IFS= read -r hit; do
      [ -z "$hit" ] && continue
      # 只记录文件路径，不输出匹配内容（避免二次泄露）
      local hit_file=$(echo "$hit" | cut -d: -f1)
      add_warning "${hit_file#$H/}" "疑似含敏感信息（密钥/内网地址），请人工审查"
      log_warning "${hit_file#$H/}" "疑似含敏感信息"
    done <<< "$SECRET_HITS"
  else
    add_pass
    log_pass "全部文件" "未发现疑似敏感信息"
  fi
else
  if ! $AS_JSON && ! $QUIET; then
    echo
    echo "$(cyan '── 敏感信息扫描') $(dim '（--secrets-scan 启用）')"
  fi
fi

# ══════════════════════════════════════════════════════════════
# 7. 汇总报告
# ══════════════════════════════════════════════════════════════

if $AS_JSON; then
  # 构造 JSON 输出
  ISSUES_ARR="[${JSON_ISSUES%,}]"
  STATUS="pass"
  [ $ERRORS -gt 0 ] && STATUS="fail"
  [ $ERRORS -eq 0 ] && [ $WARNINGS -gt 0 ] && STATUS="warn"

  cat <<JSONEOF
{
  "status": "${STATUS}",
  "harness_dir": "${H}",
  "target": "${TARGET}",
  "summary": {
    "errors": ${ERRORS},
    "warnings": ${WARNINGS},
    "passes": ${PASSES}
  },
  "issues": ${ISSUES_ARR}
}
JSONEOF
else
  echo
  echo "$(cyan '═══════════════════════════════════')"
  echo
  TOTAL=$((ERRORS + WARNINGS + PASSES))
  echo "  通过：  $(green ${PASSES})/${TOTAL}"
  echo "  警告：  $(yellow ${WARNINGS})/${TOTAL}"
  echo "  错误：  $(red ${ERRORS})/${TOTAL}"

  if [ $ERRORS -eq 0 ] && [ $WARNINGS -eq 0 ]; then
    echo
    echo "$(green '✓ Harness 配置校验全部通过。')"
  elif [ $ERRORS -gt 0 ]; then
    echo
    echo "$(red "✗ 发现 ${ERRORS} 个错误，${WARNINGS} 个警告。")"
  else
    echo
    echo "$(yellow "⚠ 发现 ${WARNINGS} 个警告，无错误。")"
  fi
fi

# ── 退出码 ────────────────────────────────────────────────────

if [ $ERRORS -gt 0 ]; then
  exit 1
elif [ $WARNINGS -gt 0 ]; then
  if $STRICT; then
    exit 1
  else
    exit 2
  fi
else
  exit 0
fi