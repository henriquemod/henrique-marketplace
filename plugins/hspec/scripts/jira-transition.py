#!/usr/bin/env python3
"""Execute a Jira issue transition by id.

Usage: jira-transition.py --ticket KEY --transition-id ID [--verbose]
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
    parser = argparse.ArgumentParser(description="Execute a Jira issue transition by id.")
    parser.add_argument("--ticket", required=True, help="Jira ticket key (e.g., ABC-123)")
    parser.add_argument("--transition-id", required=True, help="Transition id to execute")
    parser.add_argument("--verbose", action="store_true", help="Verbose HTTP logging to stderr")
    args = parser.parse_args()

    if not TICKET_RE.match(args.ticket):
        sys.stderr.write(jira_common.format_error("INVALID_TICKET") + "\n")
        return 1

    env = jira_common.load_jira_env()

    # 1. GET issue to capture FROM status name.
    try:
        status, body = jira_common.http_request(
            "GET",
            f"/rest/api/3/issue/{args.ticket}",
            env,
            query={"fields": "status"},
            verbose=args.verbose,
        )
    except jira_common.JiraNetworkError as err:
        sys.stderr.write(jira_common.format_error("NETWORK", str(err)) + "\n")
        return 1

    if not (200 <= status < 300):
        sys.stderr.write(jira_common.format_error(jira_common.map_http_status(status)) + "\n")
        return 1

    fields = body.get("fields", {}) if isinstance(body, dict) else {}
    status_obj = fields.get("status") or {}
    from_status = status_obj.get("name", "") if isinstance(status_obj, dict) else ""

    # 2. GET /transitions and find the matching id -> to.name.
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
    to_status = None
    if isinstance(raw_transitions, list):
        for t in raw_transitions:
            if not isinstance(t, dict):
                continue
            if str(t.get("id", "")) == str(args.transition_id):
                to_obj = t.get("to") or {}
                to_status = to_obj.get("name", "") if isinstance(to_obj, dict) else ""
                break

    if to_status is None:
        sys.stderr.write(
            jira_common.format_error("INVALID_TICKET", "transition-id desconhecido") + "\n"
        )
        return 1

    # 3. POST transition.
    try:
        status, body = jira_common.http_request(
            "POST",
            f"/rest/api/3/issue/{args.ticket}/transitions",
            env,
            body={"transition": {"id": str(args.transition_id)}},
            verbose=args.verbose,
        )
    except jira_common.JiraNetworkError as err:
        sys.stderr.write(jira_common.format_error("NETWORK", str(err)) + "\n")
        return 1

    if not (200 <= status < 300):
        sys.stderr.write(jira_common.format_error(jira_common.map_http_status(status)) + "\n")
        return 1

    payload = {
        "ok": True,
        "transition_id": str(args.transition_id),
        "from": from_status or "",
        "to": to_status or "",
    }
    sys.stdout.write(json.dumps(payload, ensure_ascii=False, separators=(",", ":")) + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
