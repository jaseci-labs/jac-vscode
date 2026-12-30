"""Debugging a Jac file with debugpy: finding jac's Python, the launch config and the
jacdebug provider."""

import from "vscode" { window, workspace, debug, commands, extensions }
import from "path" { delimiter }
import from js { js_global }

obj DebugRuntime {
    has python: str,
        env: any = None;
}

glob PROBE_SCRIPT: str = (
    "import sys, os, json\n"
    + "p = sys.prefix\n"
    + "v = 'python%d.%d' % sys.version_info[:2]\n"
    + "c = [os.path.join(p, 'python.exe'), os.path.join(p, 'bin', v), os.path.join(p, 'bin', "
        "'python3')]\n"
    + "print(json.dumps({'python': next((x for x in c if os.path.isfile(x)), None), 'path': [x for "
        "x in sys.path if x]}))\n"
);

glob probe_cache: dict[str, any] = {},
     DEBUGPY_EXT: str = "ms-python.debugpy";
async def ensure_debugpy -> bool;

def parse_probe(output: str) -> any;

async def embedded_runtime(jac_path: str) -> any;

async def resolve_runtime(jac_path: str, python_path: any) -> any;

def build_debug_config(file: str, runtime: DebugRuntime) -> dict[str, any];
def refuse_neojac(jac_path: str) -> bool;

async def debug_file(env_manager: any, doc: any) -> bool;

obj JacDebugProvider {
    has env_manager: any;

    async def resolveDebugConfiguration(folder: any, config: any, token: any) -> any;
}

def register_debug_provider(context: any, env_manager: any);
