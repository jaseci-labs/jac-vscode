impl debug_extension_args(
    source_dir: str, install: bool, vscode_path: any, user_data: str
) -> list[str] {
    if not source_dir and not install {
        return ["--disable-extensions"];
    }
    target = join(user_data, "extensions");
    mkdirSync(target);
    if source_dir {
        for name in readdirSync(source_dir) {
            if any([name.startswith(prefix) for prefix in DEBUG_EXTS]) {
                symlinkSync(join(source_dir, name), join(target, name));
            }
        }
    } else {
        cli: str = resolveCliArgsFromVSCodeExecutablePath(
            vscode_path or await downloadAndUnzipVSCode()
        )[0];
        r: any = spawnSync(
            cli,
            [f"--extensions-dir={target}", "--install-extension", "ms-python.debugpy"],
            {"stdio": "inherit", "shell": is_win()},
        );
        if r.status != 0 {
            raise Exception("could not install ms-python.debugpy");
        }
    }
    return [f"--extensions-dir={target}"];
}

impl is_win -> bool {
    return platform == "win32";
}

impl main {
    repo = resolve(".");
    user_data = mkdtempSync(join(tmpdir(), "jvn-"));
    workspace_copy = join(user_data, "workspace");
    cpSync(join(repo, "tests", "fixtures", "workspace"), workspace_copy, {"recursive": True});
    mkdirSync(join(workspace_copy, ".vscode"), {"recursive": True});
    writeFileSync(
        join(workspace_copy, ".vscode", "settings.json"),
        JSON.stringify({"jaclang-extension.developerMode": False}),
    );
    test_env: any = js_global("Object").assign(js_global("Object")(), env);
    if env.JAC_TEST_BIN {
        test_env.PATH = env.JAC_TEST_BIN + delimiter + (env.PATH or "");
    }
    launch_args: list[str] = [
        workspace_copy,
        "--disable-workspace-trust",
        "--skip-welcome",
        "--skip-release-notes",
        f"--user-data-dir={user_data}",
    ];
    launch_args.extend(
        await debug_extension_args(
            env.JAC_TEST_DEBUG_EXTS or "",
            bool(env.JAC_TEST_INSTALL_DEBUGPY),
            env.VSCODE_EXECUTABLE,
            user_data,
        ),
    );
    options: dict[str, any] = {
        "extensionDevelopmentPath": env.JAC_TEST_EXTENSION or join(repo, "build", "extension"),
        "extensionTestsPath": join(repo, "out", "tests", "integration", "suite.js"),
        "extensionTestsEnv": test_env,
        "launchArgs": launch_args,
    };
    if env.VSCODE_EXECUTABLE {
        options["vscodeExecutablePath"] = env.VSCODE_EXECUTABLE;
    }
    await runTests(options);
}
