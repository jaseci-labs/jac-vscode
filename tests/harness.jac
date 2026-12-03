obj:pub TestCase {
    has name: str,
        body: any;
}

obj:pub Suite {
    has title: str,
        cases: list[TestCase] = [],
        failed: list[str] = [];

    def add_case(name: str, body: any) {
        self.cases.append(TestCase(name=name, body=body));
    }

    async def run_all -> int {
        print(f"\n{self.title}");
        for c in self.cases {
            try {
                await c.body();
                print(f"  ✓ {c.name}");
            } except Exception as e {
                self.failed.append(c.name);
                print(f"  ✗ {c.name}\n      {e}");
            }
        }
        print(f"\n{len(self.cases) - len(self.failed)} passed, {len(self.failed)} failed");
        return len(self.failed);
    }
}

def:pub expect(cond: any, msg: str) {
    if not cond {
        raise Exception(msg);
    }
}

def:pub expect_eq(actual: any, expected: any, label: str = "value") {
    if JSON.stringify(actual) != JSON.stringify(expected) {
        raise Exception(f"{label}: expected {JSON.stringify(expected)}, got {JSON.stringify(actual)}");
    }
}

def:pub sleep(ms: int) -> any {
    return new(Promise, lambda (resolve: any) -> any { return setTimeout(resolve, ms); });
}

async def:pub wait_for(check: any, timeout_ms: int = 20000, step_ms: int = 200) -> bool {
    waited = 0;
    while waited < timeout_ms {
        if await check() {
            return True;
        }
        await sleep(step_ms);
        waited += step_ms;
    }
    return False;
}
