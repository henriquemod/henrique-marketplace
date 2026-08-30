// Self-check for the OpenCode adapter: a throwaway plugin root with one hook per
// event, driven through the plugin API with a fake client.
// Run: node --test opencode/
import assert from "node:assert/strict";
import { mkdirSync, mkdtempSync, writeFileSync } from "node:fs";
import os from "node:os";
import path from "node:path";
import { test } from "node:test";
import { pathToFileURL } from "node:url";

const config = mkdtempSync(path.join(os.tmpdir(), "hp-opencode-"));
process.env.OPENCODE_CONFIG_DIR = config;
const root = path.join(config, "skills", "henrique-plugins", "probe");
mkdirSync(path.join(root, "hooks"), { recursive: true });

const script = (body) => `#!/bin/sh\nIN=$(cat)\n${body}\nexit 0\n`;
const context = (event, text) =>
  `printf '{"hookSpecificOutput":{"hookEventName":"${event}","additionalContext":"${text}"}}'`;
writeFileSync(path.join(root, "hooks", "start.sh"), script(context("SessionStart", "START-CTX")));
writeFileSync(path.join(root, "hooks", "route.sh"), script(`case "$IN" in *"route me"*) ${context("UserPromptSubmit", "ROUTE-CTX")} ;; esac`));
writeFileSync(path.join(root, "hooks", "gate.sh"), script(`case "$IN" in *FORBIDDEN*) echo "no way" >&2; exit 2 ;; esac`));
writeFileSync(path.join(root, "hooks", "edit.sh"), script(`case "$IN" in *'"file_path":"/tmp/a.txt"'*) ${context("PreToolUse", "EDIT-CTX")} ;; esac`));
writeFileSync(path.join(root, "hooks", "stop.sh"), script(`case "$IN" in *'"stop_hook_active":true'*) ;; *) printf '{"decision":"block","reason":"finish it"}' ;; esac`));
const hook = (file, matcher) => [{ matcher, hooks: [{ type: "command", command: `sh "\${CLAUDE_PLUGIN_ROOT}/hooks/${file}"`, timeout: 5 }] }];
writeFileSync(
  path.join(root, "hooks", "hooks.json"),
  JSON.stringify({
    hooks: {
      SessionStart: hook("start.sh"),
      UserPromptSubmit: hook("route.sh", "*"),
      PreToolUse: [...hook("gate.sh", "Bash"), ...hook("edit.sh", "Write|Edit")],
      Stop: hook("stop.sh", "*"),
      SubagentStop: hook("stop.sh", "*"),
    },
  }),
);

const prompts = [];
const client = { session: { prompt: async (req) => prompts.push(req) } };
const plugin = (await import(pathToFileURL(path.join(import.meta.dirname, "henrique-plugins.js")))).default;
const hooks = await plugin({ client, directory: config });
await hooks.event({ event: { type: "session.created", properties: { info: { id: "main", directory: config } } } });
await hooks.event({ event: { type: "session.created", properties: { info: { id: "sub", directory: config, parentID: "main" } } } });
const system = async (sessionID) => {
  const output = { system: [] };
  await hooks["experimental.chat.system.transform"]({ sessionID }, output);
  return output.system;
};

test("SessionStart context reaches the main session only", async () => {
  assert.deepEqual(await system("main"), ["START-CTX"]);
  assert.deepEqual(await system("sub"), []);
});

test("UserPromptSubmit context follows the current prompt", async () => {
  await hooks["chat.message"]({ sessionID: "main" }, { parts: [{ type: "text", text: "route me" }] });
  assert.deepEqual(await system("main"), ["START-CTX", "ROUTE-CTX"]);
  await hooks["chat.message"]({ sessionID: "main" }, { parts: [{ type: "text", text: "hello" }] });
  assert.deepEqual(await system("main"), ["START-CTX"]);
});

test("PreToolUse exit 2 refuses the call, context from an edit persists", async () => {
  const before = hooks["tool.execute.before"];
  await assert.rejects(before({ tool: "bash", sessionID: "main", callID: "1" }, { args: { command: "echo FORBIDDEN" } }), /no way/);
  await before({ tool: "bash", sessionID: "main", callID: "2" }, { args: { command: "echo ok" } });
  await before({ tool: "write", sessionID: "main", callID: "3" }, { args: { filePath: "/tmp/a.txt", content: "" } });
  assert.deepEqual(await system("main"), ["START-CTX", "EDIT-CTX"]);
});

test("Stop block prompts once, then stop_hook_active lets the turn end", async () => {
  await hooks.event({ event: { type: "session.idle", properties: { sessionID: "main" } } });
  assert.equal(prompts.length, 1);
  assert.equal(prompts[0].body.parts[0].text, "finish it");
  await hooks.event({ event: { type: "session.idle", properties: { sessionID: "main" } } });
  assert.equal(prompts.length, 1);
});
