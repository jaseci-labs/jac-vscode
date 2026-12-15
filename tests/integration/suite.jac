"""Integration tests that drive the extension inside a real VS Code window."""

import from "vscode" {
    window,
    workspace,
    commands,
    languages,
    extensions,
    debug,
    Uri,
    DiagnosticSeverity,
    ConfigurationTarget,
    SourceBreakpoint,
    Location,
    Position,
    EventEmitter,
}
import from "path" { join }
import from "fs" { writeFileSync }
import from "child_process" { spawnSync }
import from js { js_global }

glob EXT_ID: str = "jaseci-labs.jaclang-extension";

def fixture(name: str) -> any;

async def open_doc(name: str) -> any;

def setting(key: str) -> any;

async def set_setting(key: str, value: any);

async def run;

async def check_commands(ext: any);

async def check_startup(api: any);

async def check_diagnostics;

async def check_path_commands(api: any);

async def check_dev_mode;

async def check_lintfix;

async def check_inspector;

async def check_visualizer;

async def check_highlight_only(api: any);

async def check_restart(api: any);
async def check_debugging(api: any);

async def end_debugging;
async def check_launch_config;
async def check_neojac(api: any);

async def check_languages;

async def check_status_bar(api: any);

async def check_jac_features;

async def check_language_features(label: str);

async def check_jac_run_executes;

async def check_jac_serve;

async def check_neojac_features(api: any);

async def check_neojac_runs(api: any);

async def use_env(api: any, env_path: str) -> bool;

def write_fixture(name: str, text: str) -> any;

def shell_run(line: str) -> any;

def last_line(res: any) -> str;

async def query_until(command: str, args: list[any], ok: any, timeout_ms: int = 30000) -> any;

def hover_text(hovers: any) -> str;

def capture_terminal -> list[str];

def close_terminals;

async def sent_line(command: str, sent: list[str]) -> str;

def lsp_state(doc: any) -> str;
async def check_architecture(api: any);

async def check_app(api: any);
