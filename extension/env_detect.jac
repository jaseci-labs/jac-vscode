"""Finding jac and neojac on this machine: PATH, venvs, conda, uv and pipx tools, and
dev builds."""

import from "path" { join }
import from "process" { env }
import from "fs/promises" { readdir, readFile }

glob MAX_CONDA_ENVS: int = 30,
     VENV_WALK_DEPTH: int = 2,
     VERSIONED_RE: any = new(RegExp, "^(?:neo)?jac-\\d+\\.\\d+\\.\\d+[\\w.+-]*$"),
     SKIP_DIRS: list[str] = [
         "node_modules",
         ".git",
         "__pycache__",
         ".jac",
         "zig-out",
         ".zig-cache",
         "zig-cache",
     ];

obj JacEnv {
    has path: str,
        kind: str;
}

async def subdirs(base: str) -> list[str];

async def jac_in_env(env_path: str) -> any;

async def walk_for_venvs(base: str, depth: int) -> list[str];
async def find_dev_builds(base: str, depth: int = VENV_WALK_DEPTH) -> list[str];

async def keep_files(candidates: list[str]) -> list[str];
def default_bin_dirs -> list[str];
async def jacs_in_dir(d: str) -> list[str];

async def find_in_dirs(dirs: list[str]) -> list[str];

async def find_in_conda -> list[str];

async def find_in_home_stores -> list[str];
async def discover_environments(
    workspace_roots: list[str], used_before: list[str] = []
) -> list[JacEnv];

async def validate_jac_executable(jac_path: str) -> bool;
