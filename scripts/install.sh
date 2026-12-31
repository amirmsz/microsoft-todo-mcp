#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

MCP_CONFIG="${HOME}/.gemini/config/mcp_config.json"
MCP_BACKUP="${MCP_CONFIG}.bak"
SKILL_SRC="${REPO_ROOT}/skills/ms-todo-tasks/SKILL.md"
SKILL_DST_DIR="${HOME}/.gemini/config/skills/ms-todo-tasks"

for cmd in uvx python3; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Error: required command '$cmd' is not installed." >&2
    exit 1
  fi
done

mkdir -p "$(dirname "$MCP_CONFIG")"

if [[ -f "$MCP_CONFIG" ]]; then
  cp -p "$MCP_CONFIG" "$MCP_BACKUP"
  echo "Backed up existing MCP config to: $MCP_BACKUP"
else
  echo '{"mcpServers": {}}' > "$MCP_CONFIG"
fi

python3 - "$MCP_CONFIG" <<'PY'
import json
import sys
from pathlib import Path

config_path = Path(sys.argv[1])
data = json.loads(config_path.read_text(encoding="utf-8"))
if not isinstance(data, dict):
    raise SystemExit("mcp_config.json root must be a JSON object")

servers = data.setdefault("mcpServers", {})
servers["microsoft-todo"] = {
    "command": "uvx",
    "args": ["--with", "mcp<2", "microsoft-todo-mcp-server"],
}

config_path.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
# Validate round-trip JSON
json.loads(config_path.read_text(encoding="utf-8"))
print(f"Updated MCP config: {config_path}")
PY

mkdir -p "$SKILL_DST_DIR"
cp "$SKILL_SRC" "${SKILL_DST_DIR}/SKILL.md"
echo "Installed global skill to: ${SKILL_DST_DIR}/SKILL.md"

echo ""
echo "Setup complete. Next steps:"
echo "  1. Reload MCP servers in Antigravity (Additional Options (...) > MCP Servers)."
echo "  2. Run: python3 \"${REPO_ROOT}/scripts/verify_mcp.py\" --full"
