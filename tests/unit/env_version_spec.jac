import from ...extension.env_version {
    version_from_dist_info, get_jac_version, clear_version_cache, binary_hash, dev_build_root, version_from_rt_cache
}
import from "fs" { mkdirSync, utimesSync, readFileSync, writeFileSync }
import from "path" { join }
import from "process" { env }
import from ..harness { Suite, expect, expect_eq }
import from .fs_helpers { temp_dir, write_file, fake_venv, fake_dev_build }

glob HASH: str = "feedc0de12345678",
     RT_HASH: str = "abcdabcdabcdabcd";

# A release-style binary: a script that exits before the JACBIN01 trailer.
def fake_release(path: str, says: str, hash: str = HASH) -> str {
    write_file(path, f"#!/bin/sh\necho 'jac {says}'\nexit 0\n", True);
    size_le = "\u0010" + "\u0000" * 7;
    writeFileSync(path, readFileSync(path, "latin1") + "JACBIN01" + size_le + hash + "0" * 48, "latin1");
    return path;
}

def fake_jac_printing(path: str, line: str) -> str {
    return write_file(path, f"#!/bin/sh\necho '{line}'\n", True);
}

def:pub register(suite: Suite) {
    suite.add_case("version: read from jaclang dist-info inside a venv", lambda -> any {
        return check_dist_info();
    });
    suite.add_case("version: dist-info is ignored outside a venv", lambda -> any {
        return check_no_venv();
    });
    suite.add_case("version: falls back to running jac --version", lambda -> any {
        return check_binary();
    });
    suite.add_case("version: cached until the binary changes", lambda -> any {
        return check_cache();
    });
    suite.add_case("version: a zig-out dev build reads its repo's jac.toml", lambda -> any {
        return check_dev_build();
    });
    suite.add_case("version: release binary hash read from its trailer", lambda -> any {
        return check_trailer();
    });
    suite.add_case("version: a binary with no trailer (neojac) is remembered too", lambda -> any {
        return check_memo_no_trailer();
    });
    suite.add_case("version: read from jac's runtime cache, old and new layouts", lambda -> any {
        return check_rt_cache();
    });
    suite.add_case("version: remembered on disk by binary hash, no second subprocess", lambda -> any {
        return check_memo();
    });
}

async def check_dist_info {
    ws = temp_dir();
    jac = fake_venv(join(ws, "env"));
    mkdirSync(join(ws, "env", "lib", "python3.12", "site-packages", "jaclang-0.40.3.dist-info"), {"recursive": True});
    expect_eq(await version_from_dist_info(jac), "0.40.3");
}

async def check_no_venv {
    ws = temp_dir();
    jac = write_file(join(ws, "bin", "jac"), "#!/bin/sh\n", True);
    mkdirSync(join(ws, "lib", "python3.12", "site-packages", "jaclang-0.1.0.dist-info"), {"recursive": True});
    expect_eq(await version_from_dist_info(jac), None);
}

async def check_binary {
    clear_version_cache();
    jac = fake_jac_printing(join(temp_dir(), "jac"), "jac 0.40.3  (Darwin arm64)");
    expect_eq(await get_jac_version(jac), "0.40.3");
}

async def check_cache {
    clear_version_cache();
    jac = fake_jac_printing(join(temp_dir(), "jac"), "jac 0.40.3  (Linux x86_64)");
    expect_eq(await get_jac_version(jac), "0.40.3");
    utimesSync(jac, 1000, 1000);
    expect_eq(await get_jac_version(jac), "0.40.3", "first read at this mtime");
    fake_jac_printing(jac, "jac 0.41.0  (Linux x86_64)");
    utimesSync(jac, 1000, 1000);
    expect_eq(await get_jac_version(jac), "0.40.3", "same mtime keeps the cached value");
    utimesSync(jac, 2000, 2000);
    expect_eq(await get_jac_version(jac), "0.41.0", "after the binary changed");
}

async def check_dev_build {
    clear_version_cache();
    repo = join(temp_dir(), "jaseci");
    jac = fake_dev_build(repo, "0.30.3", "0.30.2");
    expect_eq(dev_build_root(jac), repo);
    expect_eq(dev_build_root("/usr/local/bin/jac"), None);
    expect_eq(await get_jac_version(jac), "0.30.3", "jac.toml wins over the stale binary");
    write_file(join(repo, "jac.toml"), "[project]\nversion = \"0.30.4\"\n");
    expect_eq(await get_jac_version(jac), "0.30.4", "a jac.toml bump shows without rebuilding");
}

async def check_trailer {
    ws = temp_dir();
    expect_eq(await binary_hash(fake_release(join(ws, "jac"), "0.40.3")), HASH);
    expect_eq(await binary_hash(write_file(join(ws, "plain"), "#!/bin/sh\n" + "x" * 100, True)), None);
    expect_eq(await binary_hash(join(ws, "missing")), None);
}

async def check_memo {
    clear_version_cache();
    jac = fake_release(join(temp_dir(), "jac"), "0.40.3");
    expect_eq(await get_jac_version(jac), "0.40.3");
    memo = JSON.parse(readFileSync(join(env.XDG_CACHE_HOME, "jac-vscode", "versions.json"), "utf-8"));
    expect_eq(memo[HASH], "0.40.3", "saved under the hash");
    clear_version_cache();
    fake_release(jac, "9.9.9");
    expect_eq(await get_jac_version(jac), "0.40.3", "answered from disk without running jac");
}

async def check_rt_cache {
    clear_version_cache();
    cache = temp_dir();
    env.JAC_CACHE_HOME = cache;
    try {
        mkdirSync(join(cache, "rt", RT_HASH, "site", "jaclang-0.40.9.dist-info"), {"recursive": True});
        mkdirSync(join(cache, "rt", "0123456789abcdef-28494c9f8f81a7e1", "site", "jaclang-0.37.2.dist-info"), {"recursive": True});
        expect_eq(await version_from_rt_cache(RT_HASH), "0.40.9", "rt/<hash>");
        expect_eq(await version_from_rt_cache("0123456789abcdef"), "0.37.2", "rt/<hash>-<path hash>");
        expect_eq(await version_from_rt_cache("0000000000000000"), None);
        jac = fake_release(join(temp_dir(), "jac"), "1.2.3", RT_HASH);
        expect_eq(await get_jac_version(jac), "0.40.9", "no subprocess when the runtime cache knows it");
    } finally {
        del env.JAC_CACHE_HOME;
    }
}

async def check_memo_no_trailer {
    clear_version_cache();
    neo = fake_jac_printing(join(temp_dir(), "neojac"), "neojac 0.5.6 (macos-aarch64, bede92e3ce4b)");
    utimesSync(neo, 3000, 3000);
    expect_eq(await get_jac_version(neo), "0.5.6");
    clear_version_cache();
    fake_jac_printing(neo, "neojac 9.9.9 (macos-aarch64, bede92e3ce4b)");
    utimesSync(neo, 3000, 3000);
    expect_eq(await get_jac_version(neo), "0.5.6", "same path, size and mtime: answered from disk");
    utimesSync(neo, 4000, 4000);
    expect_eq(await get_jac_version(neo), "9.9.9", "a changed binary is asked again");
}
