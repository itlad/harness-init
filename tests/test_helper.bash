#!/usr/bin/env bash
# Test helper — 加载公共库并设置测试环境

TEST_DIR="$(cd "$(dirname "${BATS_TEST_FILENAME:-$0}")" && pwd)"
PROJECT_DIR="$(cd "$TEST_DIR/.." && pwd)"

# 加载公共库（彩色输出在测试中关闭）
export NO_COLOR=1 NO_EMOJI=1
source "${PROJECT_DIR}/scripts/lib/harness-common.sh"

# 临时目录
setup_test_dir() {
  TEST_TMP="$(mktemp -d)"
  export TEST_TMP
}

teardown_test_dir() {
  rm -rf "${TEST_TMP:-/tmp/notset}"
}