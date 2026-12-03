import from ..harness { Suite }
import from .versions_spec { register as versions_tests }
import from .runner_spec { register as runner_tests }
import from .debugger_spec { register as debugger_tests }
import from .visual_debugger_spec { register as visual_debugger_tests }
import from .env_manager_spec { register as env_manager_tests }
import from .env_detect_spec { register as env_detect_tests }
import from .env_version_spec { register as env_version_tests }
import from .platform_spec { register as platform_tests }
import from .textmate_spec { register as textmate_tests }
import from .fs_helpers { temp_dir }
import from "process" { env }

async def main {
    # Keep the version memo out of the real ~/.cache.
    env.XDG_CACHE_HOME = temp_dir();
    suite = Suite(title="Jac extension unit tests");
    for register in [
        versions_tests, runner_tests, debugger_tests, visual_debugger_tests, env_manager_tests,
        env_detect_tests, env_version_tests, platform_tests, textmate_tests
    ] {
        register(suite);
    }
    failures = await suite.run_all();
    if failures {
        raise Exception(f"{failures} unit test(s) failed");
    }
}

with entry {
    main();
}
