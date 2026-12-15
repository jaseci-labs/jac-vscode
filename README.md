<div align="center">

<img src="assets/icon.png" alt="Jac" width="120" />

# Jac for VS Code

**The Jac language extension for VS Code, written entirely in Jac.**

Highlighting, a language server, Run and Debug, and a live graph visualizer.<br/>
Every line of the extension is Jac, compiled to JavaScript by neojac.

[![CI](https://github.com/jaseci-labs/jac-vscode/actions/workflows/ci.yml/badge.svg?branch=neojac)](https://github.com/jaseci-labs/jac-vscode/actions/workflows/ci.yml?query=branch%3Aneojac)
![Written in Jac](https://img.shields.io/badge/written%20in-100%25%20Jac-1e415e)
![neojac](https://img.shields.io/badge/neojac-0.6.12-2b7bb9)
![VS Code](https://img.shields.io/badge/VS%20Code-1.96%2B-007ACC?logo=visualstudiocode&logoColor=white)
![License](https://img.shields.io/badge/license-MIT-green)

[Features](#features) · [Compared with the TypeScript version](#compared-with-the-typescript-version) · [Debugging](#debugging) · [Building](#building) · [Bugs fixed](docs/BUGS.md)

This branch builds with neojac 0.6.12. The same extension built with jac 0.40.3 is on the `jac-native` branch.

</div>

---

## Highlights

<table>
<tr>
<td width="33%" valign="top">

### 100% Jac
The extension, its tests, the graph webview and the build script are all Jac. No TypeScript, no hand-written HTML or JS, no `package.json` in the repo.

</td>
<td width="33%" valign="top">

### Debugging
Breakpoints in `.jac` files with the single `jac` binary, pip installs and on Windows. `"type": "jacdebug"` in `launch.json` works.

</td>
<td width="33%" valign="top">

### Live graph view
While paused, see the nodes and edges of your Jac graph for the selected stack frame. It updates in place as you step.

</td>
</tr>
<tr>
<td valign="top">

### Environment picker
Finds every Jac on your machine: global, venv, conda, uv, pipx, pyenv, `jac-<version>` binaries and source builds. Versions load without running `jac`.

</td>
<td valign="top">

### Language server
Diagnostics, hover, go-to-definition, completion and formatting from `jac lsp`, plus Lintfix. Can be switched off and on without a reload.

</td>
<td valign="top">

### neojac support
Select `neojac` and the language server, Run, Serve and Lintfix use it. In a neojac project, Run and Serve find the apps in `archwire.jac` and run `neojac run <app>` or `neojac dev <app>` from the project folder, asking which app when there are several. Debug is jac only. It is listed in its own section with its own version ranking.

</td>
</tr>
</table>

## Features

| Feature | What you get |
|---|---|
| **Syntax highlighting** | `.jac` and `jac.toml`, with file icons, bracket matching and comment toggling |
| **Language server** | Errors as you type, hover, go-to-definition, completion, formatting |
| **Environment picker** | Every Jac install on your machine, newest recommended, version in the status bar |
| **Run / Serve** | Run the current file in a terminal. Serve uses `jac serve` or `jac run --serve`, whichever your Jac has. In a neojac project, runs its app with `neojac run` or `neojac dev` |
| **Debugging** | Breakpoints, stepping and variables through the Python Debugger |
| **Graph visualizer** | Live nodes and edges of the Jac graph while paused |
| **Lintfix** | Fix lint issues and format in one step, even in files with type errors |
| **Token inspector** | Dump the TextMate scopes of the current file (developer mode) |
| **Highlighting-only mode** | Turn the language server off and on, no reload needed |

## Compared with the TypeScript version

It does everything the TypeScript version (2026.11.26) did and fixes 30 of its bugs. Some of them:

| TypeScript version | This version |
|---|---|
| Debug fails with the single `jac` binary and on Windows | Launches jac's own interpreter, works on every install |
| `"type": "jacdebug"` in `launch.json` does nothing | Resolved into a working debug session |
| Won't activate without the Python extension | The Python Debugger is offered only when you first debug |
| Graph always shows the top frame and keeps stale nodes | Follows the selected frame and updates in place |
| vis-network loaded from a CDN with no pinned version or CSP | Bundled locally under a strict CSP |
| Runs `jac --version` on every install at every startup | Reads versions from jac's cache, no subprocess |
| `syntaxHighlightingOnly` needs a window reload | Applied live |
| Lintfix refuses to run on any error | Runs, and warns only about syntax errors |

The full list, with file and line references, is in [docs/BUGS.md](docs/BUGS.md).

## Commands

| Command | What it does |
|---|---|
| `Jac: Select Environment` | Pick the `jac` or `neojac` to use |
| `Jac: Run` / `Jac: Serve` | Run the current file in a terminal, or the project's app with neojac |
| `Jac: Debug` | Debug the current file with the graph visualizer open |
| `Jac: Visualize Graph` | Open the graph visualizer |
| `Jac: Restart Language Server` | Restart `jac lsp` or `neojac lsp` |
| `Lintfix Format` | Apply lint fixes and format |
| `Jac: Toggle Developer Mode` | Show developer commands |
| `Jac: Inspect Token Scopes` | Print TextMate scopes (developer mode) |

## Debugging

Press **F5** on a `.jac` file, or add this to `launch.json`:

```json
{ "type": "jacdebug", "request": "launch", "name": "Jac: Debug Current File", "program": "${file}" }
```

`args`, `cwd`, `env`, `console`, `justMyCode` and `stopOnEntry` are passed through. The first time you debug, the extension offers to install the Python Debugger (`ms-python.debugpy`).

Debugging needs jac. neojac has no Jac debugger yet, so with neojac selected, Debug says so and asks you to pick a jac.

## Settings

| Setting | Default | |
|---|---|---|
| `jaclang-extension.syntaxHighlightingOnly` | `false` | Highlighting only, no language server |
| `jaclang-extension.developerMode` | `false` | Show developer commands |
| `jaclang-extension.showServeCommand` | `false` | Show Serve in the editor title bar |

## Building

You need Node 20+, neojac 0.6.12 and VS Code 1.96+.

```sh
neojac install                      # npm packages from jac.toml
neojac run build -- --package       # builds build/jac.vsix
code --install-extension build/jac.vsix
```

`jac.toml` holds the npm dependencies, the VS Code manifest and the language configurations. `archwire.jac` lists the spaces (the extension, the webview, the test suites and the build script) and which names each module takes from another. The build turns it all into a ready-to-ship extension:

```mermaid
flowchart LR
    A["extension/*.jac"] -->|neojac emit-js| B["JavaScript"]
    B -->|esbuild| C["out/extension.js<br/>out/webview.js"]
    T["jac.toml"] -->|neojac run build| D["package.json<br/>language configs"]
    C --> E["build/jac.vsix"]
    D --> E
```

<details>
<summary><b>Testing</b></summary>

<br/>

376 tests: 356 unit tests in plain Node, and 20 integration tests that drive a real VS Code window.

- The unit tests include 284 grammar cases in `tests/fixtures/grammar_cases.json`, one per scope the grammars must give (or must not give) a token. They came over from the TypeScript version's jest suites; add a case there when you change a grammar.
- The integration tests start the language server and ask it for hover, definitions, the outline and completions, run Lintfix on good and broken files, take the line Run sends to the terminal and run it, stop at a breakpoint and check that the graph panel draws. They do this for `jac`, and again for `neojac` when it is on PATH (skipped otherwise).

```sh
neojac run build -- --tests                   # also builds the suites into out/tests
node out/tests/unit/run_unit.js               # plain Node, with a small vscode stub
node out/tests/integration/run_integration.js # inside VS Code (downloads it unless VSCODE_EXECUTABLE is set)
```

| Variable | |
|---|---|
| `VSCODE_EXECUTABLE` | Use an installed VS Code instead of downloading one |
| `JAC_TEST_BIN` | Folder put first on PATH, so the tests use that `jac` or `neojac` |
| `JAC_TEST_DEBUG_EXTS` | An extensions folder (e.g. `~/.vscode/extensions`) to link the Python Debugger from, which turns on the real breakpoint test |
| `JAC_TEST_INSTALL_DEBUGPY` | Set to `1` to install the Python Debugger into the test instance (what CI does) |
| `JAC_TEST_EXTENSION` | An unpacked `.vsix` to test, instead of `build/extension` |
| `JAC_TEST_GREP` | Run only the tests whose names contain this text; `a\|b` for several |

</details>

<details>
<summary><b>Project layout</b></summary>

<br/>

```
extension/   the extension, in Jac (webview/ is the graph visualizer page)
tests/       unit + integration suites (Jac), fixture workspace
scripts/     build.jac, run as the `build` app
*/impl/      the bodies of the functions declared in the folder above
archwire.jac spaces, apps and imports between modules
jac.toml     npm dependencies, VS Code manifest, language configurations
syntaxes/    TextMate grammars
docs/        BUGS.md, CHANGELOG.md
```

</details>

---

<div align="center">

Built in [Jac](https://www.jac-lang.org/). MIT licensed.

</div>
