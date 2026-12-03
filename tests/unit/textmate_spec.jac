import from ...extension.textmate { load_grammar, tokenize_with }
import from "path" { resolve }
import from ..harness { Suite, expect, expect_eq }

glob JAC_GRAMMAR: str = resolve("syntaxes", "jac.tmLanguage.json"),
     TOML_GRAMMAR: str = resolve("syntaxes", "jactoml.tmLanguage.json"),
     WASM: str = resolve("build", "extension", "vendor", "onig.wasm");

def scopes_of(tokens: list[any], text: str) -> list[str] {
    for t in tokens {
        if t.text == text {
            return t.scopes;
        }
    }
    raise Exception(f"no token {JSON.stringify(text)} in {JSON.stringify([t.text for t in tokens])}");
}

def has_scope(tokens: list[any], text: str, prefix: str) -> bool {
    return any([s.startswith(prefix) for s in scopes_of(tokens, text)]);
}

def:pub register(suite: Suite) {
    suite.add_case("textmate: jac keywords, names and strings get scopes", lambda -> any {
        return check_jac();
    });
    suite.add_case("textmate: CRLF files give the same tokens as LF", lambda -> any {
        return check_crlf();
    });
    suite.add_case("textmate: positions are 1-based and whitespace is skipped", lambda -> any {
        return check_positions();
    });
    suite.add_case("textmate: jac.toml grammar loads and scopes sections", lambda -> any {
        return check_toml();
    });
}

async def check_jac {
    grammar = await load_grammar(JAC_GRAMMAR, "source.jac", WASM);
    tokens = tokenize_with(grammar, "node City {\n    has name: str = \"Paris\";\n}\n");
    expect(has_scope(tokens, "node", "storage") or has_scope(tokens, "node", "keyword"), "node is a keyword");
    expect(has_scope(tokens, "has", "storage") or has_scope(tokens, "has", "keyword"), "has is a keyword");
    expect(has_scope(tokens, "Paris", "string"), "Paris is in a string");
    expect(all([s.startswith("source.jac") for s in [t.scopes[0] for t in tokens]]), "every token is under source.jac");
}

async def check_crlf {
    grammar = await load_grammar(JAC_GRAMMAR, "source.jac", WASM);
    lf = tokenize_with(grammar, "def f() {\n    return 1;\n}\n");
    crlf = tokenize_with(grammar, "def f() {\r\n    return 1;\r\n}\r\n");
    expect_eq([[t.text, t.location()] for t in crlf], [[t.text, t.location()] for t in lf]);
    expect(not any(["\r" in t.text for t in crlf]), "no token carries \\r");
}

async def check_positions {
    grammar = await load_grammar(JAC_GRAMMAR, "source.jac", WASM);
    tokens = tokenize_with(grammar, "  x = 1;");
    expect_eq(tokens[0].text, "x");
    expect_eq(tokens[0].location(), "1:3-4");
    expect(not any([t.text.strip() == "" for t in tokens]), "no whitespace-only tokens");
}

async def check_toml {
    grammar = await load_grammar(TOML_GRAMMAR, "source.jactoml", WASM);
    tokens = tokenize_with(grammar, "[project]\nname = \"demo\"\n");
    expect(len(tokens) > 0, "tokens produced");
    expect(has_scope(tokens, "demo", "string"), "the value is a string");
}
