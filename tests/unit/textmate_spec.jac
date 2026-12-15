"""Tests of the tokenizer: positions, CRLF and both grammars loading."""

import from "path" { resolve }

glob JAC_GRAMMAR: str = resolve("syntaxes", "jac.tmLanguage.json"),
     TOML_GRAMMAR: str = resolve("syntaxes", "jactoml.tmLanguage.json"),
     WASM: str = resolve("build", "extension", "vendor", "onig.wasm");

def scopes_of(tokens: list[any], text: str) -> list[str];

def has_scope(tokens: list[any], text: str, prefix: str) -> bool;

def register(suite: Suite);

async def check_jac;

async def check_crlf;

async def check_positions;

async def check_toml;
