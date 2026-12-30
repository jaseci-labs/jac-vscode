"""Gives the editor's own agent neojac while neojac is the environment: its MCP tools,
skills and a rule.

Cursor (now Grok Build) takes them through `vscode.cursor`. Its docs name the plugin
calls registerPath and unregisterPath; builds of December 2026 have addPlugin and
removePlugin. Antigravity has no such API but loads plugin folders from
~/.gemini/config/plugins, on the machine its agent runs on, which is the one this
extension runs on. It starts plugin MCP servers in the plugin's folder, so the server is
told the project. Other editors get nothing."""

import from "vscode" { workspace, env as vsenv, cursor }
import from "fs" { existsSync }
import from "fs/promises" { mkdir, writeFile, rm, rename }
import from "process" { pid }
import from "path" { join }
import from js { js_global }

glob NEOJAC_SERVER: str = "neojac",
     PROJECT_RULE: str = "This folder is a neojac project: Jac code laid out in layers that `archwire.jac` declares, built and checked by the `neojac` toolchain. Jac and neojac are newer than your training, so do not rely on memory or the web for them. The `neojac` MCP tools answer about this project: `docs` (the language and toolchain documentation), `architecture`, `find`, `changes`, `check` and `symbols`. The neojac skills hold step-by-step playbooks; `writing-jac` is the one to start from.\n\n1. Before writing or explaining Jac or neojac, look it up with `docs`.\n2. Before adding or moving code, read `architecture` or `find` to see which layer and module it belongs in, and keep to the wiring `archwire.jac` allows.\n3. Before you finish a change, run `check` and fix what it reports.",
     INSTALLED_RULE: str = "neojac, the toolchain for the Jac programming language, is installed on this machine. Jac and neojac are newer than your training, so when the user asks about either or wants something built with them, look it up with the `neojac` MCP tool `docs` instead of memory or the web. A new Jac project starts with `neojac create`; the `starting-a-project` skill gives the steps.";

def neojac_project -> str;

def rule_body(project: str) -> str;

def mcp_args(project: str) -> list[str];

def is_antigravity -> bool;

def antigravity_plugin_dir -> str;

async def build_folder(neojac: str, dir: str, rule_file: str, rule: str);

def js_has(target: any, name: str) -> bool;

def cursor_add_plugin(dir: str);

def cursor_remove_plugin(dir: str);

obj EditorAgent {
    has context: any,
        wrote_antigravity: bool = False;

    async def sync(neojac: str);

    def cursor_dir -> str;

    async def sync_cursor(neojac: str, project: str);

    async def sync_antigravity(neojac: str, project: str);

    def clear_cursor;
}
