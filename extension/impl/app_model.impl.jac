impl apps_of(spaces: any) -> list[dict[str, any]] {
    apps: list[dict[str, any]] = [];
    for box in spaces["boxes"] {
        b: any = box;
        box_id = str(b["id"]);
        if str(b["kind"] or "") == "app" and box_id.startswith(APP_PREFIX) {
            apps.append({
                "name": box_id[len(APP_PREFIX):],
                "spaces": [str(m) for m in b["members"]],
            });
        }
    }
    return apps;
}

impl http_calls(built: any) -> list[dict[str, any]] {
    found: list[dict[str, any]] = [];
    for call in built["calls"] {
        c: any = call;
        if str(c["by"] or "http") != "http" or not c["path"] {
            continue;
        }
        takes: list[dict[str, any]] = [];
        for take in (c["takes"] or []) {
            t: any = take;
            takes.append({
                "name": str(t["name"]),
                "type": str(t["type"] or ""),
                "required": bool(t["required"]),
            });
        }
        found.append({
            "space": str(c["space"]),
            "module": str(c["module"]),
            "name": str(c["name"]),
            "access": str(c["access"] or ""),
            "path": str(c["path"]),
            "stream": bool(c["stream"]),
            "takes": takes,
        });
    }
    return found;
}

impl call_body(call: dict[str, any], values: any) -> dict[str, any] {
    args: dict[str, any] = {};
    for take in call["takes"] {
        name = str(take["name"]);
        raw = str(values[name] or "");
        if raw == "" and not take["required"] {
            continue;
        }
        if take["type"] == "str" {
            args[name] = raw;
            continue;
        }
        try {
            args[name] = JSON.parse(raw);
        } except Exception {
            return {"ok": False, "field": name};
        }
    }
    return {"ok": True, "body": JSON.stringify({"args": args})};
}

impl listen_variable(app: str) -> str {
    name = app.upper().replace("-", "_").replace(".", "_").replace(" ", "_");
    return f"JAC_{name}_LISTEN";
}

impl listening_url(text: str) -> str {
    found: any = LISTENING_RE.exec(text);
    return str(found[1]) if found else "";
}

impl pretty_json(text: str) -> str {
    try {
        return JSON.stringify(JSON.parse(text), None, 2);
    } except Exception {
        return text;
    }
}

impl render_calls(calls: list[dict[str, any]]) -> str {
    html: list[str] = [];
    title = "";
    for (index, call) in enumerate(calls) {
        group = f"{call['space']} / {call['module']}";
        if group != title {
            if title {
                html.append("</div>");
            }
            title = group;
            html.append(f"<h3>{escape_xml(group)}</h3><div class='calls'>");
        }
        badges = "<span class='badge sign'>Sign-in</span>" if call["access"] == SIGN_IN else "";
        if call["stream"] {
            badges += "<span class='badge'>Stream</span>";
        }
        fields: list[str] = [];
        for take in call["takes"] {
            optional = "" if take["required"] else " ?";
            hint = "" if take["type"] == "str" else "JSON, such as 3 or [1, 2]";
            fields.append(
                f"<label><span class='arg'>{escape_xml(take['name'])} <span class='type'>"
                f"{escape_xml(take['type'])}{optional}</span></span><input data-arg='"
                f"{escape_xml(take['name'])}' placeholder='{hint}' /></label>",
            );
        }
        if not fields {
            fields.append("<p class='muted'>Takes no arguments.</p>");
        }
        html.append(
            f"<div class='call' data-index='{index}'><button class='call-head'><span "
            f"class='chev'>›</span><span class='verb'>POST</span><span class='name'>"
            f"{escape_xml(call['name'])}</span>{badges}<span class='path'>"
            f"{escape_xml(call['path'])}</span></button><div class='call-body' hidden>"
                + "".join(fields)
                + "<div class='actions'><button class='send'>Call</button><span class='hint'>Run "
                    "the app to call it.</span></div><div class='result'></div></div></div>",
        );
    }
    if title {
        html.append("</div>");
    }
    return "".join(html);
}
