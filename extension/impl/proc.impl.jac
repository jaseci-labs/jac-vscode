impl run_file(program: str, args: list[str], timeout_ms: int = 10000, cwd: str = "") -> any {
    return new(
        Promise,
        lambda (resolve: any) {
            try {
                opts = {
                    "timeout": timeout_ms,
                    "windowsHide": True,
                    "maxBuffer": 4 * 1024 * 1024,
                    "env": js_global("Object").assign(
                        js_global("Object")(), env, {"NO_COLOR": "1"}
                    ),
                };
                if cwd {
                    opts["cwd"] = cwd;
                }
                execFile(
                    program,
                    args,
                    opts,
                    lambda (err: any, out: any, errout: any) {
                        resolve(
                            ProcResult(
                                ok=not err,
                                code=err.code if err else 0,
                                stdout=str(out or ""),
                                stderr=str(errout or ""),
                                error=err.message if err else "",
                            ),
                        );
                    },
                );
            } except Exception as e {
                resolve(ProcResult(ok=False, error=str(e)));
            }
        },
    );
}
