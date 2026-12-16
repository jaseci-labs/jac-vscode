impl release_asset(version: str, os_name: str, cpu: str) -> str {
    machine = {"x64": "x86_64", "arm64": "aarch64"}.get(cpu, "");
    if not machine {
        return "";
    }
    if os_name == "linux" {
        return f"neojac-{version}-linux-{machine}.gz";
    }
    if os_name == "darwin" and machine == "aarch64" {
        return f"neojac-{version}-macos-aarch64.gz";
    }
    return "";
}

impl neojac_bin_dir -> str {
    chosen: str = env.NEOJAC_BIN_DIR or "";
    return chosen or join(home_dir(), ".local", "bin");
}

impl fetch_text(url: str) -> str {
    response: any = await js_global("fetch")(url);
    if not response.ok {
        raise Exception(f"{url} answered {response.status}");
    }
    body: str = await response.text();
    return body.strip();
}

impl Download.postinit {
    self.hash = createHash("sha256");
}

impl Download.take(chunk: any) {
    self.hash.update(chunk);
    self.received += chunk.length;
    if self.received - self.reported >= PROGRESS_STEP_BYTES or self.received == self.total {
        self.reported = self.received;
        self.on_progress(self.received, self.total);
    }
}

impl download_neojac(on_progress: any) -> str {
    version = await fetch_text(f"{NEOJAC_RELEASES}/latest/download/neojac-version.txt");
    if version.startswith("v") {
        version = version[1:];
    }
    asset = release_asset(version, js_global("process").platform, arch);
    if not asset {
        raise Exception("neojac has no release for this machine.");
    }
    url = f"{NEOJAC_RELEASES}/download/v{version}/{asset}";
    expected = (await fetch_text(url + ".sha256")).split()[0];
    response: any = await js_global("fetch")(url);
    if not response.ok or not response.body {
        raise Exception(f"Downloading neojac {version} failed: {response.status}");
    }
    dir = neojac_bin_dir();
    await mkdir(dir, {"recursive": True});
    packed = join(dir, f".neojac.{pid}.gz");
    fresh = join(dir, f".neojac.{pid}");
    target = join(dir, "neojac");
    download = Download(
        on_progress=on_progress, total=int(response.headers.get("content-length") or 0)
    );
    try {
        source: any = Readable.fromWeb(response.body);
        source.on("data", lambda (chunk: any) { download.take(chunk); });
        await pipeline(source, createWriteStream(packed));
        if download.hash.digest("hex") != expected {
            raise Exception("The download did not match its checksum.");
        }
        await pipeline(
            createReadStream(packed), createGunzip(), createWriteStream(fresh, {"mode": 493})
        );
        await rename(fresh, target);
    } finally {
        await rm(packed, {"force": True});
        await rm(fresh, {"force": True});
    }
    check: any = await run_file(target, ["--version"], 20000);
    if not check.ok {
        raise Exception(
            f"neojac was put at {target} but does not run here: {check.stderr or check.error}"
        );
    }
    await run_file(target, ["update", "on"], 20000);
    return target;
}

impl install_neojac -> str {
    if is_windows() {
        action = await window.showInformationMessage(
            "Install neojac for Windows with its setup program, then choose it with Jac: Select "
            "Environment.",
            "Download neojac",
        );
        if action {
            vsenv.openExternal(Uri.parse(NEOJAC_WINDOWS_SETUP));
        }
        return "";
    }
    if not release_asset("", js_global("process").platform, arch) {
        action = await window.showInformationMessage(
            "neojac has no release for this machine.", "neojac.dev"
        );
        if action {
            vsenv.openExternal(Uri.parse(NEOJAC_SITE));
        }
        return "";
    }
    try {
        installed: str = await window.withProgress(
            {"location": ProgressLocation.Notification, "title": "Installing neojac"},
            lambda (progress: any) -> any {
                shown: list[float] = [0.0];
                return start_task(
                    download_neojac(
                        lambda (received: int, total: int) {
                            mb = js_global("Math").round(received / 1048576);
                            if total {
                                share = (100 * received) / total;
                                progress.report({
                                    "message": f"{mb} of "
                                        f"{js_global('Math').round(total / 1048576)} MB",
                                    "increment": share - shown[0],
                                });
                                shown[0] = share;
                            } else {
                                progress.report({"message": f"{mb} MB"});
                            }
                        },
                    ),
                );
            },
        );
        window.showInformationMessage(
            "neojac is installed. It collects anonymous usage statistics; `neojac telemetry off` "
            "turns that off.",
        );
        return installed;
    } except Exception as e {
        window.showErrorMessage(f"neojac could not be installed: {e}");
        return "";
    }
}
