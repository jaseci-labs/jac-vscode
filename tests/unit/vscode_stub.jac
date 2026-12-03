# Minimal stand-in for the `vscode` module so pure logic can be unit tested in plain Node.

def noop(*args: any) -> any {
    return {"dispose": lambda -> None {}};
}

async def nothing(*args: any) -> any {
    return None;
}

def make_quick_pick -> any {
    qp: any = {
        "items": [], "selectedItems": [], "show": lambda -> None {}, "hide": lambda -> None {},
        "dispose": lambda -> None {}, "onDidAccept": noop, "onDidHide": hide_soon
    };
    # The QuickPick closes as soon as it is shown; the last one is kept for assertions.
    window.lastQuickPick = qp;
    return qp;
}

def hide_soon(cb: any) -> any {
    setTimeout(cb, 0);
    return noop();
}

def make_config -> any {
    return {"get": lambda (k: any, d: any) -> any { return d; }, "update": nothing, "inspect": lambda (k: any) -> any { return None; }};
}

obj:pub WorkspaceEdit {
    def set(*args: any) -> None {}
}

glob:pub window: any = {
    "terminals": [],
    "createOutputChannel": lambda -> any {
        return {"appendLine": noop, "clear": noop, "show": noop, "dispose": noop};
    },
    "createStatusBarItem": lambda -> any { return {"show": noop, "hide": noop, "dispose": noop}; },
    "showErrorMessage": nothing, "showWarningMessage": nothing, "showInformationMessage": nothing,
    "createQuickPick": make_quick_pick
};

glob:pub workspace: any = {"workspaceFolders": None, "getConfiguration": make_config, "onDidChangeConfiguration": noop},
         commands: any = {"registerCommand": noop, "executeCommand": nothing},
         debug: any = {
             "registerDebugConfigurationProvider": noop, "startDebugging": lambda -> any { return Promise.resolve(True); },
             "onDidStartDebugSession": noop, "onDidChangeActiveStackItem": noop, "onDidTerminateDebugSession": noop
         },
         extensions: any = {"getExtension": lambda (id: any) -> any { return None; }},
         languages: any = {"getDiagnostics": lambda (uri: any) -> any { return []; }},
         env: any = {"shell": "/bin/bash", "openExternal": lambda -> any { return Promise.resolve(True); }},
         Uri: any = {
             "file": lambda (p: str) -> any { return {"fsPath": p, "toString": lambda -> str { return "file://" + p; }}; },
             "parse": lambda (s: str) -> any { return {"toString": lambda -> str { return s; }}; },
             "joinPath": lambda (u: any, *parts: any) -> any { return {"fsPath": "/".join([u.fsPath, *parts])}; }
         },
         ConfigurationTarget: any = {"Global": 1, "Workspace": 2, "WorkspaceFolder": 3},
         DiagnosticSeverity: any = {"Error": 0, "Warning": 1, "Information": 2, "Hint": 3},
         ProgressLocation: any = {"SourceControl": 1, "Window": 10, "Notification": 15},
         ViewColumn: any = {"One": 1, "Two": 2},
         StatusBarAlignment: any = {"Left": 1, "Right": 2},
         QuickPickItemKind: any = {"Separator": -1, "Default": 0};
