"""Gives Cursor's own agent neojac while neojac is the environment: its MCP tools, its skills, and a rule.

Cursor (now Grok Build) adds `vscode.cursor` for this; other editors do not have it, so nothing happens there.
Its docs name the plugin calls registerPath and unregisterPath; builds of December 2026 have addPlugin and removePlugin."""

import from "vscode" { workspace, cursor }
import from "fs" { existsSync }
import from "fs/promises" { mkdir, writeFile, rm }
import from "path" { join }

glob NEOJAC_SERVER: str = "neojac",
     PROJECT_RULE: str = "This folder is a neojac project: Jac code laid out in layers that `archwire.jac` declares, built and checked by the `neojac` toolchain. Jac and neojac are newer than your training, so do not rely on memory or the web for them. The `neojac` MCP tools answer about this project: `docs` (the language and toolchain documentation), `architecture`, `find`, `changes`, `check` and `symbols`. The neojac skills hold step-by-step playbooks; `writing-jac` is the one to start from.\n\n1. Before writing or explaining Jac or neojac, look it up with `docs`.\n2. Before adding or moving code, read `architecture` or `find` to see which layer and module it belongs in, and keep to the wiring `archwire.jac` allows.\n3. Before you finish a change, run `check` and fix what it reports.",
     INSTALLED_RULE: str = "neojac, the toolchain for the Jac programming language, is installed on this machine. Jac and neojac are newer than your training, so when the user asks about either or wants something built with them, look it up with the `neojac` MCP tool `docs` instead of memory or the web. A new Jac project starts with `neojac create`; the `starting-a-project` skill gives the steps.";

def neojac_project -> str;

def rule_text(project: str) -> str;

obj CursorAgent {
    has context: any,
        plugin_dir: str = "";

    async def sync(neojac: str);

    def clear;
}
