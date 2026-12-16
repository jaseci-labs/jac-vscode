"""Builds the extension: compiles each space, bundles with esbuild, writes package.json and the VSIX."""

import json;
import os;
import shutil;
import subprocess;
import sys;
import tomllib;

glob ROOT = os.getcwd(),
     EMIT_DIR = os.path.join(ROOT, ".jac", "emit"),
     NODE_MODULES = os.path.join(ROOT, "node_modules"),
     ESBUILD = os.path.join(NODE_MODULES, ".bin", "esbuild"),
     VSCE = os.path.join(NODE_MODULES, ".bin", "vsce"),
     STAGE = os.path.join(ROOT, "build", "extension");

def fail(msg: str);

def emit(space: str);

def bundle(space: str, module: str, outfile: str, minify: bool, browser: bool = False);

glob VENDOR_FILES = [
    ("vscode-oniguruma", "release/onig.wasm", "onig.wasm"),
    ("vis-network", "standalone/umd/vis-network.min.js", "vis-network.min.js"),
];

def copy_vendor;

glob STATIC_FILES = ["assets", "syntaxes", "README.md", "docs/CHANGELOG.md", "LICENSE"];

def copy_static;

def write_json(name: str, data: any);
def write_manifest;

def package_vsix;

with entry {
    if not os.path.isfile(ESBUILD) {
        fail("esbuild is not installed; run neojac install");
    }
    package = "--package" in sys.argv;
    minify = package or "--minify" in sys.argv;
    with_tests = "--tests" in sys.argv;
    for stale in [EMIT_DIR, STAGE] {
        if os.path.isdir(stale) {
            shutil.rmtree(stale);
        }
    }
    emit("ext");
    emit("web");
    emit("archweb");
    emit("appweb");
    bundle("ext", "extension/main", os.path.join(STAGE, "out", "extension.js"), minify);
    bundle("web", "extension/webview/main", os.path.join(STAGE, "out", "webview.js"), minify, True);
    bundle(
        "archweb",
        "extension/webview/arch_main",
        os.path.join(STAGE, "out", "architecture.js"),
        minify,
        True,
    );
    bundle(
        "appweb", "extension/webview/app_main", os.path.join(STAGE, "out", "app.js"), minify, True
    );
    if with_tests {
        out = os.path.join(ROOT, "out", "tests");
        for space in ["unit", "integration", "suite", "stub"] {
            emit(space);
        }
        bundle("unit", "tests/unit/run_unit", os.path.join(out, "unit", "run_unit.js"), False);
        bundle(
            "integration",
            "tests/integration/run_integration",
            os.path.join(out, "integration", "run_integration.js"),
            False,
        );
        bundle(
            "suite", "tests/integration/suite", os.path.join(out, "integration", "suite.js"), False
        );
        bundle(
            "stub",
            "tests/unit/vscode_stub",
            os.path.join(out, "unit", "node_modules", "vscode", "index.js"),
            False,
        );
    }
    copy_vendor();
    copy_static();
    write_manifest();
    print("built build/extension");
    if package {
        package_vsix();
    }
}
