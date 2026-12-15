"""A stand-in for the vscode module, so unit tests run without VS Code."""

import from js { js_global }
def jsobj(d: dict[str, any]) -> any;

def noop(*args: any) -> any;

async def nothing(*args: any) -> any;

def make_quick_pick -> any;

def hide_soon(cb: any) -> any;

def make_config -> any;

obj WorkspaceEdit {
    def `set(*args: any);
}

glob window: any = jsobj({
    "terminals": [],
    "createOutputChannel": lambda -> any {
        return {"appendLine": noop, "clear": noop, "show": noop, "dispose": noop};
    },
    "createStatusBarItem": lambda -> any { return {"show": noop, "hide": noop, "dispose": noop}; },
    "showErrorMessage": nothing,
    "showWarningMessage": nothing,
    "showInformationMessage": nothing,
    "createQuickPick": make_quick_pick,
});

glob workspace: any = jsobj({
         "workspaceFolders": None,
         "getConfiguration": make_config,
         "onDidChangeConfiguration": noop,
     }),
     commands: any = jsobj({"registerCommand": noop, "executeCommand": nothing}),
     debug: any = jsobj({
         "registerDebugConfigurationProvider": noop,
         "startDebugging": lambda -> any { return Promise.resolve(True); },
         "onDidStartDebugSession": noop,
         "onDidChangeActiveStackItem": noop,
         "onDidTerminateDebugSession": noop,
     }),
     extensions: any = jsobj({"getExtension": lambda (id: any) -> any { return None; }}),
     languages: any = jsobj({"getDiagnostics": lambda (uri: any) -> any { return []; }}),
     env: any = jsobj({
         "shell": "/bin/bash",
         "openExternal": lambda -> any { return Promise.resolve(True); },
     }),
     Uri: any = jsobj({
         "file": lambda (p: str) -> any {
             return {"fsPath": p, "toString": lambda -> str { return "file://" + p; }};
         },
         "parse": lambda (s: str) -> any { return {"toString": lambda -> str { return s; }}; },
         "joinPath": lambda (u: any, *parts: any) -> any {
             return {"fsPath": "/".join([u.fsPath, *parts])};
         },
     }),
     ConfigurationTarget: any = jsobj({"Global": 1, "Workspace": 2, "WorkspaceFolder": 3}),
     DiagnosticSeverity: any = jsobj({"Error": 0, "Warning": 1, "Information": 2, "Hint": 3}),
     ProgressLocation: any = jsobj({"SourceControl": 1, "Window": 10, "Notification": 15}),
     ViewColumn: any = jsobj({"One": 1, "Two": 2}),
     StatusBarAlignment: any = jsobj({"Left": 1, "Right": 2}),
     QuickPickItemKind: any = jsobj({"Separator": -1, "Default": 0});
