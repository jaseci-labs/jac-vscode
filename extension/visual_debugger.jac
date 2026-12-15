"""The visual debugger panel: the Jac graph of a paused debug session, drawn in a webview."""

import from "vscode" { window, debug, commands, Uri, ViewColumn }
import from "crypto" { randomBytes }
import from "node:buffer" { Buffer }

glob VIEW_TYPE: str = "jacvisWebview",
     PYTHON_DEBUG_TYPES: list[str] = ["debugpy", "python"],
     BUILTIN_MODULES: list[str] = ["jaclang.runtime.builtin", "jaclang.runtimelib.builtin"];

glob PAGE: str = """<!DOCTYPE html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta http-equiv="Content-Security-Policy" content="default-src 'none'; img-src {{cspSource}} data:; style-src {{cspSource}} 'unsafe-inline'; script-src 'nonce-{{nonce}}';" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Jac Visual Debugger</title>
    <script nonce="{{nonce}}" src="{{visUri}}"></script>
    <style>
      * { margin: 0; padding: 0; box-sizing: border-box; }
      html, body { width: 100%; height: 100%; overflow: hidden; background: var(--vscode-editor-background); }
      #home {
        position: absolute; inset: 0; display: flex; flex-direction: column; gap: 0.5em;
        justify-content: center; align-items: center; text-align: center; padding: 1em;
        font-family: var(--vscode-font-family); color: var(--vscode-descriptionForeground);
      }
      #home h1 { font-size: 1.6em; color: #f1982a; }
      #status { font-size: 0.95em; max-width: 40em; }
      #mynetwork { width: 100%; height: 100%; }
    </style>
  </head>
  <body>
    <div id="home">
      <h1>Jac Graph Visualizer</h1>
      <p id="status">Start debugging a Jac file and pause at a breakpoint to see its graph.</p>
    </div>
    <div id="mynetwork"></div>
    <script nonce="{{nonce}}" src="{{viewUri}}"></script>
  </body>
</html>
""";
def graph_expression(module: str) -> str;

def decode_graph_result(result: str) -> any;

def fill_template(html: str, values: dict[str, str]) -> str;

obj VisualDebugger {
    has context: any,
        panel: any = None,
        busy: bool = False,
        pending: any = None,
        drawn_nodes: int = 0;

    def register;

    async def open;

    def render_html(vendor: any, out: any) -> str;

    def on_view_message(message: any);

    def post(message: dict[str, any]);
    async def refresh(session: any, command: str, item: any = None);

    async def top_frame_id(session: any) -> any;
    async def graph_data(session: any, selected_frame: any = None) -> any;
}
