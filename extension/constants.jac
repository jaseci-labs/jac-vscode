"""Command ids, setting keys and names the rest of the extension shares."""

glob TERMINAL_NAME = "Jac Terminal",
     CONFIG_SECTION = "jaclang-extension",
     ENV_STATE_KEY = "jacEnvPath",
     ENV_HISTORY_KEY = "jacEnvHistory",
     ENV_HISTORY_MAX = 20,
     INSTALL_URL = "https://www.jac-lang.org/learn/installation/",
     LSP_ID = "jacLanguageServer",
     LSP_NAME = "Jac Language Server";

glob CMD_RUN_FILE = "jaclang-extension.runCurrentFile",
     CMD_SERVE_FILE = "jaclang-extension.serveCurrentFile",
     CMD_DEBUG_FILE = "jaclang-extension.debugCurrentFile",
     CMD_SELECT_ENV = "jaclang-extension.selectEnv",
     CMD_TOGGLE_DEV_MODE = "jaclang-extension.toggleDeveloperMode",
     CMD_RESTART_LSP = "jaclang-extension.restartLanguageServer",
     CMD_GET_JAC_PATH = "extension.jaclang-extension.getJacPath",
     CMD_GET_PYTHON_PATH = "extension.jaclang-extension.getPythonPath",
     CMD_VISUALIZE = "jaclang-extension.visualizeGraph",
     CMD_INSPECT_SCOPES = "jaclang-extension.inspectTokenScopes",
     CMD_LINTFIX_FORMAT = "jac.lintfixFormat",
     CMD_SHOW_ARCHITECTURE = "jaclang-extension.showArchitecture",
     CMD_SHOW_APP = "jaclang-extension.showApp",
     CMD_INSTALL_NEOJAC = "jaclang-extension.installNeojac";
