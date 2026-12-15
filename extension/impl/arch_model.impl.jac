impl change_of(change: any) -> str {
    text = str(change or "");
    if text in ["added", "changed"] {
        return text;
    }
    return "removed" if text in ["removed", "gone"] else "none";
}

impl lines_of(mark: any) -> list[int] {
    found: any = LINES_RE.exec(str(mark or ""));
    if not found {
        return [0, 0];
    }
    return [int(found[1]), int(found[2])];
}

impl untouched_part(id: str, name: str) -> dict[str, any] {
    return {
        "id": id,
        "name": name,
        "doc": "",
        "file": "",
        "change": "none",
        "added": 0,
        "removed": 0,
    };
}

impl to_architecture(overview: any, group_pictures: dict[str, any]) -> dict[str, any] {
    groups: list[any] = [];
    for box in overview["boxes"] {
        b: any = box;
        box_id = str(b["id"]);
        name = str(b["name"]);
        if b["outside"] {
            if not box_id.startswith(ECOSYSTEM_PREFIX) {
                continue;
            }
            ecosystem = box_id[len(ECOSYSTEM_PREFIX):];
            groups.append({
                "name": name,
                "doc": "",
                "outside": True,
                "file": "",
                "line": 0,
                "parts": [untouched_part(f"package:{ecosystem}:{m}", str(m)) for m in b["members"]],
            });
            continue;
        }
        if box_id.startswith(MODULE_PREFIX) {
            counts = lines_of(b["mark"]);
            groups.append({
                "name": name,
                "doc": str(b["doc"] or ""),
                "outside": False,
                "file": str(b["file"] or ""),
                "line": int(b["line"] or 0),
                "parts": [
                    {
                        "id": box_id,
                        "name": name,
                        "doc": str(b["doc"] or ""),
                        "file": str(b["file"] or ""),
                        "change": change_of(b["change"]),
                        "added": counts[0],
                        "removed": counts[1],
                    },
                ],
            });
            continue;
        }
        parts: list[any] = [];
        picture: any = group_pictures.get(box_id);
        if picture == None {
            parts = [untouched_part(MODULE_PREFIX + str(m), str(m)) for m in b["members"]];
        } else {
            for described in picture["boxes"] {
                p: any = described;
                part_id = str(p["id"]);
                if p["outside"] {
                    continue;
                }
                if not part_id.startswith(MODULE_PREFIX) {
                    for member in p["members"] {
                        parts.append(untouched_part(MODULE_PREFIX + str(member), str(member)));
                    }
                    continue;
                }
                counts = lines_of(p["mark"]);
                parts.append({
                    "id": part_id,
                    "name": str(p["name"]),
                    "doc": str(p["doc"] or ""),
                    "file": str(p["file"] or ""),
                    "change": change_of(p["change"]),
                    "added": counts[0],
                    "removed": counts[1],
                });
            }
        }
        groups.append({
            "name": name,
            "doc": str(b["doc"] or ""),
            "outside": False,
            "file": str(b["file"] or ""),
            "line": int(b["line"] or 0),
            "parts": parts,
        });
    }
    links: list[any] = [];
    link_by_key: dict[str, any] = {};
    for arrow in overview["arrows"] {
        a: any = arrow;
        for carried in a["flows"] {
            f: any = carried;
            source = str(f["from"]);
            target = str(f["to"]);
            key = source + "\n" + target;
            link: any = link_by_key.get(key);
            if link == None {
                link = {"from": source, "to": target, "names": []};
                link_by_key[key] = link;
                links.append(link);
            }
            for n in f["names"] {
                if str(n) not in link["names"] {
                    link["names"].append(str(n));
                }
            }
        }
    }
    since: any = overview["since"];
    return {
        "title": str(overview["title"] or ""),
        "compared_with": str(since) if since else "",
        "groups": groups,
        "links": links,
    };
}

impl providers_first(groups: list[any]) -> list[any] {
    ordered: list[any] = [];
    remaining: list[any] = list(groups);
    while remaining {
        waiting = [g["name"] for g in remaining];
        ready = [g for g in remaining if not [u for u in g["uses"] if u in waiting]];
        batch = ready or list(remaining);
        placed = [g["name"] for g in batch];
        for g in batch {
            ordered.append(g);
        }
        remaining = [g for g in remaining if g["name"] not in placed];
    }
    return ordered;
}

impl build_review(architecture: dict[str, any]) -> dict[str, any] {
    parts_by_id: dict[str, any] = {};
    group_of: dict[str, str] = {};
    for group in architecture["groups"] {
        for part in group["parts"] {
            parts_by_id[part["id"]] = part;
            if not group["outside"] {
                group_of[part["id"]] = group["name"];
            }
        }
    }
    links: list[any] = architecture["links"];
    ours = [g for g in architecture["groups"] if not g["outside"]];
    groups: list[any] = [];
    changed: list[any] = [];
    added = 0;
    removed = 0;
    for group in ours {
        ids = [p["id"] for p in group["parts"]];
        uses: list[str] = [];
        for link in links {
            provider = group_of.get(link["from"]);
            if link["to"] in ids
                and provider != None
                and provider != group["name"]
                and provider not in uses
            {
                uses.append(provider);
            }
        }
        groups.append({
            "name": group["name"],
            "uses": uses,
            "parts": group["parts"],
            "file": group["file"],
            "line": group["line"],
        });
        for part in group["parts"] {
            if part["change"] != "none" {
                changed.append(part);
                added += part["added"];
                removed += part["removed"];
            }
        }
    }
    outside_names: list[str] = [];
    for group in architecture["groups"] {
        if group["outside"] {
            outside_names.extend([p["name"] for p in group["parts"]]);
        }
    }
    return {
        "title": architecture["title"],
        "compared_with": architecture["compared_with"],
        "changed": changed,
        "added": added,
        "removed": removed,
        "groups": providers_first(groups),
        "outside_names": outside_names,
        "parts_by_id": parts_by_id,
        "group_of": group_of,
        "links": links,
    };
}

impl module_paths(file: str) -> list[str] {
    if not file.endswith(JAC_SUFFIX) or file.endswith(IMPL_SUFFIX) {
        return [file];
    }
    slash = file.rfind("/");
    directory = "" if slash == -1 else file[:slash + 1];
    name = file[slash + 1:-len(JAC_SUFFIX)];
    paths = [file];
    for place in [directory + "impl/", directory, directory + name + ".impl/"] {
        paths.append(f"{place}{name}.impl.jac");
        paths.append(f"{place}{name}.*.impl.jac");
    }
    return paths;
}

impl module_file_of(path: str) -> str {
    slash = path.rfind("/");
    directory = path[:slash + 1];
    base = path[slash + 1:];
    if not base.endswith(IMPL_SUFFIX) {
        return path;
    }
    name = base[:base.find(".")];
    home = directory;
    for folder in [name + ".impl/", "impl/"] {
        if directory == folder or directory.endswith("/" + folder) {
            home = directory[:len(directory) - len(folder)];
            break;
        }
    }
    return f"{home}{name}.jac";
}
