impl register(suite: Suite) {
    suite.add_case(
        "versions: parses the current one-line banner",
        lambda { expect_eq(parse_version_output("jac 0.40.3  (Darwin arm64)\n"), "0.40.3"); },
    );
    suite.add_case(
        "versions: parses the neojac banner",
        lambda {
            expect_eq(
                parse_version_output("neojac 0.5.6 (macos-aarch64, bede92e3ce4b)\n"), "0.5.6"
            );
            expect_eq(parse_version_output("notjac 1.0.0\n"), None);
        },
    );
    suite.add_case(
        "versions: parses the old multi-line banner",
        lambda {
            expect_eq(parse_version_output("Welcome to Jac!\nVersion:  0.16.7\n"), "0.16.7");
        },
    );
    suite.add_case(
        "versions: ignores colour codes",
        lambda {
            expect_eq(parse_version_output("\u001b[1mjac\u001b[0m 0.37.2"), "0.37.2");
            expect_eq(strip_ansi("\u001b[32mok\u001b[0m"), "ok");
        },
    );
    suite.add_case(
        "versions: does not pick up unrelated numbers",
        lambda {
            expect_eq(parse_version_output("Python 3.12.1\nusage: jac [-h]"), None);
            expect_eq(parse_version_output(""), None);
        },
    );
    suite.add_case(
        "versions: compares numerically, not as text",
        lambda {
            expect(compare_versions("0.10.0", "0.9.9") > 0, "0.10.0 > 0.9.9");
            expect(compare_versions("1.0", "1.0.0") == 0, "1.0 == 1.0.0");
            expect(compare_versions("v0.40.3", "0.40.3") == 0, "leading v ignored");
        },
    );
    suite.add_case(
        "versions: pre-releases sort before the final release",
        lambda {
            order = ["0.40.0.dev1", "0.40.0a1", "0.40.0b2", "0.40.0rc1", "0.40.0"];
            for i in range(len(order) - 1) {
                expect(
                    compare_versions(order[i], order[i + 1]) < 0, f"{order[i]} < {order[i + 1]}"
                );
            }
        },
    );
    suite.add_case(
        "versions: garbage is not a valid version and never NaN",
        lambda {
            expect(not is_valid_version("unknown"), "unknown is invalid");
            expect(not is_valid_version(None), "None is invalid");
            expect_eq(compare_versions("garbage", "0.1.0") < 0, True, "garbage sorts low");
        },
    );
}
