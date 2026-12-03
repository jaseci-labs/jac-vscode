import from "path" { join, dirname, basename }
import from "process" { env }
import from "node:buffer" { Buffer }
import from "fs/promises" { readdir, stat, readFile, writeFile, mkdir, open }
import from .platform { is_windows, is_mac, file_exists, home_dir, expand_home }
import from .proc { run_file }
import from .versions { parse_version_output }

glob DIST_PREFIX: str = "jaclang-",
     DIST_SUFFIX: str = ".dist-info",
     TOML_VERSION_RE: any = new(RegExp, "^version\\s*=\\s*\"([^\"]+)\"", "m"),
     TRAILER_SIZE: int = 80,
     TRAILER_MAGIC: str = "JACBIN01",
     VERSION_TIMEOUT_MS: int = 30000;

# path -> {"mtime": number, "version": str | None}, so the QuickPick does not re-spawn every jac.
glob version_cache: dict[str, any] = {};

# Binary hash -> version, kept on disk so a restart needs no subprocess.
glob memo: any = None;

def dist_info_version(entries: list[str]) -> any {
    for name in entries {
        if name.startswith(DIST_PREFIX) and name.endswith(DIST_SUFFIX) {
            return name[len(DIST_PREFIX):len(name) - len(DIST_SUFFIX)];
        }
    }
    return None;
}

async def list_dir(p: str) -> list[str] {
    try {
        return await readdir(p);
    } except Exception {
        return [];
    }
}

# Fast path for venv/conda installs: read jaclang-<ver>.dist-info, no subprocess.
# Only inside a real env (pyvenv.cfg), since a bin dir like ~/.local/bin can sit next to an unrelated jaclang.
async def:pub version_from_dist_info(jac_path: str) -> any {
    env_root = dirname(dirname(jac_path));
    if not await file_exists(join(env_root, "pyvenv.cfg")) {
        return None;
    }
    if is_windows() {
        return dist_info_version(await list_dir(join(env_root, "Lib", "site-packages")));
    }
    lib_dir = join(env_root, "lib");
    for py in await list_dir(lib_dir) {
        if not py.startswith("python") {
            continue;
        }
        for pkg_dir in ["site-packages", "dist-packages"] {
            found = dist_info_version(await list_dir(join(lib_dir, py, pkg_dir)));
            if found {
                return found;
            }
        }
    }
    return None;
}

async def:pub version_from_binary(jac_path: str) -> any {
    r: any = await run_file(jac_path, ["--version"], VERSION_TIMEOUT_MS);
    return parse_version_output(r.stdout + "\n" + r.stderr);
}

# neojac is a separate compiler with its own version series: never ranked against jac.
def:pub is_neojac(jac_path: str) -> bool {
    return basename(jac_path).lower().startswith("neojac");
}

# A source build at <repo>/zig-out/bin/jac; returns <repo>.
def:pub dev_build_root(jac_path: str) -> any {
    bin_dir = dirname(jac_path);
    out_dir = dirname(bin_dir);
    if basename(bin_dir) == "bin" and basename(out_dir) == "zig-out" {
        return dirname(out_dir);
    }
    return None;
}

# A dev binary keeps the version it was built with; the repo's jac.toml has the live one.
async def:pub version_from_jac_toml(repo: str) -> any {
    try {
        text: str = await readFile(join(repo, "jac.toml"), "utf-8");
        m: any = TOML_VERSION_RE.exec(text);
        return m[1] if m else None;
    } except Exception {
        return None;
    }
}

# Release binaries end with JACBIN01 | payload_len u64 | sha256 hex; the first 16 hex chars identify the build.
async def:pub binary_hash(jac_path: str) -> any {
    fh: any = None;
    try {
        fh = await open(jac_path, "r");
        info: any = await fh.stat();
        if info.size < TRAILER_SIZE {
            return None;
        }
        buf: any = Buffer.alloc(TRAILER_SIZE);
        await fh.read(buf, 0, TRAILER_SIZE, info.size - TRAILER_SIZE);
        if buf.toString("latin1", 0, 8) != TRAILER_MAGIC {
            return None;
        }
        return buf.toString("latin1", 16, 32);
    } except Exception {
        return None;
    } finally {
        if fh {
            await fh.close();
        }
    }
}

def memo_file -> str {
    base: str = env.XDG_CACHE_HOME or join(home_dir(), ".cache");
    return join(base, "jac-vscode", "versions.json");
}

async def load_memo -> any {
    if memo == None {
        try {
            memo = JSON.parse(await readFile(memo_file(), "utf-8"));
        } except Exception {
            memo = {};
        }
    }
    return memo;
}

async def remember(hash: str, version: str) {
    data = await load_memo();
    data[hash] = version;
    try {
        await mkdir(dirname(memo_file()), {"recursive": True});
        await writeFile(memo_file(), JSON.stringify(data));
    } except Exception {}
}

# Where jac unpacks each binary's runtime, newest layout first (JAC_CACHE_HOME > XDG > platform default).
def:pub jac_cache_roots -> list[str] {
    home = home_dir();
    roots: list[str] = [];
    if env.JAC_CACHE_HOME {
        roots.append(expand_home(env.JAC_CACHE_HOME));
    }
    if env.XDG_CACHE_HOME {
        roots.append(join(env.XDG_CACHE_HOME, "jac"));
    }
    if is_mac() {
        roots.append(join(home, "Library", "Caches", "jac"));
    }
    roots.append(join(home, ".cache", "jac"));
    return roots;
}

# A binary that has run once left rt/<hash16>[-<path hash>]/site/jaclang-<ver>.dist-info behind.
async def:pub version_from_rt_cache(hash: str) -> any {
    for cache_root in jac_cache_roots() {
        rt_dir = join(cache_root, "rt");
        for name in await list_dir(rt_dir) {
            if name == hash or name.startswith(hash + "-") {
                found = dist_info_version(await list_dir(join(rt_dir, name, "site")));
                if found {
                    return found;
                }
            }
        }
    }
    return None;
}

# Keyed by the trailer hash; binaries without one (neojac) by path, size and mtime.
async def release_version(jac_path: str) -> any {
    hash = await binary_hash(jac_path);
    key = hash;
    if not key {
        try {
            info: any = await stat(jac_path);
            key = f"{jac_path}|{info.size}|{info.mtimeMs}";
        } except Exception {
            key = None;
        }
    }
    if key {
        data = await load_memo();
        if data[key] {
            return data[key];
        }
    }
    if hash {
        cached = await version_from_rt_cache(hash);
        if cached {
            await remember(hash, cached);
            return cached;
        }
    }
    version = await version_from_binary(jac_path);
    if key and version {
        await remember(key, version);
    }
    return version;
}

async def mtime_of(p: str) -> float {
    try {
        info: any = await stat(p);
        return info.mtimeMs;
    } except Exception {
        return -1;
    }
}

async def:pub get_jac_version(jac_path: str) -> any {
    repo = dev_build_root(jac_path);
    if repo {
        live = await version_from_jac_toml(repo);
        if live {
            return live;
        }
    }
    mtime = await mtime_of(jac_path);
    cached: any = version_cache.get(jac_path);
    if cached and cached["mtime"] == mtime and cached["version"] {
        return cached["version"];
    }
    version = await version_from_dist_info(jac_path) or await release_version(jac_path);
    version_cache[jac_path] = {"mtime": mtime, "version": version};
    return version;
}

def:pub clear_version_cache -> None {
    for k in list(version_cache.keys()) {
        del version_cache[k];
    }
    memo = None;
}
