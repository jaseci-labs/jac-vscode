impl get_setting(key: str, fallback: any = None) -> any {
    return workspace.getConfiguration(CONFIG_SECTION).get(key, fallback);
}

impl update_setting(key: str, value: any, target: any) -> any {
    return workspace.getConfiguration(CONFIG_SECTION).update(key, value, target);
}

impl setting_target(key: str) -> any {
    info: any = workspace.getConfiguration(CONFIG_SECTION).inspect(key);
    if info and info["workspaceFolderValue"] != None {
        return ConfigurationTarget.WorkspaceFolder;
    }
    if info and info["workspaceValue"] != None {
        return ConfigurationTarget.Workspace;
    }
    return ConfigurationTarget.Global;
}

impl start_task(c: any) -> any {
    return js_global("Promise").resolve(c);
}

impl to_js(d: dict[str, any]) -> any {
    return js_global("Object").assign(js_global("Object")(), d);
}
