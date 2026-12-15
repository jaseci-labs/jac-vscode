impl shell_kind(shell_path: str) -> str {
    name = (shell_path or "").replace("\\", "/").split("/")[-1].lower();
    if name.startswith("pwsh") or name.startswith("powershell") {
        return "pwsh";
    }
    if name.startswith("cmd") {
        return "cmd";
    }
    if not name and is_windows() {
        return "pwsh";
    }
    return "posix";
}

impl quote_arg(arg: str, kind: str) -> str {
    if kind == "pwsh" {
        return "'" + arg.replace("'", "''") + "'";
    }
    if kind == "cmd" {
        return "\"" + arg + "\"";
    }
    return "'" + arg.replace("'", "'\\''") + "'";
}

impl build_command_line(jac_path: str, args: list[str], kind: str) -> str {
    exe = quote_arg(jac_path, kind);
    line = " ".join(
        [exe] + [a if a.startswith("-") or a.isalnum() else quote_arg(a, kind) for a in args]
    );
    return "& " + line if kind == "pwsh" else line;
}

impl serve_args_from_help(help_text: str) -> list[str] {
    return ["serve"] if SERVE_CMD_RE.test(help_text) else ["run", "--serve"];
}

impl serve_args(jac_path: str) -> list[str] {
    cached = serve_cache.get(jac_path);
    if cached {
        return cached;
    }
    r: any = await run_file(jac_path, ["--help"], 15000);
    if not r.ok and not r.stdout {
        return ["run", "--serve"];
    }
    found = serve_args_from_help(r.stdout + "\n" + r.stderr);
    serve_cache[jac_path] = found;
    return found;
}

impl get_terminal -> any {
    for t in window.terminals {
        if t.name == TERMINAL_NAME and t["exitStatus"] == None {
            return t;
        }
    }
    return window.createTerminal(TERMINAL_NAME);
}

impl active_jac_file -> any {
    editor: any = window.activeTextEditor;
    if not editor or editor.document.languageId != "jac" {
        window.showErrorMessage("Open a Jac file first.");
        return None;
    }
    doc = editor.document;
    if doc.isUntitled {
        window.showErrorMessage("Save this file before running it.");
        return None;
    }
    if doc.isDirty and not await doc.save() {
        return None;
    }
    return doc;
}

impl send_line(line: str) -> str {
    terminal = get_terminal();
    terminal.show();
    terminal.sendText(line);
    return line;
}

impl run_in_terminal(jac_path: str, sub_args: list[str]) -> str {
    doc: any = await active_jac_file();
    if not doc {
        return "";
    }
    return send_line(
        build_command_line(jac_path, sub_args + [doc.uri.fsPath], shell_kind(vsenv.shell))
    );
}

impl app_names(archwire_text: str) -> list[str] {
    names: list[str] = [];
    for line in archwire_text.split("\n") {
        m: any = APP_RE.exec(line.split("#")[0]);
        if m and m[1] not in names {
            names.append(m[1]);
        }
    }
    return names;
}

impl find_project(start_dir: str) -> str {
    d = start_dir;
    while True {
        if existsSync(join(d, "archwire.jac")) {
            return d;
        }
        parent = dirname(d);
        if parent == d {
            return "";
        }
        d = parent;
    }
}

impl build_project_command(jac_path: str, args: list[str], project: str, kind: str) -> str {
    run = build_command_line(jac_path, args, kind);
    if kind == "pwsh" {
        return f"Set-Location {quote_arg(project, kind)}; {run}";
    }
    if kind == "cmd" {
        return f"cd /d {quote_arg(project, kind)} && {run}";
    }
    return f"cd {quote_arg(project, kind)} && {run}";
}

impl pick_app(project: str) -> str {
    names = app_names(readFileSync(join(project, "archwire.jac"), "utf-8"));
    if not names {
        window.showErrorMessage(f"{join(project, 'archwire.jac')} declares no app to run.");
        return "";
    }
    if len(names) == 1 {
        return names[0];
    }
    last = last_app.get(project);
    if last in names {
        names = [last] + [n for n in names if n != last];
    }
    chosen: any = await window.showQuickPick(names, {"placeHolder": "Which app of this project?"});
    if not chosen {
        return "";
    }
    last_app[project] = chosen;
    return chosen;
}

impl run_neojac(jac_path: str, sub: str) -> str {
    doc: any = await active_jac_file();
    if not doc {
        return "";
    }
    kind = shell_kind(vsenv.shell);
    project = find_project(dirname(doc.uri.fsPath));
    if not project {
        if sub == "run" {
            return send_line(build_command_line(jac_path, ["run", doc.uri.fsPath], kind));
        }
        window.showInformationMessage(
            "neojac dev works on a project's app, and this file has no archwire.jac above it."
        );
        return "";
    }
    app = await pick_app(project);
    if not app {
        return "";
    }
    return send_line(build_project_command(jac_path, [sub, app], project, kind));
}
