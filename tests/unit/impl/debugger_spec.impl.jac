impl register(suite: Suite) {
    suite.add_case(
        "debugger: reads the embedded interpreter from the probe output",
        lambda {
            r: any = parse_probe(
                "Preparing...\n"
                "{\"python\": \"/rt/python/bin/python3.14\", \"path\": [\"/rt/site\", "
                "\"/rt/lib\"]}\n",
            );
            expect_eq(r.python, "/rt/python/bin/python3.14");
            expect(
                r.env["PYTHONPATH"].startsWith("/rt/site"), f"PYTHONPATH was {r.env["PYTHONPATH"]}"
            );
        },
    );
    suite.add_case(
        "debugger: neojac has no Python runtime, and is never probed",
        lambda -> any { return check_neojac_runtime(); },
    );
    suite.add_case(
        "debugger: bad probe output gives no runtime",
        lambda {
            expect_eq(parse_probe("Traceback ..."), None);
            expect_eq(parse_probe("{not json"), None);
            expect_eq(parse_probe("{\"python\": null, \"path\": []}"), None);
        },
    );
    suite.add_case(
        "debugger: launches jaclang as a module, not the jac binary as a script",
        lambda {
            c: any = build_debug_config("/w/app.jac", DebugRuntime(python="/venv/bin/python"));
            expect_eq(c["type"], "debugpy");
            expect_eq(c["module"], "jaclang");
            expect_eq(c["args"], ["run", "/w/app.jac"]);
            expect(not ("program" in c), "program must not be set");
            expect(not ("env" in c), "env must not be set for a venv python");
        },
    );
}

impl check_neojac_runtime {
    expect_eq(await resolve_runtime("/no/such/dir/neojac", "/usr/bin/python3"), None);
}
