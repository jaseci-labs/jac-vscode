import from "vscode" { window, workspace, debug, commands, extensions }
import from "path" { delimiter }
import from .proc { run_file }
import from .constants { CMD_SELECT_ENV }
import from .env_version { is_neojac }

obj:pub DebugRuntime {
    has python: str,
        env: any = None;
}

# The single jac binary is a Python that ignores PYTHONPATH, so debugpy can't load into it.
# Instead we ask it for its embedded interpreter and module path and launch that directly.
glob PROBE_SCRIPT: str = (
    "import sys, os, json\n"
    + "p = sys.prefix\n"
    + "v = 'python%d.%d' % sys.version_info[:2]\n"
    + "c = [os.path.join(p, 'python.exe'), os.path.join(p, 'bin', v), os.path.join(p, 'bin', 'python3')]\n"
    + "print(json.dumps({'python': next((x for x in c if os.path.isfile(x)), None), 'path': [x for x in sys.path if x]}))\n"
);

glob probe_cache: dict[str, any] = {},
     DEBUGPY_EXT: str = "ms-python.debugpy";

# Only debugging needs the Python Debugger extension, so we ask for it here instead of requiring it up front.
async def:pub ensure_debugpy -> bool {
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

def:pub parse_probe(output: str) -> any {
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

async def:pub embedded_runtime(jac_path: str) -> any {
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

async def:pub resolve_runtime(jac_path: str, python_path: any) -> any {
    if is_neojac(jac_path) {
        return None;
    }
    if python_path {
        return DebugRuntime(python=python_path);
    }
    return await embedded_runtime(jac_path);
}

def:pub build_debug_config(file: str, runtime: DebugRuntime) -> dict[str, any] {
    config: dict[str, any] = {
        "type": "debugpy",
        "request": "launch",
        "name": "Jac: Debug Current File",
        "python": runtime.python,
        "module": "jaclang",
        "args": ["run", file],
        "console": "integratedTerminal",
        "justMyCode": True
    };
    if runtime.env {
        config["env"] = runtime.env;
    }
    return config;
}

# neojac builds native programs, which the Python Debugger can't step through.
def:pub refuse_neojac(jac_path: str) -> bool {
    if not is_neojac(jac_path) {
        return False;
    }
    window.showWarningMessage(
        "Debugging works with jac only: neojac compiles to native code, which the Python Debugger can't step through.",
        "Select Environment"
    ).then(lambda (action: any) -> None {
        if action {
            commands.executeCommand(CMD_SELECT_ENV);
        }
    });
    return True;
}

async def:pub debug_file(env_manager: any, doc: any) -> bool {
    if refuse_neojac(env_manager.get_jac_path()) {
        return False;
    }
    if not await ensure_debugpy() {
        return False;
    }
    runtime = await resolve_runtime(env_manager.get_jac_path(), env_manager.get_python_path());
    if not runtime {
        window.showErrorMessage(
            f"Could not find the Python interpreter behind {env_manager.get_jac_path()}. Select another Jac environment.",
            "Select Environment"
        ).then(lambda (action: any) -> None {
            if action {
                commands.executeCommand(CMD_SELECT_ENV);
            }
        });
        return False;
    }
    folder = workspace.getWorkspaceFolder(doc.uri);
    return await debug.startDebugging(folder, build_debug_config(doc.uri.fsPath, runtime));
}

# Lets launch.json say {"type": "jacdebug", "program": "${file}"}; F5 on a .jac file with no launch.json also lands here.
obj:pub JacDebugProvider {
    has env_manager: any;

    async def resolveDebugConfiguration(folder: any, config: any, token: any) -> any {
        if refuse_neojac(self.env_manager.get_jac_path()) {
            return None;
        }
        if not await ensure_debugpy() {
            return None;
        }
        program: str = config.program or "";
        if not program {
            editor: any = window.activeTextEditor;
            if not editor or editor.document.languageId != "jac" {
                window.showErrorMessage("Open a Jac file to debug, or set \"program\" in launch.json.");
                return None;
            }
            program = editor.document.uri.fsPath;
        }
        runtime = await resolve_runtime(self.env_manager.get_jac_path(), self.env_manager.get_python_path());
        if not runtime {
            window.showErrorMessage(f"Could not find the Python interpreter behind {self.env_manager.get_jac_path()}.");
            return None;
        }
        resolved = build_debug_config(program, runtime);
        resolved["name"] = config.name or resolved["name"];
        resolved["args"] = ["run", program] + (config.args or []);
        for key in ["cwd", "console", "justMyCode", "stopOnEntry"] {
            if config[key] != None {
                resolved[key] = config[key];
            }
        }
        if config.env {
            resolved["env"] = {**(resolved.get("env") or {}), **config.env};
        }
        return resolved;
    }
}

def:pub register_debug_provider(context: any, env_manager: any) {
    context.subscriptions.append(debug.registerDebugConfigurationProvider("jacdebug", JacDebugProvider(env_manager=env_manager)));
}
