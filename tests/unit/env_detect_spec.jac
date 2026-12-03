import from ...extension.env_detect { discover_environments, validate_jac_executable, jac_in_env }
import from "fs" { symlinkSync, mkdirSync }
import from "path" { join, delimiter }
import from "process" { env }
import from ..harness { Suite, expect, expect_eq }
import from .fs_helpers { temp_dir, write_file, fake_venv, fake_dev_build }

def workspace_paths(envs: list[any]) -> list[str] {
    return sorted([e.path for e in envs if e.kind == "workspace"]);
}

def:pub register(suite: Suite) {
    suite.add_case("discovery: finds venvs in the workspace, two levels deep", lambda -> any {
        return check_workspace_venvs();
    });
    suite.add_case("discovery: a folder without pyvenv.cfg is not a venv", lambda -> any {
        return check_no_pyvenv();
    });
    suite.add_case("discovery: skips node_modules and .git", lambda -> any {
        return check_skips();
    });
    suite.add_case("discovery: a symlinked jac shows up once", lambda -> any {
        return check_symlink_dedup();
    });
    suite.add_case("discovery: finds zig-out dev builds as Dev, not Global", lambda -> any {
        return check_dev_builds();
    });
    suite.add_case("discovery: side-by-side jac-<version> binaries on PATH", lambda -> any {
        return check_versioned();
    });
    suite.add_case("discovery: neojac and neojac-<version> next to jac", lambda -> any {
        return check_neojac();
    });
    suite.add_case("discovery: uv/pipx tools, app venvs and pyenv under home", lambda -> any {
        return check_home_stores();
    });
    suite.add_case("discovery: envs used before are listed as recent", lambda -> any {
        return check_used_before();
    });
    suite.add_case("discovery: validates absolute paths and PATH names", lambda -> any {
        return check_validate();
    });
}

async def check_workspace_venvs {
    ws = temp_dir();
    top = fake_venv(join(ws, ".venv"));
    nested = fake_venv(join(ws, "services", "api-env"));
    fake_venv(join(ws, "a", "b", "too-deep"));
    expect_eq(workspace_paths(await discover_environments([ws])), sorted([top, nested]));
}

async def check_no_pyvenv {
    ws = temp_dir();
    write_file(join(ws, "tools", "bin", "jac"), "#!/bin/sh\n", True);
    expect_eq(workspace_paths(await discover_environments([ws])), []);
    expect_eq(await jac_in_env(join(ws, "tools")), join(ws, "tools", "bin", "jac"));
}

async def check_skips {
    ws = temp_dir();
    fake_venv(join(ws, "node_modules", "env"));
    fake_venv(join(ws, ".git", "env"));
    expect_eq(workspace_paths(await discover_environments([ws])), []);
}

async def check_symlink_dedup {
    ws = temp_dir();
    real = fake_venv(join(ws, "real"));
    linked = join(ws, "linked");
    write_file(join(linked, "pyvenv.cfg"), "");
    mkdirSync(join(linked, "bin"), {"recursive": True});
    symlinkSync(real, join(linked, "bin", "jac"));
    found = workspace_paths(await discover_environments([ws]));
    expect_eq(len(found), 1, "workspace envs");
}

async def check_validate {
    ws = temp_dir();
    jac = fake_venv(join(ws, "env"));
    expect(await validate_jac_executable(jac), "an existing absolute path is valid");
    expect(not await validate_jac_executable(join(ws, "missing", "jac")), "a missing path is invalid");
    expect(not await validate_jac_executable(""), "an empty path is invalid");
    expect(await validate_jac_executable("node"), "a name on PATH is valid");
    expect(not await validate_jac_executable("surely-not-a-real-command-xyz"), "an unknown name is invalid");
}

async def check_dev_builds {
    ws = temp_dir();
    top = fake_dev_build(ws, "0.30.3");
    nested = fake_dev_build(join(ws, "jaseci"), "0.40.3");
    fake_dev_build(join(ws, "a", "b"), "0.1.0");
    found = await discover_environments([ws]);
    expect_eq(sorted([e.path for e in found if e.kind == "dev"]), sorted([top, nested]));
}

async def with_env(key: str, value: str, body: any) -> any {
    old = env[key];
    env[key] = value;
    try {
        return await body();
    } finally {
        env[key] = old;
    }
}

async def check_versioned {
    bin = temp_dir();
    jac = write_file(join(bin, "jac"), "#!/bin/sh\n", True);
    old = write_file(join(bin, "jac-0.34.17"), "#!/bin/sh\n", True);
    write_file(join(bin, "jac-helper"), "#!/bin/sh\n", True);
    write_file(join(bin, "jachammer"), "#!/bin/sh\n", True);
    found = await with_env("PATH", bin + delimiter + env.PATH, lambda -> any { return discover_environments([]); });
    paths = [e.path for e in found];
    expect(jac in paths and old in paths, "jac and jac-0.34.17");
    expect(join(bin, "jac-helper") not in paths and join(bin, "jachammer") not in paths, "only jac-<version>");
}

async def check_home_stores {
    home = temp_dir();
    uv = fake_venv(join(home, ".local", "share", "uv", "tools", "jaclang"));
    app = fake_venv(join(home, ".local", "share", "jaccoder", "venv"));
    pyenv = write_file(join(home, ".pyenv", "versions", "3.12.4", "bin", "jac"), "#!/bin/sh\n", True);
    found = await with_env("HOME", home, lambda -> any { return discover_environments([]); });
    paths = [e.path for e in found];
    expect(uv in paths, "uv tool");
    expect(app in paths, "~/.local/share/<app>/venv");
    expect(pyenv in paths, "pyenv version");
}

async def check_used_before {
    other_project = fake_venv(join(temp_dir(), ".venv"));
    found = await discover_environments([], [other_project, join(temp_dir(), "gone", "jac")]);
    expect_eq([e.path for e in found if e.kind == "recent"], [other_project], "kept only if it still exists");
}

async def check_neojac {
    bin = temp_dir();
    neo = write_file(join(bin, "neojac"), "#!/bin/sh\n", True);
    old = write_file(join(bin, "neojac-0.5.5"), "#!/bin/sh\n", True);
    write_file(join(bin, "neojack"), "#!/bin/sh\n", True);
    found = await with_env("PATH", bin + delimiter + env.PATH, lambda -> any { return discover_environments([]); });
    paths = [e.path for e in found];
    expect(neo in paths and old in paths, "neojac and neojac-0.5.5");
    expect(join(bin, "neojack") not in paths, "only exact names");
}
