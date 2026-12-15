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
}
import from "path" { join }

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
