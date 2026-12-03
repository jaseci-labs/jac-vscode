impl ensure_debugpy -> bool {
    if extensions.getExtension(DEBUGPY_EXT) {
        return True;
    }
    choice = await window.showWarningMessage(
        "Debugging Jac needs the Python Debugger extension (ms-python.debugpy).", "Install"
    );
    if choice == "Install" {
        await commands.executeCommand("workbench.extensions.installExtension", DEBUGPY_EXT);
    }
    return False;
}

impl parse_probe(output: str) -> any {
    lines = [l for l in (output or "").split("\n") if l.strip().startswith("{")];
    if not lines {
        return None;
    }
    try {
        data: any = JSON.parse(lines[-1]);
    } except Exception {
        return None;
    }
    if not data.python {
        return None;
    }
    return DebugRuntime(python=data.python, env={"PYTHONPATH": data.path.join(delimiter)});
}

impl embedded_runtime(jac_path: str) -> any {
    if jac_path in probe_cache {
        return probe_cache[jac_path];
    }
    r: any = await run_file(jac_path, ["-c", PROBE_SCRIPT], 20000);
    found = parse_probe(r.stdout);
    if found {
        probe_cache[jac_path] = found;
    }
    return found;
}

impl resolve_runtime(jac_path: str, python_path: any) -> any {
    if is_neojac(jac_path) {
        return None;
    }
    if python_path {
        return DebugRuntime(python=python_path);
    }
    return await embedded_runtime(jac_path);
}

impl build_debug_config(file: str, runtime: DebugRuntime) -> dict[str, any] {
    config: dict[str, any] = {
        "type": "debugpy",
        "request": "launch",
        "name": "Jac: Debug Current File",
        "python": runtime.python,
        "module": "jaclang",
        "args": ["run", file],
        "console": "integratedTerminal",
        "justMyCode": True,
    };
    if runtime.env {
        config["env"] = runtime.env;
    }
    return config;
}

impl refuse_neojac(jac_path: str) -> bool {
    if not is_neojac(jac_path) {
        return False;
    }
    window.showWarningMessage(
        "Debugging works with jac only: neojac compiles to native code, which the Python Debugger "
        "can't step through.",
        "Select Environment",
    ).then(
        lambda (action: any) {
            if action {
                commands.executeCommand(CMD_SELECT_ENV);
            }
        },
    );
    return True;
}

impl debug_file(env_manager: any, doc: any) -> bool {
    if refuse_neojac(env_manager.get_jac_path()) {
        return False;
    }
    if not await ensure_debugpy() {
        return False;
    }
    runtime = await resolve_runtime(env_manager.get_jac_path(), env_manager.get_python_path());
    if not runtime {
        window.showErrorMessage(
            f"Could not find the Python interpreter behind {env_manager.get_jac_path()}. Select "
            f"another Jac environment.",
            "Select Environment",
        ).then(
            lambda (action: any) {
                if action {
                    commands.executeCommand(CMD_SELECT_ENV);
                }
            },
        );
        return False;
    }
    folder = workspace.getWorkspaceFolder(doc.uri);
    return await debug.startDebugging(folder, build_debug_config(doc.uri.fsPath, runtime));
}

impl JacDebugProvider.resolveDebugConfiguration(folder: any, config: any, token: any) -> any {
    if refuse_neojac(self.env_manager.get_jac_path()) {
        return None;
    }
    if not await ensure_debugpy() {
        return None;
    }
    program: str = config["program"] or "";
    if not program {
        editor: any = window.activeTextEditor;
        if not editor or editor.document.languageId != "jac" {
            window.showErrorMessage("Open a Jac file to debug, or set \"program\" in launch.json.");
            return None;
        }
        program = editor.document.uri.fsPath;
    }
    runtime = await resolve_runtime(
        self.env_manager.get_jac_path(), self.env_manager.get_python_path()
    );
    if not runtime {
        window.showErrorMessage(
            f"Could not find the Python interpreter behind {self.env_manager.get_jac_path()}."
        );
        return None;
    }
    resolved = build_debug_config(program, runtime);
    resolved["name"] = config["name"] or resolved["name"];
    user_args: list[str] = config["args"] or [];
    resolved["args"] = ["run", program] + user_args;
    for key in ["cwd", "console", "justMyCode", "stopOnEntry"] {
        if config[key] != None {
            resolved[key] = config[key];
        }
    }
    if config["env"] {
        extra = {k: v for (k, v) in js_global("Object").entries(config["env"])};
        resolved["env"] = {**(resolved.get("env") or {}), **extra};
    }
    return resolved;
}

impl register_debug_provider(context: any, env_manager: any) {
    provider = JacDebugProvider(env_manager=env_manager);
    resolve = lambda (folder: any, config: any, token: any) -> any {
        return start_task(provider.resolveDebugConfiguration(folder, config, token)).then(
            lambda (r: any) -> any { return JSON.parse(JSON.stringify(r)) if r else r; }
        );
    };
    context.subscriptions.append(
        debug.registerDebugConfigurationProvider(
            "jacdebug", to_js({"resolveDebugConfiguration": resolve})
        ),
    );
}
