impl ArchView.postinit {
    self.stage = self.el("stage");
    self.canvas = self.el("canvas");
    self.tip = self.el("tip");
}

impl ArchView.el(id: str) -> any {
    return self.doc.getElementById(id);
}

impl ArchView.listen {
    stage = self.stage;
    stage.addEventListener("wheel", lambda (e: any) { self.on_wheel(e); }, {"passive": False});
    stage.addEventListener("pointerdown", lambda (e: any) { self.on_down(e); });
    stage.addEventListener("pointermove", lambda (e: any) { self.on_move(e); });
    stage.addEventListener("pointerup", lambda (e: any) { self.on_up(e); });
    stage.addEventListener("pointerleave", lambda (e: any) { self.hide_tip(); });
    stage.addEventListener("click", lambda (e: any) { self.on_click(e); });
    self.el("zoom-in").addEventListener(
        "click",
        lambda (e: any) {
            self.zoom_at(1.25, self.stage.clientWidth / 2, self.stage.clientHeight / 2);
        },
    );
    self.el("zoom-out").addEventListener(
        "click",
        lambda (e: any) {
            self.zoom_at(0.8, self.stage.clientWidth / 2, self.stage.clientHeight / 2);
        },
    );
    self.el("zoom-fit").addEventListener("click", lambda (e: any) { self.fit(); });
    self.doc.defaultView.addEventListener(
        "resize",
        lambda (e: any) {
            if not self.moved {
                self.fit();
            }
        },
    );
    self.el("refresh").addEventListener(
        "click", lambda (e: any) { self.send({"command": "refresh"}); }
    );
    self.el("status-action").addEventListener(
        "click", lambda (e: any) { self.send({"command": "install"}); }
    );
    scope = self.el("scope");
    scope.addEventListener(
        "change", lambda (e: any) { self.send({"command": "scope", "value": scope.value}); }
    );
}

impl ArchView.handle(message: any) {
    if not message {
        return;
    }
    msg: any = message;
    if msg["command"] == "draw" {
        self.draw(msg);
    } elif msg["command"] == "status" {
        self.show_status(msg);
    }
}

impl ArchView.draw(msg: any) {
    self.el("status").style.display = "none";
    self.el("title").textContent = msg.title or "Architecture";
    self.el("summary").innerHTML = msg.summary;
    self.el("outside").textContent = msg.outside;
    self.el("scope").value = msg.scope;
    self.tips = JSON.parse(msg.tips);
    self.hide_tip();
    self.canvas.innerHTML = msg.svg;
    if not self.moved {
        self.fit();
    }
}

impl ArchView.show_status(msg: any) {
    self.hide_tip();
    self.el("status").style.display = "flex";
    self.el("status-title").textContent = msg.title;
    self.el("status-text").textContent = msg.text;
    detail = self.el("status-detail");
    detail.textContent = msg.detail or "";
    detail.hidden = not msg.detail;
    action = self.el("status-action");
    action.textContent = msg.action or "";
    action.hidden = not msg.action;
    self.el("summary").textContent = "";
}

impl ArchView.svg -> any {
    return self.canvas.querySelector("svg");
}

impl ArchView.apply {
    self.canvas.style.transform = f"translate({self.tx}px, {self.ty}px) scale({self.scale})";
}

impl ArchView.fit {
    svg = self.svg();
    if not svg {
        return;
    }
    width = float(svg.getAttribute("width"));
    height = float(svg.getAttribute("height"));
    room_x = self.stage.clientWidth - 32;
    room_y = self.stage.clientHeight - 72;
    self.scale = max(ZOOM_MIN, min(FIT_MAX, room_x / width, room_y / height));
    self.moved = False;
    self.tx = (self.stage.clientWidth - width * self.scale) / 2;
    self.ty = max(16.0, (self.stage.clientHeight - height * self.scale) / 2 - 16);
    self.apply();
}

impl ArchView.zoom_at(factor: float, x: float, y: float) {
    scale = max(ZOOM_MIN, min(ZOOM_MAX, self.scale * factor));
    ratio = scale / self.scale;
    self.tx = x - (x - self.tx) * ratio;
    self.ty = y - (y - self.ty) * ratio;
    self.scale = scale;
    self.moved = True;
    self.apply();
}

impl ArchView.on_wheel(e: any) {
    e.preventDefault();
    box = self.stage.getBoundingClientRect();
    if e.ctrlKey or e.metaKey {
        self.zoom_at(0.9 if e.deltaY > 0 else 1.1, e.clientX - box.left, e.clientY - box.top);
        return;
    }
    self.tx -= e.deltaX;
    self.ty -= e.deltaY;
    self.moved = True;
    self.apply();
}

impl ArchView.on_down(e: any) {
    if e.button != 0 or e.target.closest("button, #status") {
        return;
    }
    self.drag_from = [e.clientX, e.clientY, self.tx, self.ty];
    self.dragged = False;
}

impl ArchView.on_move(e: any) {
    if self.drag_from == None {
        self.on_over(e);
        return;
    }
    dx = e.clientX - self.drag_from[0];
    dy = e.clientY - self.drag_from[1];
    if not self.dragged and abs(dx) + abs(dy) < DRAG_SLOP {
        return;
    }
    if not self.dragged {
        self.dragged = True;
        self.moved = True;
        self.stage.classList.add("dragging");
        self.hide_tip();
    }
    self.tx = self.drag_from[2] + dx;
    self.ty = self.drag_from[3] + dy;
    self.apply();
}

impl ArchView.on_up(e: any) {
    self.drag_from = None;
    self.stage.classList.remove("dragging");
}

impl ArchView.on_click(e: any) {
    if self.dragged {
        self.dragged = False;
        return;
    }
    file = e.target.closest("[data-part]");
    if file {
        self.send({
            "command": "open",
            "file": file.getAttribute("data-file"),
            "change": file.getAttribute("data-change"),
        });
        return;
    }
    head = e.target.closest("[data-group-file]");
    if head {
        self.send({
            "command": "group",
            "file": head.getAttribute("data-group-file"),
            "line": int(head.getAttribute("data-line") or "0"),
        });
    }
}

impl ArchView.on_over(e: any) {
    box = e.target.closest("[data-group]");
    self.light(box.getAttribute("data-group") if box else None);
    file = e.target.closest("[data-part]");
    html = self.tips[file.getAttribute("data-part")] if file and self.tips else None;
    if not html {
        self.hide_tip();
        return;
    }
    self.tip.innerHTML = html;
    self.tip.style.display = "block";
    self.place_tip(e);
}

impl ArchView.light(group: any) {
    svg = self.svg();
    if not svg {
        return;
    }
    svg.classList.toggle("focus", group != None);
    for wire in svg.querySelectorAll(".edge") {
        lit = group != None
            and (wire.getAttribute("data-from") == group or wire.getAttribute("data-to") == group);
        wire.classList.toggle("lit", lit);
    }
}

impl ArchView.hide_tip {
    self.tip.style.display = "none";
}

impl ArchView.place_tip(e: any) {
    box = self.stage.getBoundingClientRect();
    x = e.clientX - box.left + 16;
    y = e.clientY - box.top + 16;
    if x + self.tip.offsetWidth > box.width - 8 {
        x = e.clientX - box.left - self.tip.offsetWidth - 12;
    }
    if y + self.tip.offsetHeight > box.height - 8 {
        y = e.clientY - box.top - self.tip.offsetHeight - 12;
    }
    self.tip.style.left = f"{max(8, x)}px";
    self.tip.style.top = f"{max(8, y)}px";
}
