# Changelog

## 2026.12.2

First release of the extension written in Jac. Same commands, settings and contributions as the TypeScript version, plus:

- Debugging works with the single `jac` binary and on Windows; `"type": "jacdebug"` in `launch.json` works.
- The Python extension is no longer required to activate; the Python Debugger is offered when you first debug.
- The graph visualizer follows the selected call-stack frame and loads vis-network locally under a strict CSP. Its page script is Jac too, so the whole repo is Jac.
- One config file: `jac.toml` holds the npm dependencies (installed with `neojac install`) and the VS Code manifest; `package.json` is generated at build time, along with the two language configurations, so the repo has no `package.json`, lock file, `.vscodeignore`, `package.nls.json` or `language-configuration*.json`.
- Version detection understands `jac 0.40` output and pre-releases.
- The QuickPick opens instantly, and its title, active item and the status bar always show the same version.
- `zig-out/bin/jac` source builds are found, show the live `jac.toml` version, and are labelled Dev.
- Versions load with no subprocess: read from jac's own runtime cache by binary hash, then remembered on disk.
- neojac support: listed below jac in its own section, with its own version ranking; language server, Run, Serve and Lintfix work with it. In a project, Run and Serve run the app from `archwire.jac` (`neojac run <app>`, `neojac dev <app>`); Debug explains that it is jac only.
- The environment list also finds `jac-<version>` binaries, uv/pipx tools, pyenv, `~/.local/share/<app>/venv`, and envs you picked in other projects. Caches are warmed at startup, so the first QuickPick is instant.
- `syntaxHighlightingOnly` applies live; developer-mode toggle respects workspace settings.
- Serve uses `jac run --serve` when `jac serve` is gone.
- Lintfix runs on files with type errors.

See [BUGS.md](BUGS.md) for the full list.
