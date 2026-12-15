"""Run and Serve in a terminal: shell quoting, and a neojac project's apps from its archwire.jac."""

import from "vscode" { window, env as vsenv }
import from "path" { dirname, join }
import from "fs" { existsSync, readFileSync }

glob SERVE_CMD_RE: any = new(RegExp, "^\\s+serve\\s", "m");

glob serve_cache: dict[str, list[str]] = {};

glob APP_RE: any = new(RegExp, "^\\s*app\\s+([A-Za-z_]\\w*)\\b");

glob last_app: dict[str, str] = {};

def shell_kind(shell_path: str) -> str;

def quote_arg(arg: str, kind: str) -> str;
def build_command_line(jac_path: str, args: list[str], kind: str) -> str;

def serve_args_from_help(help_text: str) -> list[str];

async def serve_args(jac_path: str) -> list[str];

def get_terminal -> any;
async def active_jac_file -> any;

def send_line(line: str) -> str;
async def run_in_terminal(jac_path: str, sub_args: list[str]) -> str;

def app_names(archwire_text: str) -> list[str];
def find_project(start_dir: str) -> str;
def build_project_command(jac_path: str, args: list[str], project: str, kind: str) -> str;
async def pick_app(project: str) -> str;
async def run_neojac(jac_path: str, sub: str) -> str;
