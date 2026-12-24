# Changelog

## 2026.12.24

Syntax highlighting for imports of C libraries and for newer types and words.

- An import that declares a C library (`import from c { def puts(s: str) -> i32; }`) is highlighted as declarations all the way through; its first line used to be colored as a list of module names.

- A quoted import source, such as `"kernel32.dll"` or `"fs"`, is colored as a string.

- More types are colored as types: `ptr`, `bytearray`, `isize`, `usize`, `complex`, `frozenset` and `object`, and `array`, `simd`, `const` and `held` where a bracket follows.

- `lazy` imports, `do { }` blocks, `capture`, `for shared`, `asm` and `match :cpython` are colored as keywords.

## 2026.12.18

Cursor and Antigravity agents get neojac, and the panels survive a window reload.

- The Architecture and App panels come back when the window reloads, instead of leaving an empty space.

- In Cursor and Antigravity, the editor's own agent gets neojac while neojac is the environment: its MCP tools, its skills and a rule to use them. Cursor takes them through its extension API; in Antigravity the extension writes a neojac plugin pointed at the open project.

## 2026.12.17

Two panels for neojac projects, Architecture and App, and neojac installed in one click.

- Install neojac in one click (`Jac: Install neojac`, and a button in the Architecture and App panels and the no-environment notice): it fetches the latest release, checks its checksum, puts it at `~/.local/bin/neojac` as neojac's installer does, and switches the extension to it. On Windows it links to neojac's setup program.

- App panel for neojac projects (`Jac: Show App`): run an app, open its page inside VS Code, call each of its endpoints from a form and read the reply, and read or copy its OpenAPI document.

- Architecture view for neojac projects (`Jac: Show Architecture`): the layers and modules of `archwire.jac` as a diagram, with the modules that changed marked, a module's changes one click away in the diff editor, and an outline on a module that was just saved.

## 2026.12.16

A clearer Marketplace page: how to install jac or neojac, and what each feature does. The extension itself is unchanged.

## 2026.12.15

The extension is rebuilt from the ground up. Your commands and settings stay the same.

### New

- **neojac support.** Pick neojac in the status bar, and the language server, Run, Serve and Lintfix use it. In a neojac project, Run and Serve start the project's app.
- **Debugging works with the standalone `jac` binary**, including `jac.exe` on Windows. `"type": "jacdebug"` in `launch.json` works too.
- **The graph visualizer follows the stack frame you select** and updates in place as you step.
- **The environment picker finds more installs:** uv tools, pyenv versions, `jac-<version>` binaries and source builds.

### Improved

- The Python extension is no longer required. The Python Debugger is offered the first time you debug.
- The environment picker no longer runs every jac to read its version, so it opens without waiting, and the status bar always shows the version in use.
- Turning **Syntax Highlighting Only** on or off no longer needs a window reload.
- Lintfix now runs on files that have type errors.
- Serve works with newer jac versions that replaced `jac serve` with `jac run --serve`.

### Fixed

29 bugs from the previous version. The full list is in [BUGS.md](https://github.com/jaseci-labs/jac-vscode/blob/main/docs/BUGS.md).

## 2026.11.26 and earlier

See the [GitHub releases](https://github.com/jaseci-labs/jac-vscode/releases).
