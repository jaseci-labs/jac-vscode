import from "vscode" { workspace }
import from .constants { CONFIG_SECTION }
import from .host { get_setting }
import from .env_manager { EnvManager }
import from .env_detect { validate_jac_executable }
import from .lsp { LspManager }
import from .commands { Commands }
import from .debugger { register_debug_provider }
import from .visual_debugger { VisualDebugger }

glob HIGHLIGHT_ONLY_KEY: str = CONFIG_SECTION + ".syntaxHighlightingOnly";

obj:pub JacExtension {
    has context: any,
        env_manager: any = None,
        lsp: any = None,
        visual_debugger: any = None,
        ready: any = None;

    def postinit {
        self.env_manager = EnvManager(
            context=self.context, on_change=lambda (changed: bool) -> any { return self.on_env_change(changed); }
        );
        self.lsp = LspManager(env_manager=self.env_manager);
    }

    def activate -> dict[str, any] {
        subs = self.context.subscriptions;
        Commands(context=self.context, env_manager=self.env_manager, lsp=self.lsp).register();
        self.visual_debugger = VisualDebugger(context=self.context);
        self.visual_debugger.register();
        register_debug_provider(self.context, self.env_manager);
        subs.append(workspace.onDidChangeConfiguration(lambda (e: any) -> None { self.on_config_change(e); }));
        subs.append({"dispose": lambda -> any { return self.lsp.dispose(); }});
        # Environment discovery can take seconds; don't make VS Code wait for it.
        self.ready = self.start_language_features() if not self.highlight_only() else Promise.resolve(False);
        return {
            "getEnvManager": lambda -> any { return self.env_manager; },
            "getLspManager": lambda -> any { return self.lsp; },
            "getVisualDebugger": lambda -> any { return self.visual_debugger; },
            "ready": self.ready
        };
    }

    def highlight_only -> bool {
        return bool(get_setting("syntaxHighlightingOnly", False));
    }

    async def start_language_features -> bool {
        try {
            await self.env_manager.initialize();
            if not await validate_jac_executable(self.env_manager.get_jac_path()) {
                return False;
            }
            return await self.lsp.start();
        } except Exception as e {
            self.lsp.channel().appendLine(f"Jac extension failed to start: {e}");
            return False;
        }
    }

    async def on_env_change(changed: bool) {
        if self.highlight_only() {
            return;
        }
        if changed or not self.lsp.is_running() {
            await self.lsp.restart();
        }
    }

    async def on_config_change(e: any) {
        if not e.affectsConfiguration(HIGHLIGHT_ONLY_KEY) {
            return;
        }
        if self.highlight_only() {
            await self.lsp.stop();
            self.env_manager.hide_status_bar();
        } else {
            self.ready = self.start_language_features();
            await self.ready;
        }
    }
}

glob extension: any = None;

def:pub activate(context: any) -> any {
    extension = JacExtension(context=context);
    return extension.activate();
}

async def:pub deactivate {
    if extension {
        await extension.lsp.stop();
        extension = None;
    }
}
