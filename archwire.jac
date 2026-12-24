graph layers {
    """The extension that runs in VS Code, and its webview."""
    layer ext {
        """What every other part stands on: names, VS Code, the system and processes."""
        layer base {
            extension.constants
                | extension.host
                | extension.platform
                | extension.proc
                | extension.versions;
        }

        """Finding, choosing and installing the jac or neojac the extension uses."""
        layer envs {
            extension.env_version
                | extension.env_detect
                | extension.env_manager
                | extension.neojac_install
                | extension.editor_agent;
        }

        """The panels: a program's graph, a project's architecture and its apps."""
        layer panels {
            extension.visual_debugger
                | extension.arch_model
                | extension.arch_layout
                | extension.app_model
                | extension.architecture
                | extension.app_view;
        }

        """Running, debugging, the language server, token scopes and the commands."""
        layer running {
            extension.runner
                | extension.debugger
                | extension.lsp
                | extension.textmate
                | extension.token_inspector
                | extension.commands;
        }

        """The pages the panels show, which run in a webview."""
        layer pages { extension.webview.*; }

        extension.main;
    }

    scripts.build;

    """The unit and integration tests and their harness."""
    layer checks {
        """What the suites are written with: a harness, file helpers, a vscode stub."""
        layer support {
            tests.harness | tests.unit.fs_helpers | tests.unit.vscode_stub;
        }

        """Unit tests of environments, versions, the platform, running and debugging."""
        layer env_specs {
            tests.unit.env_detect_spec
                | tests.unit.env_manager_spec
                | tests.unit.env_version_spec
                | tests.unit.neojac_install_spec
                | tests.unit.platform_spec
                | tests.unit.versions_spec
                | tests.unit.runner_spec
                | tests.unit.debugger_spec;
        }

        """Unit tests of the panels and of the grammars."""
        layer view_specs {
            tests.unit.app_spec
                | tests.unit.architecture_spec
                | tests.unit.visual_debugger_spec
                | tests.unit.grammar_spec
                | tests.unit.textmate_spec;
        }

        """The tests that drive a real VS Code window."""
        layer window { tests.integration.run_integration | tests.integration.suite; }

        tests.unit.run_unit;
    }
}

graph spaces {
    space ext: node { entry extension.main; }
    space web: browser { entry extension.webview.main; }
    space archweb: browser { entry extension.webview.arch_main; }
    space appweb: browser { entry extension.webview.app_main; }
    space unit: node { entry tests.unit.run_unit; }
    space integration: node { entry tests.integration.run_integration; }
    space suite: node { entry tests.integration.suite; }
    space stub: node { entry tests.unit.vscode_stub; }
    space build: native { entry scripts.build; }

    app build { run build; }
}

graph import extension {
    constants ++> commands {
        CMD_RUN_FILE,
        CMD_SERVE_FILE,
        CMD_DEBUG_FILE,
        CMD_SELECT_ENV,
        CMD_TOGGLE_DEV_MODE,
        CMD_RESTART_LSP,
        CMD_GET_JAC_PATH,
        CMD_GET_PYTHON_PATH,
        CMD_VISUALIZE,
        CMD_INSPECT_SCOPES,
        CMD_LINTFIX_FORMAT,
    }
    constants ++> architecture { CMD_SHOW_ARCHITECTURE, CMD_INSTALL_NEOJAC }
    host ++> architecture { start_task, to_js }
    proc ++> architecture { run_file }
    platform ++> architecture { which, neojac_exe_name }
    env_version ++> architecture { is_neojac }
    visual_debugger ++> architecture { fill_template }
    arch_model ++> architecture {
        to_architecture,
        build_review,
        module_paths,
        module_file_of,
        MODULE_PREFIX,
    }
    arch_layout ++> architecture { layout_diagram, render_svg, build_tips }
    architecture ++> main { ArchitectureView }
    constants ++> app_view { CMD_SHOW_APP, CMD_INSTALL_NEOJAC }
    host ++> app_view { start_task, to_js }
    proc ++> app_view { run_file }
    visual_debugger ++> app_view { fill_template }
    app_model ++> app_view {
        apps_of,
        http_calls,
        call_body,
        listen_variable,
        listening_url,
        pretty_json,
        render_calls,
        SIGN_IN,
    }
    arch_layout ++> app_model { escape_xml }
    app_view ++> main { AppView }
    host ++> commands { get_setting, update_setting, setting_target }
    env_version ++> commands { is_neojac }
    runner ++> commands { run_in_terminal, serve_args, active_jac_file, run_neojac }
    debugger ++> commands { debug_file, resolve_runtime, refuse_neojac }
    token_inspector ++> commands { TokenInspector }
    constants ++> host { CONFIG_SECTION }
    platform ++> env_version { is_windows, is_mac, file_exists, home_dir, expand_home }
    proc ++> env_version { run_file }
    versions ++> env_version { parse_version_output }
    constants ++> runner { TERMINAL_NAME }
    platform ++> runner { is_windows }
    proc ++> runner { run_file }
    proc ++> debugger { run_file }
    host ++> debugger { start_task, to_js }
    constants ++> debugger { CMD_SELECT_ENV }
    env_version ++> debugger { is_neojac }
    textmate ++> token_inspector { tokenize_content }
    env_version ++> env_detect { dev_build_root }
    platform ++> env_detect {
        is_windows,
        jac_exe_name,
        neojac_exe_name,
        env_bin_dir,
        home_dir,
        path_dirs,
        file_exists,
        is_file,
        real_path,
        is_absolute_path,
        which,
    }
    constants ++> env_manager {
        CMD_SELECT_ENV,
        ENV_STATE_KEY,
        ENV_HISTORY_KEY,
        ENV_HISTORY_MAX,
        INSTALL_URL,
        CMD_INSTALL_NEOJAC,
    }
    platform ++> env_manager {
        jac_exe_name,
        python_exe_name,
        expand_home,
        is_absolute_path,
        tildify,
        is_windows,
        home_dir,
        real_path,
    }
    env_detect ++> env_manager { discover_environments, validate_jac_executable, JacEnv }
    env_version ++> env_manager { get_jac_version, dev_build_root, is_neojac }
    versions ++> env_manager { compare_versions }
    host ++> env_manager { start_task, to_js }
    constants ++> lsp { LSP_ID, LSP_NAME, CMD_SELECT_ENV }
    constants ++> main { CONFIG_SECTION, CMD_INSTALL_NEOJAC }
    platform ++> neojac_install { is_windows, home_dir }
    proc ++> neojac_install { run_file }
    host ++> neojac_install { start_task }
    neojac_install ++> main { install_neojac }
    host ++> editor_agent { to_js }
    proc ++> editor_agent { run_file }
    platform ++> editor_agent { home_dir }
    editor_agent ++> main { EditorAgent }
    env_version ++> main { is_neojac }
    host ++> main { get_setting, start_task, to_js }
    env_manager ++> main { EnvManager }
    env_detect ++> main { validate_jac_executable }
    lsp ++> main { LspManager }
    commands ++> main { Commands }
    debugger ++> main { register_debug_provider }
    visual_debugger ++> main { VisualDebugger }
    constants ++> visual_debugger { CMD_VISUALIZE }
    host ++> visual_debugger { start_task }
    host ++> textmate { start_task }
}

graph import extension.webview {
    graph_view ++> main { GraphView }
    arch_view ++> arch_main { ArchView }
    app_page ++> app_main { AppPage }
}

graph import tests {
    harness ++> integration.suite { Suite, expect, expect_eq, wait_for, sleep, jsobj }
    harness ++> unit.architecture_spec { Suite, expect, expect_eq }
    harness ++> unit.app_spec { Suite, expect, expect_eq }
    harness ++> unit.neojac_install_spec { Suite, expect_eq }
    harness ++> unit.debugger_spec { Suite, expect, expect_eq }
    harness ++> unit.env_detect_spec { Suite, expect, expect_eq }
    harness ++> unit.env_manager_spec { Suite, expect, expect_eq, jsobj }
    harness ++> unit.env_version_spec { Suite, expect_eq }
    harness ++> unit.platform_spec { Suite, expect, expect_eq }
    harness ++> unit.run_unit { Suite }
    harness ++> unit.runner_spec { Suite, expect_eq }
    harness ++> unit.textmate_spec { Suite, expect, expect_eq }
    harness ++> unit.grammar_spec { Suite, expect }
    harness ++> unit.versions_spec { Suite, expect, expect_eq }
    harness ++> unit.visual_debugger_spec { Suite, expect, expect_eq, sleep, jsobj }
}

graph import {
    """The tests read the extension, and the extension reads no test."""
    edge Ext: ext --> checks;
    """Everything in the extension stands on the base, and so do the tests of it."""
    edge Base: base
        --> envs | panels | running | extension.main | checks | env_specs | view_specs | window;
    edge Envs: envs --> panels | running | extension.main | env_specs;
    edge Panels: panels --> extension.main | view_specs | window;
    edge Running: running --> extension.main | env_specs | view_specs;
    edge Pages: pages --> view_specs;
    """The suites are written with the support, and run_unit gathers them."""
    edge Support: support --> env_specs | view_specs | window | tests.unit.run_unit;
    edge EnvSpecs: env_specs --> tests.unit.run_unit;
    edge ViewSpecs: view_specs --> tests.unit.run_unit;
    extension.visual_debugger ++> tests.integration.suite {
        graph_expression,
        decode_graph_result,
        BUILTIN_MODULES,
    }
    extension.platform ++> tests.integration.suite { which }
    extension.arch_model ++> tests.unit.architecture_spec {
        to_architecture,
        build_review,
        providers_first,
        lines_of,
        change_of,
        module_paths,
        module_file_of,
    }
    extension.arch_layout ++> tests.unit.architecture_spec {
        layout_diagram,
        render_svg,
        build_tips,
        escape_xml,
        clip_text,
    }
    extension.app_model ++> tests.unit.app_spec {
        apps_of,
        http_calls,
        call_body,
        listen_variable,
        listening_url,
        render_calls,
    }
    extension.debugger ++> tests.unit.debugger_spec {
        parse_probe,
        build_debug_config,
        resolve_runtime,
        DebugRuntime,
    }
    extension.env_detect ++> tests.unit.env_detect_spec {
        discover_environments,
        validate_jac_executable,
        jac_in_env,
    }
    extension.env_manager ++> tests.unit.env_manager_spec {
        env_name,
        sort_by_version,
        is_global_install,
        EnvChoice,
        EnvManager,
    }
    extension.env_version ++> tests.unit.env_manager_spec { clear_version_cache }
    extension.env_detect ++> tests.unit.env_manager_spec { JacEnv }
    extension.platform ++> tests.unit.env_manager_spec { tildify, home_dir }
    extension.env_version ++> tests.unit.env_version_spec {
        version_from_dist_info,
        get_jac_version,
        clear_version_cache,
        binary_hash,
        dev_build_root,
        version_from_rt_cache,
    }
    extension.neojac_install ++> tests.unit.neojac_install_spec { release_asset }
    extension.platform ++> tests.unit.platform_spec {
        command_names,
        is_windows,
        expand_home,
        is_absolute_path,
        home_dir,
        path_dirs,
        which,
        real_path,
    }
    extension.runner ++> tests.unit.runner_spec {
        shell_kind,
        quote_arg,
        build_command_line,
        serve_args_from_help,
        app_names,
        build_project_command,
    }
    extension.textmate ++> tests.unit.textmate_spec { load_grammar, tokenize_with }
    extension.textmate ++> tests.unit.grammar_spec { load_grammar, tokenize_with }
    extension.versions ++> tests.unit.versions_spec {
        parse_version_output,
        compare_versions,
        is_valid_version,
        strip_ansi,
    }
    extension.visual_debugger ++> tests.unit.visual_debugger_spec {
        graph_expression,
        decode_graph_result,
        fill_template,
        VisualDebugger,
    }
    extension.webview.graph_view ++> tests.unit.visual_debugger_spec { GraphView }
}

graph import {
    extension.host ++> tests.unit.run_unit | tests.unit.visual_debugger_spec { start_task }
}

graph import tests.unit {
    fs_helpers ++> env_detect_spec { temp_dir, write_file, fake_venv, fake_dev_build }
    fs_helpers ++> env_manager_spec { temp_dir, write_file, fake_venv, fake_dev_build }
    fs_helpers ++> env_version_spec { temp_dir, write_file, fake_venv, fake_dev_build }
    fs_helpers ++> platform_spec { temp_dir, write_file }
    versions_spec ++> run_unit { register as versions_tests }
    runner_spec ++> run_unit { register as runner_tests }
    debugger_spec ++> run_unit { register as debugger_tests }
    visual_debugger_spec ++> run_unit { register as visual_debugger_tests }
    env_manager_spec ++> run_unit { register as env_manager_tests }
    env_detect_spec ++> run_unit { register as env_detect_tests }
    env_version_spec ++> run_unit { register as env_version_tests }
    platform_spec ++> run_unit { register as platform_tests }
    textmate_spec ++> run_unit { register as textmate_tests }
    grammar_spec ++> run_unit { register as grammar_tests }
    architecture_spec ++> run_unit { register as architecture_tests }
    app_spec ++> run_unit { register as app_tests }
    neojac_install_spec ++> run_unit { register as neojac_install_tests }
    fs_helpers ++> run_unit { temp_dir }
}
