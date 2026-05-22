#!/usr/bin/env python3
"""Fetch a Jira issue's summary, status, and project key.

Usage: jira-get-issue.py --ticket KEY [--verbose]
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
    parser = argparse.ArgumentParser(description="Fetch Jira issue summary/status/project.")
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
            f"/rest/api/3/issue/{args.ticket}",
            env,
            query={"fields": "summary,status,project"},
            verbose=args.verbose,
        )
    except jira_common.JiraNetworkError as err:
        sys.stderr.write(jira_common.format_error("NETWORK", str(err)) + "\n")
        return 1

    if not (200 <= status < 300):
        sys.stderr.write(jira_common.format_error(jira_common.map_http_status(status)) + "\n")
        return 1

    fields = body.get("fields", {}) if isinstance(body, dict) else {}
    summary = fields.get("summary", "") or ""
    status_obj = fields.get("status") or {}
    status_name = status_obj.get("name", "") if isinstance(status_obj, dict) else ""
    project_obj = fields.get("project") or {}
    project_key = project_obj.get("key", "") if isinstance(project_obj, dict) else ""

    payload = {
        "ok": True,
        "ticket": args.ticket,
        "summary": summary,
        "status": status_name,
        "project_key": project_key,
    }
    sys.stdout.write(json.dumps(payload, ensure_ascii=False, separators=(",", ":")) + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
