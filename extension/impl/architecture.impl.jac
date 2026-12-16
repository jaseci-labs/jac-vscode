impl summary_html(review: dict[str, any], scope: str) -> str {
    since = review["compared_with"];
    if not since {
        return "No commit to compare with yet, so no changes are marked";
    }
    where = "since the last commit" if scope == "head" or since == "HEAD" else f"since {since}";
    count = len(review["changed"]);
    if count == 0 {
        return f"Nothing changed {where}";
    }
    files = "1 file changed" if count == 1 else f"{count} files changed";
    return f"{files} {where} · <span class='plus'>+{review['added']}</span> <span "
        f"class='minus'>−{review['removed']}</span>";
}

impl comparisons_for(scope: str) -> list[list[str]] {
    if scope == "head" {
        return [["--diff", "--base", "HEAD"], []];
    }
    return [["--diff"], ["--diff", "--base", "HEAD"], []];
}

impl posix_path(path: str) -> str {
    return "/".join(path.split(sep)) if sep != "/" else path;
}

impl ArchitectureView.register {
    subs = self.context.subscriptions;
    subs.append(
        commands.registerCommand(CMD_SHOW_ARCHITECTURE, lambda { start_task(self.open()); })
    );
    subs.append(
        workspace.registerTextDocumentContentProvider(
            ARCH_BASE_SCHEME,
            to_js({
                "provideTextDocumentContent": lambda (uri: any) -> any {
                    return start_task(self.base_text(uri));
                },
            }),
        ),
    );
    subs.append(to_js({"dispose": lambda { self.unwatch(); }}));
    subs.append(
        window.registerWebviewPanelSerializer(
            ARCH_VIEW_TYPE,
            to_js({
                "deserializeWebviewPanel": lambda (panel: any, state: any) -> any {
                    return start_task(self.restore(panel));
                },
            }),
        ),
    );
}

impl ArchitectureView.open {
    project = self.find_project();
    if self.panel {
        self.panel.reveal(ViewColumn.Beside, True);
    } else {
        out = Uri.joinPath(self.context.extensionUri, "out");
        self.attach(
            window.createWebviewPanel(
                ARCH_VIEW_TYPE,
                "Jac Architecture",
                {"viewColumn": ViewColumn.Beside, "preserveFocus": True},
                {"enableScripts": True, "retainContextWhenHidden": True, "localResourceRoots": [out]},
            ),
        );
    }
    if project != self.project or not self.watchers {
        self.project = project;
        self.review = None;
        self.watch();
    }
    await self.refresh();
}

impl ArchitectureView.attach(panel: any) {
    self.panel = panel;
    panel.onDidDispose(
        lambda {
            self.panel = None;
            self.unwatch();
        },
    );
    panel.webview.onDidReceiveMessage(lambda (m: any) { self.on_view_message(m); });
    panel.webview.html = self.render_html();
}

impl ArchitectureView.restore(panel: any) {
    out = Uri.joinPath(self.context.extensionUri, "out");
    panel.webview.options = to_js({"enableScripts": True, "localResourceRoots": [out]});
    self.attach(panel);
    self.project = self.find_project();
    self.review = None;
    self.watch();
    await self.refresh();
}

impl ArchitectureView.render_html -> str {
    webview = self.panel.webview;
    out = Uri.joinPath(self.context.extensionUri, "out");
    return fill_template(
        ARCH_PAGE,
        {
            "cspSource": webview.cspSource,
            "nonce": randomBytes(16).toString("hex"),
            "viewUri": str(webview.asWebviewUri(Uri.joinPath(out, "architecture.js"))),
        },
    );
}

impl ArchitectureView.find_project -> str {
    editor: any = window.activeTextEditor;
    if editor and editor.document.uri.scheme == "file" {
        d = dirname(editor.document.uri.fsPath);
        while True {
            if existsSync(join(d, ARCHWIRE_NAME)) {
                return d;
            }
            parent = dirname(d);
            if parent == d {
                break;
            }
            d = parent;
        }
    }
    for folder in (workspace.workspaceFolders or []) {
        if existsSync(join(folder.uri.fsPath, ARCHWIRE_NAME)) {
            return folder.uri.fsPath;
        }
    }
    return self.project;
}

impl ArchitectureView.neojac_path -> str {
    chosen = self.env_manager.get_jac_path();
    if chosen and is_neojac(chosen) {
        return chosen;
    }
    found = await which(neojac_exe_name());
    return found or "";
}

impl ArchitectureView.post(message: dict[str, any]) {
    if self.panel {
        self.panel.webview.postMessage(message);
    }
}

impl ArchitectureView.show_status(title: str, text: str, detail: str = "", action: str = "") {
    self.post({
        "command": "status",
        "title": title,
        "text": text,
        "detail": detail,
        "action": action,
    });
}

impl ArchitectureView.watch {
    self.unwatch();
    if not self.project {
        return;
    }
    for pattern in ["**/*.jac", ".git/{HEAD,index}"] {
        watcher = workspace.createFileSystemWatcher(new(RelativePattern, self.project, pattern));
        watcher.onDidChange(lambda (uri: any) { self.on_file_event(uri); });
        watcher.onDidCreate(lambda (uri: any) { self.on_file_event(uri); });
        watcher.onDidDelete(lambda (uri: any) { self.on_file_event(uri); });
        self.watchers.append(watcher);
    }
}

impl ArchitectureView.unwatch {
    for watcher in self.watchers {
        watcher.dispose();
    }
    self.watchers = [];
    if self.timer != None {
        js_global("clearTimeout")(self.timer);
        self.timer = None;
    }
}

impl ArchitectureView.on_file_event(uri: any) {
    path = posix_path(relative(self.project, uri.fsPath));
    if path.endswith(".jac") {
        self.touched[module_file_of(path)] = js_global("Date").now();
    }
    self.schedule();
}

impl ArchitectureView.schedule {
    if self.timer != None {
        js_global("clearTimeout")(self.timer);
    }
    self.timer = js_global("setTimeout")(
        lambda {
            self.timer = None;
            start_task(self.refresh());
        },
        ARCH_REFRESH_MS,
    );
}

impl ArchitectureView.refresh {
    if not self.panel {
        return;
    }
    if self.busy {
        self.again = True;
        return;
    }
    self.busy = True;
    try {
        if not self.project {
            self.show_status(
                "No neojac project here",
                "Open a folder or a file of a project that has an archwire.jac, then run Jac: Show "
                "Architecture again.",
            );
            return;
        }
        neojac = await self.neojac_path();
        if not neojac {
            self.show_status(
                "neojac is not installed",
                "The architecture is drawn by neojac. Install it here, or choose one you have with "
                "Jac: Select Environment.",
                "",
                "Install neojac",
            );
            return;
        }
        result = await self.read(neojac);
        if result["state"] != "ready" {
            self.review = None;
            self.show_status(
                "archwire.jac has errors",
                "neojac draws nothing until the wiring is right. This is what it reported:",
                result["diagnostics"],
            );
            return;
        }
        self.review = build_review(result["architecture"]);
        self.base_revision = await self.resolve_base(self.review["compared_with"]);
        self.draw();
    } except Exception as e {
        self.show_status("The architecture could not be read", str(e));
    } finally {
        self.busy = False;
    }
    if self.again {
        self.again = False;
        await self.refresh();
    }
}

impl ArchitectureView.read(neojac: str) -> dict[str, any] {
    diagnostics = "";
    for comparison in comparisons_for(self.scope) {
        drawn: any = await run_file(
            neojac, ["arch"] + comparison + ["--json"], 20000, self.project
        );
        if not drawn.ok {
            diagnostics = drawn.stderr or drawn.error;
            continue;
        }
        overview: any = JSON.parse(drawn.stdout);
        pictures: dict[str, any] = {};
        for box in overview["boxes"] {
            b: any = box;
            if b["outside"] or str(b["id"]).startswith(MODULE_PREFIX) {
                continue;
            }
            opened: any = await run_file(
                neojac, ["arch", str(b["name"])] + comparison + ["--json"], 20000, self.project
            );
            if opened.ok {
                pictures[str(b["id"])] = JSON.parse(opened.stdout);
            }
        }
        return {"state": "ready", "architecture": to_architecture(overview, pictures)};
    }
    return {"state": "errors", "diagnostics": diagnostics.strip()[:ARCH_DIAGNOSTICS_MAX]};
}

impl ArchitectureView.git(args: list[str]) -> any {
    return await run_file("git", args, 20000, self.project);
}

impl ArchitectureView.resolve_base(since: str) -> str {
    if not since {
        return "";
    }
    merged: any = await self.git(["merge-base", since, "HEAD"]);
    return merged.stdout.strip() if merged.ok and merged.stdout.strip() else since;
}

impl ArchitectureView.draw {
    review: any = self.review;
    if review == None {
        return;
    }
    now = js_global("Date").now();
    live = [f for f in self.touched if now - self.touched[f] < ARCH_LIVE_MS];
    self.touched = {f: self.touched[f] for f in live};
    outside = review["outside_names"];
    self.post({
        "command": "draw",
        "title": review["title"],
        "summary": summary_html(review, self.scope),
        "outside": ("Also uses " + ", ".join(outside)) if outside else "",
        "scope": self.scope,
        "svg": render_svg(layout_diagram(review), live),
        "tips": JSON.stringify(build_tips(review)),
    });
}

impl ArchitectureView.on_view_message(message: any) {
    if not message {
        return;
    }
    msg: any = message;
    command = str(msg["command"]);
    if command == "ready" or command == "refresh" {
        start_task(self.refresh());
    } elif command == "install" {
        commands.executeCommand(CMD_INSTALL_NEOJAC);
    } elif command == "scope" {
        self.scope = "head" if msg["value"] == "head" else "branch";
        start_task(self.refresh());
    } elif command == "open" {
        start_task(self.open_part(str(msg["file"] or ""), str(msg["change"] or "none")));
    } elif command == "group" {
        start_task(self.open_group(str(msg["file"] or ""), int(msg["line"] or 0)));
    }
}

impl ArchitectureView.open_group(file: str, line: int) {
    if not file {
        return;
    }
    at = max(0, line - 1);
    await window.showTextDocument(
        Uri.file(join(self.project, file)),
        {"viewColumn": ViewColumn.One, "selection": new(Range, at, 0, at, 0)},
    );
}

impl ArchitectureView.open_part(file: str, change: str) {
    if not file {
        return;
    }
    files: list[str] = [];
    if change != "none" and self.base_revision {
        files = await self.changed_files(file);
    }
    if not files {
        if existsSync(join(self.project, file)) {
            await window.showTextDocument(
                Uri.file(join(self.project, file)), {"viewColumn": ViewColumn.One}
            );
        }
        return;
    }
    since = self.review["compared_with"] if self.review else self.base_revision;
    if len(files) == 1 {
        only = files[0];
        await commands.executeCommand(
            "vscode.diff",
            self.base_uri(only),
            self.work_uri(only),
            f"{only} (since {since})",
            {"viewColumn": ViewColumn.One},
        );
        return;
    }
    rows = [[self.work_uri(f), self.base_uri(f), self.work_uri(f)] for f in files];
    await commands.executeCommand("vscode.changes", f"{file} (since {since})", rows);
}

impl ArchitectureView.changed_files(file: str) -> list[str] {
    paths = module_paths(file);
    found: list[str] = [];
    tracked: any = await self.git(
        ["diff", "--name-only", "--relative", self.base_revision, "--"] + paths
    );
    fresh: any = await self.git(["ls-files", "--others", "--exclude-standard", "--"] + paths);
    for output in [tracked, fresh] {
        if not output.ok {
            continue;
        }
        for line in output.stdout.split("\n") {
            name = line.strip();
            if name and name not in found {
                found.append(name);
            }
        }
    }
    return found;
}

impl ArchitectureView.base_uri(file: str) -> any {
    return Uri.from({
        "scheme": ARCH_BASE_SCHEME,
        "path": "/" + file,
        "query": JSON.stringify({"project": self.project, "revision": self.base_revision}),
    });
}

impl ArchitectureView.work_uri(file: str) -> any {
    if existsSync(join(self.project, file)) {
        return Uri.file(join(self.project, file));
    }
    return Uri.from({
        "scheme": ARCH_BASE_SCHEME,
        "path": "/" + file,
        "query": JSON.stringify({"project": self.project, "revision": ""}),
    });
}

impl ArchitectureView.base_text(uri: any) -> str {
    query: any = JSON.parse(uri.query);
    revision = str(query["revision"] or "");
    if not revision {
        return "";
    }
    shown: any = await run_file(
        "git", ["show", f"{revision}:./{uri.path[1:]}"], 20000, str(query["project"])
    );
    return shown.stdout if shown.ok else "";
}
