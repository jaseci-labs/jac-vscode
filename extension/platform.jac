import from "os" { homedir }
import from "process" { env, platform }
import from "path" { join, delimiter, isAbsolute, sep }
import from "fs/promises" { access, realpath, stat }

def:pub is_windows() -> bool {
    return platform == "win32";
}

def:pub is_mac() -> bool {
    return platform == "darwin";
}

def:pub jac_exe_name() -> str {
    return "jac.exe" if is_windows() else "jac";
}

def:pub neojac_exe_name() -> str {
    return "neojac.exe" if is_windows() else "neojac";
}

def:pub python_exe_name() -> str {
    return "python.exe" if is_windows() else "python";
}

def:pub env_bin_dir() -> str {
    return "Scripts" if is_windows() else "bin";
}

def:pub home_dir() -> str {
    h: str = env.HOME or env.USERPROFILE or homedir() or "";
    return h;
}

def:pub path_dirs() -> list[str] {
    raw: str = env.PATH or env.Path or "";
    seen: list[str] = [];
    for d in raw.split(delimiter) {
        if d and d not in seen {
            seen.append(d);
        }
    }
    return seen;
}

def:pub expand_home(p: str) -> str {
    text = p.strip();
    if text == "~" {
        return home_dir();
    }
    if text.startswith("~/") or text.startswith("~\\") {
        return join(home_dir(), text[2:]);
    }
    return text;
}

def:pub is_absolute_path(p: str) -> bool {
    return isAbsolute(p);
}

def:pub tildify(p: str) -> str {
    home = home_dir();
    if home and (p == home or p.startswith(home + sep)) {
        return "~" + p[len(home):];
    }
    return p;
}

async def:pub file_exists(p: str) -> bool {
    try {
        await access(p);
        return True;
    } except Exception {
        return False;
    }
}

# Only regular files count: a folder named "jac" on PATH is not an interpreter.
async def:pub is_file(p: str) -> bool {
    try {
        info: any = await stat(p);
        return info.isFile();
    } except Exception {
        return False;
    }
}

async def:pub real_path(p: str) -> str {
    try {
        return await realpath(p);
    } except Exception {
        return p;
    }
}

# Windows finds `jac` as jac.exe, jac.cmd, ... using PATHEXT.
def:pub command_names(name: str) -> list[str] {
    if not is_windows() or "." in name {
        return [name];
    }
    exts: str = env.PATHEXT or ".COM;.EXE;.BAT;.CMD";
    return [name + ext.lower() for ext in exts.split(";") if ext];
}

# Finds a bare command name on PATH, the way a shell would.
async def:pub which(name: str) -> str | None {
    for d in path_dirs() {
        for candidate_name in command_names(name) {
            candidate = join(d, candidate_name);
            if await is_file(candidate) {
                return candidate;
            }
        }
    }
    return None;
}
