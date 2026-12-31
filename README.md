# Antigravity ↔ Microsoft To Do MCP Integration

Zero-config integration between **Google Antigravity** and **Microsoft To Do** using [`vexxhost/microsoft-todo-mcp-server`](https://github.com/vexxhost/microsoft-todo-mcp-server) over local `stdio` (`uvx`), plus a reusable global Antigravity skill (`ms-todo-tasks`) and a safe end-to-end verification script.

## Features

- **Zero-config OAuth**: Uses the well-known Microsoft Graph Command Line Tools client ID with interactive browser login (`Tasks.ReadWrite`, `User.Read`) and local token caching (`~/.config/microsoft-todo-mcp-server/`).
- **`mcp<2` compatibility pin**: Uses `uvx --with "mcp<2" microsoft-todo-mcp-server` so `microsoft-todo-mcp-server==0.1.0` (`FastMCP`) runs cleanly alongside newer `mcp` 2.x releases.
- **13 Microsoft To Do MCP tools**: Full CRUD for task lists, tasks (including notes/body, due dates, importance), and checklist items (subtasks).
- **Reusable Antigravity Skill (`ms-todo-tasks`)**: Pulls open tasks from the dedicated `AI Tasks` list, plans & executes safe coding/research tasks, writes completion summaries to the task body, marks tasks completed, and pauses before destructive or external actions.
- **Safe verification script**: Verifies MCP handshake and end-to-end CRUD exclusively inside `AI Tasks`.

## Repository Layout

```text
.
├── config/
│   └── mcp_config.snippet.json     # Antigravity mcpServers entry
├── docs/
│   └── auto-execution-design.md    # Optional Phase 2 unattended polling architecture
├── scripts/
│   ├── install.sh                  # Safe backup + merge into ~/.gemini/config/mcp_config.json & skill install
│   └── verify_mcp.py               # Handshake & safe AI Tasks end-to-end verification
├── skills/
│   └── ms-todo-tasks/
│       └── SKILL.md                # Global Antigravity workflow skill
└── README.md
```

## Prerequisites

- Linux / macOS with Python 3 and [`uv` / `uvx`](https://docs.astral.sh/uv/)
- Google Antigravity installed (`~/.gemini/config/mcp_config.json`)
- A Microsoft personal (`outlook.com` / `live.com`) or Microsoft 365 account

## Quick Setup

```bash
chmod +x scripts/install.sh
./scripts/install.sh
```

What `install.sh` does:
1. Verifies `uvx` and `python3` are available.
2. Backs up `~/.gemini/config/mcp_config.json` to `~/.gemini/config/mcp_config.json.bak`.
3. Safely merges the `microsoft-todo` entry into `mcpServers` without modifying existing servers.
4. Installs the global Antigravity skill to `~/.gemini/config/skills/ms-todo-tasks/SKILL.md`.

## Manual MCP Configuration

Add the following entry under `mcpServers` in `~/.gemini/config/mcp_config.json`:

```json
"microsoft-todo": {
  "command": "uvx",
  "args": ["--with", "mcp<2", "microsoft-todo-mcp-server"]
}
```

Then reload MCP servers in Antigravity (**Additional Options (...) > MCP Servers**).

## Verification

1. **Protocol handshake only (no OAuth login):**
   ```bash
   python3 scripts/verify_mcp.py --handshake-only
   ```
2. **Full safe end-to-end verification (triggers one-time browser login if not yet cached, touches `AI Tasks` only):**
   ```bash
   python3 scripts/verify_mcp.py --full
   ```

## Usage in Antigravity

Once configured and signed in, simply ask Antigravity:

> *"Run my open tasks in Microsoft To Do list `AI Tasks`"*

The `ms-todo-tasks` skill ensures Antigravity always creates a brief plan, records completion notes in the task body, marks completed tasks done, and pauses for confirmation before destructive or external actions.

## Security Notes

- Never commit `~/.config/microsoft-todo-mcp-server/auth-record.json`, MSAL token caches, or `.env` files.
- If your Microsoft account rejects the well-known client ID, switch to [`jordanburke/microsoft-todo-mcp-server`](https://github.com/jordanburke/microsoft-todo-mcp-server) with a dedicated Microsoft Entra App Registration (`offline_access`, `User.Read`, `Tasks.ReadWrite`).
