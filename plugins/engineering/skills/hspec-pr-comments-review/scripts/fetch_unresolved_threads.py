#!/usr/bin/env python3
"""Fetch all unresolved review threads for a GitHub PR.

Usage: python3 fetch_unresolved_threads.py <owner> <repo> <pr_number>
Output: JSON with PR metadata, diff context, and unresolved threads to stdout.
"""
from __future__ import annotations

import json
import subprocess
import sys

THREADS_QUERY = """
query($owner: String!, $repo: String!, $pr: Int!, $cursor: String) {
  repository(owner: $owner, name: $repo) {
    pullRequest(number: $pr) {
      title
      url
      body
      headRefName
      baseRefName
      commits(last: 30) {
        nodes {
          commit {
            messageHeadline
            messageBody
            oid
          }
        }
      }
      reviewThreads(first: 100, after: $cursor) {
        pageInfo { hasNextPage endCursor }
        nodes {
          id
          isResolved
          isOutdated
          isCollapsed
          path
          line
          startLine
          originalLine
          originalStartLine
          diffSide
          subjectType
          viewerCanReply
          viewerCanResolve
          comments(first: 50) {
            nodes {
              id
              databaseId
              body
              author { login }
              createdAt
              updatedAt
              url
              path
              line
              startLine
              originalLine
              originalStartLine
            }
          }
        }
      }
    }
  }
}
"""


def run_gh(cmd: list[str]) -> str:
    result = subprocess.run(cmd, capture_output=True, text=True)
    if result.returncode != 0:
        print(f"gh command failed (exit {result.returncode}):", file=sys.stderr)
        print(result.stderr, file=sys.stderr)
        sys.exit(1)
    return result.stdout


def fetch_threads_page(owner: str, repo: str, pr: int, cursor: str | None = None) -> dict:
    cmd = [
        "gh", "api", "graphql",
        "-F", f"owner={owner}",
        "-F", f"repo={repo}",
        "-F", f"pr={pr}",
        "-f", f"query={THREADS_QUERY}",
    ]
    if cursor:
        cmd.extend(["-F", f"cursor={cursor}"])

    data = json.loads(run_gh(cmd))

    if "errors" in data:
        print(json.dumps(data["errors"], indent=2), file=sys.stderr)
        sys.exit(1)

    return data


def fetch_pr_diff_files(owner: str, repo: str, pr: int) -> list[dict]:
    """Fetch per-file diff patches via REST API."""
    raw = run_gh([
        "gh", "api",
        f"repos/{owner}/{repo}/pulls/{pr}/files",
        "--paginate",
    ])
    # --paginate may concatenate JSON arrays; handle both cases
    raw = raw.strip()
    if raw.startswith("["):
        # Could be concatenated arrays: ][
        raw = raw.replace("][", ",")
    files = json.loads(raw)
    return [
        {
            "filename": f["filename"],
            "status": f["status"],
            "patch": f.get("patch", ""),
        }
        for f in files
    ]


def main():
    if len(sys.argv) != 4:
        print(f"Usage: {sys.argv[0]} <owner> <repo> <pr_number>", file=sys.stderr)
        sys.exit(1)

    owner, repo, pr_number = sys.argv[1], sys.argv[2], int(sys.argv[3])

    # Fetch threads and PR metadata
    all_unresolved = []
    cursor = None
    pr_meta = None

    while True:
        data = fetch_threads_page(owner, repo, pr_number, cursor)
        pr = data["data"]["repository"]["pullRequest"]

        if pr_meta is None:
            commits = [
                {
                    "sha": c["commit"]["oid"][:8],
                    "message": c["commit"]["messageHeadline"],
                    "body": c["commit"]["messageBody"],
                }
                for c in pr["commits"]["nodes"]
            ]
            pr_meta = {
                "title": pr["title"],
                "url": pr["url"],
                "body": pr["body"] or "",
                "headRefName": pr["headRefName"],
                "baseRefName": pr["baseRefName"],
                "commits": commits,
            }

        threads = pr["reviewThreads"]
        for thread in threads["nodes"]:
            if not thread["isResolved"]:
                all_unresolved.append(thread)

        if not threads["pageInfo"]["hasNextPage"]:
            break
        cursor = threads["pageInfo"]["endCursor"]

    # Fetch diff patches for files that have unresolved threads
    thread_files = {t["path"] for t in all_unresolved if t.get("path")}
    diff_files = fetch_pr_diff_files(owner, repo, pr_number)
    diff_by_file = {
        f["filename"]: f["patch"]
        for f in diff_files
        if f["filename"] in thread_files
    }

    # Attach relevant diff patch to each thread
    for thread in all_unresolved:
        thread["diff_patch"] = diff_by_file.get(thread.get("path", ""), "")

    output = {
        "pr": pr_meta,
        "unresolved_threads": all_unresolved,
        "total_unresolved": len(all_unresolved),
    }
    print(json.dumps(output, indent=2))


if __name__ == "__main__":
    main()
