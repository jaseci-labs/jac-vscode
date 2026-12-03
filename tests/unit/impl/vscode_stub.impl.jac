impl noop(*args: any) -> any {
    return {"dispose": lambda {}};
}

impl nothing(*args: any) -> any {
    return None;
}

impl make_quick_pick -> any {
    qp: any = jsobj({
        "items": [],
        "selectedItems": [],
        "show": lambda {},
        "hide": lambda {},
        "dispose": lambda {},
        "onDidAccept": noop,
        "onDidHide": hide_soon,
    });
    window.lastQuickPick = qp;
    return qp;
}

impl hide_soon(cb: any) -> any {
    js_global("setTimeout")(cb, 0);
    return noop();
}

impl make_config -> any {
    return jsobj({
        "get": lambda (k: any, d: any) -> any { return d; },
        "update": nothing,
        "inspect": lambda (k: any) -> any { return None; },
    });
}

impl WorkspaceEdit.`set(*args: any) {}

impl jsobj(d: dict[str, any]) -> any {
    return js_global("Object").assign(js_global("Object")(), d);
}
