// Self-check for the OpenCode adapter: a throwaway plugin root with one hook per
// event, driven through both the V1 hook object and the V2 setup(ctx).
// Run: node --test opencode/
import assert from "node:assert/strict";
import { mkdirSync, mkdtempSync, symlinkSync, writeFileSync } from "node:fs";
import os from "node:os";
import path from "node:path";
import { after, test } from "node:test";
import { pathToFileURL } from "node:url";

const config = mkdtempSync(path.join(os.tmpdir(), "hp-opencode-"));
process.env.OPENCODE_CONFIG_DIR = config;
const root = path.join(config, "skills", "henrique-plugins", "probe");
mkdirSync(path.join(root, "hooks"), { recursive: true });
// Dangling symlink alongside a real plugin must be ignored rather than crashing startup.
symlinkSync(path.join(config, "does-not-exist"), path.join(config, "skills", "henrique-plugins", "dangling"));

const script = (body) => `#!/bin/sh\nIN=$(cat)\n${body}\nexit 0\n`;
const context = (event, text) =>
  `printf '{"hookSpecificOutput":{"hookEventName":"${event}","additionalContext":"${text}"}}'`;
writeFileSync(path.join(root, "hooks", "start.sh"), script(context("SessionStart", "START-CTX")));
writeFileSync(path.join(root, "hooks", "route.sh"), script(`case "$IN" in *"route me"*) ${context("UserPromptSubmit", "ROUTE-CTX")} ;; esac`));
writeFileSync(path.join(root, "hooks", "gate.sh"), script(`case "$IN" in *FORBIDDEN*) echo "no way" >&2; exit 2 ;; esac`));
writeFileSync(path.join(root, "hooks", "edit.sh"), script(`case "$IN" in *'"file_path":"/tmp/a.txt"'*) ${context("PreToolUse", "EDIT-CTX")} ;; esac`));
writeFileSync(path.join(root, "hooks", "stop.sh"), script(`case "$IN" in *'"stop_hook_active":true'*) ;; *SubagentStop*) printf '{"decision":"block","reason":"finish sub"}' ;; *) printf '{"decision":"block","reason":"finish it"}' ;; esac`));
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

const plugin = (await import(pathToFileURL(path.join(import.meta.dirname, "henrique-plugins.js")))).default;

// ── V1: the hook object OpenCode 1.18.29 gets from server() ──────────────────

const prompts = [];
const client = { session: { prompt: async (req) => prompts.push(req) } };
const hooks = await plugin.server({ client, directory: config });
await hooks.event({ event: { type: "session.created", properties: { info: { id: "main", directory: config } } } });
await hooks.event({ event: { type: "session.created", properties: { info: { id: "sub", directory: config, parentID: "main" } } } });
const system = async (sessionID) => {
  const output = { system: [] };
  await hooks["experimental.chat.system.transform"]({ sessionID }, output);
  return output.system;
};

test("V1 SessionStart context reaches the main session only", async () => {
  assert.deepEqual(await system("main"), ["START-CTX"]);
  assert.deepEqual(await system("sub"), []);
});

test("V1 UserPromptSubmit context follows the current prompt", async () => {
  await hooks["chat.message"]({ sessionID: "main" }, { parts: [{ type: "text", text: "route me" }] });
  assert.deepEqual(await system("main"), ["START-CTX", "ROUTE-CTX"]);
  await hooks["chat.message"]({ sessionID: "main" }, { parts: [{ type: "text", text: "hello" }] });
  assert.deepEqual(await system("main"), ["START-CTX"]);
});

test("V1 PreToolUse exit 2 refuses the call, context from an edit persists", async () => {
  const before = hooks["tool.execute.before"];
  await assert.rejects(before({ tool: "bash", sessionID: "main", callID: "1" }, { args: { command: "echo FORBIDDEN" } }), /no way/);
  await before({ tool: "bash", sessionID: "main", callID: "2" }, { args: { command: "echo ok" } });
  await before({ tool: "write", sessionID: "main", callID: "3" }, { args: { filePath: "/tmp/a.txt", content: "" } });
  assert.deepEqual(await system("main"), ["START-CTX", "EDIT-CTX"]);
});

test("V1 Stop block prompts once, then stop_hook_active lets the turn end", async () => {
  await hooks.event({ event: { type: "session.idle", properties: { sessionID: "main" } } });
  assert.equal(prompts.length, 1);
  assert.equal(prompts[0].body.parts[0].text, "finish it");
  await hooks.event({ event: { type: "session.idle", properties: { sessionID: "main" } } });
  assert.equal(prompts.length, 1);
});

// ── V2: setup(ctx), as OpenCode 2 calls it ───────────────────────────────────

// The fake context keeps each registered hook under its domain name and
// replays events on demand, like the real subscription. emit() resolves once
// the consumer has finished handling the event it pushed.
function fakeContext() {
  const registered = {};
  const queue = [];
  let wake;
  const sent = [];
  const ctx = {
    location: { directory: config },
    session: {
      hook: async (name, callback) => {
        registered[`session.${name}`] = callback;
        return { dispose: async () => {} };
      },
      prompt: async (input) => sent.push(input),
    },
    tool: {
      hook: async (name, callback) => {
        registered[`tool.${name}`] = callback;
        return { dispose: async () => {} };
      },
    },
    event: {
      subscribe: ({ signal }) => ({
        async *[Symbol.asyncIterator]() {
          for (;;) {
            if (signal?.aborted) return;
            if (queue.length) {
              const { event, done } = queue.shift();
              yield event;
              done();
            } else {
              // Like the real stream, an abort ends the iteration.
              await new Promise((resolve) => {
                wake = resolve;
                signal?.addEventListener("abort", resolve, { once: true });
              });
            }
          }
        },
      }),
    },
  };
  const emit = (event) =>
    new Promise((resolve) => {
      queue.push({ event, done: resolve });
      wake?.();
      wake = undefined;
    });
  return { ctx, registered, emit, sent };
}

const v2 = fakeContext();
const dispose = await plugin.setup(v2.ctx);
// Tests run after the module body, so dispose can only happen in a hook.
after(dispose);

const v2System = async (sessionID) => {
  const event = { sessionID, agent: "build", model: {}, system: [], messages: [], options: {}, tools: {} };
  await v2.registered["session.context"](event);
  return event.system.map((part) => part.text);
};

await v2.emit({ type: "session.created", data: { sessionID: "main", location: { directory: config } } });
await v2.emit({ type: "session.created", data: { sessionID: "sub", location: { directory: config }, info: { id: "sub", parentID: "main" } } });

test("V2 SessionStart context reaches the main session only", async () => {
  assert.deepEqual(await v2System("main"), ["START-CTX"]);
  assert.deepEqual(await v2System("sub"), []);
});

test("V2 UserPromptSubmit context follows the current prompt", async () => {
  await v2.registered["session.prompt"]({ sessionID: "main", prompt: { text: "route me" } });
  assert.deepEqual(await v2System("main"), ["START-CTX", "ROUTE-CTX"]);
  await v2.registered["session.prompt"]({ sessionID: "main", prompt: { text: "hello" } });
  assert.deepEqual(await v2System("main"), ["START-CTX"]);
});

test("V2 execute.before refuses the call, context from an edit persists", async () => {
  const before = v2.registered["tool.execute.before"];
  assert.throws(() => before({ tool: "shell", sessionID: "main", id: "1", input: { command: "echo FORBIDDEN" } }), /no way/);
  await before({ tool: "shell", sessionID: "main", id: "2", input: { command: "echo ok" } });
  await before({ tool: "write", sessionID: "main", id: "3", input: { path: "/tmp/a.txt", content: "" } });
  assert.deepEqual(await v2System("main"), ["START-CTX", "EDIT-CTX"]);
});

test("V2 Stop block prompts once, then stop_hook_active lets the turn end", async () => {
  await v2.emit({ type: "session.idle", data: { sessionID: "main" } });
  assert.equal(v2.sent.length, 1);
  assert.equal(v2.sent[0].prompt.text, "finish it");
  await v2.emit({ type: "session.idle", data: { sessionID: "main" } });
  assert.equal(v2.sent.length, 1);
});

test("V2 SubagentStop runs for a session with a parent, even after an update without info", async () => {
  await v2.emit({ type: "session.updated", data: { sessionID: "sub", location: { directory: config } } });
  await v2.emit({ type: "session.idle", data: { sessionID: "sub" } });
  assert.equal(v2.sent.length, 2);
  assert.equal(v2.sent[1].sessionID, "sub");
  assert.equal(v2.sent[1].prompt.text, "finish sub");
});
