impl neojac_project -> str {
    for folder in (workspace.workspaceFolders or []) {
        if existsSync(join(folder.uri.fsPath, "archwire.jac")) {
            return folder.uri.fsPath;
        }
    }
    return "";
}

impl rule_text(project: str) -> str {
    body = PROJECT_RULE if project else INSTALLED_RULE;
    return "---\nalwaysApply: true\n---\n\n" + body + "\n";
}

impl CursorAgent.sync(neojac: str) {
    if not cursor {
        return;
    }
    self.clear();
    if not neojac {
        return;
    }
    project = neojac_project();
    args = ["mcp", "--project", project] if project else ["mcp"];
    cursor.mcp.registerServer(
        to_js({
            "name": NEOJAC_SERVER,
            "server": to_js({"command": neojac, "args": args, "env": to_js({})}),
        }),
    );
    dir = join(self.context.globalStorageUri.fsPath, "cursor-plugin");
    await rm(dir, {"recursive": True, "force": True});
    await mkdir(join(dir, "rules"), {"recursive": True});
    await writeFile(join(dir, "rules", "neojac.mdc"), rule_text(project));
    await run_file(neojac, ["skills", "install", "--to", join(dir, "skills")], 30000);
    if cursor.plugins.registerPath {
        cursor.plugins.registerPath(dir);
    } else {
        cursor.plugins.addPlugin(to_js({"path": dir}));
    }
    self.plugin_dir = dir;
}

impl CursorAgent.clear {
    if not cursor {
        return;
    }
    cursor.mcp.unregisterServer(NEOJAC_SERVER);
    if self.plugin_dir {
        if cursor.plugins.unregisterPath {
            cursor.plugins.unregisterPath(self.plugin_dir);
        } else {
            cursor.plugins.removePlugin(to_js({"path": self.plugin_dir}));
        }
        self.plugin_dir = "";
    }
}
