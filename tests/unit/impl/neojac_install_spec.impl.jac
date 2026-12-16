impl register(suite: Suite) {
    suite.add_case(
        "neojac install: each system gets the release file install.sh would fetch",
        lambda {
            expect_eq(release_asset("0.6.15", "linux", "x64"), "neojac-0.6.15-linux-x86_64.gz");
            expect_eq(release_asset("0.6.15", "linux", "arm64"), "neojac-0.6.15-linux-aarch64.gz");
            expect_eq(release_asset("0.6.15", "darwin", "arm64"), "neojac-0.6.15-macos-aarch64.gz");
        },
    );
    suite.add_case(
        "neojac install: no release for Intel macOS, Windows or other CPUs",
        lambda {
            expect_eq(release_asset("0.6.15", "darwin", "x64"), "");
            expect_eq(release_asset("0.6.15", "win32", "x64"), "");
            expect_eq(release_asset("0.6.15", "linux", "ia32"), "");
        },
    );
}
