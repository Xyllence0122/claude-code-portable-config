#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
GIT_NAME=""
GITHUB_USER=""
FORCE=0

usage() {
  cat <<'EOF'
Usage: ./install.sh --git-name NAME --github-user USER [--force]

Options:
  --git-name NAME       Required Git author and committer name for CLAUDE.md.
  --github-user USER    Required GitHub login for remote-operation checks.
  --force               Replace an existing global CLAUDE.md after backup.
  -h, --help            Show this help.

This script does not configure Git credentials, log in to GitHub or Claude,
copy sessions, or copy secrets.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --git-name)
      [[ $# -ge 2 ]] || { echo "Missing value for --git-name" >&2; exit 2; }
      GIT_NAME="$2"
      shift 2
      ;;
    --github-user)
      [[ $# -ge 2 ]] || { echo "Missing value for --github-user" >&2; exit 2; }
      GITHUB_USER="$2"
      shift 2
      ;;
    --force)
      FORCE=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

[[ -n "$GIT_NAME" ]] || { echo "--git-name is required" >&2; exit 2; }
[[ -n "$GITHUB_USER" ]] || { echo "--github-user is required" >&2; exit 2; }

for command_name in claude python3 grep install mktemp; do
  command -v "$command_name" >/dev/null 2>&1 || {
    echo "Required command not found: $command_name" >&2
    exit 1
  }
done

timestamp="$(date -u +%Y%m%dT%H%M%SZ)"
backup_dir="$CLAUDE_DIR/backups/portable-config-$timestamp"
mkdir -p "$CLAUDE_DIR" "$CLAUDE_DIR/rules" "$backup_dir"

backup_if_present() {
  local target="$1"
  if [[ -f "$target" ]]; then
    cp -p "$target" "$backup_dir/$(basename "$target")"
  fi
}

backup_if_present "$CLAUDE_DIR/CLAUDE.md"
backup_if_present "$CLAUDE_DIR/settings.json"
backup_if_present "$CLAUDE_DIR/rules/pstack-models.md"

if [[ -f "$CLAUDE_DIR/CLAUDE.md" && "$FORCE" -ne 1 ]]; then
  echo "Refusing to replace $CLAUDE_DIR/CLAUDE.md without --force." >&2
  echo "Backup created at: $backup_dir" >&2
  exit 1
fi

rendered_claude="$(mktemp)"
trap 'rm -f "$rendered_claude"' EXIT

python3 - "$ROOT_DIR/templates/CLAUDE.md.tmpl" "$rendered_claude" "$GIT_NAME" "$GITHUB_USER" <<'PY'
from pathlib import Path
import sys

source, destination, git_name, github_user = sys.argv[1:]
if any(character in git_name + github_user for character in "\r\n\x00"):
    raise SystemExit("Identity values must not contain control characters")
text = Path(source).read_text(encoding="utf-8")
text = text.replace("{{GIT_AUTHOR_NAME}}", git_name)
text = text.replace("{{GITHUB_USERNAME}}", github_user)
if "{{" in text or "}}" in text:
    raise SystemExit("Unresolved template placeholder detected")
Path(destination).write_text(text, encoding="utf-8")
PY

install -m 0600 "$rendered_claude" "$CLAUDE_DIR/CLAUDE.md"
install -m 0600 "$ROOT_DIR/rules/pstack-models.md" "$CLAUDE_DIR/rules/pstack-models.md"

python3 - "$ROOT_DIR/config/settings.portable.json" "$CLAUDE_DIR/settings.json" <<'PY'
import json
from pathlib import Path
import sys

template_path = Path(sys.argv[1])
target_path = Path(sys.argv[2])

portable = json.loads(template_path.read_text(encoding="utf-8"))
if target_path.exists():
    current = json.loads(target_path.read_text(encoding="utf-8"))
else:
    current = {}

def merge(base, overlay):
    for key, value in overlay.items():
        if isinstance(value, dict) and isinstance(base.get(key), dict):
            merge(base[key], value)
        else:
            base[key] = value
    return base

merged = merge(current, portable)
target_path.write_text(json.dumps(merged, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
target_path.chmod(0o600)
PY

marketplace_list="$(claude plugin marketplace list)"
if ! grep -Fq "cursor-plugins" <<<"$marketplace_list"; then
  claude plugin marketplace add cursor/plugins --scope user
fi
if ! grep -Fq "anthropic-agent-skills" <<<"$marketplace_list"; then
  claude plugin marketplace add anthropics/skills --scope user
fi

install_or_update_plugin() {
  local plugin="$1"
  if claude plugin list | grep -Fq "> $plugin"; then
    claude plugin update "$plugin"
  else
    claude plugin install "$plugin" --scope user
  fi
}

install_or_update_plugin "pstack@cursor-plugins"
install_or_update_plugin "security-guidance@claude-plugins-official"
install_or_update_plugin "document-skills@anthropic-agent-skills"

echo
echo "Installed portable Claude Code configuration."
echo "Configuration directory: $CLAUDE_DIR"
echo "Backup directory: $backup_dir"
echo "Restart Claude Code, then run: /status"
echo "Recommended checks: claude plugin list && claude doctor"
