impl sample_architecture -> dict[str, any] {
    return to_architecture(JSON.parse(OVERVIEW), {"layer:service": JSON.parse(SERVICE)});
}

impl sample_review -> dict[str, any] {
    return build_review(sample_architecture());
}

impl register(suite: Suite) {
    suite.add_case(
        "architecture: reads line counts and changes out of neojac's marks",
        lambda {
            expect_eq(lines_of("~ +12 −3"), [12, 3]);
            expect_eq(lines_of("~ 1 of 2 modules, +17 -3"), [17, 3]);
            expect_eq(lines_of(""), [0, 0]);
            expect_eq(lines_of(None), [0, 0]);
            expect_eq(change_of("added"), "added");
            expect_eq(change_of("gone"), "removed");
            expect_eq(change_of(""), "none");
            expect_eq(change_of(None), "none");
        },
    );
    suite.add_case(
        "architecture: joins the overview with each group's own picture",
        lambda {
            architecture = sample_architecture();
            expect_eq(architecture["title"], "helpdesk");
            expect_eq(architecture["compared_with"], "main");
            service = architecture["groups"][1];
            expect_eq([p["id"] for p in service["parts"]], ["module:desk", "module:drafting"]);
            expect_eq(service["parts"][0]["file"], "desk.jac");
            expect_eq(service["parts"][0]["change"], "changed");
            expect_eq(service["parts"][0]["added"], 17);
            expect_eq(service["parts"][0]["removed"], 3);
            expect_eq(service["parts"][1]["change"], "none");
            expect_eq(service["line"], 3);
            shared = architecture["groups"][2];
            expect_eq(shared["parts"][0]["id"], "module:model");
            expect_eq(shared["parts"][0]["file"], "");
            packages = architecture["groups"][3];
            expect(packages["outside"], "npm is outside the project");
            expect_eq(packages["parts"][0]["id"], "package:npm:@jac/runtime");
        },
    );
    suite.add_case(
        "architecture: a module outside every layer is a group of its own, and a removed layer is "
        "no group",
        lambda {
            overview: any = JSON.parse(
                "{\"title\": \"p\", \"since\": \"main\", \"arrows\": [], \"boxes\": ["
                    + "{\"id\": \"module:model\", \"name\": \"model\", \"doc\": \"The shapes of a "
                        "ticket.\","
                    + " \"members\": [], \"outside\": false, \"file\": \"model.jac\", \"line\": 1,"
                    + " \"change\": \"changed\", \"mark\": \"~ +2 −0\"},"
                    + "{\"id\": \"layer:shared\", \"name\": \"shared\", \"members\": [], "
                        "\"outside\": true,"
                    + " \"change\": \"removed\", \"mark\": \"− removed\"}]}",
            );
            architecture = to_architecture(overview, {});
            expect_eq([g["name"] for g in architecture["groups"]], ["model"]);
            model = architecture["groups"][0]["parts"][0];
            expect_eq(model["id"], "module:model");
            expect_eq(model["doc"], "The shapes of a ticket.");
            expect_eq(model["added"], 2);
            expect(
                "The shapes of a ticket." in build_tips(build_review(architecture))["module:model"],
                "the hover card shows what the module is for",
            );
        },
    );
    suite.add_case(
        "architecture: merges the names two wires carry between the same modules",
        lambda {
            links = sample_architecture()["links"];
            expect_eq(len(links), 3);
            expect_eq(links[0]["names"], ["submit", "tickets", "claim"]);
        },
    );
    suite.add_case(
        "architecture: no revision to compare with reads as none",
        lambda {
            plain: any = JSON.parse("{\"title\": \"p\", \"boxes\": [], \"arrows\": []}");
            architecture = to_architecture(plain, {});
            expect_eq(architecture["compared_with"], "");
            expect_eq(build_review(architecture)["groups"], []);
            expect_eq(layout_diagram(build_review(architecture))["boxes"], []);
        },
    );
    suite.add_case(
        "architecture: lists a group after the groups it uses, and totals the changes",
        lambda {
            review = sample_review();
            expect_eq([g["name"] for g in review["groups"]], ["shared", "service", "pages"]);
            expect_eq(review["groups"][2]["uses"], ["service", "shared"]);
            expect_eq([p["name"] for p in review["changed"]], ["desk"]);
            expect_eq(review["added"], 17);
            expect_eq(review["removed"], 3);
            expect_eq(review["outside_names"], ["@jac/runtime"]);
        },
    );
    suite.add_case(
        "architecture: groups that use each other keep neojac's order",
        lambda {
            ordered = providers_first([
                {"name": "a", "uses": ["b"]},
                {"name": "b", "uses": ["a"]},
                {"name": "c", "uses": []},
            ]);
            expect_eq([g["name"] for g in ordered], ["c", "a", "b"]);
        },
    );
    suite.add_case(
        "architecture: a module is its file and its implementation files",
        lambda {
            expect_eq(
                module_paths("pages/index.jac"),
                [
                    "pages/index.jac",
                    "pages/impl/index.impl.jac",
                    "pages/impl/index.*.impl.jac",
                    "pages/index.impl.jac",
                    "pages/index.*.impl.jac",
                    "pages/index.impl/index.impl.jac",
                    "pages/index.impl/index.*.impl.jac",
                ],
            );
            expect_eq(module_paths("desk.jac")[1], "impl/desk.impl.jac");
            expect_eq(module_paths("notes.md"), ["notes.md"]);
            expect_eq(module_file_of("pages/impl/index.impl.jac"), "pages/index.jac");
            expect_eq(module_file_of("impl/desk.impl.jac"), "desk.jac");
            expect_eq(module_file_of("desk.impl.jac"), "desk.jac");
            expect_eq(module_file_of("ui/card.impl/card.web.impl.jac"), "ui/card.jac");
            expect_eq(module_file_of("ui/card.jac"), "ui/card.jac");
        },
    );
    suite.add_case(
        "architecture: lays a group out below the groups it uses",
        lambda {
            layout = layout_diagram(sample_review());
            rows = {b["name"]: b["row"] for b in layout["boxes"]};
            expect_eq(rows["shared"], 0);
            expect_eq(rows["service"], 1);
            expect_eq(rows["pages"], 2);
            service = [b for b in layout["boxes"] if b["name"] == "service"][0];
            expect_eq(service["changed"], 1);
            expect_eq(len(service["files"]), 2);
            expect(service["files"][1]["y"] > service["files"][0]["y"], "files stack downwards");
            expect_eq(len(layout["edges"]), 3);
            skipping = [e for e in layout["edges"] if e["from"] == "shared" and e["to"] == "pages"];
            expect(" Q " in skipping[0]["path"], "a line that skips a row runs down a side lane");
            direct = [e for e in layout["edges"] if e["from"] == "shared" and e["to"] == "service"];
            expect(" C " in direct[0]["path"], "neighbouring rows are joined by a curve");
        },
    );
    suite.add_case(
        "architecture: draws changed and just-touched files so they can be told apart",
        lambda {
            review = sample_review();
            svg = render_svg(layout_diagram(review), ["desk.jac"]);
            expect(svg.startswith("<svg "), "an svg");
            expect(
                "class='file touched changed live' data-part='module:desk' data-file='desk.jac'"
                    in svg,
                "the changed file is marked and outlined",
            );
            expect("class='file' data-part='module:drafting'" in svg, "an untouched file is plain");
            expect(">+17<" in svg and ">−3<" in svg, "line counts are written");
            expect("data-from='shared' data-to='service'" in svg, "lines name their groups");
            expect("data-group-file='archwire.jac' data-line='3'" in svg, "a group opens its line");
            calm = render_svg(layout_diagram(review), []);
            expect(" live" not in calm, "nothing is outlined when nothing was just touched");
        },
    );
    suite.add_case(
        "architecture: escapes names before they reach the page",
        lambda {
            expect_eq(
                escape_xml("<a href='x'>&\"</a>"), "&lt;a href=&#39;x&#39;&gt;&amp;&quot;&lt;/a&gt;"
            );
            expect_eq(clip_text("short", 100.0), "short");
            expect(
                clip_text("a_very_long_module_name_indeed", 60.0).endswith("…"),
                "long names are cut",
            );
        },
    );
    suite.add_case(
        "architecture: a file's card says what it takes and gives",
        lambda {
            tips = build_tips(sample_review());
            desk = tips["module:desk"];
            expect("Takes from model" in desk, "names its provider");
            expect("<span>Ticket</span>" in desk, "names what it takes");
            expect("Gives to pages.index" in desk, "names its user");
            expect("since main" in desk, "says what the change is counted from");
            expect("Click to see what changed" in desk, "a changed file opens its changes");
            expect(
                "Click to open" not in tips["module:model"], "a part with no file opens nothing"
            );
        },
    );
}
