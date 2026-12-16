"""The Jac App panel: runs a neojac project's app, calls its endpoints and shows its OpenAPI document."""
import from "vscode" { window, commands, env as vsenv, Uri, ViewColumn }
import from "crypto" { randomBytes }
import from "path" { join }
import from "fs" { existsSync, readFileSync }
import from "child_process" { `spawn }
import from "process" { env }
import from js { js_global }

glob APP_VIEW_TYPE: str = "jacApp",
     APP_CALL_TIMEOUT_MS: int = 30000,
     APP_BODY_MAX: int = 262144,
     APP_HEARD_MAX: int = 8192;

glob APP_PAGE: str = """<!DOCTYPE html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src {{cspSource}} 'unsafe-inline'; script-src 'nonce-{{nonce}}';" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Jac App</title>
    <style>
      * { margin: 0; padding: 0; box-sizing: border-box; }
      html, body { width: 100%; height: 100%; }
      body {
        --bg: var(--vscode-editor-background, #1e1e1e);
        --fg: var(--vscode-foreground, #cccccc);
        --muted: var(--vscode-descriptionForeground, #9d9d9d);
        --card: var(--vscode-editorWidget-background, #252526);
        --line: var(--vscode-widget-border, var(--vscode-editorWidget-border, #454545));
        --hover: var(--vscode-list-hoverBackground, rgba(128, 128, 128, 0.14));
        --accent: var(--vscode-button-background, #0e639c);
        --accent-fg: var(--vscode-button-foreground, #ffffff);
        --green: var(--vscode-gitDecoration-addedResourceForeground, #81b88b);
        --red: var(--vscode-gitDecoration-deletedResourceForeground, #c74e39);
        --amber: var(--vscode-gitDecoration-modifiedResourceForeground, #e2c08d);
        --mono: var(--vscode-editor-font-family, monospace);
        background: var(--bg); color: var(--fg);
        font-family: var(--vscode-font-family, system-ui, sans-serif); font-size: 13px;
        display: flex; flex-direction: column; overflow: hidden;
      }
      .bar { display: flex; align-items: center; gap: 8px; padding: 8px 12px; border-bottom: 1px solid var(--line); flex: none; }
      #title { font-weight: 600; }
      #spaces, #address { color: var(--muted); font-size: 12px; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
      #address { margin-left: auto; font-family: var(--mono); }
      .spacer { flex: 1; }
      select, button, input {
        font: inherit; color: var(--vscode-input-foreground, var(--fg));
        background: var(--vscode-input-background, var(--card));
        border: 1px solid var(--vscode-input-border, var(--line)); border-radius: 4px; padding: 3px 8px;
      }
      button { cursor: pointer; background: var(--card); }
      button:hover { background: var(--hover); }
      button.primary, .send { background: var(--accent); color: var(--accent-fg); border-color: transparent; }
      button[hidden] { display: none; }
      .tabs { display: flex; border: 1px solid var(--line); border-radius: 4px; overflow: hidden; }
      .tabs button { border: none; border-radius: 0; background: transparent; color: var(--muted); }
      .tabs button.on { background: var(--hover); color: var(--fg); }
      #token { width: 220px; font-family: var(--mono); font-size: 12px; }
      #body { flex: 1; overflow: auto; padding: 4px 12px 16px; }
      h3 { font-family: var(--mono); font-size: 11px; font-weight: normal; color: var(--muted); margin: 10px 0 4px; }
      .calls { border: 1px solid var(--line); border-radius: 6px; }
      .call + .call { border-top: 1px solid var(--line); }
      .call-head { display: flex; align-items: center; gap: 8px; width: 100%; text-align: left; border: none; border-radius: 0; background: transparent; padding: 7px 10px; }
      .chev { color: var(--muted); width: 10px; display: inline-block; }
      .call.open .chev { transform: rotate(90deg); }
      .verb { font-family: var(--mono); font-size: 10px; padding: 1px 5px; border-radius: 3px; background: color-mix(in srgb, var(--accent) 25%, transparent); }
      .name { font-family: var(--mono); font-size: 12px; }
      .badge { font-size: 10px; padding: 1px 5px; border-radius: 3px; background: var(--hover); }
      .badge.sign { color: var(--amber); background: color-mix(in srgb, var(--amber) 15%, transparent); }
      .path { margin-left: auto; font-family: var(--mono); font-size: 11px; color: var(--muted); white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
      .call-body { display: flex; flex-direction: column; gap: 8px; padding: 4px 10px 12px 28px; }
      .call-body[hidden] { display: none; }
      label { display: flex; flex-direction: column; gap: 3px; }
      .arg { font-family: var(--mono); font-size: 12px; }
      .type { color: var(--muted); font-size: 11px; }
      label input { font-family: var(--mono); }
      .actions { display: flex; align-items: center; gap: 8px; }
      .hint, .muted { color: var(--muted); font-size: 12px; }
      body.live .hint { display: none; }
      body:not(.live) .send { opacity: 0.5; pointer-events: none; }
      .meta { display: flex; gap: 8px; align-items: center; font-size: 12px; color: var(--muted); margin-bottom: 4px; }
      .status { font-family: var(--mono); padding: 1px 5px; border-radius: 3px; }
      .status.ok { color: var(--green); background: color-mix(in srgb, var(--green) 15%, transparent); }
      .status.bad, .error { color: var(--red); }
      .status.bad { background: color-mix(in srgb, var(--red) 15%, transparent); }
      pre { font-family: var(--mono); font-size: 12px; white-space: pre-wrap; word-break: break-word; padding: 8px 10px; border-radius: 6px; background: var(--card); border: 1px solid var(--line); max-height: 320px; overflow: auto; }
      #openapi pre { max-height: none; margin-top: 8px; }
      #status { display: none; flex-direction: column; gap: 8px; align-items: center; justify-content: center; text-align: center; padding: 24px; flex: 1; }
      #status h2 { font-size: 15px; font-weight: 600; }
      #status p { color: var(--muted); max-width: 44em; }
      #status-action {
        margin-top: 6px; padding: 5px 14px; border: none; border-radius: 4px;
        background: var(--vscode-button-background, #0e639c); color: var(--vscode-button-foreground, #fff);
      }
      #status-action:hover { background: var(--vscode-button-hoverBackground, #1177bb); }
      #status pre { text-align: left; max-width: 100%; max-height: 60%; }
    </style>
  </head>
  <body>
    <div class="bar">
      <select id="app" title="Which app" hidden></select>
      <span id="title">App</span>
      <span id="spaces"></span>
      <span class="spacer"></span>
      <button id="refresh" title="Read the apps again">Refresh</button>
    </div>
    <div class="bar">
      <button id="run" class="primary" title="Start the app with neojac run">▶ Run</button>
      <button id="stop" hidden>■ Stop</button>
      <button id="output" hidden title="Show what the app prints">Output</button>
      <button id="open" hidden title="Open the app's page inside VS Code">Open page</button>
      <span id="address">Not running</span>
    </div>
    <div id="main">
      <div class="bar">
        <div class="tabs"><button id="tab-calls" class="on">Calls</button><button id="tab-openapi">OpenAPI</button></div>
        <span class="spacer"></span>
        <input id="token" type="password" autocomplete="off" placeholder="Session token for sign-in calls" hidden />
        <button id="copy" hidden>Copy</button>
      </div>
    </div>
    <div id="body"><div id="calls"></div><div id="openapi" hidden><pre></pre></div></div>
    <div id="status"><h2 id="status-title">Reading the project…</h2><p id="status-text"></p><pre id="status-detail" hidden></pre><button id="status-action" hidden></button></div>
    <script nonce="{{nonce}}" src="{{viewUri}}"></script>
  </body>
</html>
""";

obj AppView {
    has context: any,
        architecture: any,
        panel: any = None,
        project: str = "",
        apps: list[any] = [],
        app: str = "",
        calls: list[any] = [],
        openapi: str = "",
        child: any = None,
        running_app: str = "",
        url: str = "",
        heard: str = "",
        output: any = None;

    def register;

    async def open;

    def attach(panel: any);

    async def restore(panel: any);

    def render_html -> str;

    def post(message: dict[str, any]);

    def show_status(title: str, text: str, detail: str = "", action: str = "");

    async def refresh;

    def post_state;

    async def run;

    def stop;

    def on_output(chunk: any);

    async def call(index: int, values: any, token: str);

    def on_view_message(message: any);
}
