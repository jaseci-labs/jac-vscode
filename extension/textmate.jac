import from "fs/promises" { readFile }
import from "vscode-textmate" { Registry, INITIAL }
import from "vscode-oniguruma" { loadWASM, createOnigScanner, createOnigString }

glob LINE_SPLIT_RE: any = new(RegExp, "\\r?\\n"),
     onig_ready: any = None;

obj:pub TokenInfo {
    has text: str,
        line: int,
        start_col: int,
        end_col: int,
        scopes: list[str];

    def location -> str {
        return f"{self.line}:{self.start_col}-{self.end_col}";
    }
}

# Load the regex engine once per session; concurrent callers share the same promise.
def:pub init_oniguruma(wasm_path: str) -> any {
    if not onig_ready {
        onig_ready = load_wasm(wasm_path);
    }
    return onig_ready;
}

async def load_wasm(wasm_path: str) {
    data: any = await readFile(wasm_path);
    await loadWASM({"data": data});
}

async def:pub load_grammar(grammar_path: str, scope_name: str, wasm_path: str) -> any {
    await init_oniguruma(wasm_path);
    raw: str = await readFile(grammar_path, "utf-8");
    grammar_data: any = JSON.parse(raw);
    registry = new(Registry, {
        "onigLib": Promise.resolve({"createOnigScanner": createOnigScanner, "createOnigString": createOnigString}),
        "loadGrammar": lambda (requested: str) -> any {
            return Promise.resolve(grammar_data if requested == scope_name else None);
        }
    });
    grammar: any = await registry.loadGrammar(scope_name);
    if not grammar {
        raise Exception(f"Could not load grammar {scope_name} from {grammar_path}");
    }
    return grammar;
}

# Tokens are trimmed (whitespace-only ones skipped); columns are 1-based like the editor.
def:pub tokenize_with(grammar: any, content: str) -> list[TokenInfo] {
    text: any = content;
    tokens: list[TokenInfo] = [];
    rule_stack: any = INITIAL;
    line_no = 0;
    for line in text.split(LINE_SPLIT_RE) {
        line_no += 1;
        result: any = grammar.tokenizeLine(line, rule_stack);
        for t in result.tokens {
            piece: str = line[t.startIndex:t.endIndex];
            word = piece.strip();
            if word {
                start = t.startIndex + len(piece) - len(piece.lstrip());
                tokens.append(TokenInfo(
                    text=word, line=line_no, start_col=start + 1, end_col=start + len(word) + 1, scopes=t.scopes
                ));
            }
        }
        rule_stack = result.ruleStack;
    }
    return tokens;
}

async def:pub tokenize_content(content: str, grammar_path: str, wasm_path: str, scope_name: str = "source.jac") -> list[TokenInfo] {
    grammar = await load_grammar(grammar_path, scope_name, wasm_path);
    return tokenize_with(grammar, content);
}
