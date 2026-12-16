impl register(suite: Suite) {
    suite.add_case(
        "app: reads the apps a project declares and the spaces each one runs",
        lambda {
            apps = apps_of(JSON.parse(SPACES));
            expect_eq(len(apps), 1);
            expect_eq(apps[0]["name"], "helpdesk");
            expect_eq(apps[0]["spaces"], ["api", "site"]);
        },
    );
    suite.add_case(
        "app: lists the calls served over HTTP and leaves out the ones a page runs itself",
        lambda {
            calls = http_calls(JSON.parse(CALLS));
            expect_eq([c["name"] for c in calls], ["ask", "claim"]);
            expect_eq(calls[1]["access"], "prot");
            html = render_calls(calls);
            expect("Sign-in" in html, "a sign-in call is marked");
            expect("api / desk" in html, "calls are grouped by module");
        },
    );
    suite.add_case(
        "app: sends text as typed, reads other types as JSON and skips empty optional ones",
        lambda {
            ask = http_calls(JSON.parse(CALLS))[0];
            sent = call_body(ask, JSON.parse("{\"question\": \"is it 3?\", \"ids\": \"[1, 2]\"}"));
            expect(sent["ok"], "the form is valid");
            expect_eq(sent["body"], "{\"args\":{\"question\":\"is it 3?\",\"ids\":[1,2]}}");
            wrong = call_body(ask, JSON.parse("{\"question\": \"hi\", \"ids\": \"one\"}"));
            expect(not wrong["ok"], "ids is not JSON");
            expect_eq(wrong["field"], "ids");
        },
    );
    suite.add_case(
        "app: names the address variable and finds the address the app prints",
        lambda {
            expect_eq(listen_variable("helpdesk"), "JAC_HELPDESK_LISTEN");
            expect_eq(listen_variable("help-desk"), "JAC_HELP_DESK_LISTEN");
            expect_eq(
                listening_url("✓ helpdesk is up to date\nlistening on http://127.0.0.1:46107/\n"),
                "http://127.0.0.1:46107/",
            );
            expect_eq(listening_url("building…"), "");
        },
    );
}
