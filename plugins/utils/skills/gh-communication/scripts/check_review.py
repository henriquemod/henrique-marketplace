#!/usr/bin/env python3
"""Validate a GitHub review payload against a PR's diff, then render it for confirmation.

    python3 check_review.py review.json 123 [--repo owner/name]
    python3 check_review.py --self-test

Catches the failure that produces an opaque 422 from the reviews API: an inline
comment anchored to a line that is not inside a diff hunk.
"""

import argparse
import json
import re
import subprocess
import sys

HUNK = re.compile(r"^@@ -(\d+)(?:,(\d+))? \+(\d+)(?:,(\d+))? @@")
EVENTS = {"COMMENT", "APPROVE", "REQUEST_CHANGES"}


def commentable_lines(diff):
    """Map path -> {"RIGHT": {line numbers}, "LEFT": {line numbers}} for every diff hunk."""
    files, path, old, new = {}, None, 0, 0
    for line in diff.splitlines():
        if line.startswith("+++ "):
            target = line[4:].strip()
            path = None if target == "/dev/null" else target[2:] if target[:2] in ("a/", "b/") else target
            if path:
                files.setdefault(path, {"RIGHT": set(), "LEFT": set()})
            continue
        m = HUNK.match(line)
        if m:
            old, new = int(m.group(1)), int(m.group(3))
            continue
        if path is None or not line:
            continue
        head = line[0]
        if head == " ":
            files[path]["LEFT"].add(old)
            files[path]["RIGHT"].add(new)
            old, new = old + 1, new + 1
        elif head == "+":
            files[path]["RIGHT"].add(new)
            new += 1
        elif head == "-":
            files[path]["LEFT"].add(old)
            old += 1
    return files


def validate(payload, files):
    errors = []
    event = payload.get("event")
    if event not in EVENTS:
        errors.append(f"event: {event!r} is not one of {sorted(EVENTS)}")
    if not payload.get("body", "").strip():
        errors.append("body: review summary is empty")

    for i, c in enumerate(payload.get("comments", [])):
        where = f"comments[{i}] {c.get('path', '?')}"
        path, side = c.get("path"), c.get("side", "RIGHT")
        if not c.get("body", "").strip():
            errors.append(f"{where}: empty body")
        if side not in ("LEFT", "RIGHT"):
            errors.append(f"{where}: side must be LEFT or RIGHT, got {side!r}")
            continue
        if path not in files:
            errors.append(f"{where}: file is not in the PR diff")
            continue

        valid = files[path][side]
        line, start = c.get("line"), c.get("start_line")
        if line is None:
            errors.append(f"{where}: missing 'line'")
            continue
        if start is not None:
            if c.get("start_side", side) != side:
                errors.append(f"{where}: start_side must match side for a multi-line anchor")
            if start >= line:
                errors.append(f"{where}: start_line ({start}) must be less than line ({line})")
            for n in (start, line):
                if n not in valid:
                    errors.append(f"{where}:{n} is not inside a diff hunk on {side}")
        elif line not in valid:
            near = sorted(valid)[:6]
            errors.append(f"{where}:{line} is not inside a diff hunk on {side} (commentable: {near}…)")

        if "```suggestion" in c.get("body", "") and side != "RIGHT":
            errors.append(f"{where}: suggestion blocks only apply to side RIGHT")
    return errors


def render(payload):
    out = ["=" * 72, f"REVIEW STATE: {payload.get('event')}", "=" * 72, "", payload.get("body", ""), ""]
    for c in payload.get("comments", []):
        anchor = f"{c['path']}:{c.get('start_line', c['line'])}"
        if c.get("start_line"):
            anchor += f"-{c['line']}"
        out += ["-" * 72, f"INLINE {anchor} ({c.get('side', 'RIGHT')})", "-" * 72, "", c.get("body", ""), ""]
    return "\n".join(out)


def self_test():
    diff = (
        "diff --git a/src/a.ts b/src/a.ts\n"
        "--- a/src/a.ts\n"
        "+++ b/src/a.ts\n"
        "@@ -10,3 +10,4 @@\n"
        " ctx\n"
        "-gone\n"
        "+new1\n"
        "+new2\n"
        " ctx2\n"
    )
    files = commentable_lines(diff)
    assert files["src/a.ts"]["RIGHT"] == {10, 11, 12, 13}, files
    assert files["src/a.ts"]["LEFT"] == {10, 11, 12}, files

    ok = {"event": "COMMENT", "body": "s", "comments": [{"path": "src/a.ts", "line": 11, "side": "RIGHT", "body": "x"}]}
    assert validate(ok, files) == []

    bad = {"event": "COMMENT", "body": "s", "comments": [{"path": "src/a.ts", "line": 99, "side": "RIGHT", "body": "x"}]}
    assert len(validate(bad, files)) == 1

    span = {"event": "APPROVE", "body": "s",
            "comments": [{"path": "src/a.ts", "start_line": 12, "line": 11, "side": "RIGHT", "body": "x"}]}
    assert any("must be less than" in e for e in validate(span, files))

    missing = {"event": "NOPE", "body": "", "comments": []}
    assert len(validate(missing, {})) == 2
    print("self-test ok")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("payload", nargs="?")
    ap.add_argument("pr", nargs="?")
    ap.add_argument("--repo")
    ap.add_argument("--self-test", action="store_true")
    args = ap.parse_args()

    if args.self_test:
        return self_test()
    if not args.payload or not args.pr:
        ap.error("payload and pr are required")

    with open(args.payload) as f:
        payload = json.load(f)

    cmd = ["gh", "pr", "diff", args.pr] + (["--repo", args.repo] if args.repo else [])
    proc = subprocess.run(cmd, capture_output=True, text=True)
    if proc.returncode != 0:
        sys.exit(f"gh pr diff failed: {proc.stderr.strip()}")

    errors = validate(payload, commentable_lines(proc.stdout))
    if errors:
        print("INVALID — fix these before posting:\n", file=sys.stderr)
        for e in errors:
            print(f"  • {e}", file=sys.stderr)
        sys.exit(1)

    print(render(payload))
    n = len(payload.get("comments", []))
    print(f"\nOK — {n} inline comment{'s' if n != 1 else ''}, state {payload['event']}. Awaiting confirmation to post.")


if __name__ == "__main__":
    main()
