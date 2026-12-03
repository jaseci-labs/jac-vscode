import from ...extension.visual_debugger { graph_expression, decode_graph_result, fill_template, VisualDebugger }
import from "node:buffer" { Buffer }
import from ..harness { Suite, expect, expect_eq, sleep }
import from ...extension.webview.graph_view { GraphView }

def:pub register(suite: Suite) {
    suite.add_case("visual debugger: decodes the quoted base64 debugger result", lambda {
        sample = {"nodes": [{"id": 1, "label": "root's \"node\""}], "edges": []};
        encoded: any = Buffer.from(JSON.stringify(sample)).toString("base64");
        expect_eq(decode_graph_result("'" + encoded + "'"), sample);
        expect_eq(decode_graph_result(encoded), sample);
    });
    suite.add_case("visual debugger: expression targets the given module", lambda {
        expect("jaclang.runtime.builtin" in graph_expression("jaclang.runtime.builtin"), "module name missing");
    });
    suite.add_case("visual debugger: fills every placeholder occurrence", lambda {
        expect_eq(fill_template("<a n='{{nonce}}'>{{nonce}} {{x}}</a>", {"nonce": "N", "x": "1"}), "<a n='N'>N 1</a>");
    });
    suite.add_case("visual debugger: rapid frame changes end on the newest frame", lambda -> any {
        return check_coalescing();
    });
    suite.add_case("visual debugger: ignores non-Python debug sessions", lambda -> any {
        return check_ignores_other_sessions();
    });
    suite.add_case("graph view: init draws nodes and keyed edges, hides the home text", lambda {
        view = fake_view();
        view.handle({"command": "init", "data": SAMPLE});
        expect_eq(view.home.style.display, "none");
        expect_eq(view.nodes.getIds(), [1, 2]);
        expect_eq(view.edges.getIds(), ["1->2:knows"]);
    });
    suite.add_case("graph view: reports how many nodes it drew", lambda {
        counts: list[int] = [];
        view = fake_view();
        view.on_drawn = lambda (n: int) { counts.append(n); };
        view.handle({"command": "init", "data": SAMPLE});
        view.handle({"command": "update", "data": {"nodes": [{"id": 1}], "edges": []}});
        expect_eq(counts, [2, 1]);
    });
    suite.add_case("graph view: update keeps the network and drops stale nodes and edges", lambda {
        view = fake_view();
        view.handle({"command": "init", "data": SAMPLE});
        first = view.network;
        view.handle({"command": "update", "data": {"nodes": [{"id": 1}, {"id": 3}], "edges": [{"from": 1, "to": 3}]}});
        expect(view.network == first, "network was rebuilt");
        expect_eq(view.nodes.getIds(), [1, 3]);
        expect_eq(view.edges.getIds(), ["1->3:"]);
        expect_eq(first.stabilized, 1);
    });
    suite.add_case("graph view: update before init draws a new graph", lambda {
        view = fake_view();
        view.handle({"command": "update", "data": SAMPLE});
        expect(view.network != None, "no network");
        expect_eq(view.nodes.getIds(), [1, 2]);
    });
    suite.add_case("graph view: clear destroys the graph and shows a message", lambda {
        view = fake_view();
        view.handle({"command": "init", "data": SAMPLE});
        net = view.network;
        view.handle({"command": "clear"});
        expect(net.destroyed, "network not destroyed");
        expect_eq(view.network, None);
        expect_eq(view.home.style.display, "flex");
        expect_eq(view.status.textContent, "Debug session ended.");
    });
    suite.add_case("graph view: status text shows only while no graph is drawn", lambda {
        view = fake_view();
        view.handle({"command": "status", "text": "boom"});
        expect_eq(view.status.textContent, "boom");
        view.handle({"command": "init", "data": SAMPLE});
        view.handle({"command": "status", "text": "later"});
        expect_eq(view.status.textContent, "boom");
    });
}

# A fake debugpy session: each evaluate takes 30ms and returns a graph naming the frame it ran in.
def fake_session(kind: str, evaluated: list[int]) -> any {
    return {
        "type": kind,
        "customRequest": lambda (name: str, args: any) -> any {
            return answer(args, evaluated);
        }
    };
}

async def answer(args: any, evaluated: list[int]) -> any {
    evaluated.append(args.frameId);
    await sleep(30);
    sample = {"nodes": [{"id": args.frameId}], "edges": []};
    return {"result": Buffer.from(JSON.stringify(sample)).toString("base64")};
}

def fake_debugger(posted: list[any]) -> VisualDebugger {
    vd = VisualDebugger(context={"subscriptions": []});
    poster = lambda (m: any) -> any {
        posted.append(m);
        return True;
    };
    vd.panel = {"webview": {"postMessage": poster}};
    return vd;
}

async def check_coalescing {
    posted: list[any] = [];
    evaluated: list[int] = [];
    vd = fake_debugger(posted);
    session = fake_session("debugpy", evaluated);
    first = vd.refresh(session, "update", {"frameId": 1});
    vd.refresh(session, "update", {"frameId": 2});
    vd.refresh(session, "update", {"frameId": 3});
    await first;
    expect_eq(evaluated, [1, 3], "frames evaluated");
    expect_eq([m["data"]["nodes"][0]["id"] for m in posted], [1, 3], "graphs posted");
}

async def check_ignores_other_sessions {
    posted: list[any] = [];
    evaluated: list[int] = [];
    vd = fake_debugger(posted);
    await vd.refresh(fake_session("node", evaluated), "update", {"frameId": 1});
    expect_eq(evaluated, []);
    expect_eq(posted, []);
}

glob SAMPLE: any = {"nodes": [{"id": 1}, {"id": 2}], "edges": [{"from": 1, "to": 2, "label": "knows"}]};

# Stand-ins for vis-network: `new` on a function that returns an object yields that object.
obj FakeDataSet {
    has rows: list[any] = [];

    def update(item: any) {
        self.rows = [r for r in self.rows if r.id != item.id] + [item];
    }

    def remove(ids: list[any]) {
        self.rows = [r for r in self.rows if r.id not in ids];
    }

    def getIds -> list[any] {
        return [r.id for r in self.rows];
    }
}

obj FakeNetwork {
    has destroyed: bool = False,
        stabilized: int = 0;

    def destroy {
        self.destroyed = True;
    }

    def stabilize {
        self.stabilized += 1;
    }
}

def make_dataset(items: list[any]) -> any {
    return FakeDataSet(rows=list(items));
}

def make_network(container: any, data: any, options: any) -> any {
    return FakeNetwork();
}

def fake_view -> GraphView {
    return GraphView(
        vis={"DataSet": make_dataset, "Network": make_network}, home={"style": {"display": "flex"}},
        status={"textContent": ""}, container={}, fg="#ccc"
    );
}
