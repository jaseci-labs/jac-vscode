"""The extension's commands: run, serve, debug, restart the server, developer mode and
Lintfix."""

import from "vscode" {
    window,
    workspace,
    commands,
    languages,
    WorkspaceEdit,
    DiagnosticSeverity,
    ProgressLocation,
    Range,
}

glob LINTFIX_REQUEST: str = "jac/lintfixFormat",
     METHOD_NOT_FOUND: int = -32601;

obj Commands {
    has context: any,
        env_manager: any,
        lsp: any,
        inspector: any = None;

    def register;

    async def run -> str;

    async def serve -> str;

    async def debug -> bool;
    async def python_path -> any;

    async def toggle_dev_mode;

    async def restart_lsp -> bool;
    async def lintfix -> bool;
    async def fix_all_and_format(editor: any) -> bool;

    def has_errors(doc: any) -> bool;
}
