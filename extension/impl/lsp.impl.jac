impl LspManager.is_running -> bool {
    return bool(self.client) and self.client.isRunning();
}

impl LspManager.channel -> any {
    if not self.output {
        self.output = window.createOutputChannel(LSP_NAME);
    }
    return self.output;
}

impl LspManager.make_client -> any {
    jac_path = self.env_manager.get_jac_path();
    server = {
        "run": {"command": jac_path, "args": ["lsp"]},
        "debug": {"command": jac_path, "args": ["lsp"]},
    };
    client_options = {
        "documentSelector": [
            {"scheme": "file", "language": "jac"},
            {"scheme": "untitled", "language": "jac"},
        ],
        "outputChannel": self.channel(),
    };
    return new(LanguageClient, LSP_ID, LSP_NAME, server, client_options);
}

impl LspManager.start -> bool {
    if self.is_running() {
        return True;
    }
    if self.starting {
        return await self.starting;
    }
    self.starting = self.do_start();
    try {
        return await self.starting;
    } finally {
        self.starting = None;
    }
}

impl LspManager.do_start -> bool {
    await self.stop();
    self.client = self.make_client();
    try {
        await self.client.start();
        return True;
    } except Exception as e {
        failed = self.client;
        self.client = None;
        try {
            await failed.dispose();
        } except Exception {}
        self.report_failure(e);
        return False;
    }
}

impl LspManager.report_failure(err: any) {
    jac_path = self.env_manager.get_jac_path();
    self.channel().appendLine(f"Could not start '{jac_path} lsp': {err}");
    window.showErrorMessage(
        f"Jac Language Server failed to start with '{jac_path}'.",
        "Select Environment",
        "Show Output",
    ).then(
        lambda (action: any) {
            if action == "Select Environment" {
                commands.executeCommand(CMD_SELECT_ENV);
            } elif action == "Show Output" {
                self.channel().show(True);
            }
        },
    );
}

impl LspManager.stop {
    client = self.client;
    self.client = None;
    if not client {
        return;
    }
    try {
        if client.isRunning() {
            await client.stop(3000);
        }
    } except Exception as e {
        self.channel().appendLine(f"Error stopping language server: {e}");
    }
    try {
        await client.dispose();
    } except Exception {}
}

impl LspManager.restart -> bool {
    await self.stop();
    return await self.start();
}

impl LspManager.dispose {
    await self.stop();
    if self.output {
        self.output.dispose();
        self.output = None;
    }
}
