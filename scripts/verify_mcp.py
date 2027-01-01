#!/usr/bin/env python3
"""Safe verification script for the Microsoft To Do MCP server (stdio)."""

from __future__ import annotations

import argparse
import json
import subprocess
import sys
from typing import Any


class StdioMcpClient:
    def __init__(self, command: list[str]) -> None:
        self.proc = subprocess.Popen(
            command,
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=sys.stderr,
            text=True,
        )
        self._req_id = 0

    def rpc(self, method: str, params: dict[str, Any] | None = None) -> dict[str, Any]:
        assert self.proc.stdin is not None and self.proc.stdout is not None
        self._req_id += 1
        payload: dict[str, Any] = {"jsonrpc": "2.0", "id": self._req_id, "method": method}
        if params is not None:
            payload["params"] = params
        self.proc.stdin.write(json.dumps(payload) + "\n")
        self.proc.stdin.flush()
        line = self.proc.stdout.readline()
        if not line:
            raise RuntimeError("MCP server closed stdout unexpectedly")
        return json.loads(line)

    def notify(self, method: str) -> None:
        assert self.proc.stdin is not None
        self.proc.stdin.write(json.dumps({"jsonrpc": "2.0", "method": method}) + "\n")
        self.proc.stdin.flush()

    def call_tool(self, name: str, arguments: dict[str, Any]) -> dict[str, Any]:
        resp = self.rpc("tools/call", {"name": name, "arguments": arguments})
        result = resp.get("result", {})
        if result.get("isError"):
            raise RuntimeError(f"Tool '{name}' failed: {result}")
        if "structuredContent" in result:
            return result["structuredContent"]
        return json.loads(result["content"][0]["text"])

    def close(self) -> None:
        self.proc.terminate()
        try:
            self.proc.wait(timeout=5)
        except subprocess.TimeoutExpired:
            self.proc.kill()


def main() -> int:
    parser = argparse.ArgumentParser(description="Verify Microsoft To Do MCP server.")
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument(
        "--handshake-only",
        action="store_true",
        help="Verify MCP initialize + tools/list without triggering OAuth.",
    )
    mode.add_argument(
        "--full",
        action="store_true",
        help="Run safe end-to-end verification inside the 'AI Tasks' list only.",
    )
    args = parser.parse_args()

    client = StdioMcpClient(["uvx", "--with", "mcp<2", "microsoft-todo-mcp-server"])
    try:
        init = client.rpc(
            "initialize",
            {
                "protocolVersion": "2024-11-05",
                "capabilities": {},
                "clientInfo": {"name": "microsoft-todo-mcp-verify", "version": "1.0"},
            },
        )
        print("INIT_OK:", init.get("result", {}).get("serverInfo"))
        client.notify("notifications/initialized")

        tools_resp = client.rpc("tools/list", {})
        tools = [t["name"] for t in tools_resp.get("result", {}).get("tools", [])]
        print(f"TOOLS_COUNT={len(tools)}:", ", ".join(tools))

        if args.handshake_only:
            return 0

        lists = client.call_tool("list_task_lists", {})["task_lists"]
        print(f"1. Found {len(lists)} task lists")

        ai_list = next((item for item in lists if item["display_name"] == "AI Tasks"), None)
        if ai_list is None:
            ai_list = client.call_tool("create_task_list", {"display_name": "AI Tasks"})
            print(f"2. Created list 'AI Tasks' (id={ai_list['id']})")
        else:
            print(f"2. Using existing list 'AI Tasks' (id={ai_list['id']})")

        list_id = ai_list["id"]
        created = client.call_tool(
            "create_task",
            {
                "list_id": list_id,
                "title": "Test Microsoft To Do MCP Sync",
                "body": "Initial verification note from microsoft-todo-mcp setup.",
            },
        )
        task_id = created["id"]
        print(f"3. Created task '{created['title']}' (status={created['status']})")

        fetched = client.call_tool("list_tasks", {"list_id": list_id})["tasks"]
        matched = next((t for t in fetched if t["id"] == task_id), None)
        if matched is None:
            raise RuntimeError("Created task was not found when reading back 'AI Tasks'")
        print(f"4. Read back task id={matched['id']} status={matched['status']}")

        subtask = client.call_tool(
            "create_checklist_item",
            {
                "list_id": list_id,
                "task_id": task_id,
                "display_name": "Verify subtask permissions",
            },
        )
        checked = client.call_tool(
            "update_checklist_item",
            {
                "list_id": list_id,
                "task_id": task_id,
                "checklist_item_id": subtask["id"],
                "is_checked": True,
            },
        )
        client.call_tool(
            "update_task",
            {
                "list_id": list_id,
                "task_id": task_id,
                "body": (
                    "Initial verification note from microsoft-todo-mcp setup.\n\n"
                    "[DONE] Verified list, task, note update, and subtask permissions."
                ),
            },
        )
        print(f"5. Subtask checked={checked['is_checked']} and task note updated")

        completed = client.call_tool("complete_task", {"list_id": list_id, "task_id": task_id})
        print(f"6. Task completed (status={completed['status']})")
        return 0
    finally:
        client.close()


if __name__ == "__main__":
    raise SystemExit(main())
