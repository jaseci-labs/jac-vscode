# Changelog

## Unreleased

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
