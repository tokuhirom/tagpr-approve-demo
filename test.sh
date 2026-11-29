#!/bin/sh
# plan.commit_sha に対して実行される「リリース前テスト」のダミー。
# FAIL_RELEASE_TEST=1 にすると失敗させて、apply がスキップされることを確認できる。
set -eu
echo "testing commit $(git rev-parse HEAD), VERSION=$(cat VERSION)"
grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' VERSION
if [ "${FAIL_RELEASE_TEST:-0}" = "1" ]; then
  echo "forced failure" >&2
  exit 1
fi
echo "ok"
