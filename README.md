<p align="center">
  <img src="https://raw.githubusercontent.com/jaseci-labs/jac-vscode/main/assets/icon.png" alt="Jac" width="96" />
</p>

<h1 align="center">Jac for VS Code</h1>

<p align="center">
  Language support for <a href="https://www.jaclang.org">Jac</a>: errors as you type, hover, go-to-definition,<br/>
  completion, formatting, Run, Debug and a live graph view. Works with <b>jac</b> and <b>neojac</b>.
</p>

## Getting started

**1. Install Jac** if you don't have it. Either one works.

**jac** (macOS and Linux; on Windows, use WSL):

```sh
curl -fsSL https://raw.githubusercontent.com/jaseci-labs/jaseci/main/scripts/install.sh | bash
```

**neojac** (macOS and Linux; on Windows, run the setup program from the [neojac releases](https://github.com/jaseci-labs/neojac/releases/latest)):

```sh
curl -fsSL https://github.com/jaseci-labs/neojac/releases/latest/download/install.sh | bash
```

Or skip this step: when no Jac is found, the extension offers **Install neojac**, which downloads and installs it for you. **Jac: Install neojac** does the same at any time.

**2. Open a `.jac` file.** The extension finds your Jac and shows its version in the status bar. That's it.

## Features

### Errors as you type

Problems are underlined as you write, with the message on hover and in the Problems panel.

<img src="https://raw.githubusercontent.com/jaseci-labs/jac-vscode/main/docs/images/errors.png" alt="An unknown name underlined in red, with its error message" width="560" />

### Hover, go to definition, completion

Hover over a name to see its type. `Ctrl`+click (`Cmd`+click on a Mac) jumps to where it's defined.

<img src="https://raw.githubusercontent.com/jaseci-labs/jac-vscode/main/docs/images/hover.png" alt="Hovering over a function call shows its signature" width="560" />

### Pick your Jac

The extension finds jac and neojac on your PATH and in the usual install folders, and jac in virtual environments, conda, uv, pipx and pyenv. Click the version in the status bar, or run **Jac: Select Environment**, to switch.

<img src="https://raw.githubusercontent.com/jaseci-labs/jac-vscode/main/docs/images/environment-picker.png" alt="The environment picker listing neojac and two jac versions" width="640" />

### Run and Serve

Click ▷ in the editor's title bar to run the current file. In a neojac project, it runs the project's app instead, and asks which one if there are several. **Jac: Serve** serves the file with jac. In a neojac project, it starts the app with `neojac dev`, which rebuilds and restarts it as you edit.

### Debug, with a live graph

Choose **Debug** from the ▷ menu, or press **F5**. Set breakpoints, step, and inspect variables. **Debug** also opens a graph view next to your code (with F5, run **Jac: Visualize Graph**): while paused, it shows the nodes and edges of your Jac graph and updates as you step.

The first time you debug, the extension offers to install the Python Debugger, which it needs. Debugging needs **jac**: neojac compiles to native code, which the Python Debugger can't step through.

To set arguments or a working folder, add this to `.vscode/launch.json`:

```json
{
  "type": "jacdebug",
  "request": "launch",
  "name": "Debug Jac file",
  "program": "${file}",
  "args": []
}
```

`cwd`, `env`, `console`, `justMyCode` and `stopOnEntry` work too.

### See a neojac project's architecture

In a neojac project, run **Jac: Show Architecture**. It draws the layers and modules of `archwire.jac` as a diagram and marks the modules that changed on your branch. Click a module to see its changes, and hover over one to see what it is for and what it takes and gives.

### Run a neojac app and try its calls

In a neojac project, run **Jac: Show App**. **Run** starts the app on a free port, **Open page** shows its page inside VS Code, and every call the app serves gets a form and a **Call** button, with the reply shown under it, much like FastAPI's docs page. Calls that need a signed-in user take a session token. The OpenAPI tab shows the document the build wrote, ready to copy. Closing the panel stops the app.

Both panels need neojac. Without it, they offer an **Install neojac** button; the extension switches to neojac once it is in place.

### neojac for the agent in Cursor and Antigravity

In Cursor and Antigravity, the extension also gives the editor's own agent neojac while neojac is the environment: neojac's MCP tools (its docs, and the project's architecture, files and checks), its skills, and a rule to use them. Nothing to set up. In Antigravity this is a plugin at `~/.gemini/config/plugins/neojac`, pointed at the open neojac project; with two open, the last one opened wins. Uninstalling the extension leaves that folder behind; delete it to remove it.

### Lintfix

Right-click in a `.jac` file and choose **Lintfix Format** to fix lint issues and format the file in one step.

## Settings

| Setting | What it does |
|---|---|
| `jaclang-extension.syntaxHighlightingOnly` | Highlighting only: turns off the language server, and hides the status bar version and the Run and Debug buttons |
| `jaclang-extension.showServeCommand` | Adds a Serve button to the editor's title bar |
| `jaclang-extension.developerMode` | Shows **Jac: Restart Language Server** in the title bar and **Jac: Inspect Token Scopes** in the Command Palette |

## Troubleshooting

**No errors or hover:** check that the status bar shows a Jac version. If it doesn't, run **Jac: Select Environment**.

**With jac, some files get no errors or hover after VS Code reopens several Jac tabs at once:** jac's language server only checks the last file opened in a burst. Make any edit in the file, or close and reopen it. neojac isn't affected.

**Anything else:** [open an issue](https://github.com/jaseci-labs/jac-vscode/issues) with your Jac version and what the **Jac Language Server** channel of the Output panel shows.

---

<p align="center">
  <a href="https://github.com/jaseci-labs/jac-vscode/blob/main/docs/CHANGELOG.md">Changelog</a> ·
  <a href="https://github.com/jaseci-labs/jac-vscode/blob/main/docs/DEVELOPING.md">Contributing</a> ·
  <a href="https://github.com/jaseci-labs/jac-vscode/blob/main/LICENSE">MIT License</a>
</p>
