"""Hook contracts: Jev decides; unsafe or unavailable decisions stop the commit."""

import contextlib
import importlib.util
import io
import json
import os
from pathlib import Path
import sys
import subprocess
import tempfile
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location("guard", Path(__file__).with_name("commit-attribution.py"))
guard = importlib.util.module_from_spec(spec)
spec.loader.exec_module(guard)


class JevTransport:
    def __init__(self, probability):
        self.probability = probability
        self.requests = []

    def run(self, argv, **kwargs):
        self.requests.append({"argv": argv, **kwargs})
        body = json.dumps({"answers": {"attribution": {"noul": self.probability}}})
        return subprocess.CompletedProcess(argv, 0, body + "\n200", "")


class CommitAttributionTests(unittest.TestCase):
    def invoke(self, command, probability=0.9, key="test-key", argv=None, cwd=None):
        transport = JevTransport(probability)
        payload = {"tool_input": {"command": command}, "cwd": cwd or os.getcwd()}
        stderr = io.StringIO()
        with patch.dict(os.environ, {"JEV_API": key}, clear=True), \
                patch.object(sys, "argv", argv or ["guard"]), \
                patch.object(sys, "stdin", io.StringIO(json.dumps(payload))), \
                patch.object(guard.subprocess, "run", side_effect=transport.run), \
                contextlib.redirect_stderr(stderr):
            status = guard.main()
        return status, stderr.getvalue(), transport.requests

    def body(self, request):
        argv = request["argv"]
        return json.loads(argv[argv.index("--data-binary") + 1])

    def test_macos_uses_native_curl_without_loading_user_curlrc(self):
        with patch.object(sys, "platform", "darwin"):
            _, _, requests = self.invoke('git commit -m "fix"')
        self.assertEqual(requests[0]["argv"][:2], ["/usr/bin/curl", "-q"])
        self.assertNotIn("--insecure", requests[0]["argv"])
        self.assertNotIn("-k", requests[0]["argv"])

    def test_curl_failure_blocks_even_if_stdout_contains_an_allow_decision(self):
        response = subprocess.CompletedProcess([], 60,
            '{"answers":{"attribution":{"noul":0}}}\n200', "certificate failure")
        with patch.object(JevTransport, "run", return_value=response):
            status, error, _ = self.invoke('git commit -m "fix"')
        self.assertEqual(status, 2)
        self.assertIn("validation unavailable", error)

    def test_http_redirect_blocks_without_following_the_location(self):
        response = subprocess.CompletedProcess([], 0,
            '{"answers":{"attribution":{"noul":0}}}\n302', "")
        with patch.object(JevTransport, "run", return_value=response):
            status, error, _ = self.invoke('git commit -m "fix"')
        self.assertEqual(status, 2)
        self.assertIn("validation unavailable", error)

    def test_blocks_when_jev_reports_attribution_at_the_threshold(self):
        status, error, _ = self.invoke('git commit -m "Co-Authored-By: Claude <noreply@anthropic.com>"', 0.5)
        self.assertEqual(status, 2)
        self.assertIn("remove co-author credits", error)

    def test_allows_when_jev_reports_no_attribution(self):
        status, error, _ = self.invoke('git commit -m "fix cursor navigation"', 0.49)
        self.assertEqual((status, error), (0, ""))

    def test_non_commit_commands_need_no_key_or_network(self):
        status, error, requests = self.invoke("git status", key="")
        self.assertEqual((status, error, requests), (0, "", []))

    def test_missing_key_blocks_commits_without_sending_a_request(self):
        status, error, requests = self.invoke('git commit -m "fix"', key="")
        self.assertEqual(status, 2)
        self.assertIn("JEV_API", error)
        self.assertEqual(requests, [])

    def test_key_missing_from_host_environment_is_read_from_the_user_shell(self):
        with tempfile.TemporaryDirectory() as directory:
            shell = Path(directory, "shell")
            shell.write_text('#!/bin/sh\necho "noisy rc output"\nJEV_API=shell-key; export JEV_API\nexec /bin/sh -c "$2" "$3" "$4"\n')
            shell.chmod(0o755)
            run = subprocess.run
            transport = JevTransport(0.1)
            payload = {"tool_input": {"command": 'git commit -m "fix"'}, "cwd": directory}
            with patch.dict(os.environ, {"SHELL": str(shell), "PATH": os.environ["PATH"]}, clear=True), \
                    patch.object(sys, "argv", ["guard"]), \
                    patch.object(sys, "stdin", io.StringIO(json.dumps(payload))), \
                    patch.object(guard.subprocess, "run",
                                 side_effect=lambda argv, **kw: run(argv, **kw) if argv[0] == str(shell) else transport.run(argv, **kw)):
                status = guard.main()
        self.assertEqual(status, 0)
        self.assertEqual(transport.requests[0]["input"], "Authorization: Bearer shell-key\nContent-Type: application/json\n")

    def test_invalid_api_decision_blocks_instead_of_approving(self):
        status, error, _ = self.invoke('git commit -m "fix"', "false")
        self.assertEqual(status, 2)
        self.assertIn("validation unavailable", error)

    def test_passes_the_key_as_a_bearer_header_and_command_as_state(self):
        command = 'git commit -m "Made-with: Cursor"'
        _, _, requests = self.invoke(command)
        self.assertEqual(requests[0]["input"], "Authorization: Bearer test-key\nContent-Type: application/json\n")
        self.assertNotIn("test-key", " ".join(requests[0]["argv"]))
        body = self.body(requests[0])
        self.assertEqual(body["state"]["shell_command"], command)
        self.assertEqual(body["questions"]["attribution"]["type"], "noul")

    def test_message_file_contents_reach_jev_from_the_hook_working_directory(self):
        with tempfile.TemporaryDirectory() as directory:
            Path(directory, "message").write_text("fix\n\nClaude-Session: https://claude.ai/code/session_example")
            _, _, requests = self.invoke("git -C . commit --file=message", cwd=directory)
        self.assertEqual(self.body(requests[0])["state"]["message_sources"],
                         ["fix\n\nClaude-Session: https://claude.ai/code/session_example"])

    def test_git_hook_reads_the_final_message_without_modifying_it(self):
        with tempfile.TemporaryDirectory() as directory:
            message = Path(directory, "COMMIT_EDITMSG")
            message.write_text("fix\n\nCo-authored-by: Codex <noreply@openai.com>")
            status, _, requests = self.invoke("", argv=["guard", "--commit-msg", str(message)])
            self.assertEqual(self.body(requests[0])["state"]["commit_message"], message.read_text())
            self.assertEqual(message.read_text(), "fix\n\nCo-authored-by: Codex <noreply@openai.com>")
        self.assertEqual(status, 2)

    def test_unreadable_message_file_blocks_before_network(self):
        status, error, requests = self.invoke("git commit -F /does-not-exist/commit-message")
        self.assertEqual(status, 2)
        self.assertIn("validation unavailable", error)
        self.assertEqual(requests, [])

    def test_network_failure_blocks_without_disclosing_the_key(self):
        with patch.object(JevTransport, "run", side_effect=OSError("test-key")):
            status, error, _ = self.invoke('git commit -m "fix"')
        self.assertEqual(status, 2)
        self.assertIn("validation unavailable", error)
        self.assertNotIn("test-key", error)


if __name__ == "__main__":
    unittest.main()
