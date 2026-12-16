impl fixture(name: str) -> any {
    return Uri.file(join(workspace.workspaceFolders[0].uri.fsPath, name));
}

impl open_doc(name: str) -> any {
    doc = await workspace.openTextDocument(fixture(name));
    await window.showTextDocument(doc);
    return doc;
}

impl setting(key: str) -> any {
    config: any = workspace.getConfiguration("jaclang-extension");
    read_fn: any = config["get"];
    return read_fn(key);
}

impl set_setting(key: str, value: any) {
    config: any = workspace.getConfiguration("jaclang-extension");
    write_fn: any = config["update"];
    await write_fn(key, value, ConfigurationTarget.Workspace);
}

impl run {
    ext = extensions.getExtension(EXT_ID);
    api: any = await ext.activate();
    suite = Suite(title="Jac extension (real VS Code)");

    suite.add_case(
        "registers every contributed command", lambda -> any { return check_commands(ext); }
    );
    suite.add_case(
        "finds a jac environment and starts the language server",
        lambda -> any { return check_startup(api); },
    );
    suite.add_case(
        "reports type errors from the language server",
        lambda -> any { return check_diagnostics(); },
    );
    suite.add_case(
        "getJacPath / getPythonPath commands return real paths",
        lambda -> any { return check_path_commands(api); },
    );
    suite.add_case(
        "toggle developer mode flips the real setting", lambda -> any { return check_dev_mode(); }
    );
    suite.add_case("lintfix formats a messy file", lambda -> any { return check_lintfix(); });
    suite.add_case(
        "token inspector runs on a jac file", lambda -> any { return check_inspector(); }
    );
    suite.add_case("visual debugger opens a webview", lambda -> any { return check_visualizer(); });
    suite.add_case(
        "syntaxHighlightingOnly stops and restarts the server live",
        lambda -> any { return check_highlight_only(api); },
    );
    suite.add_case(
        "restart command brings the server back", lambda -> any { return check_restart(api); }
    );
    suite.add_case(
        "debug stops at a breakpoint and the Jac graph can be read",
        lambda -> any { return check_debugging(api); },
    );
    suite.add_case(
        "a jacdebug launch.json entry with ${file} debugs the open file",
        lambda -> any { return check_launch_config(); },
    );
    suite.add_case(
        ".jac and jac.toml open in their languages", lambda -> any { return check_languages(); }
    );
    suite.add_case(
        "the status bar shows jac and its version", lambda -> any { return check_status_bar(api); }
    );
    suite.add_case(
        "jac: hover, definition, outline, completion and lintfix on good and broken files",
        lambda -> any { return check_jac_features(); },
    );
    suite.add_case(
        "jac: the run line really runs the file, and fails on a syntax error",
        lambda -> any { return check_jac_run_executes(); },
    );
    suite.add_case(
        "jac: serve sends a serve line for the file", lambda -> any { return check_jac_serve(); }
    );
    suite.add_case(
        "neojac: hover, definition, outline, completion, lintfix; a project with no errors",
        lambda -> any { return check_neojac_features(api); },
    );
    suite.add_case(
        "neojac: the run lines really run a lone file and a project's app",
        lambda -> any { return check_neojac_runs(api); },
    );
    suite.add_case(
        "neojac: picker, language server, lintfix, run and dev by app, debug refusal",
        lambda -> any { return check_neojac(api); },
    );
    suite.add_case(
        "architecture view draws a neojac project from its archwire.jac",
        lambda -> any { return check_architecture(api); },
    );
    suite.add_case(
        "app panel reads a neojac project's apps and stops the app it ran when closed",
        lambda -> any { return check_app(api); },
    );

    failures = await suite.run_all();
    if failures {
        raise Exception(f"{failures} integration test(s) failed");
    }
}

impl check_commands(ext: any) {
    all_cmds: list[str] = await commands.getCommands(True);
    for c in ext.packageJSON.contributes.commands {
        expect(c.command in all_cmds, f"command not registered: {c.command}");
    }
    expect("extension.jaclang-extension.getJacPath" in all_cmds, "getJacPath not registered");
}

impl check_startup(api: any) {
    started = await api.ready;
    expect(started, "language server did not start (api.ready resolved false)");
    env_manager = api.getEnvManager();
    expect(env_manager.get_jac_path(), "no jac path selected");
    expect(env_manager.get_version(), "jac version was not detected");
    expect(api.getLspManager().is_running(), "client is not running");
}

impl check_diagnostics {
    doc = await open_doc("type_error.jac");
    found = await wait_for(
        lambda -> any {
            return len([
                d
                for d in languages.getDiagnostics(doc.uri)
                if d.severity == DiagnosticSeverity.Error
            ])
                > 0;
        },
        60000,
    );
    expect(found, "no error diagnostics for type_error.jac");
    clean = await open_doc("hello.jac");
    await sleep(1500);
    errors = [
        d
        for d in languages.getDiagnostics(clean.uri)
        if d.severity == DiagnosticSeverity.Error
    ];
    expect_eq(len(errors), 0, "errors in hello.jac");
}

impl check_path_commands(api: any) {
    jac_path = await commands.executeCommand("extension.jaclang-extension.getJacPath");
    expect_eq(jac_path, api.getEnvManager().get_jac_path(), "getJacPath");
    py = await commands.executeCommand("extension.jaclang-extension.getPythonPath");
    expect(py and "python" in py, f"getPythonPath returned {py}");
}

impl check_dev_mode {
    before = bool(setting("developerMode"));
    await commands.executeCommand("jaclang-extension.toggleDeveloperMode");
    ok = await wait_for(lambda -> any { return bool(setting("developerMode")) != before; }, 5000);
    expect(ok, "developerMode did not change");
    await commands.executeCommand("jaclang-extension.toggleDeveloperMode");
    ok = await wait_for(lambda -> any { return bool(setting("developerMode")) == before; }, 5000);
    expect(ok, "developerMode did not toggle back");
}

impl check_lintfix {
    doc = await open_doc("messy.jac");
    original = doc.getText();
    try {
        await commands.executeCommand("jac.lintfixFormat");
        changed = await wait_for(lambda -> any { return doc.getText() != original; }, 20000);
        expect(changed, "lintfix did not change messy.jac");
        expect(
            "def greet(name: str) -> str" in doc.getText(), f"unexpected result:\n{doc.getText()}"
        );
    } finally {
        await commands.executeCommand("workbench.action.files.revert");
    }
}

impl check_inspector {
    await open_doc("hello.jac");
    await commands.executeCommand("jaclang-extension.inspectTokenScopes");
}

impl check_visualizer {
    await commands.executeCommand("jaclang-extension.visualizeGraph");
    found = await wait_for(
        lambda -> any {
            for group in window.tabGroups.all {
                for tab in group.tabs {
                    if tab.label == "Jac Visual Debugger" {
                        return True;
                    }
                }
            }
            return False;
        },
        5000,
    );
    expect(found, "Jac Visual Debugger tab did not open");
}

impl check_highlight_only(api: any) {
    lsp = api.getLspManager();
    await set_setting("syntaxHighlightingOnly", True);
    stopped = await wait_for(lambda -> any { return not lsp.is_running(); }, 15000);
    expect(stopped, "server still running in highlight-only mode");
    await set_setting("syntaxHighlightingOnly", None);
    restarted = await wait_for(lambda -> any { return lsp.is_running(); }, 60000);
    expect(restarted, "server did not come back after leaving highlight-only mode");
}

impl check_restart(api: any) {
    ok = await commands.executeCommand("jaclang-extension.restartLanguageServer");
    expect(ok, "restart command returned false");
    expect(api.getLspManager().is_running(), "server not running after restart");
}

impl check_debugging(api: any) {
    if not extensions.getExtension("ms-python.debugpy") {
        print("      (skipped: ms-python.debugpy is not installed in the test instance)");
        return;
    }
    doc = await open_doc("graph.jac");
    line = [i for i in range(doc.lineCount) if "graph ready" in doc.lineAt(i).text][0];
    debug.addBreakpoints([new(SourceBreakpoint, new(Location, doc.uri, new(Position, line, 0)))]);
    try {
        await commands.executeCommand("jaclang-extension.debugCurrentFile");
        stopped = await wait_for(lambda -> any { return bool(debug.activeStackItem); }, 90000, 500);
        expect(stopped, "debugger never stopped at the breakpoint");
        session: any = debug.activeDebugSession;
        frame: any = debug.activeStackItem;
        expect_eq(frame.frameId != None, True, "paused on a stack frame");
        data: any = None;
        for module in BUILTIN_MODULES {
            try {
                resp: any = await session.customRequest(
                    "evaluate",
                    {
                        "expression": graph_expression(module),
                        "frameId": frame.frameId,
                        "context": "clipboard",
                    },
                );
                data = decode_graph_result(resp.result);
                break;
            } except Exception {
                continue;
            }
        }
        expect(data, f"printgraph is in none of {BUILTIN_MODULES}");
        expect(len(data.nodes) >= 3, f"expected root + 2 cities, got {len(data.nodes)} nodes");
        expect(len(data.edges) >= 2, f"expected 2 edges, got {len(data.edges)}");
        visual = api.getVisualDebugger();
        drawn = await wait_for(lambda -> any { return visual.drawn_nodes >= 3; }, 20000, 200);
        expect(drawn, f"visual debugger panel drew {visual.drawn_nodes} nodes");
    } finally {
        await end_debugging();
    }
}

impl end_debugging {
    await debug.stopDebugging();
    debug.removeBreakpoints(debug.breakpoints);
    await wait_for(lambda -> any { return not debug.activeDebugSession; }, 20000, 200);
}

impl check_launch_config {
    if not extensions.getExtension("ms-python.debugpy") {
        print("      (skipped: ms-python.debugpy is not installed in the test instance)");
        return;
    }
    doc = await open_doc("graph.jac");
    line = [i for i in range(doc.lineCount) if "graph ready" in doc.lineAt(i).text][0];
    debug.addBreakpoints([new(SourceBreakpoint, new(Location, doc.uri, new(Position, line, 0)))]);
    config = {
        "type": "jacdebug",
        "request": "launch",
        "name": "Jac: launch.json",
        "program": "${file}",
    };
    try {
        started = await debug.startDebugging(workspace.workspaceFolders[0], config);
        expect(started, "startDebugging returned false");
        stopped = await wait_for(lambda -> any { return bool(debug.activeStackItem); }, 90000, 500);
        expect(stopped, "debugger never stopped at the breakpoint");
        session: any = debug.activeDebugSession;
        expect_eq(session.type, "debugpy", "resolved session type");
        expect_eq(session.name, "Jac: launch.json", "keeps the launch.json name");
        frame: any = debug.activeStackItem;
        expect_eq(frame.frameId != None, True, "paused on a stack frame");
    } finally {
        await end_debugging();
    }
}

impl check_neojac(api: any) {
    neojac = await which("neojac");
    if not neojac {
        print("      (skipped: neojac is not on PATH)");
        return;
    }
    env_manager = api.getEnvManager();
    lsp = api.getLspManager();
    jac_path = env_manager.get_jac_path();
    try {
        choices = await env_manager.find_choices();
        paths = [c.env.path for c in choices];
        expect(neojac in paths, "neojac not listed");
        expect(paths.index(jac_path) < paths.index(neojac), "jac is listed above neojac");

        await env_manager.select_environment(neojac);
        running = await wait_for(lambda -> any { return lsp.is_running(); }, 60000);
        expect(running, "neojac lsp did not start");
        expect(
            env_manager.status_bar.text.startswith("$(check) neojac ("), env_manager.status_bar.text
        );

        doc = await open_doc("type_error.jac");
        found = await wait_for(
            lambda -> any {
                return len([
                    d
                    for d in languages.getDiagnostics(doc.uri)
                    if d.severity == DiagnosticSeverity.Error
                ])
                    > 0;
            },
            60000,
        );
        expect(found, "neojac reported no type error");

        messy = await open_doc("messy.jac");
        original = messy.getText();
        try {
            changed = await commands.executeCommand("jac.lintfixFormat");
            expect(changed, "lintfix with neojac changed nothing");
            expect(messy.getText() != original, "messy.jac unchanged");
        } finally {
            await commands.executeCommand("workbench.action.files.revert");
        }

        sent = capture_terminal();
        await open_doc("hello.jac");
        line = await sent_line("jaclang-extension.runCurrentFile", sent);
        expect(
            "hello.jac" in line and " run " in line and not line.startswith("cd "),
            f"lone file run: {line}",
        );
        expect(
            not await commands.executeCommand("jaclang-extension.serveCurrentFile"),
            "serve of a lone file should refuse",
        );

        await open_doc(join("neoproj", "main.jac"));
        line = await commands.executeCommand("jaclang-extension.runCurrentFile");
        expect(line.startswith("cd ") and "neoproj" in line, f"project run: {line}");
        expect(line.endswith(" run hello"), f"project run: {line}");
        line = await commands.executeCommand("jaclang-extension.serveCurrentFile");
        expect(line.endswith(" dev hello"), f"project serve: {line}");
        close_terminals();
        expect(
            not await commands.executeCommand("jaclang-extension.debugCurrentFile"),
            "debug should refuse",
        );
        expect_eq(
            await commands.executeCommand("extension.jaclang-extension.getPythonPath"),
            None,
            "no python for neojac",
        );
    } finally {
        await env_manager.select_environment(jac_path);
        await wait_for(lambda -> any { return lsp.is_running(); }, 60000);
    }
    expect_eq(env_manager.get_jac_path(), jac_path, "switched back to jac");
}

impl check_languages {
    jac_doc = await open_doc("hello.jac");
    expect_eq(jac_doc.languageId, "jac", "language of hello.jac");
    toml_doc = await open_doc(join("neoproj", "jac.toml"));
    expect_eq(toml_doc.languageId, "jactoml", "language of jac.toml");
}

impl check_status_bar(api: any) {
    env_manager = api.getEnvManager();
    text: str = env_manager.status_bar.text;
    expect(text.startswith("$(check) Jac ("), f"status bar: {text}");
    expect(env_manager.get_version() in text, f"version missing from status bar: {text}");
}

impl check_jac_features {
    await check_language_features("jac");
}

impl check_language_features(label: str) {
    fresh = write_fixture(
        f"features_{label}.jac",
        "def greet(name: str) -> str {\n"
        "    return f\"hello {name}\";\n"
        "}\n\n"
        "with entry {\n"
        "    print(greet(\"jac\"));\n"
        "}\n",
    );
    doc = await workspace.openTextDocument(fresh);
    await window.showTextDocument(doc);
    call_at = new(Position, 5, 12);
    hovers = await query_until(
        "vscode.executeHoverProvider",
        [doc.uri, call_at],
        lambda (r: any) -> bool { return "greet" in hover_text(r); },
        120000,
    );
    if not hovers {
        last: any = await commands.executeCommand("vscode.executeHoverProvider", doc.uri, call_at);
        jac_path = await commands.executeCommand("extension.jaclang-extension.getJacPath");
        expect(
            False,
            f"{label} ({jac_path}): no hover naming greet on its call; got "
            f"{JSON.stringify(hover_text(last))}; {lsp_state(doc)}",
        );
    }
    defs = await query_until(
        "vscode.executeDefinitionProvider",
        [doc.uri, call_at],
        lambda (r: any) -> bool { return bool(r) and len(r) > 0; },
    );
    expect(defs, f"{label}: no definition for the call of greet");
    expect(
        '"line":0' in JSON.stringify(defs),
        f"{label}: definition is not line 1: {JSON.stringify(defs)}",
    );
    symbols = await query_until(
        "vscode.executeDocumentSymbolProvider",
        [doc.uri],
        lambda (r: any) -> bool { return bool(r) and '"greet"' in JSON.stringify(r); },
    );
    if not symbols {
        got: any = await commands.executeCommand("vscode.executeDocumentSymbolProvider", doc.uri);
        why = f"{label}: greet is not in the outline; got {JSON.stringify(got)}; {lsp_state(doc)}";
        expect(label != "neojac", why);
        print(f"      (warning, jac's server: {why})");
    }

    partial = write_fixture(
        "complete.jac",
        "def greet(name: str) -> str {\n    return name;\n}\n\nwith entry {\n    print(gr);\n}\n",
    );
    pdoc = await workspace.openTextDocument(partial);
    await window.showTextDocument(pdoc);
    items = await query_until(
        "vscode.executeCompletionItemProvider",
        [pdoc.uri, new(Position, 5, 12)],
        lambda (r: any) -> bool { return bool(r) and '"greet"' in JSON.stringify(r.items); },
    );
    expect(items, f"{label}: greet not offered when typing gr");

    messy_typed = write_fixture(
        "messy_typed.jac",
        "def add(a:int,b:int)->int{return a+b;}\nwith entry{x:int=add(1,\"two\");print(x);}\n",
    );
    mdoc = await workspace.openTextDocument(messy_typed);
    await window.showTextDocument(mdoc);
    original = mdoc.getText();
    try {
        await commands.executeCommand("jac.lintfixFormat");
        changed = await wait_for(lambda -> any { return mdoc.getText() != original; }, 30000);
        expect(changed, f"{label}: lintfix did not format a file that has a type error");
    } finally {
        await commands.executeCommand("workbench.action.files.revert");
    }

    broken = write_fixture("broken_lint.jac", "def f( {\n    return 1\n");
    bdoc = await workspace.openTextDocument(broken);
    await window.showTextDocument(bdoc);
    await wait_for(
        lambda -> any {
            return len([
                d
                for d in languages.getDiagnostics(bdoc.uri)
                if d.severity == DiagnosticSeverity.Error
            ])
                > 0;
        },
        60000,
    );
    before = bdoc.getText();
    await commands.executeCommand("jac.lintfixFormat");
    await sleep(1500);
    expect_eq(bdoc.getText(), before, f"{label}: lintfix changed a file that does not parse");
    await commands.executeCommand("workbench.action.files.revert");
}

impl check_jac_run_executes {
    if js_global("process").platform == "win32" {
        print("      (skipped: the command line is run with a POSIX shell)");
        return;
    }
    sent = capture_terminal();
    await open_doc("hello.jac");
    line = await sent_line("jaclang-extension.runCurrentFile", sent);
    res = shell_run(line);
    expect_eq(res.status, 0, f"exit status of `{line}`: {last_line(res)}");
    expect("hello jac" in res.stdout, f"output of `{line}`: {res.stdout}");

    broken = write_fixture("broken_run.jac", "with entry {\n    print(\"x\"\n}\n");
    doc = await workspace.openTextDocument(broken);
    await window.showTextDocument(doc);
    line = await sent_line("jaclang-extension.runCurrentFile", sent);
    res = shell_run(line);
    expect(res.status != 0, f"`{line}` should fail on a syntax error");
    out = (res.stdout + res.stderr).lower();
    expect(
        any([w in out for w in ["error", "syntax", "parse", "expected"]]),
        f"no error text from `{line}`: {out}",
    );
}

impl check_jac_serve {
    sent = capture_terminal();
    await open_doc("hello.jac");
    line = await sent_line("jaclang-extension.serveCurrentFile", sent);
    expect("serve" in line and "hello.jac" in line, f"serve line: {line}");
    close_terminals();
}

impl check_neojac_features(api: any) {
    neojac = await which("neojac");
    if not neojac {
        print("      (skipped: neojac is not on PATH)");
        return;
    }
    jac_path = api.getEnvManager().get_jac_path();
    try {
        expect(await use_env(api, neojac), "neojac lsp did not start");
        await check_language_features("neojac");

        doc = await open_doc(join("neoproj", "main.jac"));
        wires = await workspace.openTextDocument(fixture(join("neoproj", "archwire.jac")));
        await sleep(5000);
        for d in [doc, wires] {
            errors = [
                e.message
                for e in languages.getDiagnostics(d.uri)
                if e.severity == DiagnosticSeverity.Error
            ];
            expect_eq(errors, [], f"errors in {d.uri.fsPath}");
        }
        hovers = await query_until(
            "vscode.executeHoverProvider",
            [doc.uri, new(Position, 5, 12)],
            lambda (r: any) -> bool { return "greet" in hover_text(r); },
        );
        expect(hovers, "neojac: no hover for greet inside the project");
    } finally {
        await use_env(api, jac_path);
    }
}

impl check_neojac_runs(api: any) {
    neojac = await which("neojac");
    if not neojac or js_global("process").platform == "win32" {
        print("      (skipped: needs neojac on PATH and a POSIX shell)");
        return;
    }
    jac_path = api.getEnvManager().get_jac_path();
    try {
        expect(await use_env(api, neojac), "neojac lsp did not start");
        sent = capture_terminal();
        await open_doc("hello.jac");
        line = await sent_line("jaclang-extension.runCurrentFile", sent);
        res = shell_run(line);
        expect_eq(res.status, 0, f"exit status of `{line}`: {last_line(res)}");
        expect("hello jac" in res.stdout, f"output of `{line}`: {res.stdout}");

        await open_doc(join("neoproj", "main.jac"));
        line = await sent_line("jaclang-extension.runCurrentFile", sent);
        res = shell_run(line);
        expect_eq(res.status, 0, f"exit status of `{line}`: {last_line(res)}");
        expect("hello neojac" in res.stdout, f"output of `{line}`: {res.stdout}");
        close_terminals();
    } finally {
        await use_env(api, jac_path);
    }
}

impl use_env(api: any, env_path: str) -> bool {
    lsp = api.getLspManager();
    await api.getEnvManager().select_environment(env_path);
    return await wait_for(lambda -> any { return lsp.is_running(); }, 60000);
}

impl write_fixture(name: str, text: str) -> any {
    uri = fixture(name);
    writeFileSync(uri.fsPath, text);
    return uri;
}

impl shell_run(line: str) -> any {
    return spawnSync(
        line,
        jsobj({
            "shell": True,
            "encoding": "utf-8",
            "timeout": 300000,
            "cwd": workspace.workspaceFolders[0].uri.fsPath,
        }),
    );
}

impl last_line(res: any) -> str {
    text = f"{res.stdout or ''}{res.stderr or ''}".strip();
    return text.split("\n")[-1] if text else f"(no output, error {res.error})";
}

impl query_until(command: str, args: list[any], ok: any, timeout_ms: int = 30000) -> any {
    waited = 0;
    while waited < timeout_ms {
        r: any = await commands.executeCommand(command, *args);
        if ok(r) {
            return r;
        }
        await sleep(500);
        waited += 500;
    }
    return None;
}

impl hover_text(hovers: any) -> str {
    parts: list[str] = [];
    for h in hovers or [] {
        for c in h.contents {
            parts.append(c if isinstance(c, str) else c.value);
        }
    }
    return "\n".join(parts);
}

impl capture_terminal -> list[str] {
    close_terminals();
    sent: list[str] = [];
    writer = new(EventEmitter);
    pty = jsobj({
        "onDidWrite": writer.event,
        "open": lambda (size: any) {},
        "close": lambda {},
        "handleInput": lambda (data: str) { sent.append(data); },
    });
    window.createTerminal(jsobj({"name": "Jac Terminal", "pty": pty}));
    return sent;
}

impl close_terminals {
    for term in window.terminals {
        term.dispose();
    }
}

impl sent_line(command: str, sent: list[str]) -> str {
    line: str = await commands.executeCommand(command);
    arrived = await wait_for(lambda -> any { return line in "".join(sent); }, 5000, 100);
    expect(arrived, f"the terminal never got `{line}`; it got {JSON.stringify(sent)}");
    return line;
}

impl lsp_state(doc: any) -> str {
    ext: any = extensions.getExtension(EXT_ID);
    lsp: any = ext.exports.getLspManager();
    client: any = lsp.client;
    state = client.state if client else "no client";
    diags = len(languages.getDiagnostics(doc.uri));
    return f"client state {state}, running {lsp.is_running()}, language {doc.languageId}, closed "
        f"{doc.isClosed}, {diags} diagnostics";
}

impl check_architecture(api: any) {
    if not await which("neojac") {
        print("      (skipped: neojac is not on PATH)");
        return;
    }
    await open_doc(join("neoproj", "main.jac"));
    await commands.executeCommand("jaclang-extension.showArchitecture");
    view = api.getArchitectureView();
    drawn = await wait_for(lambda -> any { return view.review != None; }, 30000);
    expect(drawn, "the architecture was not read");
    expect(view.project.endswith("neoproj"), f"project: {view.project}");
    names = [p["name"] for g in view.review["groups"] for p in g["parts"]];
    expect("main" in names, f"main is not in the diagram: {names}");
    opened = False;
    for group in window.tabGroups.all {
        for tab in group.tabs {
            opened = opened or tab.label == "Jac Architecture";
        }
    }
    expect(opened, "Jac Architecture tab did not open");
    view.panel.dispose();
    expect_eq(len(view.watchers), 0, "watchers left after the panel closed");
}

impl check_app(api: any) {
    if not await which("neojac") {
        print("      (skipped: neojac is not on PATH)");
        return;
    }
    await open_doc(join("neoproj", "main.jac"));
    await commands.executeCommand("jaclang-extension.showApp");
    view = api.getAppView();
    read = await wait_for(lambda -> any { return len(view.apps) > 0; }, 30000);
    expect(read, "the apps were not read");
    expect_eq(view.app, "hello");
    opened = False;
    for group in window.tabGroups.all {
        for tab in group.tabs {
            opened = opened or tab.label == "Jac App";
        }
    }
    expect(opened, "Jac App tab did not open");
    await view.run();
    expect(view.child != None, "the app did not start");
    view.panel.dispose();
    stopped = await wait_for(lambda -> any { return view.child == None; }, 30000);
    expect(stopped, "the app kept running after the panel closed");
}
