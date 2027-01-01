# Microsoft To Do MCP — Multi-AI Toolkit

Zero-config **Microsoft To Do** integration via the Model Context Protocol (MCP) for **any AI coding assistant** — including **Antigravity**, **Claude Code**, **Claude Desktop**, **Cursor**, **Windsurf**, **Codex CLI**, and **VS Code (GitHub Copilot)**.

Powered by [`vexxhost/microsoft-todo-mcp-server`](https://github.com/vexxhost/microsoft-todo-mcp-server) over local `stdio` (`uvx`), paired with a universal `SKILL.md` workflow (`ms-todo-tasks`), a safe multi-client installer, and an end-to-end verification script.

## Highlights

- **Multi-AI ready**: Supports Antigravity, Claude Code, Claude Desktop, Cursor, Windsurf, Codex CLI, and VS Code out of the box.
- **Zero-config OAuth**: Uses Microsoft's well-known Graph Command Line Tools client ID with one-time interactive browser login (`Tasks.ReadWrite`, `User.Read`) and local token caching (`~/.config/microsoft-todo-mcp-server/`).
- **`mcp<2` compatibility pin**: Runs `uvx --with "mcp<2" microsoft-todo-mcp-server` so `microsoft-todo-mcp-server==0.1.0` (`FastMCP`) works reliably alongside newer `mcp` 2.x releases.
- **13 Microsoft To Do MCP tools**: Full CRUD for task lists, tasks (notes/body, due dates, importance), and checklist items (subtasks).
- **Universal Agent Skill (`ms-todo-tasks`)**: Pulls open tasks from a dedicated `AI Tasks` list, plans and executes safe coding/research tasks, writes completion summaries to the task body, marks tasks completed, and pauses before destructive or external actions.
- **Safe verification script**: Validates MCP handshake and end-to-end CRUD exclusively inside `AI Tasks` without touching any other list.

## Supported AI Clients

| AI Client | MCP Config Path | Skill / Workflow Path | Installer Flag |
| :--- | :--- | :--- | :--- |
| **Antigravity** | `~/.gemini/config/mcp_config.json` | `~/.gemini/config/skills/ms-todo-tasks/SKILL.md` | `--client antigravity` |
| **Claude Code** | `~/.claude.json` | `~/.claude/skills/ms-todo-tasks/SKILL.md` | `--client claude-code` |
| **Claude Desktop** | `~/.config/Claude/claude_desktop_config.json` *(macOS: `~/Library/Application Support/Claude/...`)* | — | `--client claude-desktop` |
| **Cursor** | `~/.cursor/mcp.json` | `~/.cursor/skills/ms-todo-tasks/SKILL.md` | `--client cursor` |
| **Windsurf** | `~/.codeium/windsurf/mcp_config.json` | — | `--client windsurf` |
| **Codex CLI** | `~/.codex/config.toml` | `~/.codex/skills/ms-todo-tasks/SKILL.md` | `--client codex` |
| **VS Code / Copilot** | `.vscode/mcp.json` *(see `config/vscode_mcp.snippet.json`)* | — | Manual snippet |

## Repository Layout

```text
.
├── config/
│   ├── mcp_config.snippet.json     # Standard mcpServers JSON (Antigravity, Claude, Cursor, Windsurf)
│   ├── vscode_mcp.snippet.json     # VS Code / GitHub Copilot servers JSON
│   └── codex_config.snippet.toml   # OpenAI Codex CLI TOML config
├── docs/
│   └── auto-execution-design.md    # Optional Phase 2 agent-agnostic polling architecture
├── scripts/
│   ├── install.sh                  # Multi-AI installer with automatic .bak backups & --dry-run
│   └── verify_mcp.py               # Handshake & safe AI Tasks end-to-end verification
├── skills/
│   └── ms-todo-tasks/
│       └── SKILL.md                # Universal Agent Skill (AI Tasks workflow + safety guardrails)
├── LICENSE
└── README.md
```

## Prerequisites

- Linux or macOS with Python 3 and [`uv` / `uvx`](https://docs.astral.sh/uv/)
- A Microsoft personal (`outlook.com` / `live.com`) or Microsoft 365 account
- At least one MCP-compatible AI client

## Quick Setup

```bash
chmod +x scripts/install.sh

# Auto-detect installed AI clients and configure all of them (with .bak backups)
./scripts/install.sh --client all

# Or target a specific AI client
./scripts/install.sh --client antigravity
./scripts/install.sh --client claude-code
./scripts/install.sh --client cursor
./scripts/install.sh --client codex

# Preview changes without modifying any files
./scripts/install.sh --client all --dry-run
```

Every existing config file is backed up (`<file>.bak`) before merging, and all existing MCP servers are preserved.

## Manual Configuration

### JSON Clients (Antigravity, Claude Code, Claude Desktop, Cursor, Windsurf)

Merge into `mcpServers`:

```json
"microsoft-todo": {
  "command": "uvx",
  "args": ["--with", "mcp<2", "microsoft-todo-mcp-server"]
}
```

### Codex CLI (`~/.codex/config.toml`)

```toml
[mcp_servers.microsoft-todo]
command = "uvx"
args = ["--with", "mcp<2", "microsoft-todo-mcp-server"]
```

### VS Code / GitHub Copilot (`.vscode/mcp.json`)

See [`config/vscode_mcp.snippet.json`](config/vscode_mcp.snippet.json).

## Verification

1. **Protocol handshake only (no OAuth login):**
   ```bash
   python3 scripts/verify_mcp.py --handshake-only
   ```
2. **Full safe end-to-end verification (triggers one-time browser login if not yet cached, touches `AI Tasks` only):**
   ```bash
   python3 scripts/verify_mcp.py --full
   ```

## Usage in Any AI Assistant

Once configured and signed in, ask your AI assistant:

> *"Check my open tasks in Microsoft To Do list `AI Tasks`, make a brief plan for each, execute safe coding/research tasks, write a completion summary in the task body, and mark them completed."*

The `ms-todo-tasks` skill enforces mandatory safety guardrails so the agent always pauses before deleting files, force-pushing, deploying to production, modifying credentials, or sending external messages.

## Security & Privacy Notes

- OAuth tokens and auth records are stored **only locally** on your machine under `~/.config/microsoft-todo-mcp-server/` — never in this repository.
- If your Microsoft account rejects the well-known Graph CLI client ID, switch to [`jordanburke/microsoft-todo-mcp-server`](https://github.com/jordanburke/microsoft-todo-mcp-server) with a dedicated Microsoft Entra App Registration (`offline_access`, `User.Read`, `Tasks.ReadWrite`).

## License

MIT — see [LICENSE](LICENSE).
