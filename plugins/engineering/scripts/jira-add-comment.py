#!/usr/bin/env python3
"""Add an ADF comment to an existing Jira issue.

Usage: jira-add-comment.py --ticket KEY --body-file PATH [--verbose]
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
    parser = argparse.ArgumentParser(description="Add an ADF comment to a Jira issue.")
    parser.add_argument("--ticket", required=True, help="Jira ticket key (e.g. ABC-123)")
    parser.add_argument("--body-file", required=True, help="Path to ADF JSON body file")
    parser.add_argument("--verbose", action="store_true", help="Verbose HTTP logging to stderr")
    args = parser.parse_args()

    if not TICKET_RE.match(args.ticket):
        sys.stderr.write(jira_common.format_error("INVALID_TICKET") + "\n")
        return 1

    env = jira_common.load_jira_env()

    try:
        with open(args.body_file, "r", encoding="utf-8") as fh:
            adf_doc = json.load(fh)
    except (OSError, ValueError):
        sys.stderr.write(jira_common.format_error("INVALID_TICKET", "ADF body inválido") + "\n")
        return 1

    if not isinstance(adf_doc, dict) or adf_doc.get("type") != "doc":
        sys.stderr.write(jira_common.format_error("INVALID_TICKET", "ADF body inválido") + "\n")
        return 1

    payload = {"body": adf_doc}
    path = f"/rest/api/3/issue/{args.ticket}/comment"

    try:
        status, body = jira_common.http_request(
            "POST",
            path,
            env,
            body=payload,
            verbose=args.verbose,
        )
    except jira_common.JiraNetworkError as err:
        sys.stderr.write(jira_common.format_error("NETWORK", str(err)) + "\n")
        return 1

    if not (200 <= status < 300):
        sys.stderr.write(jira_common.format_error(jira_common.map_http_status(status)) + "\n")
        return 1

    comment_id = body.get("id", "") if isinstance(body, dict) else ""
    if not comment_id:
        sys.stderr.write(jira_common.format_error("UNKNOWN", "Resposta sem id do comentário") + "\n")
        return 1

    out = {"ok": True, "comment_id": str(comment_id)}
    sys.stdout.write(json.dumps(out, ensure_ascii=False, separators=(",", ":")) + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
