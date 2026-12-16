impl AppView.register {
    subs = self.context.subscriptions;
    subs.append(commands.registerCommand(CMD_SHOW_APP, lambda { start_task(self.open()); }));
    subs.append(to_js({"dispose": lambda { self.stop(); }}));
    subs.append(
        window.registerWebviewPanelSerializer(
            APP_VIEW_TYPE,
            to_js({
                "deserializeWebviewPanel": lambda (panel: any, state: any) -> any {
                    return start_task(self.restore(panel));
                },
            }),
        ),
    );
}

impl AppView.open {
    project = self.architecture.find_project();
    if self.panel {
        self.panel.reveal(ViewColumn.Beside, True);
    } else {
        out = Uri.joinPath(self.context.extensionUri, "out");
        self.attach(
            window.createWebviewPanel(
                APP_VIEW_TYPE,
                "Jac App",
                {"viewColumn": ViewColumn.Beside, "preserveFocus": True},
                {"enableScripts": True, "retainContextWhenHidden": True, "localResourceRoots": [out]},
            ),
        );
    }
    if project != self.project {
        self.stop();
        self.project = project;
        self.app = "";
    }
    await self.refresh();
}

impl AppView.attach(panel: any) {
    self.panel = panel;
    panel.onDidDispose(
        lambda {
            self.panel = None;
            self.stop();
        },
    );
    panel.webview.onDidReceiveMessage(lambda (m: any) { self.on_view_message(m); });
    panel.webview.html = self.render_html();
}

impl AppView.restore(panel: any) {
    out = Uri.joinPath(self.context.extensionUri, "out");
    panel.webview.options = to_js({"enableScripts": True, "localResourceRoots": [out]});
    self.attach(panel);
    self.project = self.architecture.find_project();
    self.app = "";
    await self.refresh();
}

impl AppView.render_html -> str {
    webview = self.panel.webview;
    out = Uri.joinPath(self.context.extensionUri, "out");
    return fill_template(
        APP_PAGE,
        {
            "cspSource": webview.cspSource,
            "nonce": randomBytes(16).toString("hex"),
            "viewUri": str(webview.asWebviewUri(Uri.joinPath(out, "app.js"))),
        },
    );
}

impl AppView.post(message: dict[str, any]) {
    if self.panel {
        self.panel.webview.postMessage(message);
    }
}

impl AppView.show_status(title: str, text: str, detail: str = "", action: str = "") {
    self.post({
        "command": "status",
        "title": title,
        "text": text,
        "detail": detail,
        "action": action,
    });
}

impl AppView.refresh {
    if not self.panel {
        return;
    }
    if not self.project {
        self.show_status(
            "No neojac project here",
            "Open a folder or a file of a project that has an archwire.jac, then run Jac: Show App "
            "again.",
        );
        return;
    }
    neojac = await self.architecture.neojac_path();
    if not neojac {
        self.show_status(
            "neojac is not installed",
            "The App panel runs your app with neojac. Install it here, or choose one you have with "
            "Jac: Select Environment.",
            "",
            "Install neojac",
        );
        return;
    }
    read: any = await run_file(neojac, ["arch", "--view", "spaces", "--json"], 20000, self.project);
    if not read.ok {
        self.show_status(
            "archwire.jac has errors",
            "neojac reads no app until the wiring is right. This is what it reported:",
            str(read.stderr or read.error).strip(),
        );
        return;
    }
    self.apps = apps_of(JSON.parse(read.stdout));
    if not self.apps {
        self.show_status(
            "This project declares no app",
            "An app in archwire.jac names the spaces it runs; once there is one, it shows here.",
        );
        return;
    }
    names = [a["name"] for a in self.apps];
    if self.app not in names {
        self.app = self.running_app or names[0];
    }
    chosen = [a for a in self.apps if a["name"] == self.app][0];
    build = join(self.project, ".jac", "build", self.app);
    built = existsSync(join(build, "calls.json"));
    self.calls = http_calls(JSON.parse(readFileSync(join(build, "calls.json"), "utf8")))
        if built
        else [];
    self.openapi = readFileSync(join(build, "openapi.json"), "utf8")
        if existsSync(join(build, "openapi.json"))
        else "";
    self.post({
        "command": "draw",
        "apps": names,
        "app": self.app,
        "spaces": " · ".join(chosen["spaces"]),
        "built": built,
        "calls": render_calls(self.calls)
            if self.calls
            else "<p class='muted'>This app serves no calls over HTTP.</p>",
        "signin": len([c for c in self.calls if c["access"] == SIGN_IN]) > 0,
        "openapi": pretty_json(self.openapi)
            if self.openapi
            else "The build wrote no OpenAPI document.",
    });
    self.post_state();
}

impl AppView.post_state {
    self.post({
        "command": "state",
        "running": self.child != None and self.running_app == self.app,
        "busy": self.child != None,
        "url": self.url if self.running_app == self.app else "",
    });
}

impl AppView.run {
    if self.child != None or not self.app {
        return;
    }
    neojac = await self.architecture.neojac_path();
    if not neojac {
        return;
    }
    if self.output == None {
        self.output = window.createOutputChannel("Jac App");
        self.context.subscriptions.append(self.output);
    }
    self.output.clear();
    self.output.appendLine(f"$ neojac run {self.app}");
    variables: dict[str, any] = {listen_variable(self.app): "127.0.0.1:0", "NO_COLOR": "1"};
    child: any = `spawn(
        neojac,
        ["run", self.app],
        {
            "cwd": self.project,
            "windowsHide": True,
            "env": js_global("Object").assign(js_global("Object")(), env, to_js(variables)),
        },
    );
    self.child = child;
    self.running_app = self.app;
    self.url = "";
    self.heard = "";
    child.stdout.on("data", lambda (chunk: any) { self.on_output(chunk); });
    child.stderr.on("data", lambda (chunk: any) { self.on_output(chunk); });
    child.on(
        "error",
        lambda (err: any) { self.output.appendLine(f"neojac could not start: {err.message}"); },
    );
    child.on(
        "close",
        lambda (code: any) {
            if self.child == child {
                self.child = None;
                self.url = "";
                self.output.appendLine(f"[neojac run {self.running_app} ended with code {code}]");
                self.running_app = "";
                start_task(self.refresh());
            }
        },
    );
    self.post_state();
}

impl AppView.stop {
    if self.child != None {
        self.child.kill();
    }
}

impl AppView.on_output(chunk: any) {
    text = str(chunk.toString());
    self.output.append(text);
    if self.url {
        return;
    }
    self.heard = (self.heard + text)[-APP_HEARD_MAX:];
    found = listening_url(self.heard);
    if found {
        self.url = found;
        self.heard = "";
        start_task(self.refresh());
    }
}

impl AppView.call(index: int, values: any, token: str) {
    if index < 0 or index >= len(self.calls) or not self.url {
        return;
    }
    call = self.calls[index];
    body = call_body(call, values);
    if not body["ok"] {
        self.post({
            "command": "response",
            "index": index,
            "error": f"{body['field']} is not valid JSON.",
        });
        return;
    }
    headers: dict[str, any] = {"content-type": "application/json"};
    if token.strip() {
        headers["authorization"] = f"Bearer {token.strip()}";
    }
    started = js_global("Date").now();
    try {
        target = str(new(js_global("URL"), call["path"], self.url));
        response: any = await js_global("fetch")(
            target,
            to_js({
                "method": "POST",
                "headers": to_js(headers),
                "body": body["body"],
                "redirect": "manual",
                "signal": js_global("AbortSignal").timeout(APP_CALL_TIMEOUT_MS),
            }),
        );
        text = str(await response.text());
        self.post({
            "command": "response",
            "index": index,
            "status": int(response.status),
            "ms": js_global("Date").now() - started,
            "body": pretty_json(text[:APP_BODY_MAX]),
            "truncated": len(text) > APP_BODY_MAX,
        });
    } except Exception as e {
        self.post({"command": "response", "index": index, "error": str(e)});
    }
}

impl AppView.on_view_message(message: any) {
    if not message {
        return;
    }
    msg: any = message;
    command = str(msg["command"]);
    if command == "ready" or command == "refresh" {
        start_task(self.refresh());
    } elif command == "install" {
        commands.executeCommand(CMD_INSTALL_NEOJAC);
    } elif command == "select" {
        self.app = str(msg["app"] or "");
        start_task(self.refresh());
    } elif command == "run" {
        start_task(self.run());
    } elif command == "stop" {
        self.stop();
    } elif command == "output" and self.output != None {
        self.output.show(True);
    } elif command == "open" and self.url {
        commands.executeCommand("simpleBrowser.show", self.url);
    } elif command == "copy" and self.openapi {
        vsenv.clipboard.writeText(self.openapi);
    } elif command == "call" {
        start_task(self.call(int(msg["index"]), msg["values"], str(msg["token"] or "")));
    }
}
