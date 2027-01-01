#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
SKILL_SRC="${REPO_ROOT}/skills/ms-todo-tasks/SKILL.md"

CLIENT="all"
DRY_RUN=0

usage() {
  cat <<'EOF'
Usage: ./scripts/install.sh [options]

Options:
  --client <name>   Target AI client:
                      all (default, auto-detects installed clients)
                      antigravity
                      claude-code
                      claude-desktop
                      cursor
                      windsurf
                      codex
  --dry-run         Show what would be updated without modifying files
  -h, --help        Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --client)
      CLIENT="${2:-}"
      shift 2
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

for cmd in uvx python3; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Error: required command '$cmd' is not installed." >&2
    exit 1
  fi
done

merge_json_mcp() {
  local config_path="$1"
  local label="$2"

  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "[dry-run] Would back up and merge 'microsoft-todo' into ${label}: ${config_path}"
    return
  fi

  mkdir -p "$(dirname "$config_path")"
  if [[ -f "$config_path" ]]; then
    cp -p "$config_path" "${config_path}.bak"
    echo "Backed up ${label} config to: ${config_path}.bak"
  else
    echo '{"mcpServers": {}}' > "$config_path"
  fi

  python3 - "$config_path" <<'PY'
import json
import sys
from pathlib import Path

config_path = Path(sys.argv[1])
data = json.loads(config_path.read_text(encoding="utf-8"))
if not isinstance(data, dict):
    raise SystemExit(f"{config_path} root must be a JSON object")

servers = data.setdefault("mcpServers", {})
servers["microsoft-todo"] = {
    "command": "uvx",
    "args": ["--with", "mcp<2", "microsoft-todo-mcp-server"],
}

config_path.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
json.loads(config_path.read_text(encoding="utf-8"))
PY
  echo "Configured ${label} MCP: ${config_path}"
}

merge_codex_toml() {
  local config_path="${HOME}/.codex/config.toml"
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "[dry-run] Would back up and add [mcp_servers.microsoft-todo] to Codex CLI: ${config_path}"
    return
  fi

  mkdir -p "$(dirname "$config_path")"
  if [[ -f "$config_path" ]]; then
    cp -p "$config_path" "${config_path}.bak"
    echo "Backed up Codex CLI config to: ${config_path}.bak"
    if grep -q '^\[mcp_servers\.microsoft-todo\]' "$config_path"; then
      echo "Codex CLI already has [mcp_servers.microsoft-todo] in: ${config_path}"
      return
    fi
  fi

  cat >> "$config_path" <<'TOML'

[mcp_servers.microsoft-todo]
command = "uvx"
args = ["--with", "mcp<2", "microsoft-todo-mcp-server"]
TOML
  echo "Configured Codex CLI MCP: ${config_path}"
}

install_skill() {
  local dst_dir="$1"
  local label="$2"
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "[dry-run] Would install ms-todo-tasks skill for ${label}: ${dst_dir}/SKILL.md"
    return
  fi
  mkdir -p "$dst_dir"
  cp "$SKILL_SRC" "${dst_dir}/SKILL.md"
  echo "Installed ${label} skill: ${dst_dir}/SKILL.md"
}

claude_desktop_config_path() {
  if [[ "$(uname -s)" == "Darwin" ]]; then
    echo "${HOME}/Library/Application Support/Claude/claude_desktop_config.json"
  else
    echo "${HOME}/.config/Claude/claude_desktop_config.json"
  fi
}

install_antigravity() {
  merge_json_mcp "${HOME}/.gemini/config/mcp_config.json" "Antigravity"
  install_skill "${HOME}/.gemini/config/skills/ms-todo-tasks" "Antigravity"
}

install_claude_code() {
  merge_json_mcp "${HOME}/.claude.json" "Claude Code"
  install_skill "${HOME}/.claude/skills/ms-todo-tasks" "Claude Code"
}

install_claude_desktop() {
  merge_json_mcp "$(claude_desktop_config_path)" "Claude Desktop"
}

install_cursor() {
  merge_json_mcp "${HOME}/.cursor/mcp.json" "Cursor"
  install_skill "${HOME}/.cursor/skills/ms-todo-tasks" "Cursor"
}

install_windsurf() {
  merge_json_mcp "${HOME}/.codeium/windsurf/mcp_config.json" "Windsurf"
}

install_codex() {
  merge_codex_toml
  install_skill "${HOME}/.codex/skills/ms-todo-tasks" "Codex CLI"
}

case "$CLIENT" in
  antigravity) install_antigravity ;;
  claude-code) install_claude_code ;;
  claude-desktop) install_claude_desktop ;;
  cursor) install_cursor ;;
  windsurf) install_windsurf ;;
  codex) install_codex ;;
  all)
    FOUND=0
    if [[ -d "${HOME}/.gemini/config" ]]; then install_antigravity; FOUND=1; fi
    if [[ -d "${HOME}/.claude" || -f "${HOME}/.claude.json" ]]; then install_claude_code; FOUND=1; fi
    if [[ -d "$(dirname "$(claude_desktop_config_path)")" ]]; then install_claude_desktop; FOUND=1; fi
    if [[ -d "${HOME}/.cursor" ]]; then install_cursor; FOUND=1; fi
    if [[ -d "${HOME}/.codeium/windsurf" ]]; then install_windsurf; FOUND=1; fi
    if [[ -d "${HOME}/.codex" ]]; then install_codex; FOUND=1; fi
    if [[ "$FOUND" -eq 0 ]]; then
      echo "No supported AI client directories detected. Pass --client <name> explicitly."
      exit 1
    fi
    ;;
  *)
    echo "Unsupported client: $CLIENT" >&2
    usage >&2
    exit 1
    ;;
esac

echo ""
echo "Done. Next steps:"
echo "  1. Reload/restart your AI client(s) so 'microsoft-todo' loads."
echo "  2. Run: python3 \"${REPO_ROOT}/scripts/verify_mcp.py\" --full"
