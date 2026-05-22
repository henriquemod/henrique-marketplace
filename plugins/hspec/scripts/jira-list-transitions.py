#!/usr/bin/env python3
"""Enumerate available transitions for a Jira issue.

Usage: jira-list-transitions.py --ticket KEY [--verbose]
"""

import argparse
import json
import os
import re
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "lib"))
import jira_common  # noqa: E402


TICKET_RE = re.compile(r"^[A-Z][A-Z0-9]+-[0-9]+$")


def main() -> int:
    parser = argparse.ArgumentParser(description="List available Jira transitions for an issue.")
    parser.add_argument("--ticket", required=True, help="Jira ticket key (e.g., ABC-123)")
    parser.add_argument("--verbose", action="store_true", help="Verbose HTTP logging to stderr")
    args = parser.parse_args()

    if not TICKET_RE.match(args.ticket):
        sys.stderr.write(jira_common.format_error("INVALID_TICKET") + "\n")
        return 1

    env = jira_common.load_jira_env()

    try:
        status, body = jira_common.http_request(
            "GET",
            f"/rest/api/3/issue/{args.ticket}/transitions",
            env,
            verbose=args.verbose,
        )
    except jira_common.JiraNetworkError as err:
        sys.stderr.write(jira_common.format_error("NETWORK", str(err)) + "\n")
        return 1

    if not (200 <= status < 300):
        sys.stderr.write(jira_common.format_error(jira_common.map_http_status(status)) + "\n")
        return 1

    raw_transitions = body.get("transitions", []) if isinstance(body, dict) else []
    transitions = []
    if isinstance(raw_transitions, list):
        for t in raw_transitions:
            if not isinstance(t, dict):
                continue
            to_obj = t.get("to") or {}
            to_status = to_obj.get("name", "") if isinstance(to_obj, dict) else ""
            transitions.append({
                "id": t.get("id", "") or "",
                "name": t.get("name", "") or "",
                "to_status": to_status or "",
            })

    payload = {"ok": True, "transitions": transitions}
    sys.stdout.write(json.dumps(payload, ensure_ascii=False, separators=(",", ":")) + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
