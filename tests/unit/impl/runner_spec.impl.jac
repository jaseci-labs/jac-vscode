impl register(suite: Suite) {
    suite.add_case(
        "runner: detects the shell from its path",
        lambda {
            expect_eq(shell_kind("/bin/zsh"), "posix");
            expect_eq(
                shell_kind("C:\\Windows\\System32\\WindowsPowerShell\\v1.0\\powershell.exe"), "pwsh"
            );
            expect_eq(shell_kind("C:\\Program Files\\PowerShell\\7\\pwsh.exe"), "pwsh");
            expect_eq(shell_kind("C:\\Windows\\System32\\cmd.exe"), "cmd");
        },
    );
    suite.add_case(
        "runner: quotes paths with spaces and quotes",
        lambda {
            expect_eq(quote_arg("/tmp/my app/it's.jac", "posix"), "'/tmp/my app/it'\\''s.jac'");
            expect_eq(quote_arg("C:\\my app\\it's.jac", "pwsh"), "'C:\\my app\\it''s.jac'");
            expect_eq(quote_arg("C:\\my app\\a.jac", "cmd"), "\"C:\\my app\\a.jac\"");
        },
    );
    suite.add_case(
        "runner: PowerShell lines start with the call operator",
        lambda {
            expect_eq(
                build_command_line(
                    "C:\\Program Files\\jac\\jac.exe", ["run", "--serve", "C:\\a b\\x.jac"], "pwsh"
                ),
                "& 'C:\\Program Files\\jac\\jac.exe' run --serve 'C:\\a b\\x.jac'",
            );
            expect_eq(
                build_command_line("/usr/bin/jac", ["run", "/tmp/x.jac"], "posix"),
                "'/usr/bin/jac' run '/tmp/x.jac'",
            );
        },
    );
    suite.add_case(
        "runner: uses `jac serve` only when the CLI still has it",
        lambda {
            expect_eq(
                serve_args_from_help("commands:\n    run    Run a file\n    serve  Serve it\n"),
                ["serve"],
            );
            expect_eq(
                serve_args_from_help("commands:\n    run    Run a file (--serve to serve)\n"),
                ["run", "--serve"],
            );
        },
    );
    suite.add_case(
        "runner: reads a project's app names from archwire.jac",
        lambda {
            wires = "graph spaces {\n"
                "    space a: node { entry main; }\n"
                "    app web { run a; }\n"
                "    # app old { run a; }\n"
                "    app worker { run a; }\n"
                "}\n";
            expect_eq(app_names(wires), ["web", "worker"]);
            expect_eq(app_names("graph spaces {\n    app t { run t; }\n}\n"), ["t"]);
            expect_eq(app_names("graph layers {\n    layer all { *; }\n}\n"), []);
            expect_eq(app_names("    application x;\n"), []);
        },
    );
    suite.add_case(
        "runner: runs a neojac app from its project folder",
        lambda {
            expect_eq(
                build_project_command("/usr/bin/neojac", ["run", "web"], "/tmp/my app", "posix"),
                "cd '/tmp/my app' && '/usr/bin/neojac' run web",
            );
            expect_eq(
                build_project_command("C:\\neo\\neojac.exe", ["dev", "web"], "C:\\my app", "pwsh"),
                "Set-Location 'C:\\my app'; & 'C:\\neo\\neojac.exe' dev web",
            );
            expect_eq(
                build_project_command("C:\\neo\\neojac.exe", ["run", "web"], "C:\\p", "cmd"),
                "cd /d \"C:\\p\" && \"C:\\neo\\neojac.exe\" run web",
            );
        },
    );
}
