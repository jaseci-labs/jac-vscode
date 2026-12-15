impl TokenInspector.channel -> any {
    if not self.output {
        self.output = window.createOutputChannel("Jac Token Scopes");
        self.context.subscriptions.append(self.output);
    }
    return self.output;
}

impl TokenInspector.run {
    editor: any = window.activeTextEditor;
    if not editor {
        window.showErrorMessage("No active editor. Open a Jac or jac.toml file first.");
        return;
    }
    lang_id: str = editor.document.languageId;
    if lang_id not in INSPECTABLE {
        window.showErrorMessage(
            f"This command only works with Jac (.jac) or Jac TOML (jac.toml) files. Current "
            f"language: {lang_id}.",
        );
        return;
    }
    (grammar_file, scope_name) = INSPECTABLE[lang_id];
    out = self.channel();
    out.clear();
    out.show(True);
    out.appendLine(f"Token Scopes for: {editor.document.fileName}");
    out.appendLine(f"Language:         {lang_id}  (scope {scope_name})");
    out.appendLine("=" * 80);
    out.appendLine("");
    root_uri = self.context.extensionUri;
    try {
        text: str = editor.document.getText();
        tokens = await tokenize_content(
            text,
            Uri.joinPath(root_uri, "syntaxes", grammar_file).fsPath,
            Uri.joinPath(root_uri, "vendor", "onig.wasm").fsPath,
            scope_name,
        );
        for t in tokens {
            out.appendLine(f"{t.text}: {t.location()}");
            out.appendLine("  scopes: " + ", ".join(t.scopes));
        }
        out.appendLine("\n--- Source Code ---");
        out.appendLine(text);
    } except Exception as e {
        out.appendLine(f"Error: {e}");
    }
}
