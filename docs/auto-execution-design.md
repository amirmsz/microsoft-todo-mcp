# Phase 2 Optional Auto-Execution Design (Multi-AI, Plan Only — Not Enabled)

This document outlines a minimal, agent-agnostic architecture for unattended execution when tasks are added to the Microsoft To Do `AI Tasks` list from a mobile device.

> **Status:** Design only. Do not enable any `systemd` timer, `cron` job, or background daemon without explicit user approval.

## Architecture

```mermaid
flowchart LR
    Phone["Phone: Add task to 'AI Tasks'"] --> Graph["Microsoft Graph API (To Do)"]
    Timer["systemd --user timer / cron (every N min)"] --> Poller["Poller Script (guarded by flock)"]
    Poller --> Graph
    Poller --> State["Local state.json / SQLite (dedup by task_id)"]
    Poller -->|Prefix '[RUNNING]'| Graph
    Poller --> Agent["Pluggable AI CLI (agy / claude / codex)"]
    Agent -->|Safe task done| Done["Append summary + '[DONE]' + mark completed"]
    Agent -->|Restricted action| Pause["Append plan + '[NEEDS_CONFIRMATION]' (leave open)"]
    Poller --> Log["~/.local/state/ms-todo-runner/runner.log"]
```

## Components

1. **Scheduler & Locking**
   - `systemd --user` timer (or `launchd` on macOS) running every `N` minutes (e.g., 5 minutes).
   - Wrapped with `flock -n ~/.local/state/ms-todo-runner/runner.lock` so overlapping runs are impossible.

2. **Polling & Deduplication**
   - Queries open tasks (`status eq 'notStarted'`) in `AI Tasks` via Microsoft Graph using the cached OAuth token.
   - Tracks processed `(task_id, lastModifiedDateTime)` in `~/.local/state/ms-todo-runner/state.json`.
   - Skips any task already prefixed with `[RUNNING]`, `[DONE]`, `[NEEDS_CONFIRMATION]`, or `[FAILED]`.

3. **Pluggable AI Runner**
   - Accepts a configurable agent command so you can run whichever AI CLI you prefer (`agy`, `claude -p`, `codex exec`, etc.) inside a designated workspace with the `ms-todo-tasks` skill guardrails.

4. **Status Tags & Safety Guardrails**
   - `[RUNNING]` — Claimed by the runner before invoking the AI CLI.
   - `[DONE]` — Safe coding/research task completed, summary written to task body, task marked `completed`.
   - `[NEEDS_CONFIRMATION]` — Task requires a destructive or external action (deleting files, force-pushing, production deploys, modifying credentials, or sending external messages). The proposed plan is appended to the task body and the task remains open.
   - `[FAILED]` — Runner encountered an error; error summary appended to the task body and logged locally.

5. **Logging**
   - Structured timestamped logs written to `~/.local/state/ms-todo-runner/runner.log` (never committed to git).
