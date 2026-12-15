impl sign(value: float) -> int {
    if value > 0 {
        return 1;
    }
    return -1 if value < 0 else 0;
}

impl num(value: float) -> str {
    return str(round(value * 10) / 10);
}

impl rounded_path(points: list[list[float]]) -> str {
    if not points {
        return "";
    }
    path = f"M {num(points[0][0])} {num(points[0][1])}";
    for index in range(1, len(points)) {
        x = points[index][0];
        y = points[index][1];
        if index == len(points) - 1 {
            path += f" L {num(x)} {num(y)}";
            continue;
        }
        from_x = points[index - 1][0];
        from_y = points[index - 1][1];
        next_x = points[index + 1][0];
        next_y = points[index + 1][1];
        radius = min(
            CORNER, (abs(x - from_x) + abs(y - from_y)) / 2, (abs(next_x - x) + abs(next_y - y)) / 2
        );
        in_x = x - sign(x - from_x) * radius;
        in_y = y - sign(y - from_y) * radius;
        out_x = x + sign(next_x - x) * radius;
        out_y = y + sign(next_y - y) * radius;
        path += f" L {num(in_x)} {num(in_y)} Q {num(x)} {num(y)} {num(out_x)} {num(out_y)}";
    }
    return path;
}

impl centre(box: any) -> float {
    return box["x"] + box["width"] / 2;
}

impl skips_rows(link: any) -> bool {
    return link["to"]["row"] > link["from"]["row"] + 1;
}

impl uses_left_lane(link: any, width: float) -> bool {
    return centre(link["from"]) < width / 2;
}

impl heading(link: any, end: str, width: float) -> float {
    if skips_rows(link) {
        return -1.0 if uses_left_lane(link, width) else width + 1.0;
    }
    return centre(link["to"] if end == "from" else link["from"]);
}

impl anchor(link: any, end: str, links: list[any], width: float) -> float {
    box = link[end];
    same = [l for l in links if l[end]["name"] == box["name"]];
    ordered = sorted(same, key=lambda (l: any) -> float { return heading(l, end, width); });
    position = [l["index"] for l in ordered].index(link["index"]);
    return box["x"] + box["width"] * (position + 1) / (len(ordered) + 1);
}

impl layout_diagram(review: dict[str, any]) -> dict[str, any] {
    groups: list[any] = review["groups"];
    row_of: dict[str, int] = {};
    for group in groups {
        below = [row_of[name] for name in group["uses"] if name in row_of];
        row_of[group["name"]] = max(below) + 1 if below else 0;
    }
    row_count = max(list(row_of.values())) + 1 if row_of else 0;
    widest = 1;
    for row in range(row_count) {
        widest = max(widest, len([g for g in groups if row_of[g["name"]] == row]));
    }
    width = max(MIN_WIDTH, 2 * SIDE_LANE + widest * BOX_WIDTH + (widest - 1) * BOX_GAP);

    boxes: list[any] = [];
    box_by_name: dict[str, any] = {};
    y = 8;
    for row in range(row_count) {
        in_row = [g for g in groups if row_of[g["name"]] == row];
        row_width = BOX_WIDTH * len(in_row) + BOX_GAP * (len(in_row) - 1);
        x = (width - row_width) / 2;
        row_height = 0;
        for group in in_row {
            parts: list[any] = group["parts"];
            height = HEADER_HEIGHT + len(parts) * FILE_ROW_HEIGHT + BOX_PADDING_BOTTOM;
            files: list[any] = [];
            for (index, part) in enumerate(parts) {
                files.append({"part": part, "y": y + HEADER_HEIGHT + index * FILE_ROW_HEIGHT});
            }
            box = {
                "name": group["name"],
                "row": row,
                "x": x,
                "y": y,
                "width": BOX_WIDTH,
                "height": height,
                "changed": len([p for p in parts if p["change"] != "none"]),
                "files": files,
                "file": group["file"],
                "line": group["line"],
            };
            boxes.append(box);
            box_by_name[group["name"]] = box;
            x += BOX_WIDTH + BOX_GAP;
            row_height = max(row_height, height);
        }
        y += row_height + ROW_GAP;
    }

    links: list[any] = [];
    for group in groups {
        for name in group["uses"] {
            source: any = box_by_name.get(name);
            target: any = box_by_name.get(group["name"]);
            if source != None and target != None and source["row"] < target["row"] {
                links.append({"from": source, "to": target, "index": len(links)});
            }
        }
    }

    edges: list[any] = [];
    left_lanes = 0;
    right_lanes = 0;
    for link in links {
        source = link["from"];
        target = link["to"];
        start_x = anchor(link, "from", links, width);
        end_x = anchor(link, "to", links, width);
        start_y = source["y"] + source["height"];
        end_y = target["y"];
        stagger = 22 + (link["index"] % 3) * 10;
        path = "";
        if not skips_rows(link) {
            middle = (start_y + end_y) / 2;
            path = f"M {num(start_x)} {num(start_y)} C {num(start_x)} {num(middle)}, {num(end_x)} "
                f"{num(middle)}, {num(end_x)} {num(end_y)}";
        } else {
            lane = 0.0;
            if uses_left_lane(link, width) {
                lane = SIDE_LANE - 20 - left_lanes * 12;
                left_lanes += 1;
            } else {
                lane = width - SIDE_LANE + 20 + right_lanes * 12;
                right_lanes += 1;
            }
            path = rounded_path([
                [start_x, start_y],
                [start_x, start_y + stagger],
                [lane, start_y + stagger],
                [lane, end_y - stagger],
                [end_x, end_y - stagger],
                [end_x, end_y],
            ]);
        }
        edges.append({
            "from": source["name"],
            "to": target["name"],
            "path": path,
            "start": [start_x, start_y],
            "end": [end_x, end_y],
        });
    }

    return {"width": width, "height": max(0, y - ROW_GAP) + 8, "boxes": boxes, "edges": edges};
}

impl escape_xml(text: any) -> str {
    return str(text).replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace(
        "\"", "&quot;"
    ).replace("'", "&#39;");
}

impl clip_text(text: str, width: float) -> str {
    room = max(4, int(width / CHAR_WIDTH));
    return text if len(text) <= room else text[:room - 1] + "…";
}

impl render_svg(layout: dict[str, any], live: list[str]) -> str {
    width = layout["width"];
    height = layout["height"];
    out: list[str] = [
        f"<svg xmlns='http://www.w3.org/2000/svg' class='arch' width='{num(width)}' "
        f"height='{num(height)}' viewBox='0 0 {num(width)} {num(height)}'>",
        "<g class='edges'>",
    ];
    for line in layout["edges"] {
        ends = f"data-from='{escape_xml(line['from'])}' data-to='{escape_xml(line['to'])}'";
        sx = line["start"][0];
        sy = line["start"][1];
        ex = line["end"][0];
        ey = line["end"][1];
        out.append(f"<g class='edge' {ends}>");
        out.append(f"<path class='edge-line' d='{line['path']}'/>");
        out.append(f"<circle class='edge-dot' cx='{num(sx)}' cy='{num(sy)}' r='3'/>");
        out.append(
            f"<path class='edge-head' d='M {num(ex - 4.5)} {num(ey - 8)} L {num(ex + 4.5)} "
            f"{num(ey - 8)} L {num(ex)} {num(ey - 1)} Z'/>",
        );
        out.append("</g>");
    }
    out.append("</g>");
    for box in layout["boxes"] {
        x = box["x"];
        y = box["y"];
        w = box["width"];
        group = escape_xml(box["name"]);
        count = len(box["files"]);
        note = f"{box['changed']} changed"
            if box["changed"]
            else (f"{count} file" if count == 1 else f"{count} files");
        css = "box changed" if box["changed"] else "box";
        out.append(f"<g class='{css}' data-group='{group}'>");
        out.append(
            f"<rect class='card' x='{num(x)}' y='{num(y)}' width='{num(w)}' "
            f"height='{num(box['height'])}' rx='10'/>",
        );
        out.append(
            f"<g class='head' data-group-file='{escape_xml(box['file'])}' "
            f"data-line='{box['line']}'>",
        );
        out.append(
            f"<rect class='head-hit' x='{num(x)}' y='{num(y)}' width='{num(w)}' "
            f"height='{HEADER_HEIGHT - 4}' rx='10'/>",
        );
        name_room = w - 28 - len(note) * CHAR_WIDTH - 12;
        out.append(
            f"<text class='group-name' x='{num(x + 14)}' "
            f"y='{num(y + 24)}'>{escape_xml(clip_text(box['name'], name_room / 1.15))}</text>",
        );
        out.append(
            f"<text class='group-note' x='{num(x + w - 14)}' y='{num(y + 24)}' "
            f"text-anchor='end'>{note}</text>",
        );
        out.append("</g>");
        out.append(
            f"<line class='sep' x1='{num(x)}' y1='{num(y + HEADER_HEIGHT - 4)}' x2='{num(x + w)}' "
            f"y2='{num(y + HEADER_HEIGHT - 4)}'/>",
        );
        for row_file in box["files"] {
            part = row_file["part"];
            fy = row_file["y"];
            change = part["change"];
            classes = "file" if change == "none" else f"file touched {change}";
            if part["file"] and part["file"] in live {
                classes += " live";
            }
            out.append(
                f"<g class='{classes}' data-part='{escape_xml(part['id'])}' "
                f"data-file='{escape_xml(part['file'])}' data-change='{change}' "
                f"data-group='{group}'>",
            );
            out.append(
                f"<rect class='row' x='{num(x + 6)}' y='{num(fy)}' width='{num(w - 12)}' "
                f"height='{FILE_ROW_HEIGHT - 4}' rx='6'/>",
            );
            counts_width = 0.0;
            if change != "none" {
                out.append(
                    f"<rect class='bar' x='{num(x + 6)}' y='{num(fy + 5)}' width='3' "
                    f"height='{FILE_ROW_HEIGHT - 14}' rx='1.5'/>",
                );
                minus = f"−{part['removed']}";
                plus = f"+{part['added']}";
                right = x + w - 14;
                out.append(
                    f"<text class='minus' x='{num(right)}' y='{num(fy + 17)}' "
                    f"text-anchor='end'>{minus}</text>",
                );
                right -= len(minus) * CHAR_WIDTH + 6;
                out.append(
                    f"<text class='plus' x='{num(right)}' y='{num(fy + 17)}' "
                    f"text-anchor='end'>{plus}</text>",
                );
                counts_width = (len(minus) + len(plus)) * CHAR_WIDTH + 14;
            }
            label = clip_text(part["name"], w - 12 - 18 - counts_width - 10);
            out.append(
                f"<text class='file-name' x='{num(x + 18)}' "
                f"y='{num(fy + 17)}'>{escape_xml(label)}</text>",
            );
            out.append("</g>");
        }
        out.append("</g>");
    }
    out.append("</svg>");
    return "".join(out);
}

impl other_name(review: dict[str, any], id: str) -> str {
    part: any = review["parts_by_id"].get(id);
    if part != None {
        return part["name"];
    }
    return id[id.find(":") + 1:];
}

impl build_tips(review: dict[str, any]) -> dict[str, str] {
    tips: dict[str, str] = {};
    since = review["compared_with"];
    for group in review["groups"] {
        for part in group["parts"] {
            id = part["id"];
            out: list[str] = [f"<div class='tip-name'>{escape_xml(part['name'])}</div>"];
            if part["doc"] {
                out.append(f"<div class='tip-doc'>{escape_xml(part['doc'])}</div>");
            }
            where = part["file"] or "no file";
            out.append(
                f"<div class='tip-where'>{escape_xml(where)} · in {escape_xml(group['name'])}</div>"
            );
            if part["change"] != "none" {
                tail = f" since {escape_xml(since)}" if since else "";
                out.append(
                    f"<div class='tip-change'>{part['change']} <span "
                    f"class='plus'>+{part['added']}</span> <span "
                    f"class='minus'>−{part['removed']}</span>{tail}</div>",
                );
            }
            for (label, mine, theirs) in [
                ("Takes from", "to", "from"),
                ("Gives to", "from", "to"),
            ] {
                for link in review["links"] {
                    if link[mine] != id {
                        continue;
                    }
                    chips = "".join([f"<span>{escape_xml(n)}</span>" for n in link["names"]]);
                    out.append(
                        f"<div class='tip-head'>{label} "
                        f"{escape_xml(other_name(review, link[theirs]))}</div><div "
                        f"class='chips'>{chips}</div>",
                    );
                }
            }
            hint = "Click to see what changed" if part["change"] != "none" else "Click to open";
            if part["file"] {
                out.append(f"<div class='tip-foot'>{hint}</div>");
            }
            tips[id] = "".join(out);
        }
    }
    return tips;
}
