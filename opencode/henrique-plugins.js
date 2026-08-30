// henrique-plugins — OpenCode adapter.
//
// OpenCode has no hooks.json, so this plugin runs the hook scripts the
// marketplace ships (each plugin's hooks/hooks.json) on the same stdin JSON
// Claude Code and Codex send, and maps the output back:
//   SessionStart / UserPromptSubmit / PreToolUse additionalContext → system prompt
//   PreToolUse exit 2, or a deny/block decision → the tool call is refused
//   Stop / SubagentStop {"decision":"block"} → the reason goes back as the next prompt
// The plugin roots are the symlinks `hp install` leaves in
// <opencode config>/skills/henrique-plugins/, which OpenCode also scans for skills.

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
    const root = realpathSync(path.join(ROOTS_DIR, name));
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

export default async ({ client, directory }) => {
  const plugins = loadPlugins();
  const sessions = new Map();
  const state = (id) => {
    if (!sessions.has(id)) {
      sessions.set(id, { cwd: directory, parent: null, start: null, prompt: [], tools: [], stopActive: false });
    }
    return sessions.get(id);
  };
  const add = (list, texts) => {
    for (const text of texts) if (!list.includes(text)) list.push(text);
  };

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
      const name = TOOL_NAMES[input.tool] || input.tool.replace(/^\w/, (c) => c.toUpperCase());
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
};
