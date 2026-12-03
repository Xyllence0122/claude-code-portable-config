#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_CONFIG_DIR="$(mktemp -d)"

PATH="$ROOT_DIR/tests/bin:$PATH" \
CLAUDE_CONFIG_DIR="$TEST_CONFIG_DIR" \
  "$ROOT_DIR/install.sh" \
    --git-name "ExampleAuthor" \
    --github-user "ExampleUser"

test -f "$TEST_CONFIG_DIR/CLAUDE.md"
test -f "$TEST_CONFIG_DIR/settings.json"
test -f "$TEST_CONFIG_DIR/rules/pstack-models.md"
grep -Fq 'ExampleAuthor' "$TEST_CONFIG_DIR/CLAUDE.md"
grep -Fq 'ExampleUser' "$TEST_CONFIG_DIR/CLAUDE.md"
if grep -Fq '{{' "$TEST_CONFIG_DIR/CLAUDE.md"; then
  echo "Unresolved template placeholder found" >&2
  exit 1
fi

python3 -m json.tool "$TEST_CONFIG_DIR/settings.json" >/dev/null
echo "Smoke test passed. Temporary files: $TEST_CONFIG_DIR"
