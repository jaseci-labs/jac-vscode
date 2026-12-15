"""Settings access and the workarounds for neojac's JavaScript interop (docs/BUGS.md, section 3)."""

import from "vscode" { workspace, ConfigurationTarget }
import from js { js_global }
def get_setting(key: str, fallback: any = None) -> any;

def update_setting(key: str, value: any, target: any) -> any;
def setting_target(key: str) -> any;

def start_task(c: any) -> any;

def to_js(d: dict[str, any]) -> any;
