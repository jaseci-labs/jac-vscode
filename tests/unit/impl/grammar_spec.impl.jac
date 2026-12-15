impl register(suite: Suite) {
    cases: list[any] = JSON.parse(readFileSync(CASES_FILE, "utf-8"));
    for c in cases {
        suite.add_case(f"grammar: {c.name}", case_body(c));
    }
}

impl case_body(c: any) -> any {
    return lambda -> any { return run_case(c); };
}

impl run_case(c: any) {
    for check in c.checks {
        tokens = await tokens_for(c.grammar, check.source);
        why = failure(check, tokens);
        expect(not why, why);
    }
}

impl tokens_for(grammar: str, source: any) -> list[any] {
    file = opt(source, "file");
    text = opt(source, "text");
    key = f"{grammar}|{file}|{text}";
    cached = tokenized.get(key);
    if cached != None {
        return cached;
    }
    if loaded.get(grammar) == None {
        spec = GRAMMARS[grammar];
        loaded[grammar] = await load_grammar(spec[0], spec[1], WASM);
    }
    content: str = readFileSync(resolve(file), "utf-8") if file else text;
    tokens = tokenize_with(loaded[grammar], content);
    tokenized[key] = tokens;
    return tokens;
}

impl failure(c: any, tokens: list[any]) -> str {
    if c.kind == "nonempty" {
        return "" if len(tokens) > 0 else "no tokens";
    }
    if c.kind == "root" {
        for t in tokens {
            if t.scopes[0] != c.scope {
                return f"{t.location()} {JSON.stringify(t.text)} is not under {c.scope}";
            }
        }
        return "";
    }
    if c.kind == "tokens" {
        return tokens_failure(c, tokens);
    }
    t = find_token(tokens, c.find);
    if c.absent {
        return f"expected no token like {JSON.stringify(c.find)}, found {t.location()}"
            if t
            else "";
    }
    if not t {
        return f"no token {JSON.stringify(c.find)}";
    }
    return token_failure(c, t);
}

impl find_token(tokens: list[any], f: any) -> any {
    line = opt(f, "line");
    start = opt(f, "start");
    if start != None {
        for t in tokens {
            if t.line == line and t.start_col == start and t.end_col == f.end {
                return t;
            }
        }
        return None;
    }
    text = opt(f, "text");
    prefix = opt(f, "prefix");
    scope = opt(f, "scope");
    seen = 0;
    for t in tokens {
        if line != None and t.line != line {
            continue;
        }
        if text != None and t.text != text {
            continue;
        }
        if prefix != None and not t.text.startswith(prefix) {
            continue;
        }
        if scope != None and scope not in t.scopes {
            continue;
        }
        if seen == f.nth {
            return t;
        }
        seen += 1;
    }
    return None;
}

impl token_failure(c: any, t: any) -> str {
    at = f"{t.location()} {JSON.stringify(t.text)}";
    text = opt(c, "text");
    if text != None and t.text != text {
        return f"{at}: expected text {JSON.stringify(text)}";
    }
    for s in c.has {
        if s not in t.scopes {
            return f"{at} lacks {s}; scopes: {JSON.stringify(t.scopes)}";
        }
    }
    for s in c.lacks {
        if s in t.scopes {
            return f"{at} should not have {s}";
        }
    }
    for p in c.has_prefix {
        if not any([s.startswith(p) for s in t.scopes]) {
            return f"{at} has no scope starting {p}";
        }
    }
    for p in c.lacks_prefix {
        if any([s.startswith(p) for s in t.scopes]) {
            return f"{at} has a scope starting {p}";
        }
    }
    for p in c.has_sub {
        if not any([p in s for s in t.scopes]) {
            return f"{at} has no scope containing {p}";
        }
    }
    return "";
}

impl tokens_failure(c: any, tokens: list[any]) -> str {
    w = c.where;
    lines = opt(w, "lines");
    texts = opt(w, "texts");
    scope = opt(w, "scope");
    chosen: list[any] = [];
    for t in tokens {
        if lines != None and t.line not in lines {
            continue;
        }
        if texts != None and t.text not in texts {
            continue;
        }
        if scope != None and scope not in t.scopes {
            continue;
        }
        chosen.append(t);
    }
    part = opt(c, "some_text_includes");
    if part != None and not any([part in t.text for t in chosen]) {
        return f"no token contains {JSON.stringify(part)}";
    }
    for s in c.some_has {
        if not any([s in t.scopes for t in chosen]) {
            return f"no token has {s}";
        }
    }
    for s in c.none_has {
        for t in chosen {
            if s in t.scopes {
                return f"{t.location()} {JSON.stringify(t.text)} should not have {s}";
            }
        }
    }
    count = opt(c, "count");
    if count != None and len(chosen) != count {
        return f"{len(chosen)} tokens, expected {count}";
    }
    return "";
}

impl opt(o: any, key: str) -> any {
    if js_global("Object").hasOwn(o, key) {
        return o[key];
    }
    return None;
}
