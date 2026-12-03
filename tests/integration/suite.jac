import from "vscode" {
    window, workspace, commands, languages, extensions, debug, Uri, DiagnosticSeverity, ConfigurationTarget,
    SourceBreakpoint, Location, Position
}
import from "path" { join }
import from ..harness { Suite, expect, expect_eq, wait_for, sleep }
import from ...extension.visual_debugger { graph_expression, decode_graph_result }
import from ...extension.platform { which }

glob EXT_ID: str = "jaseci-labs.jaclang-extension";

def fixture(name: str) -> any {
    return Uri.file(join(workspace.workspaceFolders[0].uri.fsPath, name));
}

async def open_doc(name: str) -> any {
    doc = await workspace.openTextDocument(fixture(name));
    await window.showTextDocument(doc);
    return doc;
}

def setting(key: str) -> any {
    config: any = workspace.getConfiguration("jaclang-extension");
    read_fn: any = config["get"];
    return read_fn(key);
}

async def set_setting(key: str, value: any) {
    config: any = workspace.getConfiguration("jaclang-extension");
    write_fn: any = config["update"];
    await write_fn(key, value, ConfigurationTarget.Workspace);
}

async def:pub run {
    ext = extensions.getExtension(EXT_ID);
    api: any = await ext.activate();
    suite = Suite(title="Jac extension (real VS Code)");

    suite.add_case("registers every contributed command", lambda -> any {
        return check_commands(ext);
    });
    suite.add_case("finds a jac environment and starts the language server", lambda -> any {
        return check_startup(api);
    });
    suite.add_case("reports type errors from the language server", lambda -> any {
        return check_diagnostics();
    });
    suite.add_case("getJacPath / getPythonPath commands return real paths", lambda -> any {
        return check_path_commands(api);
    });
    suite.add_case("toggle developer mode flips the real setting", lambda -> any {
        return check_dev_mode();
    });
    suite.add_case("lintfix formats a messy file", lambda -> any {
        return check_lintfix();
    });
    suite.add_case("token inspector runs on a jac file", lambda -> any {
        return check_inspector();
    });
    suite.add_case("visual debugger opens a webview", lambda -> any {
        return check_visualizer();
    });
    suite.add_case("syntaxHighlightingOnly stops and restarts the server live", lambda -> any {
        return check_highlight_only(api);
    });
    suite.add_case("restart command brings the server back", lambda -> any {
        return check_restart(api);
    });
    suite.add_case("debug stops at a breakpoint and the Jac graph can be read", lambda -> any {
        return check_debugging(api);
    });
    suite.add_case("a jacdebug launch.json entry with ${file} debugs the open file", lambda -> any {
        return check_launch_config();
    });
    suite.add_case("neojac: picker, language server, lintfix, run and dev by app, debug refusal", lambda -> any {
        return check_neojac(api);
    });

    failures = await suite.run_all();
    if failures {
        raise Exception(f"{failures} integration test(s) failed");
    }
}

async def check_commands(ext: any) {
    all_cmds: list[str] = await commands.getCommands(True);
    for c in ext.packageJSON.contributes.commands {
        expect(c.command in all_cmds, f"command not registered: {c.command}");
    }
    expect("extension.jaclang-extension.getJacPath" in all_cmds, "getJacPath not registered");
}

async def check_startup(api: any) {
    started = await api.ready;
    expect(started, "language server did not start (api.ready resolved false)");
    env_manager = api.getEnvManager();
    expect(env_manager.get_jac_path(), "no jac path selected");
    expect(env_manager.get_version(), "jac version was not detected");
    expect(api.getLspManager().is_running(), "client is not running");
}

async def check_diagnostics {
    doc = await open_doc("type_error.jac");
    found = await wait_for(lambda -> any {
        return len([d for d in languages.getDiagnostics(doc.uri) if d.severity == DiagnosticSeverity.Error]) > 0;
    }, 60000);
    expect(found, "no error diagnostics for type_error.jac");
    clean = await open_doc("hello.jac");
    await sleep(1500);
    errors = [d for d in languages.getDiagnostics(clean.uri) if d.severity == DiagnosticSeverity.Error];
    expect_eq(len(errors), 0, "errors in hello.jac");
}

async def check_path_commands(api: any) {
    jac_path = await commands.executeCommand("extension.jaclang-extension.getJacPath");
    expect_eq(jac_path, api.getEnvManager().get_jac_path(), "getJacPath");
    py = await commands.executeCommand("extension.jaclang-extension.getPythonPath");
    expect(py and "python" in py, f"getPythonPath returned {py}");
}

async def check_dev_mode {
    before = bool(setting("developerMode"));
    await commands.executeCommand("jaclang-extension.toggleDeveloperMode");
    ok = await wait_for(lambda -> any { return bool(setting("developerMode")) != before; }, 5000);
    expect(ok, "developerMode did not change");
    await commands.executeCommand("jaclang-extension.toggleDeveloperMode");
    ok = await wait_for(lambda -> any { return bool(setting("developerMode")) == before; }, 5000);
    expect(ok, "developerMode did not toggle back");
}

async def check_lintfix {
    doc = await open_doc("messy.jac");
    original = doc.getText();
    try {
        await commands.executeCommand("jac.lintfixFormat");
        changed = await wait_for(lambda -> any { return doc.getText() != original; }, 20000);
        expect(changed, "lintfix did not change messy.jac");
        expect("def greet(name: str) -> str" in doc.getText(), f"unexpected result:\n{doc.getText()}");
    } finally {
        await commands.executeCommand("workbench.action.files.revert");
    }
}

async def check_inspector {
    await open_doc("hello.jac");
    await commands.executeCommand("jaclang-extension.inspectTokenScopes");
}

async def check_visualizer {
    await commands.executeCommand("jaclang-extension.visualizeGraph");
    found = await wait_for(lambda -> any {
        for group in window.tabGroups.all {
            for tab in group.tabs {
                if tab.label == "Jac Visual Debugger" {
                    return True;
                }
            }
        }
        return False;
    }, 5000);
    expect(found, "Jac Visual Debugger tab did not open");
}

async def check_highlight_only(api: any) {
    lsp = api.getLspManager();
    await set_setting("syntaxHighlightingOnly", True);
    stopped = await wait_for(lambda -> any { return not lsp.is_running(); }, 15000);
    expect(stopped, "server still running in highlight-only mode");
    await set_setting("syntaxHighlightingOnly", None);
    restarted = await wait_for(lambda -> any { return lsp.is_running(); }, 60000);
    expect(restarted, "server did not come back after leaving highlight-only mode");
}

async def check_restart(api: any) {
    ok = await commands.executeCommand("jaclang-extension.restartLanguageServer");
    expect(ok, "restart command returned false");
    expect(api.getLspManager().is_running(), "server not running after restart");
}

# Needs the Python Debugger extension (JAC_TEST_DEBUG_EXTS); without it the check is skipped.
async def check_debugging(api: any) {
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
        resp: any = await session.customRequest(
            "evaluate", {"expression": graph_expression("jaclang.runtime.builtin"), "frameId": frame.frameId, "context": "clipboard"}
        );
        data: any = decode_graph_result(resp.result);
        expect(len(data.nodes) >= 3, f"expected root + 2 cities, got {len(data.nodes)} nodes");
        expect(len(data.edges) >= 2, f"expected 2 edges, got {len(data.edges)}");
        # The Visual Debugger panel (opened by an earlier case) draws the same graph.
        visual = api.getVisualDebugger();
        drawn = await wait_for(lambda -> any { return visual.drawn_nodes >= 3; }, 20000, 200);
        expect(drawn, f"visual debugger panel drew {visual.drawn_nodes} nodes");
    } finally {
        await end_debugging();
    }
}

async def end_debugging {
    await debug.stopDebugging();
    debug.removeBreakpoints(debug.breakpoints);
    await wait_for(lambda -> any { return not debug.activeDebugSession; }, 20000, 200);
}

# What F5 does with a launch.json entry: VS Code hands {"type": "jacdebug", "program": "${file}"} to our provider.
async def check_launch_config {
    if not extensions.getExtension("ms-python.debugpy") {
        print("      (skipped: ms-python.debugpy is not installed in the test instance)");
        return;
    }
    doc = await open_doc("graph.jac");
    line = [i for i in range(doc.lineCount) if "graph ready" in doc.lineAt(i).text][0];
    debug.addBreakpoints([new(SourceBreakpoint, new(Location, doc.uri, new(Position, line, 0)))]);
    config = {"type": "jacdebug", "request": "launch", "name": "Jac: launch.json", "program": "${file}"};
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

# Runs when neojac is on PATH; switches to it and back, so the jac cases above are untouched.
async def check_neojac(api: any) {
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
        expect(env_manager.status_bar.text.startswith("$(check) neojac ("), env_manager.status_bar.text);

        doc = await open_doc("type_error.jac");
        found = await wait_for(lambda -> any {
            return len([d for d in languages.getDiagnostics(doc.uri) if d.severity == DiagnosticSeverity.Error]) > 0;
        }, 60000);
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

        await open_doc("hello.jac");
        line: str = await commands.executeCommand("jaclang-extension.runCurrentFile");
        expect("hello.jac" in line and " run " in line and not line.startswith("cd "), f"lone file run: {line}");
        expect(not await commands.executeCommand("jaclang-extension.serveCurrentFile"), "serve of a lone file should refuse");

        await open_doc(join("neoproj", "main.jac"));
        line = await commands.executeCommand("jaclang-extension.runCurrentFile");
        expect(line.startswith("cd ") and "neoproj" in line, f"project run: {line}");
        expect(line.endswith(" run hello"), f"project run: {line}");
        line = await commands.executeCommand("jaclang-extension.serveCurrentFile");
        expect(line.endswith(" dev hello"), f"project serve: {line}");
        for term in window.terminals {
            term.dispose();
        }
        expect(not await commands.executeCommand("jaclang-extension.debugCurrentFile"), "debug should refuse");
        expect_eq(await commands.executeCommand("extension.jaclang-extension.getPythonPath"), None, "no python for neojac");
    } finally {
        await env_manager.select_environment(jac_path);
        await wait_for(lambda -> any { return lsp.is_running(); }, 60000);
    }
    expect_eq(env_manager.get_jac_path(), jac_path, "switched back to jac");
}
