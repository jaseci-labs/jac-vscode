"""Activation: wires the environment, language server, commands and debugger together."""

import from "vscode" { workspace, commands }

glob HIGHLIGHT_ONLY_KEY: str = CONFIG_SECTION + ".syntaxHighlightingOnly";

obj JacExtension {
    has context: any,
        env_manager: any = None,
        lsp: any = None,
        visual_debugger: any = None,
        architecture: any = None,
        app: any = None,
        cursor_agent: any = None,
        ready: any = None;

    def postinit;

    def activate -> any;

    def highlight_only -> bool;

    async def start_language_features -> bool;

    async def on_env_change(changed: bool);

    async def on_config_change(e: any);

    async def install_neojac;

    async def sync_agent;
}

glob extension: any = None;

def activate(context: any) -> any;

async def deactivate;
