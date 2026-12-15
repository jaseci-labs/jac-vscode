"""Starts the architecture diagram's page and connects it to the extension."""
with entry {
    win: any = window;
    host: any = win.acquireVsCodeApi();
    view = ArchView(doc=document, send=lambda (message: any) { host.postMessage(message); });
    view.listen();
    win.addEventListener("message", lambda (event: any) { view.handle(event.data); });
    host.postMessage({"command": "ready"});
}
