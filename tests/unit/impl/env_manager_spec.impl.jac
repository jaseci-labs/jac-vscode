impl choice(path: str, version: any) -> EnvChoice {
    return EnvChoice(env=JacEnv(path=path, kind="test"), version=version);
}

impl memento(initial: dict[str, any]) -> any {
    data: any = initial;
    return {
        "get": lambda (k: any) -> any { return data[k]; },
        "update": lambda (k: any, v: any) -> any {
            data[k] = v;
            return Promise.resolve(None);
        },
    };
}

impl manager(saved: any = None, history: any = None) -> EnvManager {
    state = {
        "get": lambda (k: any) -> any { return saved; },
        "update": lambda (k: any, v: any) -> any { return Promise.resolve(None); },
    };
    m = EnvManager(
        context=jsobj({
            "subscriptions": [],
            "workspaceState": state,
            "globalState": memento({"jacEnvHistory": history}),
        }),
    );
    m.jac_path = saved;
    return m;
}

impl labels(items: list[any]) -> list[str] {
    return [i["label"] for i in items];
}

impl register(suite: Suite) {
    suite.add_case(
        "env: names conda, venv and plain environments",
        lambda {
            expect_eq(env_name("/opt/conda/envs/jac311/bin/jac"), "jac311");
            expect_eq(env_name("/home/u/proj/.venv/bin/jac"), ".venv");
            expect_eq(env_name("/home/u/tools/myenv/bin/jac"), "myenv");
        },
    );
    suite.add_case(
        "env: highest version first, unknown versions last in found order",
        lambda {
            sorted_paths = [
                c.env.path
                for c in sort_by_version([
                    choice("/a", "0.9.0"),
                    choice("/b", None),
                    choice("/c", "0.10.1"),
                    choice("/d", "0.10.1"),
                    choice("/e", None),
                ])
            ];
            expect_eq(sorted_paths, ["/c", "/d", "/a", "/b", "/e"]);
        },
    );
    suite.add_case(
        "env: ~ only replaces the real home folder",
        lambda {
            home = home_dir();
            expect_eq(tildify(join(home, "x", "jac")), join("~", "x", "jac"));
            expect_eq(tildify(home + "x/jac"), home + "x/jac");
        },
    );
    suite.add_case(
        "env: QuickPick lists the active env once, then a newer one as recommended",
        lambda {
            m = manager("/a/bin/jac");
            m.jac_version = "0.39.0";
            items = m.build_items(
                sort_by_version([
                    choice("/a/bin/jac", "0.39.0"),
                    choice("/b/bin/jac", "0.40.3"),
                    choice("/c/bin/jac", None),
                ]),
            );
            expect_eq(labels(items)[0], "Currently Active");
            expect(labels(items)[1].startswith("$(check) Jac 0.39.0"), "active first");
            expect_eq(labels(items)[2], "Recommended");
            expect(labels(items)[3].startswith("Jac 0.40.3"), "newer one recommended");
            expect_eq(len([l for l in labels(items) if "0.39.0" in l]), 1, "active listed once");
        },
    );
    suite.add_case(
        "env: no recommendation when the active env is already the newest",
        lambda {
            m = manager("/b/bin/jac");
            items = m.build_items(
                sort_by_version([choice("/a/bin/jac", "0.39.0"), choice("/b/bin/jac", "0.40.3")])
            );
            expect("Recommended" not in labels(items), "no Recommended section");
        },
    );
    suite.add_case(
        "env: a saved symlink matches the discovered real file",
        lambda -> any { return check_symlink_active(); },
    );
    suite.add_case(
        "env: a dev build is named after its repo and is not Global",
        lambda {
            jac = "/home/u/src/jaseci/zig-out/bin/jac";
            expect_eq(env_name(jac), "jaseci");
            expect(not is_global_install(jac), "dev build");
            m = manager(jac);
            m.jac_version = "0.30.3";
            m.update_status_bar();
            expect_eq(m.status_bar.text, "$(check) Jac (0.30.3) · Dev (jaseci)");
        },
    );
    suite.add_case(
        "env: QuickPick title, active item and status bar agree (issue #102)",
        lambda -> any { return check_picker_sync(); },
    );
    suite.add_case(
        "env: jac versions on top, neojac below, each ranked on its own",
        lambda {
            order = [
                c.env.path
                for c in sort_by_version([
                    choice("/n/neojac", "0.5.6"),
                    choice("/a/bin/jac", "0.37.2"),
                    choice("/n/neojac-0.5.5", "0.5.5"),
                    choice("/b/bin/jac", "0.40.3"),
                    choice("/u/bin/jac", None),
                ])
            ];
            expect_eq(
                order, ["/b/bin/jac", "/a/bin/jac", "/n/neojac", "/n/neojac-0.5.5", "/u/bin/jac"]
            );
        },
    );
    suite.add_case(
        "env: neojac sits in its own section and is never recommended over jac",
        lambda {
            m = manager("/a/bin/jac");
            m.jac_version = "0.40.3";
            items = m.build_items(
                sort_by_version([choice("/a/bin/jac", "0.40.3"), choice("/n/neojac", "9.0.0")])
            );
            expect_eq(
                labels(items)[:4],
                ["Currently Active", "$(check) Jac 0.40.3 (a)", "neojac", "neojac 9.0.0 (n)"],
            );
            expect("Recommended" not in labels(items), "a big neojac number is not a newer jac");
        },
    );
    suite.add_case(
        "env: with neojac active, a newer neojac is recommended, jac is listed above it",
        lambda {
            m = manager("/n/neojac-0.5.5");
            m.jac_version = "0.5.5";
            items = m.build_items(
                sort_by_version([
                    choice("/n/neojac-0.5.5", "0.5.5"),
                    choice("/n/neojac", "0.5.6"),
                    choice("/a/bin/jac", "0.40.3"),
                ]),
            );
            expect_eq(
                labels(items),
                [
                    "Currently Active",
                    "$(check) neojac 0.5.5 (n)",
                    "Recommended",
                    "neojac 0.5.6 (n)",
                    "Other Environments",
                    "Jac 0.40.3 (a)",
                    "Add",
                    "$(add) Enter interpreter path...",
                    "$(folder-opened) Browse...",
                ],
            );
        },
    );
    suite.add_case(
        "env: status bar and title name neojac",
        lambda {
            m = manager("/home/u/.local/bin/neojac");
            m.jac_version = "0.5.6";
            m.update_status_bar();
            expect_eq(m.status_bar.text, "$(check) neojac (0.5.6) · Global");
            expect_eq(
                m.picker_title("0.5.6"), "Jac Environment · currently: neojac 0.5.6 (.local)"
            );
        },
    );
    suite.add_case(
        "env: a picked env is listed in every other workspace",
        lambda -> any { return check_history(); },
    );
    suite.add_case(
        "env: refresh_version picks up an upgraded jac", lambda -> any { return check_refresh(); }
    );
}

impl check_symlink_active {
    ws = temp_dir();
    real = fake_venv(join(ws, "env"));
    link = join(ws, "jac-link");
    symlinkSync(real, link);
    m = manager(link);
    choices = [choice(real, "0.40.3")];
    active = await m.active_path_in(choices);
    expect_eq(active, real);
    items = m.build_items(choices, active);
    expect_eq(len([l for l in labels(items) if "0.40.3" in l]), 1, "listed once");
    expect("Other Environments" not in labels(items), "not repeated under Other");
}

impl check_refresh {
    jac = write_file(join(temp_dir(), "jac"), "#!/bin/sh\necho 'jac 0.40.3'\n", True);
    m = manager(jac);
    await m.refresh_version();
    expect_eq(m.jac_version, "0.40.3");
    write_file(jac, "#!/bin/sh\necho 'jac 0.41.0'\n", True);
    utimesSync(jac, 5000, 5000);
    await m.refresh_version();
    expect_eq(m.jac_version, "0.41.0");
}

impl check_picker_sync {
    clear_version_cache();
    ws = temp_dir();
    jac = fake_dev_build(join(ws, "jaseci"), "0.30.3", "0.30.2");
    workspace.workspaceFolders = [jsobj({"uri": {"fsPath": ws}})];
    m = manager(jac);
    m.jac_version = "0.30.2";
    try {
        await m.prompt_environment_selection();
    } finally {
        workspace.workspaceFolders = None;
    }
    qp: any = window.lastQuickPick;
    active = [i["label"] for i in qp.items if i["label"].startswith("$(check)")];
    expect_eq(qp.title, "Jac Environment · currently: 0.30.3 (jaseci)");
    expect_eq(active, ["$(check) Jac 0.30.3 (jaseci)"]);
    expect_eq(m.status_bar.text, "$(check) Jac (0.30.3) · Dev (jaseci)");
}

impl check_history {
    a = fake_venv(join(temp_dir(), ".venv"));
    b = fake_venv(join(temp_dir(), ".venv"));
    m = manager(None, [a]);
    await m.select_environment(b);
    await m.select_environment(a);
    expect_eq(m.used_before(), [a, b], "most recent first, no duplicates");
    choices = await manager(None, m.used_before()).find_choices();
    listed = [c.env.path for c in choices];
    expect(a in listed and b in listed, "both listed with no workspace open");
}
