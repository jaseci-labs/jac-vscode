import from "@vscode/test-electron" { runTests, downloadAndUnzipVSCode, resolveCliArgsFromVSCodeExecutablePath }
import from "path" { resolve, join, delimiter }
import from "os" { tmpdir }
import from "fs" { mkdtempSync, cpSync, mkdirSync, readdirSync, symlinkSync, writeFileSync }
import from "process" { env, platform }
import from "child_process" { spawnSync }

glob DEBUG_EXTS: list[str] = ["ms-python.debugpy-", "ms-python.python-", "ms-python.vscode-python-envs-"];

# Debug tests need the Python Debugger: link it from an existing extensions folder, or install it fresh (CI).
async def debug_extension_args(source_dir: str, install: bool, vscode_path: any, user_data: str) -> list[str] {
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
        cli: str = resolveCliArgsFromVSCodeExecutablePath(vscode_path or await downloadAndUnzipVSCode())[0];
        r: any = spawnSync(cli, [f"--extensions-dir={target}", "--install-extension", "ms-python.debugpy"], {"stdio": "inherit", "shell": is_win()});
        if r.status != 0 {
            raise Exception("could not install ms-python.debugpy");
        }
    }
    return [f"--extensions-dir={target}"];
}

def is_win -> bool {
    return platform == "win32";
}

# Run from the repo root. VSCODE_EXECUTABLE uses a local VS Code; JAC_TEST_BIN puts a jac first on PATH;
# JAC_TEST_DEBUG_EXTS (e.g. ~/.vscode/extensions) or JAC_TEST_INSTALL_DEBUGPY=1 enables the real debugger test;
# JAC_TEST_EXTENSION points at an unpacked .vsix to test the packaged build instead of build/extension.
async def main {
    repo = resolve(".");
    # A short user-data-dir: VS Code's IPC socket path breaks when it is too long.
    user_data = mkdtempSync(join(tmpdir(), "jvn-"));
    # Tests change settings and files, so they run on a throwaway copy of the fixture.
    workspace_copy = join(user_data, "workspace");
    cpSync(join(repo, "tests", "fixtures", "workspace"), workspace_copy, {"recursive": True});
    # Keep the fixture workspace's settings out of the repo; the dev-mode test flips this one.
    mkdirSync(join(workspace_copy, ".vscode"), {"recursive": True});
    writeFileSync(join(workspace_copy, ".vscode", "settings.json"), JSON.stringify({"jaclang-extension.developerMode": False}));
    test_env: dict[str, any] = {**env};
    if env.JAC_TEST_BIN {
        test_env["PATH"] = env.JAC_TEST_BIN + delimiter + (env.PATH or "");
    }
    options: dict[str, any] = {
        "extensionDevelopmentPath": env.JAC_TEST_EXTENSION or join(repo, "build", "extension"),
        "extensionTestsPath": join(repo, "out", "tests", "integration", "suite.js"),
        "extensionTestsEnv": test_env,
        "launchArgs": [
            workspace_copy, "--disable-workspace-trust", "--skip-welcome", "--skip-release-notes",
            f"--user-data-dir={user_data}"
        ] + await debug_extension_args(
            env.JAC_TEST_DEBUG_EXTS or "", bool(env.JAC_TEST_INSTALL_DEBUGPY), env.VSCODE_EXECUTABLE, user_data
        )
    };
    if env.VSCODE_EXECUTABLE {
        options["vscodeExecutablePath"] = env.VSCODE_EXECUTABLE;
    }
    # A failed run rejects; Node then exits non-zero, which is what CI needs.
    await runTests(options);
}

with entry {
    main();
}
