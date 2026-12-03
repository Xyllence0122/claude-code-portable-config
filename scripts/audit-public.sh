#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

if command -v rg >/dev/null 2>&1; then
  SEARCH=(rg -n --hidden --glob '!.git/**' --glob '!scripts/audit-public.sh')
else
  SEARCH=(grep -RIn --exclude-dir=.git --exclude=audit-public.sh)
fi

patterns=(
  'sk-ant-[A-Za-z0-9_-]+'
  'gh[pousr]_[A-Za-z0-9_]+'
  'github_pat_[A-Za-z0-9_]+'
  'AKIA[0-9A-Z]{16}'
  '-----BEGIN (RSA |EC |OPENSSH )?PRIVATE KEY-----'
  'Bearer[[:space:]]+[A-Za-z0-9._~+/-]+'
  '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'
  'C:\\Users\\'
  '/home/[A-Za-z0-9._-]+'
  'organization[_ -]?id'
  'session[_ -]?token'
)

failed=0
for pattern in "${patterns[@]}"; do
  if "${SEARCH[@]}" -E "$pattern" . >/tmp/claude-portable-audit.out 2>/dev/null; then
    echo "Potential sensitive content matched: $pattern" >&2
    cat /tmp/claude-portable-audit.out >&2
    failed=1
  fi
done
rm -f /tmp/claude-portable-audit.out

if [[ "$failed" -ne 0 ]]; then
  echo "Audit failed. Review every match before publishing." >&2
  exit 1
fi

echo "Basic public-content audit passed. Manual review is still required."
