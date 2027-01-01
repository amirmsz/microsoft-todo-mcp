---
name: ms-todo-tasks
description: Pull open tasks from the dedicated Microsoft To Do list "AI Tasks", plan and execute safe coding/research tasks, record completion summaries in the task body, and mark tasks completed while pausing before destructive or external actions.
---

# Microsoft To Do — `AI Tasks` Execution Workflow (Multi-AI Skill)

Use this skill whenever the user asks to check, sync, or execute tasks from Microsoft To Do (e.g., *"Run my AI Tasks"*, *"Check Microsoft To Do"*, or *"Process open tasks in AI Tasks"*).

## Prerequisites

- MCP server `microsoft-todo` configured in your AI client (`uvx --with "mcp<2" microsoft-todo-mcp-server`).
- One-time interactive Microsoft OAuth sign-in completed (cached locally under `~/.config/microsoft-todo-mcp-server/`).

## Single-Command Workflow

1. **Locate the `AI Tasks` list**
   - Call `list_task_lists` and find the list whose `display_name` is `AI Tasks`.
   - Never modify tasks in any other list unless the user explicitly names that list.
2. **Fetch open tasks**
   - Call `list_tasks(list_id=<AI Tasks id>, filter="status eq 'notStarted'")`.
   - Also inspect any subtasks (`list_checklist_items`) and task `body_content` for context.
3. **Create a brief plan for each open task**
   - Summarize the open tasks and your concrete plan for each before starting work.
   - Classify each task as **Safe to execute immediately** (coding, analysis, local research, drafting docs/notes) vs. **Requires confirmation** (any action covered by the Safety Guardrails below).
4. **Execute safe coding/research tasks**
   - Complete the work cleanly and verify outputs (tests, linters, file checks, or source citations).
   - If a task has subtasks (`checklist_items`), check them off with `update_checklist_item(..., is_checked=True)` as you complete them.
5. **Write completion summary & mark completed**
   - Call `update_task(list_id, task_id, body=<existing notes + concise completion summary with file paths/results>)`.
   - Call `complete_task(list_id, task_id)` once verified.

## Safety Guardrails (Mandatory)

**Always pause and ask for explicit user confirmation** before executing any action that involves:

- Deleting files, directories, branches, or databases
- Force-pushing git history (`git push --force`, rewriting shared history)
- Deploying to production or modifying production infrastructure
- Modifying credentials, API keys, secrets, or authentication/OAuth configs
- Sending external messages (emails, chat messages, PR/issue comments, social posts) or making financial/account changes

When a task hits a safety guardrail:
1. Do **not** execute the restricted action.
2. Append the proposed plan and exact question to the task body (preserving existing notes) and leave the task **open** (`notStarted`).
3. Report the blocked task clearly to the user and wait for approval.
