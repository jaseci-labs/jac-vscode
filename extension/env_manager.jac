"""The Jac environment in use: choosing one, the picker, remembering it, and the status
bar."""

import from "vscode" {
    window,
    workspace,
    commands,
    env as vsenv,
    Uri,
    StatusBarAlignment,
    QuickPickItemKind,
}
import from "fs" { existsSync }
import from "path" { join, dirname, basename, sep }

glob CONDA_NAME_RE: any = new(RegExp, "envs[\\/\\\\]([^\\/\\\\]+)"),
     VENV_NAME_RE: any = new(RegExp, "([^\\/\\\\]*(?:\\.?venv|virtualenv)[^\\/\\\\]*)");

obj EnvChoice {
    has env: JacEnv,
        version: any = None;
}

def env_name(env_path: str) -> str;
def format_path(env_path: str) -> str;
def is_global_install(jac_path: str) -> bool;

def product_name(env_path: str) -> str;
def sort_by_version(choices: list[EnvChoice]) -> list[EnvChoice];

def rank_versions(choices: list[EnvChoice]) -> list[EnvChoice];

def workspace_roots -> list[str];

def separator(label: str) -> dict[str, any];

def env_item(choice: EnvChoice, active: bool) -> dict[str, any];

obj EnvManager {
    has context: any,
        on_change: any = None,
        status_bar: any = None,
        jac_path: any = None,
        jac_version: any = None;

    def postinit;

    async def initialize;
    def used_before -> list[str];

    async def remember_env(env_path: str);

    async def find_choices -> list[EnvChoice];

    def get_jac_path -> str;

    def get_version -> any;
    def get_python_path -> any;

    async def clear_if_invalid;

    async def with_versions(envs: list[JacEnv]) -> list[EnvChoice];

    async def auto_select;

    def offer_install;

    async def select_environment(env_path: str);
    async def refresh_version;
    async def active_path_in(choices: list[EnvChoice]) -> any;

    def build_items(choices: list[EnvChoice], active_path: any = None) -> list[dict[str, any]];

    def picker_title(version: str) -> str;

    def pick(qp: any) -> any;

    async def prompt_environment_selection;

    async def handle_manual_entry;

    async def handle_browse;

    def update_status_bar;

    def hide_status_bar;
}
