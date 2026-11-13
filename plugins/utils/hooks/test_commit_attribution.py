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
        self.assertIn("Jev request failed", error)

    def test_http_redirect_blocks_without_following_the_location(self):
        response = subprocess.CompletedProcess([], 0,
            '{"answers":{"attribution":{"noul":0}}}\n302', "")
        with patch.object(JevTransport, "run", return_value=response):
            status, error, _ = self.invoke('git commit -m "fix"')
        self.assertEqual(status, 2)
        self.assertIn("Jev returned an unsuccessful HTTP status", error)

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

    def test_heredoc_commit_reaches_jev_with_the_complete_message(self):
        command = "git commit -F - <<'EOF_MSG'\nfix: user's navigation\nEOF_MSG\n"
        status, error, requests = self.invoke(command, 0.1)
        self.assertEqual((status, error), (0, ""))
        self.assertEqual(self.body(requests[0])["state"]["shell_command"], command)
        self.assertEqual(self.body(requests[0])["state"]["message_sources"],
                         ["fix: user's navigation\n"])

    def test_attribution_in_a_tab_stripped_heredoc_is_blocked(self):
        command = 'git commit --file=- <<-"MSG"\n\tCo-Authored-By: Someone\n\tMSG\n'
        status, error, requests = self.invoke(command)
        self.assertEqual(status, 2)
        self.assertIn("remove co-author credits", error)
        self.assertEqual(self.body(requests[0])["state"]["message_sources"],
                         ["Co-Authored-By: Someone\n"])

    def test_issue_body_quoting_a_commit_needs_no_key_or_network(self):
        command = 'gh issue create --body "Example: git commit -F -"'
        self.assertEqual(self.invoke(command, key=""), (0, "", []))

    def test_file_writing_heredoc_with_a_commit_example_is_not_a_commit(self):
        command = "cat > notes <<'DOC'\ngit commit -F - <<'MSG'\nuser's example\nMSG\nDOC\n"
        self.assertEqual(self.invoke(command, key=""), (0, "", []))

    def test_quoted_shell_operators_do_not_turn_arguments_into_commands(self):
        self.assertEqual(self.invoke("echo ';' git commit -F -", key=""), (0, "", []))

    def test_git_log_searching_for_commit_is_not_a_commit(self):
        self.assertEqual(self.invoke("git log --grep commit", key=""), (0, "", []))

    def test_git_help_for_commit_is_not_a_commit(self):
        self.assertEqual(self.invoke("git --help commit", key=""), (0, "", []))

    def test_a_commit_after_another_commands_heredoc_is_still_checked(self):
        command = "cat <<'DOC'\ngit commit -F missing\nDOC\ngit commit -m fix"
        status, error, requests = self.invoke(command)
        self.assertEqual(status, 2)
        self.assertIn("remove co-author credits", error)
        self.assertEqual(len(requests), 1)

    def test_message_arguments_are_not_reinterpreted_as_file_options(self):
        status, error, requests = self.invoke("git commit -m '-F' -m 'fix'", 0.1)
        self.assertEqual((status, error), (0, ""))
        self.assertEqual(self.body(requests[0])["state"]["message_sources"], [])

    def test_stdin_without_a_heredoc_reports_how_to_supply_the_message(self):
        status, error, requests = self.invoke("git commit -F -")
        self.assertEqual(status, 2)
        self.assertIn("stdin message source (-F -) has no heredoc", error)
        self.assertIn("pass the message with -m or a file", error)
        self.assertEqual(requests, [])

    def test_dynamic_sources_report_the_reason_without_echoing_the_value(self):
        status, error, requests = self.invoke('git commit -F "$PRIVATE_MESSAGE_PATH"')
        self.assertEqual(status, 2)
        self.assertIn("dynamic message source", error)
        self.assertNotIn("PRIVATE_MESSAGE_PATH", error)
        self.assertEqual(requests, [])

    def test_stderr_heredoc_does_not_supply_the_commit_message(self):
        status, error, requests = self.invoke("git commit -F - 2<<MSG\nnot stdin\nMSG\n")
        self.assertEqual(status, 2)
        self.assertIn("stdin message source (-F -) has no heredoc", error)
        self.assertEqual(requests, [])

    def test_later_stdin_redirection_overrides_a_heredoc(self):
        command = "git commit -F - <<MSG <other-input\nnot stdin\nMSG\n"
        status, error, requests = self.invoke(command)
        self.assertEqual(status, 2)
        self.assertIn("stdin message source (-F -) has no heredoc", error)
        self.assertEqual(requests, [])

    def test_unterminated_commit_heredoc_reports_the_delimiter_problem(self):
        status, error, requests = self.invoke("git commit -F - <<MSG\nfix\n")
        self.assertEqual(status, 2)
        self.assertIn("unterminated heredoc", error)
        self.assertEqual(requests, [])

    def test_git_directory_options_on_other_commands_do_not_change_message_paths(self):
        with tempfile.TemporaryDirectory() as directory:
            Path(directory, "message").write_text("fix")
            status, error, requests = self.invoke(
                "git -C elsewhere status && git commit -Fmessage", 0.1, cwd=directory)
        self.assertEqual((status, error), (0, ""))
        self.assertEqual(self.body(requests[0])["state"]["message_sources"], ["fix"])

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
        self.assertIn("Jev returned an invalid decision", error)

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
        self.assertIn("cannot read message file", error)
        self.assertEqual(requests, [])

    def test_network_failure_blocks_without_disclosing_the_key(self):
        with patch.object(JevTransport, "run", side_effect=OSError("test-key")):
            status, error, _ = self.invoke('git commit -m "fix"')
        self.assertEqual(status, 2)
        self.assertIn("Jev request could not run or timed out", error)
        self.assertNotIn("test-key", error)


if __name__ == "__main__":
    unittest.main()
