"""Tokenizing text with the extension's TextMate grammars."""

import from "fs/promises" { readFile }
import from "vscode-textmate" { Registry, INITIAL }
import from "vscode-oniguruma" { loadWASM, createOnigScanner, createOnigString }

glob LINE_SPLIT_RE: any = new(RegExp, "\\r?\\n"),
     onig_ready: any = None;

obj TokenInfo {
    has text: str,
        line: int,
        start_col: int,
        end_col: int,
        scopes: list[str];

    def location -> str;
}

def init_oniguruma(wasm_path: str) -> any;

async def load_wasm(wasm_path: str);

async def load_grammar(grammar_path: str, scope_name: str, wasm_path: str) -> any;
def tokenize_with(grammar: any, content: str) -> list[TokenInfo];

async def tokenize_content(
    content: str, grammar_path: str, wasm_path: str, scope_name: str = "source.jac"
) -> list[TokenInfo];
