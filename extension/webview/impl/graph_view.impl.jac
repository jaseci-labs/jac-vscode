impl edge_key(e: any) -> str {
    return f"{e['from']}->{e['to']}:{e['label'] or ''}";
}

impl with_edge_id(e: any) -> any {
    return Object.assign({"id": edge_key(e)}, e);
}

impl GraphView.tell_host {
    if self.on_drawn {
        self.on_drawn(len(self.nodes.getIds()));
    }
}

impl GraphView.show_home(message: str = "") {
    self.home.style.display = "flex";
    if message {
        self.status.textContent = message;
    }
}

impl GraphView.destroy {
    if self.network != None {
        self.network.destroy();
        self.network = None;
    }
    self.nodes = None;
    self.edges = None;
}

impl GraphView.draw(data: any) {
    self.destroy();
    self.home.style.display = "none";
    self.nodes = new(self.vis.DataSet, data["nodes"] or []);
    self.edges = new(self.vis.DataSet, [with_edge_id(e) for e in (data["edges"] or [])]);
    font = {"color": self.fg};
    self.network = new(
        self.vis.Network,
        self.container,
        {"nodes": self.nodes, "edges": self.edges},
        {
            "nodes": {"font": font},
            "edges": {"arrows": "to", "font": {"color": self.fg, "strokeWidth": 0}},
        },
    );
    self.tell_host();
}

impl GraphView.redraw(data: any) {
    if self.network == None {
        self.draw(data);
        return;
    }
    self.home.style.display = "none";
    node_ids: list[any] = [];
    for n in (data["nodes"] or []) {
        node_ids.append(n.id);
        self.nodes.update(n);
    }
    self.nodes.remove([i for i in self.nodes.getIds() if i not in node_ids]);
    edge_ids: list[str] = [];
    for e in (data["edges"] or []) {
        item = with_edge_id(e);
        edge_ids.append(item.id);
        self.edges.update(item);
    }
    self.edges.remove([i for i in self.edges.getIds() if i not in edge_ids]);
    self.network.stabilize();
    self.tell_host();
}

impl GraphView.handle(message: any) {
    if not message {
        return;
    }
    msg: any = message;
    if msg["command"] == "init" {
        self.draw(msg.data);
    } elif msg["command"] == "update" {
        self.redraw(msg.data);
    } elif msg["command"] == "clear" {
        self.destroy();
        self.show_home("Debug session ended.");
    } elif msg["command"] == "status" and self.network == None {
        self.show_home(msg.text);
    }
}
