"""The grammars' scopes, checked token by token against the cases in tests/fixtures/grammar_cases.json."""

import from "path" { resolve }
import from "fs" { readFileSync }
import from js { js_global }

glob CASES_FILE: str = resolve("tests", "fixtures", "grammar_cases.json"),
     GRAMMARS: dict[str, list[str]] = {
         "jac": [resolve("syntaxes", "jac.tmLanguage.json"), "source.jac"],
         "toml": [resolve("syntaxes", "jactoml.tmLanguage.json"), "source.jactoml"],
     },
     WASM: str = resolve("build", "extension", "vendor", "onig.wasm"),
     loaded: dict[str, any] = {},
     tokenized: dict[str, list[any]] = {};

def register(suite: Suite);

def case_body(c: any) -> any;

async def run_case(c: any);

async def tokens_for(grammar: str, source: any) -> list[any];

def failure(c: any, tokens: list[any]) -> str;

def find_token(tokens: list[any], f: any) -> any;

def token_failure(c: any, t: any) -> str;

def tokens_failure(c: any, tokens: list[any]) -> str;

def opt(o: any, key: str) -> any;
