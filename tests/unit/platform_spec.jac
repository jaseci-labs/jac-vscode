import from ...extension.platform { command_names, is_windows, expand_home, is_absolute_path, home_dir, path_dirs, which, real_path }
import from "fs" { symlinkSync }
import from "path" { join }
import from ..harness { Suite, expect, expect_eq }
import from .fs_helpers { temp_dir, write_file }

def:pub register(suite: Suite) {
    suite.add_case("platform: ~ expands to home, other paths are only trimmed", lambda {
        expect_eq(expand_home("~"), home_dir());
        expect_eq(expand_home("  ~/bin/jac "), join(home_dir(), "bin", "jac"));
        expect_eq(expand_home("/opt/~/jac"), "/opt/~/jac");
        expect_eq(expand_home("~bob/jac"), "~bob/jac");
    });
    suite.add_case("platform: absolute vs relative paths", lambda {
        expect(is_absolute_path("/usr/bin/jac"), "absolute");
        expect(not is_absolute_path("jac"), "bare name");
        expect(not is_absolute_path("./bin/jac"), "relative");
    });
    suite.add_case("platform: PATH entries are unique and non-empty", lambda {
        dirs = path_dirs();
        expect(len(dirs) > 0, "PATH is not empty");
        expect_eq(len(dirs), len(set(dirs)), "unique entries");
        expect(all([bool(d) for d in dirs]), "no empty entries");
    });
    suite.add_case("platform: command names get PATHEXT extensions only on Windows", lambda {
        if is_windows() {
            expect("jac.exe" in command_names("jac"), "jac.exe is tried");
            expect_eq(command_names("jac.exe"), ["jac.exe"]);
        } else {
            expect_eq(command_names("jac"), ["jac"]);
        }
    });
    suite.add_case("platform: which finds node and not nonsense", lambda -> any {
        return check_which();
    });
    suite.add_case("platform: real_path resolves symlinks and keeps missing paths", lambda -> any {
        return check_real_path();
    });
}

async def check_which {
    expect(bool(await which("node")), "node is on PATH");
    expect_eq(await which("surely-not-a-real-command-xyz"), None);
}

async def check_real_path {
    ws = temp_dir();
    target = write_file(join(ws, "target"), "x");
    link = join(ws, "link");
    symlinkSync(target, link);
    expect_eq(await real_path(link), await real_path(target));
    missing = join(ws, "missing");
    expect_eq(await real_path(missing), missing);
}
