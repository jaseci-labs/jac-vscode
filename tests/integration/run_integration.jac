"""Starts a real VS Code with the built extension and a copy of the fixture
workspace."""

import from "@vscode/test-electron" {
    runTests,
    downloadAndUnzipVSCode,
    resolveCliArgsFromVSCodeExecutablePath,
}
import from "path" { resolve, join, delimiter }
import from "os" { tmpdir }
import from "fs" { mkdtempSync, cpSync, mkdirSync, readdirSync, symlinkSync, writeFileSync }
import from "process" { env, platform }
import from "child_process" { spawnSync }
import from js { js_global }

glob DEBUG_EXTS: list[str] = [
    "ms-python.debugpy-",
    "ms-python.python-",
    "ms-python.vscode-python-envs-",
];
async def debug_extension_args(
    source_dir: str, install: bool, vscode_path: any, user_data: str
) -> list[str];

def is_win -> bool;
async def main;

with entry {
    js_global("Promise").resolve(main());
}
