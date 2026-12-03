import from "vscode" { window, workspace, commands, languages, WorkspaceEdit, DiagnosticSeverity, ProgressLocation, Range }
import from .constants {
    CMD_RUN_FILE, CMD_SERVE_FILE, CMD_DEBUG_FILE, CMD_SELECT_ENV, CMD_TOGGLE_DEV_MODE,
    CMD_RESTART_LSP, CMD_GET_JAC_PATH, CMD_GET_PYTHON_PATH, CMD_VISUALIZE, CMD_INSPECT_SCOPES, CMD_LINTFIX_FORMAT
}
import from .host { get_setting, update_setting, setting_target, call_host }
import from .env_version { is_neojac }
import from .runner { run_in_terminal, serve_args, active_jac_file, run_neojac }
import from .debugger { debug_file, resolve_runtime, refuse_neojac }
import from .token_inspector { TokenInspector }

glob LINTFIX_REQUEST: str = "jac/lintfixFormat",
     METHOD_NOT_FOUND: int = -32601;

obj:pub Commands {
    has context: any,
        env_manager: any,
        lsp: any,
        inspector: any = None;

    def register {
        self.inspector = TokenInspector(context=self.context);
        table = [
            (CMD_SELECT_ENV, lambda -> any { return self.env_manager.prompt_environment_selection(); }),
            (CMD_RUN_FILE, lambda -> any { return self.run(); }),
            (CMD_SERVE_FILE, lambda -> any { return self.serve(); }),
            (CMD_DEBUG_FILE, lambda -> any { return self.debug(); }),
            (CMD_GET_JAC_PATH, lambda -> any { return self.env_manager.get_jac_path(); }),
            (CMD_GET_PYTHON_PATH, lambda -> any { return self.python_path(); }),
            (CMD_TOGGLE_DEV_MODE, lambda -> any { return self.toggle_dev_mode(); }),
            (CMD_RESTART_LSP, lambda -> any { return self.restart_lsp(); }),
            (CMD_INSPECT_SCOPES, lambda -> any { return self.inspector.run(); }),
            (CMD_LINTFIX_FORMAT, lambda -> any { return self.lintfix(); })
        ];
        for (name, handler) in table {
            self.context.subscriptions.append(commands.registerCommand(name, handler));
        }
    }

    async def run -> str {
        jac_path = self.env_manager.get_jac_path();
        if is_neojac(jac_path) {
            return await run_neojac(jac_path, "run");
        }
        return await run_in_terminal(jac_path, ["run"]);
    }

    async def serve -> str {
        jac_path = self.env_manager.get_jac_path();
        if is_neojac(jac_path) {
            return await run_neojac(jac_path, "dev");
        }
        return await run_in_terminal(jac_path, await serve_args(jac_path));
    }

    async def debug -> bool {
        if refuse_neojac(self.env_manager.get_jac_path()) {
            return False;
        }
        doc: any = await active_jac_file();
        if not doc {
            return False;
        }
        await commands.executeCommand(CMD_VISUALIZE);
        return await debug_file(self.env_manager, doc);
    }

    # launch.json uses this; for the single binary it points at the embedded interpreter.
    async def python_path -> any {
        runtime = await resolve_runtime(self.env_manager.get_jac_path(), self.env_manager.get_python_path());
        return runtime.python if runtime else None;
    }

    async def toggle_dev_mode {
        enabled = not get_setting("developerMode", False);
        await update_setting("developerMode", enabled, setting_target("developerMode"));
        window.showInformationMessage(f"Jac developer mode {'enabled' if enabled else 'disabled'}.");
    }

    async def restart_lsp -> bool {
        if get_setting("syntaxHighlightingOnly", False) {
            window.showWarningMessage("The Jac Language Server is off because syntax-highlighting-only mode is enabled.");
            return False;
        }
        await self.env_manager.refresh_version();
        ok = await window.withProgress(
            {"location": ProgressLocation.Notification, "title": "Restarting Jac Language Server..."},
            lambda -> any { return self.lsp.restart(); }
        );
        if ok {
            window.setStatusBarMessage("Jac Language Server restarted", 3000);
        }
        return ok;
    }

    # The server returns the source unchanged when it can't parse it, so a no-op means syntax errors.
    async def lintfix -> bool {
        editor: any = window.activeTextEditor;
        if not editor or editor.document.languageId != "jac" {
            return False;
        }
        client = self.lsp.client;
        if not self.lsp.is_running() {
            window.showErrorMessage("Jac Language Server is not running.");
            return False;
        }
        doc = editor.document;
        if is_neojac(self.env_manager.get_jac_path()) {
            return await self.fix_all_and_format(editor);
        }
        try {
            raw: any = await client.sendRequest(LINTFIX_REQUEST, {"textDocument": {"uri": str(doc.uri)}});
        } except Exception as e {
            err: any = e;
            if err.code == METHOD_NOT_FOUND {
                return await self.fix_all_and_format(editor);
            }
            window.showErrorMessage(f"Lintfix failed: {e}");
            return False;
        }
        converted: list[any] = await client.protocol2CodeConverter.asTextEdits(raw or []);
        edits = [e for e in (converted or []) if doc.getText(e.range) != e.newText];
        if not edits {
            if self.has_errors(doc) {
                window.showWarningMessage("Lintfix made no changes. Fix the syntax errors in this file first.");
            }
            return False;
        }
        ws_edit = new(WorkspaceEdit);
        ws_edit.set(doc.uri, edits);
        return await workspace.applyEdit(ws_edit);
    }

    # For servers without jac/lintfixFormat (neojac): their own fix-all code actions, then formatting.
    async def fix_all_and_format(editor: any) -> bool {
        doc = editor.document;
        changed = False;
        whole = doc.validateRange(new(Range, 0, 0, doc.lineCount, 0));
        actions: any = await commands.executeCommand("vscode.executeCodeActionProvider", doc.uri, whole, "source.fixAll") or [];
        for action in actions {
            if action.edit {
                changed = await workspace.applyEdit(action.edit) or changed;
            }
            if action.command {
                await call_host(commands, "executeCommand", [action.command.command] + list(action.command.arguments or []));
                changed = True;
            }
        }
        options = {"tabSize": editor.options.tabSize, "insertSpaces": editor.options.insertSpaces};
        edits: any = await commands.executeCommand("vscode.executeFormatDocumentProvider", doc.uri, options) or [];
        real = [e for e in edits if doc.getText(e.range) != e.newText];
        if real {
            ws_edit = new(WorkspaceEdit);
            ws_edit.set(doc.uri, real);
            changed = await workspace.applyEdit(ws_edit) or changed;
        }
        if not changed and self.has_errors(doc) {
            window.showWarningMessage("Lintfix made no changes. Fix the syntax errors in this file first.");
        }
        return changed;
    }

    def has_errors(doc: any) -> bool {
        return any([d.severity == DiagnosticSeverity.Error for d in languages.getDiagnostics(doc.uri)]);
    }
}
