impl AppPage.el(id: str) -> any {
    return self.doc.getElementById(id);
}

impl AppPage.listen {
    self.doc.addEventListener(
        "click",
        lambda (e: any) {
            button: any = e.target.closest("button[id]");
            if button and button.id in ["refresh", "run", "stop", "output", "open", "copy"] {
                self.send({"command": button.id});
            } elif button and button.id == "status-action" {
                self.send({"command": "install"});
            }
        },
    );
    self.el("tab-calls").addEventListener("click", lambda (e: any) { self.show_view("calls"); });
    self.el("tab-openapi").addEventListener(
        "click", lambda (e: any) { self.show_view("openapi"); }
    );
    picker = self.el("app");
    picker.addEventListener(
        "change", lambda (e: any) { self.send({"command": "select", "app": picker.value}); }
    );
    calls = self.el("calls");
    calls.addEventListener("click", lambda (e: any) { self.on_click(e); });
    calls.addEventListener(
        "keydown",
        lambda (e: any) {
            if e.key == "Enter" and e.target.matches("input") {
                self.send_call(e.target.closest(".call"));
            }
        },
    );
}

impl AppPage.handle(message: any) {
    if not message {
        return;
    }
    msg: any = message;
    if msg["command"] == "draw" {
        self.draw(msg);
    } elif msg["command"] == "state" {
        self.show_state(msg);
    } elif msg["command"] == "status" {
        self.show_status(msg);
    } elif msg["command"] == "response" {
        self.show_response(msg);
    }
}

impl AppPage.draw(msg: any) {
    self.el("status").style.display = "none";
    self.el("main").hidden = False;
    self.el("body").hidden = False;
    picker = self.el("app");
    picker.innerHTML = "";
    for name in msg["apps"] {
        option = self.doc.createElement("option");
        option.value = name;
        option.textContent = name;
        picker.appendChild(option);
    }
    picker.value = msg["app"];
    picker.hidden = len(msg["apps"]) < 2;
    self.el("title").hidden = len(msg["apps"]) > 1;
    self.el("title").textContent = msg["app"];
    self.el("spaces").textContent = msg["spaces"];
    self.el("token").dataset.offer = "yes" if msg["signin"] else "";
    if msg["built"] {
        self.el("calls").innerHTML = msg["calls"];
        self.el("openapi").firstElementChild.textContent = msg["openapi"];
    } else {
        self.el(
            "calls"
        ).innerHTML = "<p class='muted'>This app has not been built yet. Run it once and neojac "
            "builds it; its calls and OpenAPI document appear here.</p>";
        self.el("openapi").firstElementChild.textContent = "";
    }
    self.show_view("openapi" if not self.el("openapi").hidden else "calls");
}

impl AppPage.show_state(msg: any) {
    running = bool(msg["running"]);
    self.doc.body.classList.toggle("live", bool(msg["url"]));
    self.el("run").hidden = bool(msg["busy"]);
    self.el("stop").hidden = not msg["busy"];
    self.el("output").hidden = not msg["busy"];
    self.el("open").hidden = not msg["url"];
    self.el("address").textContent = msg["url"]
        or (
            "Starting…" if running else ("Another app is running" if msg["busy"] else "Not running")
        );
}

impl AppPage.show_status(msg: any) {
    self.el("main").hidden = True;
    self.el("body").hidden = True;
    self.el("status").style.display = "flex";
    self.el("status-title").textContent = msg["title"];
    self.el("status-text").textContent = msg["text"];
    detail = self.el("status-detail");
    detail.textContent = msg["detail"] or "";
    detail.hidden = not msg["detail"];
    action = self.el("status-action");
    action.textContent = msg["action"] or "";
    action.hidden = not msg["action"];
}

impl AppPage.show_view(view: str) {
    calls = view == "calls";
    self.el("tab-calls").classList.toggle("on", calls);
    self.el("tab-openapi").classList.toggle("on", not calls);
    self.el("calls").hidden = not calls;
    self.el("openapi").hidden = calls;
    self.el("token").hidden = not calls or not self.el("token").dataset.offer;
    self.el("copy").hidden = calls;
}

impl AppPage.show_response(msg: any) {
    call = self.el("calls").querySelector(f".call[data-index='{msg["index"]}']");
    if not call {
        return;
    }
    result = call.querySelector(".result");
    result.innerHTML = "";
    if msg["error"] {
        line = self.doc.createElement("p");
        line.className = "error";
        line.textContent = msg["error"];
        result.appendChild(line);
        return;
    }
    meta = self.doc.createElement("div");
    meta.className = "meta";
    status = self.doc.createElement("span");
    status.className = "status " + ("ok" if msg["status"] < 400 else "bad");
    status.textContent = str(msg["status"]);
    meta.appendChild(status);
    took = self.doc.createElement("span");
    took.textContent = f"{msg["ms"]} ms" + (" · shortened" if msg["truncated"] else "");
    meta.appendChild(took);
    body = self.doc.createElement("pre");
    body.textContent = msg["body"];
    result.appendChild(meta);
    result.appendChild(body);
}

impl AppPage.on_click(e: any) {
    target: any = e.target;
    head = target.closest(".call-head");
    if head {
        call = head.closest(".call");
        opened = call.classList.toggle("open");
        call.querySelector(".call-body").hidden = not opened;
        return;
    }
    if target.closest(".send") {
        self.send_call(target.closest(".call"));
    }
}

impl AppPage.send_call(call: any) {
    if not call or not self.doc.body.classList.contains("live") {
        return;
    }
    inputs = Array.from(call.querySelectorAll("[data-arg]"));
    values = Object.fromEntries([[i.dataset.arg, i.value] for i in inputs]);
    call.querySelector(".result").textContent = "Calling…";
    self.send({
        "command": "call",
        "index": int(call.dataset.index),
        "values": values,
        "token": self.el("token").value,
    });
}
