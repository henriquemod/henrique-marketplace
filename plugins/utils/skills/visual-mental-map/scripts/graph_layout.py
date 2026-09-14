def apply_grid(view, rows):
    nodes = view["nodes"]
    if (not isinstance(rows, list) or len(rows) != 2
            or any(not isinstance(row, list) or len(row) != 2 for row in rows)
            or any(not isinstance(n, str) for row in rows for n in row)):
        raise ValueError("diagram.grid must contain two rows of two node IDs")
    ids = [node for row in rows for node in row]
    if len(set(ids)) != 4 or set(ids) != {n["id"] for n in nodes}:
        raise ValueError("diagram.grid must name exactly the four visible nodes")
    if any(n.get("children") or n.get("parent") for n in nodes):
        raise ValueError("diagram.grid supports flat nodes; use native layout for containers")
    positions = {node: (r, c) for r, row in enumerate(rows) for c, node in enumerate(row)}
    pairs = set()
    for edge in view["edges"]:
        a, b = positions[edge["source"]], positions[edge["target"]]
        pair = frozenset((edge["source"], edge["target"]))
        if abs(a[0] - b[0]) + abs(a[1] - b[1]) != 1 or pair in pairs:
            raise ValueError("diagram.grid needs adjacent nodes and one connector per pair; use native layout or split this view")
        pairs.add(pair)
    node_width = max(n["width"] for n in nodes)
    node_height = max(n["height"] for n in nodes)
    horizontal_labels = [(e.get("labelBBox") or {}).get("width", 0) for e in view["edges"]
                         if positions[e["source"]][0] == positions[e["target"]][0]]
    column_gap = max(60, max(horizontal_labels, default=0) + 24)
    row_gap = max(100, node_width + column_gap - node_height)
    for node in nodes:
        r, c = positions[node["id"]]
        x, y = c * (node_width + column_gap), r * (node_height + row_gap)
        box = node.get("labelBBox")
        if box:
            box["x"] += x - node["x"]
            box["y"] += y - node["y"]
        node.update(x=x, y=y)
    by_id = {n["id"]: n for n in nodes}
    for edge in view["edges"]:
        a, b = by_id[edge["source"]], by_id[edge["target"]]
        if a["y"] == b["y"]:
            right = b["x"] > a["x"]
            start = [a["x"] + (a["width"] if right else 0), a["y"] + a["height"] / 2]
            end = [b["x"] + (0 if right else b["width"]), b["y"] + b["height"] / 2]
        else:
            down = b["y"] > a["y"]
            start = [a["x"] + a["width"] / 2, a["y"] + (a["height"] if down else 0)]
            end = [b["x"] + b["width"] / 2, b["y"] + (0 if down else b["height"])]
        edge["points"] = [start,
                          [start[0] + (end[0] - start[0]) / 3, start[1] + (end[1] - start[1]) / 3],
                          [start[0] + 2 * (end[0] - start[0]) / 3, start[1] + 2 * (end[1] - start[1]) / 3],
                          end]
        edge.pop("controlPoints", None)
        box = edge.get("labelBBox")
        if box:
            box["x"] = (start[0] + end[0]) / 2 - box["width"] / 2
            box["y"] = (start[1] + end[1]) / 2 - box["height"] / 2
    view["bounds"] = dict(x=0, y=0, width=2 * node_width + column_gap,
                          height=2 * node_height + row_gap)
