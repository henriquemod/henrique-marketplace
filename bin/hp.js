#!/usr/bin/env node
// hp — install and sync henrique-plugins into Claude Code, Codex, OpenCode, Pi and Antigravity.
//
// Claude Code and Codex both read this repo as a plugin marketplace, so for
// them hp only drives their own CLIs. Antigravity (agy) imports each plugin
// directory directly through `agy plugin install`. OpenCode has no marketplace:
// hp symlinks the plugin directories into its skills dir, which it scans
// recursively, and links the adapter that runs the plugins' hooks. Pi reads
// skill paths from its settings file, so hp adds one managed-clone directory
// per plugin.

import { spawnSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";

const USAGE = `usage:
  hp install [plugin...] [--host claude,codex,opencode,pi,agy]   every plugin and every host found, unless narrowed
  hp sync                                                        pull the managed clone, then update what each host has
  hp remove [plugin...] [--host ...]
  hp status`;

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const MARKETPLACE = JSON.parse(fs.readFileSync(path.join(ROOT, ".claude-plugin", "marketplace.json"), "utf8"));
const NAME = MARKETPLACE.name;
const SOURCE = "git@github.com:henriquemod/henrique-marketplace.git";
const MANAGED_CLONE = path.join(os.homedir(), ".local", "share", NAME);
// The user's global OpenCode config dir. OPENCODE_CONFIG_DIR is deliberately
// not honoured: wrappers such as Orca export it for their own sessions.
const OPENCODE_DIR = path.join(process.env.XDG_CONFIG_HOME || path.join(os.homedir(), ".config"), "opencode");
const PI_AGENT_DIR = process.env.PI_CODING_AGENT_DIR || path.join(os.homedir(), ".pi", "agent");

const PLUGINS = Object.fromEntries(MARKETPLACE.plugins.map((p) => [p.name, path.resolve(ROOT, p.source)]));
const MANIFESTS = Object.fromEntries(
  Object.entries(PLUGINS).map(([name, root]) => [
    name,
    JSON.parse(fs.readFileSync(path.join(root, ".claude-plugin", "plugin.json"), "utf8")),
  ]),
);
const version = (name) => MANIFESTS[name].version;
const hasHooks = (name) => fs.existsSync(path.join(PLUGINS[name], "hooks", "hooks.json"));

function withDependencies(names) {
  const ordered = [];
  const included = new Set();
  const visiting = new Set();

  const add = (name) => {
    if (included.has(name)) return;
    if (visiting.has(name)) throw new Error(`circular plugin dependency involving ${name}`);
    visiting.add(name);
    const dependencies = MANIFESTS[name].dependencies || [];
    if (!Array.isArray(dependencies)) throw new Error(`${name} dependencies must be an array`);
    for (const dependency of dependencies) {
      if (!PLUGINS[dependency]) throw new Error(`${name} depends on unknown plugin ${dependency}`);
      add(dependency);
    }
    visiting.delete(name);
    included.add(name);
    ordered.push(name);
  };

  names.forEach(add);
  return ordered;
}

const log = (line) => console.log(line);

// A host can still hold a plugin the marketplace has since dropped; it has no
// manifest here, so report it instead of looking one up.
function known(host, list) {
  for (const p of list) {
    if (!PLUGINS[p.name]) log(`${host}: ${p.name} is no longer in the marketplace — uninstall it with the ${host} CLI`);
  }
  return list.filter((p) => PLUGINS[p.name]);
}

function run(cmd, args, { quiet = false, ok = false } = {}) {
  const r = spawnSync(cmd, args, { encoding: "utf8", stdio: ["ignore", "pipe", quiet ? "pipe" : "inherit"] });
  if (r.status !== 0 && !ok) throw new Error(`${cmd} ${args.join(" ")} failed${r.stderr ? `: ${r.stderr.trim()}` : ""}`);
  return r.stdout || "";
}

function json(cmd, args) {
  try {
    return JSON.parse(run(cmd, args, { quiet: true, ok: true }));
  } catch {
    return null;
  }
}

function jsonFile(at) {
  try {
    return JSON.parse(fs.readFileSync(at, "utf8"));
  } catch (e) {
    if (e.code === "ENOENT") return null;
    throw new Error(`${at} is not valid JSON`);
  }
}

function updateJsonFile(at, update) {
  const current = jsonFile(at);
  if (current === null && fs.existsSync(at)) throw new Error(`${at} must contain a JSON object`);
  if (current !== null && (typeof current !== "object" || Array.isArray(current))) {
    throw new Error(`${at} must contain a JSON object`);
  }
  const next = update(current || {});
  if (next === undefined) return;
  fs.mkdirSync(path.dirname(at), { recursive: true });
  fs.writeFileSync(at, `${JSON.stringify(next, null, 2)}\n`);
}

const found = (cmd) => spawnSync(cmd, ["--version"], { stdio: "ignore" }).status === 0;

const piSkillRoot = (name) => path.join(MANAGED_CLONE, path.relative(ROOT, PLUGINS[name]));
const legacyPiSkillRoot = (name) => path.join(MANAGED_CLONE, "plugins", name);
const piSkillPath = (name) => piSkillRoot(name);
const expandHome = (value) => {
  if (value === "~") return os.homedir();
  if (value.startsWith("~/")) return path.join(os.homedir(), value.slice(2));
  return value;
};
const hasGlob = (value) => typeof value === "string" && /[*?]/.test(value);
const ownsPiSkillPath = (value, name) => {
  if (typeof value !== "string") return false;
  const candidate = path.normalize(expandHome(value));
  return [piSkillRoot(name), legacyPiSkillRoot(name)].some((root) => {
    const normalizedRoot = path.normalize(root);
    return candidate === normalizedRoot || candidate.startsWith(`${normalizedRoot}${path.sep}`);
  });
};
const isLegacyPiSkillPath = (value, name) => {
  if (typeof value !== "string") return false;
  const candidate = path.normalize(expandHome(value));
  const currentRoot = path.normalize(piSkillRoot(name));
  const legacyRoot = path.normalize(legacyPiSkillRoot(name));
  if (hasGlob(value)) return ownsPiSkillPath(value, name);
  return legacyRoot !== currentRoot && (candidate === legacyRoot || candidate.startsWith(`${legacyRoot}${path.sep}`));
};

function settingsSkills(settings, at) {
  if (settings.skills === undefined) return [];
  if (!Array.isArray(settings.skills)) throw new Error(`${at} skills must be an array`);
  return settings.skills;
}

function link(target, at) {
  let stat = null;
  try {
    stat = fs.lstatSync(at);
  } catch {}
  if (stat && !stat.isSymbolicLink()) throw new Error(`${at} exists and is not a symlink; move it away first`);
  if (stat) fs.unlinkSync(at);
  fs.mkdirSync(path.dirname(at), { recursive: true });
  fs.symlinkSync(target, at);
}

// Every host answers installed() → [{name, version}], install(names), remove(names).
const hosts = {
  claude: {
    installed: () =>
      (json("claude", ["plugin", "list", "--json"]) || [])
        .filter((p) => p.id.endsWith(`@${NAME}`))
        .map((p) => ({ name: p.id.split("@")[0], version: p.version })),
    install(names) {
      const known = (json("claude", ["plugin", "marketplace", "list", "--json"]) || []).some((m) => m.name === NAME);
      run("claude", known ? ["plugin", "marketplace", "update", NAME] : ["plugin", "marketplace", "add", SOURCE]);
      const current = new Map(this.installed().map((p) => [p.name, p.version]));
      for (const name of names) {
        if (!current.has(name)) run("claude", ["plugin", "install", `${name}@${NAME}`]);
        else if (current.get(name) !== version(name)) run("claude", ["plugin", "update", `${name}@${NAME}`]);
        log(`claude: ${name} ${version(name)}`);
      }
    },
    remove: (names) => names.forEach((name) => run("claude", ["plugin", "uninstall", `${name}@${NAME}`], { ok: true })),
  },

  codex: {
    installed: () =>
      ((json("codex", ["plugin", "list", "--json"]) || {}).installed || [])
        .filter((p) => p.marketplaceName === NAME)
        .map((p) => ({ name: p.name, version: p.version })),
    install(names) {
      const known = ((json("codex", ["plugin", "marketplace", "list", "--json"]) || {}).marketplaces || []).some(
        (m) => m.name === NAME,
      );
      if (known) run("codex", ["plugin", "marketplace", "upgrade", NAME], { ok: true });
      else run("codex", ["plugin", "marketplace", "add", SOURCE]);
      const current = new Map(this.installed().map((p) => [p.name, p.version]));
      for (const name of names) {
        if (current.get(name) !== version(name)) run("codex", ["plugin", "add", `${name}@${NAME}`]);
        log(`codex: ${name} ${version(name)}`);
      }
      if (names.some(hasHooks)) {
        log("codex: hooks only run once trusted — open codex, run /hooks and trust the henrique-plugins entries (again after any hook change).");
      }
    },
    remove: (names) => names.forEach((name) => run("codex", ["plugin", "remove", `${name}@${NAME}`], { ok: true })),
  },

  opencode: {
    dir: path.join(OPENCODE_DIR, "skills", NAME),
    adapter: path.join(OPENCODE_DIR, "plugins", `${NAME}.js`),
    installed() {
      if (!fs.existsSync(this.dir)) return [];
      return fs
        .readdirSync(this.dir)
        .filter((name) => PLUGINS[name])
        .map((name) => ({ name, version: version(name), target: fs.realpathSync(path.join(this.dir, name)) }));
    },
    install(names) {
      for (const name of names) {
        link(PLUGINS[name], path.join(this.dir, name));
        log(`opencode: ${name} → ${PLUGINS[name]}`);
      }
      link(path.join(ROOT, "opencode", `${NAME}.js`), this.adapter);
      log(`opencode: linked under ${this.dir}; restart it to pick the links up.`);
    },
    remove(names) {
      for (const name of names) fs.rmSync(path.join(this.dir, name), { force: true });
      if (!this.installed().length) fs.rmSync(this.adapter, { force: true });
    },
  },

  pi: {
    settings: path.join(PI_AGENT_DIR, "settings.json"),
    installed() {
      const settings = jsonFile(this.settings);
      const skills =
        settings && typeof settings === "object" && !Array.isArray(settings) ? settingsSkills(settings, this.settings) : [];
      return Object.keys(PLUGINS)
        .filter((name) => skills.some((skill) => ownsPiSkillPath(skill, name)))
        .map((name) => ({ name, version: version(name) }));
    },
    install(names) {
      updateJsonFile(this.settings, (settings) => {
        const skills = settingsSkills(settings, this.settings);
        const current = skills.filter((skill) => !names.some((name) => isLegacyPiSkillPath(skill, name)));
        for (const name of names) {
          if (!current.some((skill) => ownsPiSkillPath(skill, name))) current.push(piSkillPath(name));
        }
        settings.skills = current;
        return settings;
      });
      for (const name of names) log(`pi: ${name} ${version(name)}`);
    },
    remove(names) {
      if (!fs.existsSync(this.settings)) return;
      updateJsonFile(this.settings, (settings) => {
        const skills = settingsSkills(settings, this.settings);
        const remaining = skills.filter((skill) => !names.some((name) => ownsPiSkillPath(skill, name)));
        if (remaining.length === skills.length) return;
        settings.skills = remaining;
        return settings;
      });
    },
  },

  agy: {
    installed: () =>
      (json("agy", ["plugin", "list", "--json"]) || [])
        .filter((p) => PLUGINS[p.name])
        .map((p) => ({ name: p.name, version: p.version })),
    install(names) {
      const current = new Map(this.installed().map((p) => [p.name, p.version]));
      for (const name of names) {
        if (current.get(name) !== version(name)) run("agy", ["plugin", "install", PLUGINS[name]]);
        log(`agy: ${name} ${version(name)}`);
      }
    },
    remove: (names) => names.forEach((name) => run("agy", ["plugin", "uninstall", name], { ok: true })),
  },
};

function skillDirs(root, depth = 6) {
  const out = [];
  const walk = (dir, left) => {
    let entries = [];
    try {
      entries = fs.readdirSync(dir, { withFileTypes: true });
    } catch {
      return;
    }
    if (entries.some((e) => e.name === "SKILL.md")) return out.push(dir);
    if (left === 0) return;
    for (const e of entries) {
      if (!e.name.startsWith(".") && (e.isDirectory() || e.isSymbolicLink())) walk(path.join(dir, e.name), left - 1);
    }
  };
  walk(root, depth);
  return out;
}

// A skill installed standalone under a name the plugins also ship loads twice
// in Codex and OpenCode; Claude Code namespaces plugin skills, so only there it is harmless.
function duplicates() {
  const ours = new Set(Object.values(PLUGINS).flatMap((p) => skillDirs(p)).map((d) => path.basename(d)));
  const home = os.homedir();
  const roots = [
    path.join(process.env.CODEX_HOME || path.join(home, ".codex"), "skills"),
    path.join(home, ".agents", "skills"),
    path.join(home, ".claude", "skills"),
    path.join(home, ".opencode", "skills"),
    path.join(OPENCODE_DIR, "skills"),
    path.join(PI_AGENT_DIR, "skills"),
    path.join(home, ".gemini", "config", "skills"),
  ];
  return roots
    .flatMap((r) => skillDirs(r))
    .filter((d) => ours.has(path.basename(d)) && !d.startsWith(hosts.opencode.dir + path.sep))
    .map((d) => `duplicate: ${path.basename(d)} also lives at ${d}`);
}

function status(selected) {
  for (const host of selected) {
    const list = hosts[host].installed();
    if (!list.length) log(`${host}: nothing installed`);
    for (const p of known(host, list)) {
      const stale = p.version !== version(p.name) ? ` (repo has ${version(p.name)} — hp sync)` : "";
      log(`${host}: ${p.name} ${p.version}${stale}${p.target ? ` → ${p.target}` : ""}`);
    }
  }
  duplicates().forEach(log);
}

function linkSelf() {
  const at = path.join(os.homedir(), ".local", "bin", "hp");
  if (!fs.existsSync(path.dirname(at))) return;
  try {
    link(path.join(ROOT, "bin", "hp.js"), at);
  } catch {}
}

// Under npx or a global npm install ROOT sits inside a node_modules that npm
// prunes at will, so the OpenCode symlinks would dangle. Clone (or pull) the
// managed copy and run from there instead.
function bootstrap(argv) {
  if (path.basename(path.dirname(ROOT)) !== "node_modules") return false;
  if (fs.existsSync(MANAGED_CLONE)) run("git", ["-C", MANAGED_CLONE, "pull", "--ff-only", "--quiet"]);
  else run("git", ["clone", "--quiet", SOURCE, MANAGED_CLONE]);
  const r = spawnSync(process.execPath, [path.join(MANAGED_CLONE, "bin", "hp.js"), ...argv], { stdio: "inherit" });
  process.exit(r.status ?? 1);
}

function main(argv) {
  if (bootstrap(argv)) return;
  const names = [];
  let hostArg;
  for (let i = 0; i < argv.length; i++) {
    if (argv[i] === "--host") hostArg = argv[++i];
    else if (argv[i].startsWith("--host=")) hostArg = argv[i].slice("--host=".length);
    else names.push(argv[i]);
  }
  const [command = "help", ...plugins] = names;
  for (const p of plugins) if (!PLUGINS[p]) throw new Error(`unknown plugin ${p}; known: ${Object.keys(PLUGINS).join(", ")}`);
  const selected = hostArg ? hostArg.split(",") : Object.keys(hosts).filter(found);
  for (const h of selected) if (!hosts[h]) throw new Error(`unknown host ${h}; known: ${Object.keys(hosts).join(", ")}`);
  const all = plugins.length ? plugins : Object.keys(PLUGINS);

  if (command === "install") {
    const required = withDependencies(all);
    for (const h of selected) hosts[h].install(required);
    linkSelf();
  } else if (command === "sync" || command === "update") {
    if (ROOT === MANAGED_CLONE) run("git", ["-C", ROOT, "pull", "--ff-only"]);
    for (const h of selected) {
      const current = known(h, hosts[h].installed()).map((p) => p.name);
      if (current.length) hosts[h].install(withDependencies(current));
      else log(`${h}: nothing installed yet — hp install`);
    }
  } else if (command === "remove") {
    for (const h of selected) hosts[h].remove(all);
  } else if (command === "status") {
    status(selected);
  } else {
    log(USAGE);
  }
}

try {
  main(process.argv.slice(2));
} catch (e) {
  console.error(`hp: ${e.message}`);
  process.exit(1);
}
