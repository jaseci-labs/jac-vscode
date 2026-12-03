import from "child_process" { execFile }
import from "process" { env }

obj:pub ProcResult {
    has ok: bool = False,
        code: any = None,
        stdout: str = "",
        stderr: str = "",
        error: str = "";
}

# Runs a program directly (no shell), never rejects, and gives up after timeout_ms.
def:pub run_file(program: str, args: list[str], timeout_ms: int = 10000) -> any {
    return new(Promise, lambda (resolve: any) -> None {
        try {
            opts = {"timeout": timeout_ms, "windowsHide": True, "maxBuffer": 4 * 1024 * 1024, "env": {**env, "NO_COLOR": "1"}};
            execFile(program, args, opts, lambda (err: any, out: any, errout: any) -> None {
                resolve(ProcResult(
                    ok=not err,
                    code=err.code if err else 0,
                    stdout=str(out or ""),
                    stderr=str(errout or ""),
                    error=err.message if err else ""
                ));
            });
        } except Exception as e {
            resolve(ProcResult(ok=False, error=str(e)));
        }
    });
}
