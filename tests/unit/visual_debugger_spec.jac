"""Tests of the visual debugger's graph requests and the drawing they lead to."""

import from "node:buffer" { Buffer }

def register(suite: Suite);
def fake_session(kind: str, evaluated: list[int]) -> any;

async def answer(args: any, evaluated: list[int]) -> any;

def fake_debugger(posted: list[any]) -> VisualDebugger;

async def check_coalescing;

async def check_ignores_other_sessions;

glob SAMPLE: any = {
    "nodes": [{"id": 1}, {"id": 2}],
    "edges": [{"from": 1, "to": 2, "label": "knows"}],
};

obj FakeDataSet {
    has rows: list[any] = [];

    def update(item: any);

    def remove(ids: list[any]);

    def getIds -> list[any];
}

obj FakeNetwork {
    has destroyed: bool = False,
        stabilized: int = 0;

    def destroy;

    def stabilize;
}

def make_dataset(items: list[any]) -> any;

def make_network(container: any, data: any, options: any) -> any;

def fake_view -> GraphView;
