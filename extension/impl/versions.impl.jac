impl strip_ansi(text: str) -> str {
    t: any = text or "";
    return t.replace(ANSI_RE, "");
}

impl parse_version_output(output: str) -> any {
    text = strip_ansi(output);
    m: any = BANNER_RE.exec(text) or LINE_RE.exec(text);
    return m[1] if m else None;
}

impl pre_rank(tag: str) -> int {
    t = tag.lower();
    if t == "dev" {
        return 0;
    }
    if t in ["a", "alpha"] {
        return 1;
    }
    if t in ["b", "beta"] {
        return 2;
    }
    return 3;
}

impl version_key(version: str) -> list[int] {
    raw: any = version.strip();
    v: str = raw.replace(LEADING_V_RE, "").split("+")[0];
    m: any = PRE_RE.exec(v);
    if not m {
        return [];
    }
    release: str = m[1];
    key = [int(p) for p in release.split(".")];
    while len(key) < 4 {
        key.append(0);
    }
    if m[2] {
        key.append(pre_rank(m[2]));
        key.append(int(m[3]) if m[3] else 0);
    } else {
        key.append(4);
        key.append(0);
    }
    return key;
}

impl is_valid_version(version: any) -> bool {
    return bool(version) and len(version_key(version)) > 0;
}

impl compare_versions(a: str, b: str) -> int {
    ka = version_key(a);
    kb = version_key(b);
    i = 0;
    while i < max(len(ka), len(kb)) {
        x = ka[i] if i < len(ka) else 0;
        y = kb[i] if i < len(kb) else 0;
        if x != y {
            return x - y;
        }
        i += 1;
    }
    return 0;
}
