"""A small test runner for the unit and integration suites; JAC_TEST_GREP picks tests by name."""

import from js { js_global }

obj TestCase {
    has name: str,
        body: any;
}

obj Suite {
    has title: str,
        cases: list[TestCase] = [],
        failed: list[str] = [];

    def add_case(name: str, body: any);

    async def run_all -> int;
}

def expect(cond: any, msg: str);

def expect_eq(actual: any, expected: any, label: str = "value");

def sleep(ms: int) -> any;

def jsobj(d: dict[str, any]) -> any;

async def wait_for(check: any, timeout_ms: int = 20000, step_ms: int = 200) -> bool;
