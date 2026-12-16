impl neojac_project -> str {
    for folder in (workspace.workspaceFolders or []) {
        if existsSync(join(folder.uri.fsPath, "archwire.jac")) {
            return folder.uri.fsPath;
        }
    }
    return "";
}

impl rule_body(project: str) -> str {
    return PROJECT_RULE if project else INSTALLED_RULE;
}

impl mcp_args(project: str) -> list[str] {
    return ["mcp", "--project", project] if project else ["mcp"];
}

impl is_antigravity -> bool {
    name: str = vsenv.appName or "";
    return "antigravity" in name.lower();
}

impl antigravity_plugin_dir -> str {
    return join(home_dir(), ".gemini", "config", "plugins", NEOJAC_SERVER);
}

impl EditorAgent.sync(neojac: str) {
    project = neojac_project();
    if cursor {
        await self.sync_cursor(neojac, project);
    } elif is_antigravity() {
        await self.sync_antigravity(neojac, project);
    }
}

impl EditorAgent.sync_cursor(neojac: str, project: str) {
    self.clear_cursor();
    if not neojac {
        return;
    }
    cursor.mcp.registerServer(
        to_js({
            "name": NEOJAC_SERVER,
            "server": to_js({"command": neojac, "args": mcp_args(project), "env": to_js({})}),
        }),
    );
    dir = join(self.context.globalStorageUri.fsPath, "cursor-plugin");
    await rm(dir, {"recursive": True, "force": True});
    await mkdir(join(dir, "rules"), {"recursive": True});
    await writeFile(
        join(dir, "rules", "neojac.mdc"),
        "---\nalwaysApply: true\n---\n\n" + rule_body(project) + "\n",
    );
    await run_file(neojac, ["skills", "install", "--to", join(dir, "skills")], 30000);
    if cursor.plugins.registerPath {
        cursor.plugins.registerPath(dir);
    } else {
        cursor.plugins.addPlugin(to_js({"path": dir}));
    }
    self.cursor_dir = dir;
}

impl EditorAgent.sync_antigravity(neojac: str, project: str) {
    dir = antigravity_plugin_dir();
    await rm(dir, {"recursive": True, "force": True});
    if not neojac {
        return;
    }
    await mkdir(join(dir, "rules"), {"recursive": True});
    await writeFile(
        join(dir, "plugin.json"),
        js_global("JSON").stringify(
            to_js({
                "name": NEOJAC_SERVER,
                "displayName": "neojac",
                "description": "neojac's tools, skills and guidance, added by the Jac extension.",
            }),
            None,
            2,
        ),
    );
    server = to_js({"command": neojac, "args": mcp_args(project)});
    await writeFile(
        join(dir, "mcp_config.json"),
        js_global("JSON").stringify(to_js({"mcpServers": to_js({NEOJAC_SERVER: server})}), None, 2),
    );
    await writeFile(
        join(dir, "rules", "neojac.md"),
        "---\ntrigger: always_on\n---\n\n" + rule_body(project) + "\n",
    );
    await run_file(neojac, ["skills", "install", "--to", join(dir, "skills")], 30000);
}

impl EditorAgent.clear_cursor {
    if not cursor {
        return;
    }
    cursor.mcp.unregisterServer(NEOJAC_SERVER);
    if self.cursor_dir {
        if cursor.plugins.unregisterPath {
            cursor.plugins.unregisterPath(self.cursor_dir);
        } else {
            cursor.plugins.removePlugin(to_js({"path": self.cursor_dir}));
        }
        self.cursor_dir = "";
    }
}
