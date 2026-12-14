# Commit attribution guard

The utils plugin runs a `PreToolUse` hook on Claude Code, Codex and OpenCode shell tools. It asks Jev whether a proposed commit contains any co-author credit or AI attribution, including session links. A probability of at least 0.5 blocks the tool call with exit 2 and asks the agent to remove the attribution. Human co-author credits are blocked too. Messages are never rewritten.

## Setup

Requires Python 3, curl and a TypeSafe API key. macOS uses `/usr/bin/curl` with native system certificate trust; other platforms use curl from `PATH`. No Python packages or certificate environment variables are required. Export `JEV_API` in the environment that **starts the host**, then install or sync utils and restart the host. `JEV_API_KEY` is accepted as a fallback. If neither is in the host environment (common when a GUI app such as T3 Code or a Dock launcher starts the host without reading `~/.zshrc`), the hook asks `$SHELL -ic` for the exported value, with a three-second limit. A `.env` file is not loaded automatically.

Set the key through your shell's secret manager or environment configuration. Do not put its literal value in a commit command, hook JSON, or this repository. This hook does not install or persist credentials.

Update the `utils` plugin in your host after updating this checkout (for OpenCode/Pi, `git pull` and restart). Codex also requires trusting the changed hook through `/hooks`.

Each matching command makes one authenticated request to `https://api.typesafe.ai/v1/systemone` with `model: jev-latest` and a `noul` question. Jev receives the shell command and available message sources. Missing keys, unreadable files, malformed responses, network failures and the eight-second curl deadline block the commit attempt. Unrelated commands return immediately without a key or request. There is no automatic retry or allow-on-error fallback.

## Check the final Git message in any client

The plugin hook is an early check. For Cursor, terminal commits, editors, or attribution injected after the tool call, invoke the same checker from your repository's `commit-msg` hook:

```sh
#!/bin/sh
exec python3 /absolute/path/to/henrique-marketplace/plugins/utils/hooks/commit-attribution.py --commit-msg "$1"
```

Use `git rev-parse --git-path hooks/commit-msg` to locate the hook path, save the wrapper there, and make it executable. If a hook already exists, add a checker invocation that exits on failure to that hook instead of replacing it. The Git process also needs to inherit `JEV_API`. This entry point returns nonzero to reject the commit and reads the actual message file. No Git hooks are installed automatically.

Git hooks can be bypassed with `--no-verify`. Later hooks or provider-side changes can still alter a message after this check. This is a local guard, not server-side enforcement, and model decisions can be wrong.

## Scope of the early check

The applicability filter checks command words for the `git commit` subcommand, including simple command chains. Commit examples inside quoted arguments, comments, or another command's heredoc do not trigger it. Jev judges the proposed attribution, rather than a fixed list of provider patterns. Static `-F` / `--file` sources, `-C` / `-c` / `--reuse-message` / `--reedit-message` sources, and `--amend --no-edit` messages are included. The checker respects the payload's working directory and simple `git -C` or `cd` paths. It never executes the submitted shell command.

`-F -` and `--file=-` are supported when a heredoc supplies the commit's standard input. Quoted delimiters and tab-stripping `<<-` work, and the complete command and message body reach Jev. Piped or otherwise unknown stdin is refused; pass the message with `-m` or a file instead. Refusals name the cause, such as a missing heredoc, dynamic source, missing key, unreadable file, or failed Jev request. Error output does not include keys, message contents, paths, or remote response bodies.

This is not a shell interpreter. Aliases, wrapper scripts, dynamically generated messages, complex directory changes, interactive editors, and later provider injection are not fully inspectable before execution. Unreadable or dynamic file references block early; use the Git hook for final-message checks. Pi has no hook adapter in this repository. Cursor does not load this Claude-style hook manifest, so use the Git entry point there.

## Provider research

Sources checked on 2026-10-28:

- [Claude Code settings](https://code.claude.com/docs/en/settings-reference#attribution): configurable co-author text and a separate `attribution.sessionUrl` setting for `Claude-Session` links.
- [Cursor CLI configuration](https://cursor.com/docs/cli/reference/configuration): `attribution.attributeCommitsToAgent` adds a "Made with Cursor" trailer. [Cursor cloud security](https://prod.cursor.com/docs/cloud-agent/security-network) also documents co-author attribution for the person starting an agent.
- [Codex attribution issue](https://github.com/openai/codex/issues/31619): reports historical `Co-authored-by` support and a version-dependent removal. The [current official configuration reference](https://learn.chatgpt.com/docs/config-file/config-reference) did not establish a current universal trailer. The checker treats Codex/OpenAI credits as attribution without assuming every version emits one.
- [GitHub Copilot configuration](https://docs.github.com/en/copilot/reference/copilot-cli-reference/cli-config-dir-reference): documents `includeCoAuthoredBy`.
- [Aider Git integration](https://aider.chat/docs/git.html): supports co-author trailers, `aider:` message prefixes, and author/committer metadata. This checker inspects messages, not Git identity metadata.
- [TypeSafe API](https://docs.typesafe.ai/api/system-one): bearer authentication, `jev-latest`, typed questions, and `answers.<name>.noul` probabilities.

Gemini, Cline and Windsurf are named in the question as possible providers, without claiming a verified default signature. Ordinary descriptions of work on these products should be allowed. All co-author credits and AI credit signatures should be rejected, including unfamiliar providers.

## Verification

Run `python3 -m unittest discover -s plugins/utils/hooks -p 'test_*.py'`. Tests replace the external curl process and verify hook decisions and request construction. They do not establish the live model's classification accuracy or live host dispatch.
