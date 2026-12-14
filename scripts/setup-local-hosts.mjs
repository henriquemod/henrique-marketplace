#!/usr/bin/env node
// Link or unlink plugins from this checkout into OpenCode and Pi — the two hosts
// without a native plugin marketplace CLI. Zero subprocesses, zero managed clone.
//
// Usage:
//   node scripts/setup-local-hosts.mjs [--host opencode,pi] [plugin...]
//   node scripts/setup-local-hosts.mjs --remove [--host opencode,pi] [plugin...]

import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const MARKETPLACE = JSON.parse(fs.readFileSync(path.join(ROOT, ".claude-plugin", "marketplace.json"), "utf8"));
const NAME = MARKETPLACE.name;

const PLUGINS = Object.fromEntries(
  MARKETPLACE.plugins.map((entry) => {
    const root = path.resolve(ROOT, entry.source);
    const manifest = JSON.parse(fs.readFileSync(path.join(root, ".claude-plugin", "plugin.json"), "utf8"));
    return [entry.name, { name: entry.name, root, dependencies: manifest.dependencies || [] }];
  }),
);

// Deliberately ignore OPENCODE_CONFIG_DIR: wrappers like Orca override it per session.
const OPENCODE_DIR = path.join(process.env.XDG_CONFIG_HOME || path.join(os.homedir(), ".config"), "opencode");
const OPENCODE_SKILLS_DIR = path.join(OPENCODE_DIR, "skills", NAME);
const OPENCODE_ADAPTER = path.join(OPENCODE_DIR, "plugins", `${NAME}.js`);
const PI_SETTINGS = path.join(process.env.PI_CODING_AGENT_DIR || path.join(os.homedir(), ".pi", "agent"), "settings.json");

function expandHome(value) {
  if (value === "~") return os.homedir();
  if (value.startsWith("~/")) return path.join(os.homedir(), value.slice(2));
  return value;
}

function withDependencies(names) {
  const ordered = [];
  const seen = new Set();
  const visiting = new Set();
  const add = (name) => {
    if (seen.has(name)) return;
    if (visiting.has(name)) throw new Error(`circular plugin dependency involving ${name}`);
    const plugin = PLUGINS[name];
    if (!plugin) throw new Error(`unknown plugin "${name}"; known: ${Object.keys(PLUGINS).join(", ")}`);
    visiting.add(name);
    for (const dep of plugin.dependencies) add(dep);
    visiting.delete(name);
    seen.add(name);
    ordered.push(name);
  };
  for (const name of names) add(name);
  return ordered;
}

function linkManaged(target, at) {
  let stat = null;
  try {
    stat = fs.lstatSync(at);
  } catch {}
  if (stat && !stat.isSymbolicLink()) {
    throw new Error(`${at} exists and is not a symlink; move it away first`);
  }
  if (stat) fs.unlinkSync(at);
  fs.mkdirSync(path.dirname(at), { recursive: true });
  fs.symlinkSync(target, at);
}

function updatePiSettings(transform) {
  let current = {};
  if (fs.existsSync(PI_SETTINGS)) {
    const parsed = JSON.parse(fs.readFileSync(PI_SETTINGS, "utf8"));
    if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) {
      throw new Error(`${PI_SETTINGS} must contain a JSON object`);
    }
    current = parsed;
  }
  if (current.skills !== undefined && !Array.isArray(current.skills)) {
    throw new Error(`${PI_SETTINGS} skills must be an array`);
  }
  const nextSkills = transform(current.skills || []);
  if (!nextSkills) return;
  fs.mkdirSync(path.dirname(PI_SETTINGS), { recursive: true });
  fs.writeFileSync(PI_SETTINGS, `${JSON.stringify({ ...current, skills: nextSkills }, null, 2)}\n`, "utf8");
}

function isOwnedPiEntry(entry, pluginName) {
  if (typeof entry !== "string") return false;
  const candidate = path.normalize(expandHome(entry));
  const currentRoot = path.normalize(PLUGINS[pluginName].root);
  const managedCloneRoot = path.normalize(path.join(os.homedir(), ".local", "share", NAME, "plugins", pluginName));
  return [currentRoot, managedCloneRoot].some((root) => candidate === root || candidate.startsWith(`${root}${path.sep}`));
}

const hosts = {
  opencode: {
    install(names) {
      for (const name of names) {
        linkManaged(PLUGINS[name].root, path.join(OPENCODE_SKILLS_DIR, name));
        console.log(`opencode: ${name} -> ${PLUGINS[name].root}`);
      }
      linkManaged(path.join(ROOT, "opencode", `${NAME}.js`), OPENCODE_ADAPTER);
      console.log(`opencode: linked adapter -> ${OPENCODE_ADAPTER} (restart OpenCode to apply)`);
    },
    remove(names) {
      for (const name of names) {
        fs.rmSync(path.join(OPENCODE_SKILLS_DIR, name), { force: true });
        console.log(`opencode: removed ${name}`);
      }
      const remaining = fs.existsSync(OPENCODE_SKILLS_DIR)
        ? fs.readdirSync(OPENCODE_SKILLS_DIR).filter((n) => Boolean(PLUGINS[n]))
        : [];
      if (remaining.length === 0) {
        fs.rmSync(OPENCODE_ADAPTER, { force: true });
      }
    },
  },
  pi: {
    install(names) {
      updatePiSettings((skills) => {
        const cleaned = skills.filter((entry) => !names.some((name) => isOwnedPiEntry(entry, name)));
        return [...cleaned, ...names.map((name) => PLUGINS[name].root)];
      });
      for (const name of names) console.log(`pi: ${name} -> ${PLUGINS[name].root}`);
      console.log(`pi: updated ${PI_SETTINGS} (restart Pi to apply)`);
    },
    remove(names) {
      if (!fs.existsSync(PI_SETTINGS)) return;
      updatePiSettings((skills) => {
        const remaining = skills.filter((entry) => !names.some((name) => isOwnedPiEntry(entry, name)));
        return remaining.length === skills.length ? null : remaining;
      });
      for (const name of names) console.log(`pi: removed ${name}`);
    },
  },
};

function parseArgs(argv) {
  let remove = false;
  let hostList = null;
  const plugins = [];
  for (let i = 0; i < argv.length; i++) {
    const arg = argv[i];
    if (arg === "--remove" || arg === "-r") remove = true;
    else if (arg === "--host") hostList = (argv[++i] || "").split(",").filter(Boolean);
    else if (arg.startsWith("--host=")) hostList = arg.slice("--host=".length).split(",").filter(Boolean);
    else if (arg === "-h" || arg === "--help") {
      console.log("Usage: node scripts/setup-local-hosts.mjs [--remove] [--host opencode,pi] [plugin...]");
      process.exit(0);
    } else if (arg.startsWith("-")) {
      throw new Error(`unknown option "${arg}"`);
    } else {
      plugins.push(arg);
    }
  }
  const selectedHosts = hostList || Object.keys(hosts);
  for (const h of selectedHosts) {
    if (!hosts[h]) throw new Error(`unknown host "${h}"; supported: ${Object.keys(hosts).join(", ")}`);
  }
  const selectedPlugins = plugins.length > 0 ? plugins : Object.keys(PLUGINS);
  for (const p of selectedPlugins) {
    if (!PLUGINS[p]) throw new Error(`unknown plugin "${p}"; known: ${Object.keys(PLUGINS).join(", ")}`);
  }
  return { remove, selectedHosts, selectedPlugins };
}

try {
  const { remove, selectedHosts, selectedPlugins } = parseArgs(process.argv.slice(2));
  const names = remove ? selectedPlugins : withDependencies(selectedPlugins);
  for (const host of selectedHosts) {
    hosts[host][remove ? "remove" : "install"](names);
  }
} catch (err) {
  console.error(`setup-local-hosts: ${err instanceof Error ? err.message : String(err)}`);
  process.exit(1);
}
