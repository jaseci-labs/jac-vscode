impl fail(msg: str) {
    print(f"build failed: {msg}", file=sys.stderr);
    sys.exit(1);
}

impl emit(space: str) {
    if subprocess.run(
        ["neojac", "emit-js", space, "-o", os.path.join(EMIT_DIR, space)], cwd=ROOT
    ).returncode
        != 0
    {
        fail(f"could not compile the space {space}");
    }
}

impl bundle(space: str, module: str, outfile: str, minify: bool, browser: bool = False) {
    src = os.path.join(EMIT_DIR, space, module + ".mjs");
    target = ["--format=iife", "--platform=browser", "--target=es2022"]
        if browser
        else ["--format=cjs", "--platform=node", "--target=node20"];
    args = [
        ESBUILD,
        src,
        "--bundle",
        f"--outfile={outfile}",
        "--external:vscode",
        "--log-level=warning",
        "--log-override:suspicious-nullish-coalescing=silent",
        "--alias:@jac/runtime=" + os.path.join(EMIT_DIR, space, "@jac"),
    ]
        + target;
    args.append("--minify" if minify else "--sourcemap");
    if subprocess.run(args, cwd=ROOT).returncode != 0 {
        fail(f"esbuild could not bundle {src}");
    }
}

impl copy_vendor {
    os.makedirs(os.path.join(STAGE, "vendor"), exist_ok=True);
    for (pkg, rel, name) in VENDOR_FILES {
        src = os.path.join(NODE_MODULES, pkg, rel);
        if not os.path.isfile(src) {
            fail(f"{pkg} is not installed; run neojac install");
        }
        shutil.copyfile(src, os.path.join(STAGE, "vendor", name));
    }
}

impl copy_static {
    for name in STATIC_FILES {
        src = os.path.join(ROOT, name);
        dest = os.path.join(STAGE, os.path.basename(name));
        if os.path.isdir(src) {
            shutil.copytree(src, dest);
        } else {
            shutil.copyfile(src, dest);
        }
    }
}

impl write_json(name: str, data: any) {
    with open(os.path.join(STAGE, name), "w") as f {
        f.write(json.dumps(data, indent=2) + "\n");
    }
}

impl write_manifest {
    with open(os.path.join(ROOT, "jac.toml")) as f {
        config = tomllib.loads(f.read());
    }
    project = config["project"];
    manifest: dict[str, any] = {
        "name": project["name"],
        "version": project["version"],
        "description": project["description"],
        "license": project["license"],
    };
    vscode: dict[str, any] = config["vscode"];
    manifest.update(vscode);
    write_json("package.json", manifest);
    for (lang_id, settings) in config["language-configuration"].items() {
        suffix = "" if lang_id == "jac" else f".{lang_id}";
        write_json(f"language-configuration{suffix}.json", settings);
    }
}

impl package_vsix {
    if not os.path.isfile(VSCE) {
        fail("vsce is not installed; run neojac install");
    }
    vsix = os.path.join(ROOT, "build", "jac.vsix");
    if subprocess.run([VSCE, "package", "--no-dependencies", "-o", vsix], cwd=STAGE).returncode
        != 0
    {
        fail("vsce could not package the extension");
    }
}
