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

impl build_folder(neojac: str, dir: str, rule_file: str, rule: str) {
    await rm(dir, {"recursive": True, "force": True});
    await mkdir(join(dir, "rules"), {"recursive": True});
    installed: any = await run_file(
        neojac, ["skills", "install", "--to", join(dir, "skills")], 30000
    );
    if not installed.ok {
        await rm(dir, {"recursive": True, "force": True});
        raise Exception(f"neojac skills install failed: {installed.error or installed.stderr}");
    }
    await writeFile(join(dir, "rules", rule_file), rule);
}

impl js_has(target: any, name: str) -> bool {
    return bool(target) and js_global("Reflect").has(target, name);
}

impl cursor_add_plugin(dir: str) {
    if not js_has(cursor, "plugins") {
        return;
    }
    plugins: any = cursor.plugins;
    if js_has(plugins, "registerPath") {
        plugins.registerPath(dir);
    } elif js_has(plugins, "addPlugin") {
        plugins.addPlugin(to_js({"path": dir}));
    }
}

impl cursor_remove_plugin(dir: str) {
    if not js_has(cursor, "plugins") {
        return;
    }
    plugins: any = cursor.plugins;
    if js_has(plugins, "unregisterPath") {
        plugins.unregisterPath(dir);
    } elif js_has(plugins, "removePlugin") {
        plugins.removePlugin(to_js({"path": dir}));
    }
}

impl EditorAgent.sync(neojac: str) {
    project = neojac_project();
    if cursor {
        await self.sync_cursor(neojac, project);
    } elif is_antigravity() {
        await self.sync_antigravity(neojac, project);
    }
}

impl EditorAgent.cursor_dir -> str {
    return join(self.context.globalStorageUri.fsPath, "cursor-plugin");
}

impl EditorAgent.sync_cursor(neojac: str, project: str) {
    self.clear_cursor();
    if not neojac {
        return;
    }
    dir = self.cursor_dir();
    await build_folder(
        neojac, dir, "neojac.mdc", "---\nalwaysApply: true\n---\n\n" + rule_body(project) + "\n"
    );
    if js_has(cursor, "mcp") and js_has(cursor.mcp, "registerServer") {
        cursor.mcp.registerServer(
            to_js({
                "name": NEOJAC_SERVER,
                "server": to_js({"command": neojac, "args": mcp_args(project), "env": to_js({})}),
            }),
        );
    }
    cursor_add_plugin(dir);
}

impl EditorAgent.sync_antigravity(neojac: str, project: str) {
    dir = antigravity_plugin_dir();
    if not neojac {
        if self.wrote_antigravity {
            await rm(dir, {"recursive": True, "force": True});
            self.wrote_antigravity = False;
        }
        return;
    }
    fresh = f"{dir}.{pid}";
    await build_folder(
        neojac, fresh, "neojac.md", "---\ntrigger: always_on\n---\n\n" + rule_body(project) + "\n"
    );
    await writeFile(
        join(fresh, "plugin.json"),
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
        join(fresh, "mcp_config.json"),
        js_global("JSON").stringify(to_js({"mcpServers": to_js({NEOJAC_SERVER: server})}), None, 2),
    );
    await rm(dir, {"recursive": True, "force": True});
    await rename(fresh, dir);
    self.wrote_antigravity = True;
}

impl EditorAgent.clear_cursor {
    if not cursor {
        return;
    }
    if js_has(cursor, "mcp") and js_has(cursor.mcp, "unregisterServer") {
        cursor.mcp.unregisterServer(NEOJAC_SERVER);
    }
    cursor_remove_plugin(self.cursor_dir());
}
