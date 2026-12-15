"""The visual debugger webview's entry: connects the graph view to the extension."""

with entry {
    fg: any = getComputedStyle(document.body).getPropertyValue("--vscode-editor-foreground")
        or "#ccc";
    win: any = window;
    host: any = win.acquireVsCodeApi();
    view = GraphView(
        vis=win.vis,
        home=document.getElementById("home"),
        status=document.getElementById("status"),
        container=document.getElementById("mynetwork"),
        fg=fg,
        on_drawn=lambda (count: int) { host.postMessage({"command": "drawn", "nodes": count}); },
    );
    win.addEventListener("message", lambda (event: any) { view.handle(event.data); });
}
