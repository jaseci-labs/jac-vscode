impl main {
    env.XDG_CACHE_HOME = temp_dir();
    suite = Suite(title="Jac extension unit tests");
    for register in [
        versions_tests,
        runner_tests,
        debugger_tests,
        visual_debugger_tests,
        env_manager_tests,
        env_detect_tests,
        env_version_tests,
        platform_tests,
        textmate_tests,
        grammar_tests,
        architecture_tests,
        app_tests,
        neojac_install_tests,
    ] {
        register(suite);
    }
    failures = await suite.run_all();
    if failures {
        raise Exception(f"{failures} unit test(s) failed");
    }
}
