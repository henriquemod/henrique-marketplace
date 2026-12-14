// henrique-plugins — OpenCode adapter.
//
// OpenCode has no hooks.json, so this plugin runs the hook scripts the
// marketplace ships (each plugin's hooks/hooks.json) on the same stdin JSON
// Claude Code and Codex send, and maps the output back:
//   SessionStart / UserPromptSubmit / PreToolUse additionalContext → system prompt
//   PreToolUse exit 2, or a deny/block decision → the tool call is refused
//   Stop / SubagentStop {"decision":"block"} → the reason goes back as the next prompt
// The plugin roots are the symlinks under
// <opencode config>/skills/henrique-plugins/, which OpenCode also scans for skills.
//
// OpenCode 2 loads plugins as { id, setup(ctx) }; OpenCode 1 calls the exported
// function with { client, directory }. Both entries share the hook logic below.

import { spawnSync } from "node:child_process";
import { existsSync, readdirSync, readFileSync, realpathSync } from "node:fs";
import os from "node:os";
import path from "node:path";

const CONFIG_DIR =
  process.env.OPENCODE_CONFIG_DIR ||
  path.join(process.env.XDG_CONFIG_HOME || path.join(os.homedir(), ".config"), "opencode");
const ROOTS_DIR = path.join(CONFIG_DIR, "skills", "henrique-plugins");

// Hook matchers are written against Claude Code tool names.
const TOOL_NAMES = {
  bash: "Bash",
  shell: "Bash",
  write: "Write",
  edit: "Edit",
  patch: "Edit",
  read: "Read",
  glob: "Glob",
  grep: "Grep",
  list: "LS",
  webfetch: "WebFetch",
  task: "Task",
  todowrite: "TodoWrite",
  skill: "Skill",
};

function loadPlugins() {
  if (!existsSync(ROOTS_DIR)) return [];
  return readdirSync(ROOTS_DIR).flatMap((name) => {
    let root;
    try {
      root = realpathSync(path.join(ROOTS_DIR, name));
    } catch {
      return [];
    }
    const file = path.join(root, "hooks", "hooks.json");
    if (!existsSync(file)) return [];
    return [{ name, root, hooks: JSON.parse(readFileSync(file, "utf8")).hooks || {} }];
  });
}

function matches(matcher, value) {
  if (!matcher || matcher === "*") return true;
  try {
    return new RegExp(`^(?:${matcher})$`).test(value);
  } catch {
    return matcher === value;
  }
}

// Returns what Claude Code would act on for `event`: context to add, or a
// reason to block. ${CLAUDE_PLUGIN_ROOT} in the command is expanded by the
// shell from the env below, not substituted here.
function runHooks(plugins, event, value, payload, cwd) {
  const out = { context: [], block: null };
  for (const plugin of plugins) {
    for (const group of plugin.hooks[event] || []) {
      if (!matches(group.matcher, value)) continue;
      for (const hook of group.hooks || []) {
        if (hook.type !== "command") continue;
        const proc = spawnSync("sh", ["-c", hook.command], {
          cwd,
          input: JSON.stringify({ hook_event_name: event, cwd, ...payload }),
          env: { ...process.env, CLAUDE_PLUGIN_ROOT: plugin.root, PLUGIN_ROOT: plugin.root, HP_HOST: "opencode" },
          timeout: (hook.timeout || 10) * 1000,
          encoding: "utf8",
        });
        if (proc.status === 2) {
          out.block = proc.stderr.trim() || `${plugin.name}: ${event} hook blocked`;
          continue;
        }
        let json;
        try {
          json = JSON.parse(proc.stdout);
        } catch {
          continue;
        }
        const specific = json.hookSpecificOutput || {};
        if (specific.additionalContext) out.context.push(specific.additionalContext);
        if (json.decision === "block" || specific.permissionDecision === "deny") {
          out.block = json.reason || specific.permissionDecisionReason || `${plugin.name}: ${event} hook blocked`;
        }
      }
    }
  }
  return out;
}

// Per-session state: the cwd and parent the session events report, and the
// context each hook event added.
function sessionStore(directory) {
  const sessions = new Map();
  return (id) => {
    if (!sessions.has(id)) {
      sessions.set(id, { cwd: directory, parent: null, start: null, prompt: [], tools: [], stopActive: false });
    }
    return sessions.get(id);
  };
}

const add = (list, texts) => {
  for (const text of texts) if (!list.includes(text)) list.push(text);
};

const shortName = (tool) => TOOL_NAMES[tool] || tool.replace(/^\w/, (c) => c.toUpperCase());

// The OpenCode 1 hook object. 2.x calls this too, through server(), when the
// default export keeps the V1 function.
async function v1Hooks({ client, directory }) {
  const plugins = loadPlugins();
  const state = sessionStore(directory);

  return {
    "experimental.chat.system.transform": async (input, output) => {
      const id = input.sessionID;
      if (!id) return;
      const s = state(id);
      if (!s.start) {
        s.start = [];
        if (!s.parent) add(s.start, runHooks(plugins, "SessionStart", "startup", { session_id: id, source: "startup" }, s.cwd).context);
      }
      output.system.push(...s.start, ...s.tools, ...s.prompt);
    },

    "chat.message": async (input, output) => {
      const text = output.parts
        .filter((p) => p.type === "text" && !p.synthetic)
        .map((p) => p.text)
        .join("\n");
      if (!text) return;
      const s = state(input.sessionID);
      const r = runHooks(plugins, "UserPromptSubmit", "*", { session_id: input.sessionID, user_prompt: text, prompt: text }, s.cwd);
      // This turn's routing replaces the last turn's; SessionStart and tool context stay.
      s.prompt = r.context;
    },

    "tool.execute.before": async (input, output) => {
      const name = shortName(input.tool);
      const args = output.args || {};
      const s = state(input.sessionID);
      const r = runHooks(
        plugins,
        "PreToolUse",
        name,
        {
          session_id: input.sessionID,
          tool_name: name,
          tool_use_id: input.callID,
          tool_input: args.filePath ? { ...args, file_path: args.filePath } : args,
        },
        s.cwd,
      );
      add(s.tools, r.context);
      if (r.block) throw new Error(r.block);
    },

    event: async ({ event }) => {
      // The only source of a session's directory and parent that needs no call
      // back into the server. A parent means a subagent session: SubagentStop
      // instead of Stop, and no SessionStart, as in Claude Code.
      if (event.type === "session.created" || event.type === "session.updated") {
        const info = event.properties.info;
        const s = state(info.id);
        s.cwd = info.directory || directory;
        s.parent = info.parentID || null;
        return;
      }
      if (event.type !== "session.idle") return;
      // ponytail: session.idle also follows an abort or an error, so a blocking
      // Stop hook resumes those too; filter on session status if that ever bites.
      const id = event.properties.sessionID;
      const s = state(id);
      const r = runHooks(plugins, s.parent ? "SubagentStop" : "Stop", "*", { session_id: id, stop_hook_active: s.stopActive }, s.cwd);
      s.stopActive = Boolean(r.block);
      if (r.block) client.session.prompt({ path: { id }, body: { parts: [{ type: "text", text: r.block }] } }).catch(() => {});
    },
  };
}

// The OpenCode 2 setup. The hook callbacks are the 1.x ones reshaped:
//   context  = experimental.chat.system.transform (before every model request)
//   prompt   = chat.message (once per turn, at admission)
//   execute.before = tool.execute.before
//   event.subscribe = event
async function setup(ctx) {
  const plugins = loadPlugins();
  const directory = ctx.location?.directory;
  const state = sessionStore(directory);
  // ctx.location is the plugin's load directory, not each session's, so take
  // the directory and parent from the session events when they arrive.
  const track = (data) => {
    const id = data?.sessionID || data?.info?.id;
    if (!id) return null;
    const s = state(id);
    s.cwd = data.info?.directory || data.location?.directory || s.cwd;
    // An event without info says nothing about the parent; keep what we know.
    if (data.info) s.parent = data.info.parentID || null;
    return s;
  };

  await ctx.session.hook("context", (event) => {
    const s = state(event.sessionID);
    if (!s.start) {
      s.start = [];
      if (!s.parent) add(s.start, runHooks(plugins, "SessionStart", "startup", { session_id: event.sessionID, source: "startup" }, s.cwd).context);
    }
    event.system.push(...[...s.start, ...s.tools, ...s.prompt].map((text) => ({ type: "text", text })));
  });

  await ctx.session.hook("prompt", (event) => {
    const text = [event.prompt?.text, ...(event.prompt?.files || []).map((file) => file.uri)].filter(Boolean).join("\n");
    if (!text) return;
    const s = state(event.sessionID);
    const r = runHooks(plugins, "UserPromptSubmit", "*", { session_id: event.sessionID, user_prompt: text, prompt: text }, s.cwd);
    // This turn's routing replaces the last turn's; SessionStart and tool context stay.
    s.prompt = r.context;
  });

  await ctx.tool.hook("execute.before", (event) => {
    const name = shortName(event.tool);
    const args = event.input || {};
    const s = state(event.sessionID);
    const r = runHooks(
      plugins,
      "PreToolUse",
      name,
      {
        session_id: event.sessionID,
        tool_name: name,
        tool_use_id: event.id,
        tool_input: args.path ? { ...args, file_path: args.path } : args,
      },
      s.cwd,
    );
    add(s.tools, r.context);
    if (r.block) throw new Error(r.block);
  });

  const controller = new AbortController();
  const consume = async () => {
    for await (const event of ctx.event.subscribe({ signal: controller.signal })) {
      if (controller.signal.aborted) return;
      if (event.type === "session.created" || event.type === "session.updated") {
        track(event.data);
        continue;
      }
      if (event.type !== "session.idle") continue;
      onIdle(event.data?.sessionID);
    }
  };
  const onIdle = (id) => {
    if (!id) return;
    const s = state(id);
    // ponytail: session.idle also follows an abort or an error, so a blocking
    // Stop hook resumes those too; filter on session status if that ever bites.
    const r = runHooks(plugins, s.parent ? "SubagentStop" : "Stop", "*", { session_id: id, stop_hook_active: s.stopActive }, s.cwd);
    s.stopActive = Boolean(r.block);
    // Not awaited: the follow-up turn must not stall every other session's events.
    if (r.block) ctx.session.prompt({ sessionID: id, prompt: { text: r.block } }).catch(() => {});
  };
  // The subscription lives until OpenCode disposes the plugin.
  consume().catch((error) => {
    if (!controller.signal.aborted) console.warn("[henrique-plugins] event subscription failed:", error.message);
  });

  return () => controller.abort();
}

// OpenCode 1.18.29 reads server(); 2 reads id + setup and ignores server().
export default { id: "henrique-plugins", setup, server: v1Hooks };
