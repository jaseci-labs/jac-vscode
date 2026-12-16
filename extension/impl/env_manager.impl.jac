impl env_name(env_path: str) -> str {
    repo = dev_build_root(env_path);
    if repo {
        return basename(repo);
    }
    m: any = CONDA_NAME_RE.exec(env_path);
    if m {
        return m[1];
    }
    m = VENV_NAME_RE.exec(env_path);
    if m {
        return m[1];
    }
    parent = basename(dirname(env_path));
    if parent in ["bin", "Scripts"] {
        return basename(dirname(dirname(env_path)));
    }
    return parent;
}

impl format_path(env_path: str) -> str {
    shown = tildify(env_path);
    parts = shown.split(sep);
    if len(parts) > 6 {
        return sep.join(parts[:2]) + sep + "..." + sep + sep.join(parts[-3:]);
    }
    return shown;
}

impl is_global_install(jac_path: str) -> bool {
    if not is_absolute_path(jac_path) {
        return True;
    }
    if dev_build_root(jac_path) {
        return False;
    }
    env_root = dirname(dirname(jac_path));
    return not existsSync(join(env_root, "pyvenv.cfg"))
        and not existsSync(join(env_root, "conda-meta"));
}

impl product_name(env_path: str) -> str {
    return "neojac" if is_neojac(env_path) else "Jac";
}

impl sort_by_version(choices: list[EnvChoice]) -> list[EnvChoice] {
    jac_first = rank_versions([c for c in choices if not is_neojac(c.env.path)]);
    neojac = rank_versions([c for c in choices if is_neojac(c.env.path)]);
    known = [c for c in jac_first + neojac if c.version];
    return known + [c for c in choices if not c.version];
}

impl rank_versions(choices: list[EnvChoice]) -> list[EnvChoice] {
    known: list[EnvChoice] = [];
    for c in choices {
        if not c.version {
            continue;
        }
        i = len(known);
        while i > 0 and compare_versions(known[i - 1].version, c.version) < 0 {
            i -= 1;
        }
        known.insert(i, c);
    }
    return known;
}

impl workspace_roots -> list[str] {
    folders: any = workspace.workspaceFolders or [];
    return [f.uri.fsPath for f in folders];
}

impl separator(label: str) -> dict[str, any] {
    return {"label": label, "kind": QuickPickItemKind.Separator};
}

impl env_item(choice: EnvChoice, active: bool) -> dict[str, any] {
    kind = choice.env.kind;
    product = product_name(choice.env.path);
    version_str = f"{product} {choice.version}"
        if choice.version
        else f"{product} (version unknown)";
    name = env_name(choice.env.path);
    name_part = "" if kind == "global" or not name else f" ({name})";
    return {
        "label": ("$(check) " if active else "") + version_str + name_part,
        "description": format_path(choice.env.path) + "  ·  " + kind[0].upper() + kind[1:],
        "env_path": choice.env.path,
    };
}

impl EnvManager.postinit {
    self.status_bar = window.createStatusBarItem(StatusBarAlignment.Left, 100);
    self.status_bar.command = CMD_SELECT_ENV;
    self.context.subscriptions.append(self.status_bar);
}

impl EnvManager.initialize {
    self.jac_path = self.context.workspaceState.get(ENV_STATE_KEY);
    self.update_status_bar();
    if self.jac_path {
        self.jac_version = await get_jac_version(self.jac_path);
    }
    await self.clear_if_invalid();
    if not self.jac_path {
        await self.auto_select();
    }
    self.update_status_bar();
    start_task(self.find_choices());
}

impl EnvManager.used_before -> list[str] {
    store: any = self.context.globalState;
    return (store.get(ENV_HISTORY_KEY) or []) if store else [];
}

impl EnvManager.remember_env(env_path: str) {
    store: any = self.context.globalState;
    if not store or not is_absolute_path(env_path) {
        return;
    }
    history = [env_path] + [p for p in self.used_before() if p != env_path];
    await store.update(ENV_HISTORY_KEY, history[:ENV_HISTORY_MAX]);
}

impl EnvManager.find_choices -> list[EnvChoice] {
    envs = await discover_environments(workspace_roots(), self.used_before());
    return sort_by_version(await self.with_versions(envs));
}

impl EnvManager.get_jac_path -> str {
    return self.jac_path or jac_exe_name();
}

impl EnvManager.get_version -> any {
    return self.jac_version;
}

impl EnvManager.get_python_path -> any {
    if self.jac_path and is_absolute_path(self.jac_path) {
        sibling = join(dirname(self.jac_path), python_exe_name());
        if existsSync(sibling) {
            return sibling;
        }
    }
    return None;
}

impl EnvManager.clear_if_invalid {
    if self.jac_path and not await validate_jac_executable(self.jac_path) {
        self.jac_path = None;
        self.jac_version = None;
        await self.context.workspaceState.update(ENV_STATE_KEY, None);
        self.update_status_bar();
    }
}

impl EnvManager.with_versions(envs: list[JacEnv]) -> list[EnvChoice] {
    versions: any = await Promise.all([get_jac_version(e.path) for e in envs]);
    return [EnvChoice(env=envs[i], version=versions[i]) for i in range(len(envs))];
}

impl EnvManager.auto_select {
    choices = await self.find_choices();
    if not choices {
        self.offer_install();
        return;
    }
    best = choices[0];
    self.jac_path = best.env.path;
    self.jac_version = best.version;
    await self.context.workspaceState.update(ENV_STATE_KEY, best.env.path);
    await self.remember_env(best.env.path);
}

impl EnvManager.offer_install {
    window.showInformationMessage(
        "No Jac environment found. Install neojac or Jac to enable IntelliSense.",
        "Install neojac",
        "Install Jac",
        "Select Manually",
    ).then(
        lambda (action: any) {
            if action == "Install neojac" {
                commands.executeCommand(CMD_INSTALL_NEOJAC);
            } elif action == "Install Jac" {
                vsenv.openExternal(Uri.parse(INSTALL_URL));
            } elif action == "Select Manually" {
                start_task(self.prompt_environment_selection());
            }
        },
    );
}

impl EnvManager.select_environment(env_path: str) {
    changed = env_path != self.jac_path;
    self.jac_path = env_path;
    self.jac_version = await get_jac_version(env_path);
    await self.context.workspaceState.update(ENV_STATE_KEY, env_path);
    await self.remember_env(env_path);
    self.update_status_bar();
    if self.on_change {
        await self.on_change(changed);
    }
}

impl EnvManager.refresh_version {
    if self.jac_path {
        self.jac_version = await get_jac_version(self.jac_path);
    }
    self.update_status_bar();
}

impl EnvManager.active_path_in(choices: list[EnvChoice]) -> any {
    if not self.jac_path {
        return None;
    }
    target = await real_path(self.jac_path);
    for c in choices {
        if c.env.path == self.jac_path or await real_path(c.env.path) == target {
            return c.env.path;
        }
    }
    return self.jac_path;
}

impl EnvManager.build_items(
    choices: list[EnvChoice], active_path: any = None
) -> list[dict[str, any]] {
    items: list[dict[str, any]] = [];
    current = active_path or self.jac_path;
    active: EnvChoice | None = None;
    for c in choices {
        if c.env.path == current {
            active = c;
        }
    }
    if self.jac_path and not active {
        active = EnvChoice(env=JacEnv(path=self.jac_path, kind="manual"), version=self.jac_version);
    }
    if active {
        items.append(separator("Currently Active"));
        items.append(env_item(active, True));
    }
    prefer_neojac = is_neojac(active.env.path) if active else False;
    ranked = [c for c in choices if c.version and is_neojac(c.env.path) == prefer_neojac];
    recommended = ranked[0] if ranked else None;
    if recommended
        and active
        and active.version
        and compare_versions(recommended.version, active.version) <= 0
    {
        recommended = None;
    }
    if recommended and active and recommended.env.path == active.env.path {
        recommended = None;
    }
    if recommended {
        items.append(separator("Recommended"));
        items.append(env_item(recommended, False));
    }
    others = [
        c
        for c in choices
        if c.env.path != current and not (recommended and c.env.path == recommended.env.path)
    ];
    for (title, group) in [
        ("Other Environments", [c for c in others if not is_neojac(c.env.path)]),
        ("neojac", [c for c in others if is_neojac(c.env.path)]),
    ] {
        if group {
            items.append(separator(title));
            for c in group {
                items.append(env_item(c, False));
            }
        }
    }
    items.append(separator("Add"));
    items.append({
        "label": "$(add) Enter interpreter path...",
        "description": "Manually specify the path to a Jac executable",
        "env_path": "manual",
    });
    items.append({
        "label": "$(folder-opened) Browse...",
        "description": "Browse for Jac executable using file picker",
        "env_path": "browse",
    });
    return items;
}

impl EnvManager.picker_title(version: str) -> str {
    product = "neojac " if is_neojac(self.jac_path) else "";
    return f"Jac Environment · currently: {product}{version} ({env_name(self.jac_path)})";
}

impl EnvManager.pick(qp: any) -> any {
    return new(
        Promise,
        lambda (resolve: any) {
            qp.onDidAccept(
                lambda {
                    resolve(qp.selectedItems[0]);
                    qp.hide();
                },
            );
            qp.onDidHide(lambda { resolve(None); });
        },
    );
}

impl EnvManager.prompt_environment_selection {
    try {
        await self.clear_if_invalid();
        qp: any = window.createQuickPick();
        if self.jac_path {
            qp.title = self.picker_title(self.jac_version or "unknown version");
        } else {
            qp.title = "Select Jac Environment";
        }
        qp.placeholder = "Searching for Jac environments...";
        qp.matchOnDescription = True;
        qp.ignoreFocusOut = True;
        qp.busy = True;
        qp.show();

        choices = await self.find_choices();
        active_path = await self.active_path_in(choices);
        for c in choices {
            if c.env.path == active_path and c.version and c.version != self.jac_version {
                self.jac_version = c.version;
                self.update_status_bar();
                qp.title = self.picker_title(c.version);
            }
        }
        qp.busy = False;
        if choices {
            qp.placeholder = f"{len(choices)} environment{'s' if len(choices) > 1 else ''} found";
        } else {
            qp.placeholder = "No Jac environments detected";
        }
        qp.items = [to_js(i) for i in self.build_items(choices, active_path)];
        choice: any = await self.pick(qp);
        qp.dispose();

        target = choice["env_path"] if choice else None;
        if target == "manual" {
            await self.handle_manual_entry();
        } elif target == "browse" {
            await self.handle_browse();
        } elif target {
            await self.select_environment(target);
        }
        if not self.jac_path and choices {
            await self.select_environment(choices[0].env.path);
            return;
        }
        self.update_status_bar();
    } except Exception as e {
        self.update_status_bar();
        window.showErrorMessage(f"Error finding Jac environments: {e}");
    }
}

impl EnvManager.handle_manual_entry {
    entered: any = await window.showInputBox({
        "prompt": "Enter the path to the Jac executable",
        "placeHolder": "C:\\path\\to\\jac.exe" if is_windows() else "/path/to/jac",
        "ignoreFocusOut": True,
        "validateInput": lambda (value: any) -> any {
            text: str = value or "";
            if not text.strip() {
                return "Path cannot be empty";
            }
            if not is_absolute_path(expand_home(text)) {
                return "Please enter an absolute path";
            }
            return None;
        },
    });
    if not entered {
        return;
    }
    path = expand_home(entered);
    if await validate_jac_executable(path) {
        await self.select_environment(path);
        window.showInformationMessage(f"Jac environment set to: {format_path(path)}");
        return;
    }
    action: any = await window.showErrorMessage(f"Not a Jac executable: {path}", "Retry", "Browse");
    if action == "Retry" {
        await self.handle_manual_entry();
    } elif action == "Browse" {
        await self.handle_browse();
    }
}

impl EnvManager.handle_browse {
    filters = {"Executable Files": ["exe"], "All Files": ["*"]}
        if is_windows()
        else {"All Files": ["*"]};
    picked: any = await window.showOpenDialog({
        "canSelectFiles": True,
        "canSelectFolders": False,
        "canSelectMany": False,
        "openLabel": "Select Jac Executable",
        "filters": filters,
        "defaultUri": Uri.file(home_dir() or "/"),
        "title": "Select Jac Executable",
    });
    if not picked or len(picked) == 0 {
        return;
    }
    path: str = picked[0].fsPath;
    if await validate_jac_executable(path) {
        await self.select_environment(path);
        window.showInformationMessage(f"Jac environment set to: {format_path(path)}");
        return;
    }
    action: any = await window.showErrorMessage(
        "Not a valid Jac executable.", "Try Again", "Enter Path Manually"
    );
    if action == "Try Again" {
        await self.handle_browse();
    } elif action == "Enter Path Manually" {
        await self.handle_manual_entry();
    }
}

impl EnvManager.update_status_bar {
    if self.jac_path {
        version_part = f" ({self.jac_version})" if self.jac_version else "";
        if is_global_install(self.jac_path) {
            where = " · Global";
        } elif dev_build_root(self.jac_path) {
            where = f" · Dev ({env_name(self.jac_path)})";
        } else {
            where = f" · {env_name(self.jac_path)}";
        }
        self.status_bar.text = f"$(check) {product_name(self.jac_path)}{version_part}{where}";
        self.status_bar.tooltip = f"Current: {self.jac_path}\nClick to change";
    } else {
        self.status_bar.text = "$(warning) Jac: No Env";
        self.status_bar.tooltip = "No Jac environment selected - Click to select";
    }
    self.status_bar.show();
}

impl EnvManager.hide_status_bar {
    self.status_bar.hide();
}
