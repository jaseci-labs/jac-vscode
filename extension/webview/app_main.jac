"""Starts the App panel's page and connects it to the extension."""
with entry {
    win: any = window;
    host: any = win.acquireVsCodeApi();
    page = AppPage(doc=document, send=lambda (message: any) { host.postMessage(message); });
    page.listen();
    win.addEventListener("message", lambda (event: any) { page.handle(event.data); });
    host.postMessage({"command": "ready"});
}
