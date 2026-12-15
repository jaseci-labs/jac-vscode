# Bugs found while rebuilding the extension

Three lists. The first is bugs in the TypeScript version of this extension (`2026.11.26`, tag `v2026.11.26`) that this rewrite fixes. The second is neojac issues the code works around. The third is bugs in the jac language server that users of jac see through the extension.

## 1. TypeScript version

### Debugging

| Bug | Where | Fix here |
|---|---|---|
| Debug launches debugpy with the `jac` binary as `program`. The single `jac` binary is a Python that ignores `PYTHONPATH`, so debugpy can't load into it, and on Windows `jac.exe` isn't a script at all. | `src/commands/index.ts:38`, `package.json` launch snippets | Ask `jac -c` for its embedded interpreter and `sys.path`, then launch that with `module: jaclang` (`extension/debugger.jac`) |
| The `jacdebug` debug type is declared but nothing resolves it. A `launch.json` using it does nothing. | `package.json:175` | `JacDebugProvider` turns it into a debugpy config |
| `extensionDependencies` on `ms-python.python` blocks activation without it, even for people who never debug | `package.json:266` | Dropped. Debug asks to install `ms-python.debugpy` only when used |
| The visual debugger calls `jaclang.runtimelib.builtin.printgraph`, which was renamed to `jaclang.runtime.builtin` | `src/visual_debugger/visdbg.ts:56` | Try the new module, fall back to the old |
| Graph JSON is parsed with `result.slice(1, -1)`, which breaks on escaped quotes | `src/visual_debugger/visdbg.ts:64` | The graph is base64-encoded in the evaluated expression and decoded here (`extension/impl/visual_debugger.impl.jac`) |
| While the graph is open, it shows error toasts for any debug session, Python or not | `src/visual_debugger/visdbg.ts:35,45,66` | Only Jac/debugpy sessions, and errors show inside the graph view |
| The graph always uses the top frame, not the one selected in Call Stack | `src/visual_debugger/visdbg.ts:40,50` | Uses the selected frame |
| Stale nodes stay after the graph shrinks | `src/visual_debugger/index.html:105-118` | Nodes and edges updated, and stale ones removed, on each update |
| The webview HTML is read from a path that doesn't exist once bundled; `stablize` typo; vis-network loaded from unpkg with no version pin and no CSP | `src/visual_debugger/visdbg.ts:16`, `src/visual_debugger/index.html:7,120` | vis-network bundled into the VSIX (`vendor/vis-network.min.js`), strict CSP with a nonce |

### Environment and version detection

| Bug | Fix here |
|---|---|
| Version regex misses the new `jac 0.40.3  (Darwin arm64)` format, and pre-releases compare as `NaN` | One parser for both formats, a proper pre-release compare |
| Windows: `Lib/site-packages` dist-info is never checked, so every version needs a subprocess | Checks both layouts |
| Symlinked installs show up twice in the QuickPick | De-duplicated by real path |
| With no folder open, discovery walks `process.cwd()`, which is `/` when VS Code starts from the Dock (`src/environment/manager.ts:39`) | Skipped when there's no workspace folder |
| On Windows a bare `jac` setting is never found: PATH lookup doesn't try `.exe`/PATHEXT, and accepts a folder named `jac` (`src/utils/envDetection.ts:210`) | PATHEXT-aware `which`, regular files only |
| A manually entered path isn't marked as "Currently Active" | Marked |
| QuickPick title and status bar show a stale version while the list shows the new one (issue #102) | Title and status bar re-synced from the list once versions load |
| A source build (`zig-out/bin/jac`) is never discovered, and when it is on PATH it is labelled "Global" (PR #101, issue #102) | Live `jac.toml` version, labelled Dev with the repo name |
| `jac --version` runs on every install whenever the picker opens or no environment is saved, and on the saved one at every window start | Version read from jac's runtime cache (`rt/<hash16>/site/jaclang-*.dist-info`, both cache layouts, `~/Library/Caches/jac` on macOS), then remembered in `~/.cache/jac-vscode/versions.json`, keyed by the binary's `JACBIN01` trailer hash |
| Older side-by-side binaries (`jac-0.34.17`), uv tools, pyenv installs and app venvs in `~/.local/share` are never listed | Discovered |
| `jac --version` timeout too short on a cold first run (PR #101 raises it) | 30s |
| `~` shortening uses `startsWith(home)`, so `/Users/bobby` becomes `~by` for user `bob` | Only when followed by a separator |

### Commands and language server

| Bug | Where | Fix here |
|---|---|---|
| Toggle Developer Mode always writes the user setting, so a workspace value hides it and the toggle does nothing | `src/commands/index.ts:69` | Writes where the value is set |
| Lintfix refuses to run on any error, including type errors it could still format | `src/commands/index.ts:103` | Runs, and warns about syntax errors only when nothing changed |
| Serve runs `jac serve`, which no longer exists (now `jac run --serve`) | `src/commands/index.ts:48` | Detects which one the installed jac has |
| `syntaxHighlightingOnly` needs a window reload | `src/extension.ts:47` | Applied live |
| A new output channel per LSP restart; a failed start leaves the client set; a "Jac Language Server started!" popup every time | `src/lsp/lsp_manager.ts:28,40-41` | One channel, client cleared on failure, status bar message |
| The token inspector makes a new output channel per run, leaves `\r` in tokens, and reports tokens with their surrounding spaces (`"  x "` at 1:1-5 instead of `"x"` at 1:3-4) | `src/commands/inspectTokenScopes.ts:69,74,121` | One channel, CRLF split, trimmed tokens with exact columns |
| The jac path is unquoted in the run terminal (breaks on spaces), and the file path is always double-quoted whatever the shell | `src/utils/jacRunner.ts:14` | Shell-aware quoting (POSIX shells, PowerShell, cmd) |
| The visual debugger's debug-session listeners are never disposed | `src/webview/visualDebugger.ts:20,32,44` | All go through `context.subscriptions` |

## 2. neojac (0.6.14, `node` space)

The extension is built with neojac. These are the neojac behaviours the code works around.

| Issue | Effect | Workaround |
|---|---|---|
| A coroutine handed to JS does not start and is not a real `Promise` | `async` work started from an event handler never runs: it is a lazy thenable that only starts when something calls its `then` | `extension/host.jac`: `start_task(c)` wraps it with `Promise.resolve` |
| A plain JS object is not accepted as a `dict` | VS Code values fail where a `dict` is expected | Typed as `any` |
| `C.new(args)` raises AttributeError | Can't construct JS classes the documented way | The free function `new(C, args)` |
| `in` and `**` on a JS object fail | Can't check or copy keys of a parsed JSON object | Copy it first: `{k: v for (k, v) in js_global("Object").entries(o)}` |
| A type-only import (`IGrammar` from vscode-textmate) is emitted as a runtime import and crashes | `SyntaxError` at load | Not imported; typed as `any` |
| `setTimeout` is an unknown name | Compile error with no hint | `js_global("setTimeout")` (in the tests) |
| f-strings emit a redundant `?? "None"` | esbuild warns on every f-string | The build silences that esbuild warning (`--log-override:suspicious-nullish-coalescing=silent`) |
| `None` is `undefined` in JavaScript, so a JSON `null` is not `None`, and reading a field a parsed JSON object lacks as an attribute (`o.b`) raises AttributeError | A missing or `null` field can't be tested with `== None` | `tests/unit/impl/grammar_spec.impl.jac`: `opt(o, key)` reads a field with `Object.hasOwn`, and the cases file leaves out empty fields |

Fixed in neojac, so no workaround needed: `obj.get()` and other method calls on JS objects, `*args` spreading into JS functions, and a `dict` handed to JS arriving as a `Map` (in 0.6.14 it arrives as a plain object; `to_js` in `extension/host.jac` still copies one, which does no harm).

## 3. The jac language server (jac 0.40.3)

Not the extension's bugs, but users see them through it.

| Issue | Effect | Here |
|---|---|---|
| Files sent in one burst of `didOpen` are left unchecked, but for the last | After a server restart, or when VS Code reopens several Jac tabs, hover, definitions and the outline answer nothing in all but one of them until the file is edited | The integration test of these features writes a new file and opens it alone |
| The outline (`textDocument/documentSymbol`) is sometimes empty in a long session while hover and definitions answer | The Outline view and breadcrumbs go blank | The integration test reports a missing jac outline as a warning; it is strict for neojac |
| The server writes its progress to stderr | The output channel shows every line as `✖ Error` | Nothing |

