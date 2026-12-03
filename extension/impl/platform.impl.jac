impl is_windows -> bool {
    return platform == "win32";
}

impl is_mac -> bool {
    return platform == "darwin";
}

impl jac_exe_name -> str {
    return "jac.exe" if is_windows() else "jac";
}

impl neojac_exe_name -> str {
    return "neojac.exe" if is_windows() else "neojac";
}

impl python_exe_name -> str {
    return "python.exe" if is_windows() else "python";
}

impl env_bin_dir -> str {
    return "Scripts" if is_windows() else "bin";
}

impl home_dir -> str {
    h: str = env.HOME or env.USERPROFILE or homedir() or "";
    return h;
}

impl path_dirs -> list[str] {
    raw: str = env.PATH or env.Path or "";
    seen: list[str] = [];
    for d in raw.split(delimiter) {
        if d and d not in seen {
            seen.append(d);
        }
    }
    return seen;
}

impl expand_home(p: str) -> str {
    text = p.strip();
    if text == "~" {
        return home_dir();
    }
    if text.startswith("~/") or text.startswith("~\\") {
        return join(home_dir(), text[2:]);
    }
    return text;
}

impl is_absolute_path(p: str) -> bool {
    return isAbsolute(p);
}

impl tildify(p: str) -> str {
    home = home_dir();
    if home and (p == home or p.startswith(home + sep)) {
        return "~" + p[len(home):];
    }
    return p;
}

impl file_exists(p: str) -> bool {
    try {
        await access(p);
        return True;
    } except Exception {
        return False;
    }
}

impl is_file(p: str) -> bool {
    try {
        info: any = await stat(p);
        return info.isFile();
    } except Exception {
        return False;
    }
}

impl real_path(p: str) -> str {
    try {
        return await realpath(p);
    } except Exception {
        return p;
    }
}

impl command_names(name: str) -> list[str] {
    if not is_windows() or "." in name {
        return [name];
    }
    exts: str = env.PATHEXT or ".COM;.EXE;.BAT;.CMD";
    return [name + ext.lower() for ext in exts.split(";") if ext];
}

impl which(name: str) -> str | None {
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
