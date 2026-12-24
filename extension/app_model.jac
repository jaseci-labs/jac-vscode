"""Reads a neojac project's apps and the calls a build lists, and turns a call's form
into its request."""
glob APP_PREFIX: str = "app:",
     SIGN_IN: str = "prot";

glob LISTENING_RE: any = new(RegExp, "listening on (https?://\\S+)");

def apps_of(spaces: any) -> list[dict[str, any]];

def http_calls(built: any) -> list[dict[str, any]];

def call_body(call: dict[str, any], values: any) -> dict[str, any];

def listen_variable(app: str) -> str;

def listening_url(text: str) -> str;

def pretty_json(text: str) -> str;

def render_calls(calls: list[dict[str, any]]) -> str;
