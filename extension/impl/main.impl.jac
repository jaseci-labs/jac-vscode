impl JacExtension.postinit {
    self.env_manager = EnvManager(
        context=self.context,
        on_change=lambda (changed: bool) -> any { return self.on_env_change(changed); },
    );
    self.lsp = LspManager(env_manager=self.env_manager);
    self.editor_agent = EditorAgent(context=self.context);
}

impl JacExtension.activate -> any {
    subs = self.context.subscriptions;
    Commands(context=self.context, env_manager=self.env_manager, lsp=self.lsp).register();
    self.visual_debugger = VisualDebugger(context=self.context);
    self.visual_debugger.register();
    register_debug_provider(self.context, self.env_manager);
    self.architecture = ArchitectureView(context=self.context, env_manager=self.env_manager);
    self.architecture.register();
    self.app = AppView(context=self.context, architecture=self.architecture);
    self.app.register();
    subs.append(
        commands.registerCommand(
            CMD_INSTALL_NEOJAC, lambda -> any { return start_task(self.install_neojac()); }
        ),
    );
    subs.append(
        workspace.onDidChangeWorkspaceFolders(lambda (e: any) { start_task(self.sync_agent()); })
    );
    subs.append(
        workspace.onDidChangeConfiguration(
            lambda (e: any) { start_task(self.on_config_change(e)); }
        ),
    );
    subs.append(to_js({"dispose": lambda -> any { return self.lsp.dispose(); }}));
    self.ready = start_task(self.start_language_features())
        if not self.highlight_only()
        else Promise.resolve(False);
    return to_js({
        "getEnvManager": lambda -> any { return self.env_manager; },
        "getLspManager": lambda -> any { return self.lsp; },
        "getVisualDebugger": lambda -> any { return self.visual_debugger; },
        "getArchitectureView": lambda -> any { return self.architecture; },
        "getAppView": lambda -> any { return self.app; },
        "ready": self.ready,
    });
}

impl JacExtension.highlight_only -> bool {
    return bool(get_setting("syntaxHighlightingOnly", False));
}

impl JacExtension.start_language_features -> bool {
    try {
        await self.env_manager.initialize();
        if not await validate_jac_executable(self.env_manager.get_jac_path()) {
            return False;
        }
        start_task(self.sync_agent());
        return await self.lsp.start();
    } except Exception as e {
        self.lsp.channel().appendLine(f"Jac extension failed to start: {e}");
        return False;
    }
}

impl JacExtension.on_env_change(changed: bool) {
    if self.highlight_only() {
        return;
    }
    if changed {
        start_task(self.sync_agent());
    }
    if changed or not self.lsp.is_running() {
        await self.lsp.restart();
    }
}

impl JacExtension.on_config_change(e: any) {
    if not e.affectsConfiguration(HIGHLIGHT_ONLY_KEY) {
        return;
    }
    if self.highlight_only() {
        await self.lsp.stop();
        self.env_manager.hide_status_bar();
    } else {
        self.ready = start_task(self.start_language_features());
        await self.ready;
    }
}

impl JacExtension.install_neojac {
    path = await install_neojac();
    if not path {
        return;
    }
    await self.env_manager.select_environment(path);
    await self.architecture.refresh();
    await self.app.refresh();
}

impl JacExtension.sync_agent {
    path = self.env_manager.get_jac_path();
    try {
        await self.editor_agent.sync(path if path and is_neojac(path) else "");
    } except Exception as e {
        self.lsp.channel().appendLine(f"Could not give the editor's agent neojac: {e}");
    }
}

impl activate(context: any) -> any {
    extension = JacExtension(context=context);
    return extension.activate();
}

impl deactivate {
    if extension {
        try {
            extension.editor_agent.clear_cursor();
        } except Exception as e {
            extension.lsp.channel().appendLine(f"Could not take neojac back from the editor's agent: {e}");
        }
        await extension.lsp.stop();
        extension = None;
    }
}
