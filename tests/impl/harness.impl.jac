impl Suite.add_case(name: str, body: any) {
    self.cases.append(TestCase(name=name, body=body));
}

impl Suite.run_all -> int {
    print(f"\n{self.title}");
    env: any = js_global("process").env;
    grep: str = env["JAC_TEST_GREP"] if js_global("Object").hasOwn(env, "JAC_TEST_GREP") else "";
    chosen = [c for c in self.cases if any([g in c.name for g in grep.split("|")])];
    if grep {
        print(f"  (JAC_TEST_GREP={grep}: {len(chosen)} of {len(self.cases)} tests)");
    }
    for c in chosen {
        try {
            await js_global("Promise").resolve(c.body());
            print(f"  ✓ {c.name}");
        } except Exception as e {
            self.failed.append(c.name);
            print(f"  ✗ {c.name}\n      {e}");
        }
    }
    print(f"\n{len(chosen) - len(self.failed)} passed, {len(self.failed)} failed");
    return len(self.failed);
}

impl expect(cond: any, msg: str) {
    if not cond {
        raise Exception(msg);
    }
}

impl expect_eq(actual: any, expected: any, label: str = "value") {
    if JSON.stringify(actual) != JSON.stringify(expected) {
        raise Exception(
            f"{label}: expected {JSON.stringify(expected)}, got {JSON.stringify(actual)}"
        );
    }
}

impl sleep(ms: int) -> any {
    return new(
        Promise, lambda (resolve: any) -> any { return js_global("setTimeout")(resolve, ms); }
    );
}

impl wait_for(check: any, timeout_ms: int = 20000, step_ms: int = 200) -> bool {
    waited = 0;
    while waited < timeout_ms {
        if await js_global("Promise").resolve(check()) {
            return True;
        }
        await sleep(step_ms);
        waited += step_ms;
    }
    return False;
}

impl jsobj(d: dict[str, any]) -> any {
    return js_global("Object").assign(js_global("Object")(), d);
}
