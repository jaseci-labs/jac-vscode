# Developing the Jac extension

The extension is written in Jac and built with [neojac](https://github.com/jaseci-labs/neojac). There's no TypeScript and no `package.json` in the repo: `jac.toml` holds the npm dependencies, the VS Code manifest and the language configurations, and the build writes `package.json` from it.

## Project layout

```
extension/    the extension (webview/ is the graph visualizer page)
tests/        unit and integration suites, and the fixture workspace
scripts/      build.jac, run as the `build` app
*/impl/       the bodies of the functions declared in the folder above
archwire.jac  spaces, apps and the imports between modules
jac.toml      npm dependencies, VS Code manifest, language configurations
syntaxes/     TextMate grammars (also used by GitHub's Linguist: keep their paths)
docs/         BUGS.md, CHANGELOG.md, this file
```

## Building

You need Node 20+, neojac 0.6.14 and VS Code 1.96+.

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

## Testing

394 tests: 372 unit tests in plain Node, and 22 integration tests that drive a real VS Code window.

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

## Releasing

1. Go to **Actions → Create Release PR**, click **Run workflow** and enter the new version (for example `2026.12.15`). It opens a PR that changes the version in `jac.toml`.
2. Add the new version to `docs/CHANGELOG.md` in that PR, then merge it.
3. Go to **Actions → Release VSCE Extension** and click **Run workflow** on `main`. It builds with neojac, publishes to the VS Code Marketplace and OpenVSX, and creates a GitHub release with the VSIX.

`README.md` and `docs/CHANGELOG.md` are what users see on the Marketplace, so keep them about using the extension.
