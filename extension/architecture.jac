"""The Jac Architecture panel: runs neojac on the project, follows its changes and talks
to the webview."""
import from "vscode" { window, workspace, commands, Uri, ViewColumn, RelativePattern, Range }
import from "crypto" { randomBytes }
import from "path" { join, dirname, relative, sep }
import from "fs" { existsSync }
import from js { js_global }

glob ARCH_VIEW_TYPE: str = "jacArchitecture",
     ARCH_BASE_SCHEME: str = "jac-architecture-base",
     ARCHWIRE_NAME: str = "archwire.jac",
     ARCH_REFRESH_MS: int = 400,
     ARCH_LIVE_MS: int = 12000,
     ARCH_DIAGNOSTICS_MAX: int = 4000;

glob ARCH_PAGE: str = """<!DOCTYPE html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src {{cspSource}} 'unsafe-inline'; script-src 'nonce-{{nonce}}';" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Jac Architecture</title>
    <style>
      * { margin: 0; padding: 0; box-sizing: border-box; }
      html, body { width: 100%; height: 100%; overflow: hidden; }
      body {
        --bg: var(--vscode-editor-background, #1e1e1e);
        --fg: var(--vscode-foreground, #cccccc);
        --muted: var(--vscode-descriptionForeground, #9d9d9d);
        --card: var(--vscode-editorWidget-background, #252526);
        --line: var(--vscode-widget-border, var(--vscode-editorWidget-border, #454545));
        --hover: var(--vscode-list-hoverBackground, rgba(128, 128, 128, 0.14));
        --accent: var(--vscode-focusBorder, #007fd4);
        --green: var(--vscode-gitDecoration-addedResourceForeground, #81b88b);
        --red: var(--vscode-gitDecoration-deletedResourceForeground, #c74e39);
        --amber: var(--vscode-gitDecoration-modifiedResourceForeground, #e2c08d);
        background: var(--bg); color: var(--fg);
        font-family: var(--vscode-font-family, system-ui, sans-serif); font-size: 13px;
        display: flex; flex-direction: column;
      }
      #bar {
        display: flex; align-items: center; gap: 10px; padding: 8px 12px; flex: none;
        border-bottom: 1px solid var(--line); min-height: 40px;
      }
      #title { font-weight: 600; white-space: nowrap; }
      #summary { color: var(--muted); white-space: nowrap; overflow: hidden; text-overflow: ellipsis; flex: 1; }
      #summary .plus, #tip .plus { color: var(--green); }
      #summary .minus, #tip .minus { color: var(--red); }
      select, button {
        font: inherit; color: var(--vscode-dropdown-foreground, var(--fg));
        background: var(--vscode-dropdown-background, var(--card));
        border: 1px solid var(--vscode-dropdown-border, var(--line)); border-radius: 4px;
        padding: 3px 8px; cursor: pointer;
      }
      button:hover { background: var(--hover); }
      #stage {
        position: relative; flex: 1; overflow: hidden; cursor: grab;
        background-image: radial-gradient(color-mix(in srgb, var(--fg) 16%, transparent) 1px, transparent 1px);
        background-size: 18px 18px;
      }
      #stage.dragging { cursor: grabbing; }
      #canvas { position: absolute; left: 0; top: 0; transform-origin: 0 0; }
      #zoom { position: absolute; right: 12px; bottom: 12px; display: flex; gap: 4px; }
      #zoom button { min-width: 28px; background: var(--card); }
      #outside {
        position: absolute; left: 12px; bottom: 12px; max-width: 60%; color: var(--muted);
        font-size: 12px; white-space: nowrap; overflow: hidden; text-overflow: ellipsis;
      }
      #status {
        position: absolute; inset: 0; display: none; flex-direction: column; gap: 8px;
        justify-content: center; align-items: center; text-align: center; padding: 24px;
        background: var(--bg); cursor: default;
      }
      #status h2 { font-size: 15px; font-weight: 600; }
      #status p { color: var(--muted); max-width: 44em; }
      #status-action {
        margin-top: 6px; padding: 5px 14px; border: none; border-radius: 4px;
        background: var(--vscode-button-background, #0e639c); color: var(--vscode-button-foreground, #fff);
      }
      #status-action:hover { background: var(--vscode-button-hoverBackground, #1177bb); }
      #status pre {
        text-align: left; max-width: 100%; max-height: 60%; overflow: auto; padding: 10px 12px;
        border: 1px solid var(--line); border-radius: 6px; background: var(--card);
        font-family: var(--vscode-editor-font-family, monospace); font-size: 12px; white-space: pre-wrap;
      }
      #tip {
        position: absolute; display: none; z-index: 5; max-width: 320px; padding: 10px 12px;
        background: var(--vscode-editorHoverWidget-background, var(--card));
        border: 1px solid var(--vscode-editorHoverWidget-border, var(--line));
        border-radius: 8px; box-shadow: 0 6px 20px rgba(0, 0, 0, 0.3); pointer-events: none;
      }
      .tip-name { font-weight: 600; }
      .tip-where, .tip-foot { color: var(--muted); font-size: 12px; }
      .tip-doc { font-size: 12px; line-height: 1.4; margin: 2px 0 4px; }
      .tip-change { margin-top: 4px; font-size: 12px; }
      .tip-head { margin-top: 8px; font-size: 11px; color: var(--muted); text-transform: uppercase; letter-spacing: 0.04em; }
      .tip-foot { margin-top: 8px; }
      .chips { display: flex; flex-wrap: wrap; gap: 4px; margin-top: 4px; }
      .chips span {
        padding: 1px 6px; border-radius: 4px; background: var(--hover);
        font-family: var(--vscode-editor-font-family, monospace); font-size: 11px;
      }
      svg.arch { display: block; overflow: visible; }
      svg.arch text { fill: var(--fg); font-family: var(--vscode-font-family, system-ui, sans-serif); user-select: none; }
      .card { fill: var(--card); stroke: var(--line); stroke-width: 1; filter: drop-shadow(0 2px 5px rgba(0, 0, 0, 0.22)); }
      .box.changed .card { stroke: color-mix(in srgb, var(--green) 60%, var(--line)); }
      .sep { stroke: var(--line); stroke-width: 1; }
      .head { cursor: pointer; }
      .head-hit { fill: transparent; }
      .head:hover .group-name { text-decoration: underline; }
      .group-name { font-size: 13px; font-weight: 600; }
      svg.arch .group-note { font-size: 11px; fill: var(--muted); }
      svg.arch .box.changed .group-note { fill: var(--green); }
      .file { cursor: pointer; }
      .row { fill: transparent; }
      .file:hover .row { fill: var(--hover); }
      .file.touched .row { fill: color-mix(in srgb, var(--green) 13%, transparent); }
      .file.removed .row { fill: color-mix(in srgb, var(--red) 13%, transparent); }
      .file.touched:hover .row { fill: color-mix(in srgb, var(--green) 22%, transparent); }
      .bar { fill: var(--green); }
      .file.removed .bar { fill: var(--red); }
      svg.arch .file-name { font-size: 12px; font-family: var(--vscode-editor-font-family, monospace); }
      svg.arch .file.removed .file-name { text-decoration: line-through; fill: var(--muted); }
      svg.arch .plus { font-size: 11px; fill: var(--green); }
      svg.arch .minus { font-size: 11px; fill: var(--red); }
      .file.live .row { stroke: var(--accent); stroke-width: 2; animation: live 12s ease-out forwards; }
      @keyframes live { 0%, 70% { stroke-opacity: 1; } 100% { stroke-opacity: 0; } }
      .edge-line { fill: none; stroke: var(--muted); stroke-width: 1.4; opacity: 0.75; }
      .edge-dot, .edge-head { fill: var(--muted); opacity: 0.9; }
      svg.arch.focus .edge { opacity: 0.15; }
      svg.arch.focus .edge.lit { opacity: 1; }
      .edge.lit .edge-line { stroke: var(--accent); stroke-width: 2; opacity: 1; }
      .edge.lit .edge-dot, .edge.lit .edge-head { fill: var(--accent); opacity: 1; }
    </style>
  </head>
  <body>
    <div id="bar">
      <span id="title">Architecture</span>
      <span id="summary"></span>
      <select id="scope" title="What the green marks are counted from">
        <option value="branch">Changes on this branch</option>
        <option value="head">Changes not yet committed</option>
      </select>
      <button id="refresh" title="Read the architecture again">Refresh</button>
    </div>
    <div id="stage">
      <div id="canvas"></div>
      <div id="outside"></div>
      <div id="zoom">
        <button id="zoom-out" title="Zoom out">−</button>
        <button id="zoom-fit" title="Fit the diagram">Fit</button>
        <button id="zoom-in" title="Zoom in">+</button>
      </div>
      <div id="tip"></div>
      <div id="status"><h2 id="status-title">Reading the architecture…</h2><p id="status-text"></p><pre id="status-detail" hidden></pre><button id="status-action" hidden></button></div>
    </div>
    <script nonce="{{nonce}}" src="{{viewUri}}"></script>
  </body>
</html>
""";

def summary_html(review: dict[str, any], scope: str) -> str;

def comparisons_for(scope: str) -> list[list[str]];

def posix_path(path: str) -> str;

obj ArchitectureView {
    has context: any,
        env_manager: any,
        panel: any = None,
        project: str = "",
        scope: str = "branch",
        review: any = None,
        base_revision: str = "",
        touched: dict[str, float] = {},
        watchers: list[any] = [],
        timer: any = None,
        busy: bool = False,
        again: bool = False;

    def register;

    async def open;

    def attach(panel: any);

    async def restore(panel: any);

    def render_html -> str;

    def find_project -> str;

    async def neojac_path -> str;

    def post(message: dict[str, any]);

    def show_status(title: str, text: str, detail: str = "", action: str = "");

    def watch;

    def unwatch;

    def on_file_event(uri: any);

    def schedule;

    async def refresh;

    async def read(neojac: str) -> dict[str, any];

    async def git(args: list[str]) -> any;

    async def resolve_base(since: str) -> str;

    def draw;

    def on_view_message(message: any);

    async def open_group(file: str, line: int);

    async def open_part(file: str, change: str);

    async def changed_files(file: str) -> list[str];

    def base_uri(file: str) -> any;

    def work_uri(file: str) -> any;

    async def base_text(uri: any) -> str;
}
