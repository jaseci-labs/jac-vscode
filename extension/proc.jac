"""Running a program to completion and collecting its output."""

import from "child_process" { execFile }
import from "process" { env }
import from js { js_global }

obj ProcResult {
    has ok: bool = False,
        code: any = None,
        stdout: str = "",
        stderr: str = "",
        error: str = "";
}

def run_file(program: str, args: list[str], timeout_ms: int = 10000, cwd: str = "") -> any;
