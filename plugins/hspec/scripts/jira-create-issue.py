#!/usr/bin/env python3
"""Create a Jira issue with a pre-built ADF body.

Usage: jira-create-issue.py --project KEY --summary STR --body-file PATH
                            [--issue-type TYPE] [--verbose]
"""

import argparse
import json
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "lib"))
import jira_common  # noqa: E402


def main() -> int:
    parser = argparse.ArgumentParser(description="Create a Jira issue with ADF body.")
    parser.add_argument("--project", required=True, help="Jira project key")
    parser.add_argument("--summary", required=True, help="Issue summary")
    parser.add_argument("--body-file", required=True, help="Path to ADF JSON body file")
    parser.add_argument("--issue-type", default="Task", help="Issue type name (default: Task)")
    parser.add_argument("--verbose", action="store_true", help="Verbose HTTP logging to stderr")
    args = parser.parse_args()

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

    payload = {
        "fields": {
            "project": {"key": args.project},
            "summary": args.summary,
            "issuetype": {"name": args.issue_type},
            "description": adf_doc,
        }
    }

    try:
        status, body = jira_common.http_request(
            "POST",
            "/rest/api/3/issue",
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

    key = body.get("key", "") if isinstance(body, dict) else ""
    if not key:
        sys.stderr.write(jira_common.format_error("UNKNOWN", "Resposta sem chave do ticket") + "\n")
        return 1

    out = {
        "ok": True,
        "ticket": key,
        "url": f"{env['url']}/browse/{key}",
    }
    sys.stdout.write(json.dumps(out, ensure_ascii=False, separators=(",", ":")) + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
