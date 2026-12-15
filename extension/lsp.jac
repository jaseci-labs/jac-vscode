"""The language client: starting, stopping and restarting `jac lsp` or `neojac lsp`."""

import from "vscode" { window, commands }
import from "vscode-languageclient/node.js" { LanguageClient }

obj LspManager {
    has env_manager: any,
        client: any = None,
        output: any = None,
        starting: any = None;

    def is_running -> bool;
    def channel -> any;

    def make_client -> any;

    async def start -> bool;

    async def do_start -> bool;

    def report_failure(err: any);

    async def stop;

    async def restart -> bool;

    async def dispose;
}
