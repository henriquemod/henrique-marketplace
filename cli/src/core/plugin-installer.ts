import { spawnSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";

import { appendAudit } from "./audit";
import { findSkillDirs, withDependencies } from "./catalog";
import { AGENT_DEFINITIONS, isNativePluginHost } from "./harnesses";
import {
  SOURCE,
  expandHome,
  getGeminiConfigDir,
  getHomeDir,
  getManagedCloneDir,
  getOpenCodeDir,
  getPiAgentDir,
} from "./paths";
import { installSkills, removeSkills } from "./skill-installer";
import type {
  AgentId,
  InstalledPluginEntry,
  MarketplaceCatalog,
  NativePluginHostId,
  PluginStatusReport,
} from "./types";

function runCmd(
  cmd: string,
  args: string[],
  {
    quiet = false,
    ok = false,
    timeout,
    env,
  }: { quiet?: boolean; ok?: boolean; timeout?: number; env?: NodeJS.ProcessEnv } = {},
): string {
  const r = spawnSync(cmd, args, {
    encoding: "utf8",
    stdio: ["ignore", "pipe", quiet ? "pipe" : "inherit"],
    ...(timeout ? { timeout } : {}),
    ...(env ? { env } : {}),
  });
  if (r.status !== 0 && !ok) {
    throw new Error(`${cmd} ${args.join(" ")} failed${r.stderr ? `: ${r.stderr.trim()}` : ""}`);
  }
  return r.stdout || "";
}

function runJson(cmd: string, args: string[], timeout = 8_000): unknown {
  try {
    return JSON.parse(runCmd(cmd, args, { quiet: true, ok: true, timeout }));
  } catch {
    return null;
  }
}

function readJsonFile(at: string): unknown {
  try {
    return JSON.parse(fs.readFileSync(at, "utf8"));
  } catch (err: unknown) {
    if ((err as NodeJS.ErrnoException)?.code === "ENOENT") return null;
    throw new Error(`${at} is not valid JSON`);
  }
}

function updateJsonFile(at: string, update: (current: Record<string, unknown>) => Record<string, unknown> | undefined): void {
  const current = readJsonFile(at);
  if (current === null && fs.existsSync(at)) throw new Error(`${at} must contain a JSON object`);
  if (current !== null && (typeof current !== "object" || Array.isArray(current))) {
    throw new Error(`${at} must contain a JSON object`);
  }
  const next = update((current as Record<string, unknown>) || {});
  if (next === undefined) return;
  fs.mkdirSync(path.dirname(at), { recursive: true });
  fs.writeFileSync(at, `${JSON.stringify(next, null, 2)}\n`);
}

export function createManagedSymlink(target: string, at: string): void {
  let stat: fs.Stats | null = null;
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

function hasGlob(value: unknown): value is string {
  return typeof value === "string" && /[*?]/.test(value);
}

function settingsSkills(settings: Record<string, unknown>, at: string): unknown[] {
  if (settings.skills === undefined) return [];
  if (!Array.isArray(settings.skills)) throw new Error(`${at} skills must be an array`);
  return settings.skills;
}

function agySkillEntries(config: Record<string, unknown>, at: string): unknown[] {
  if (config.entries === undefined) return [];
  if (!Array.isArray(config.entries)) throw new Error(`${at} entries must be an array`);
  return config.entries;
}

function agyEntryPath(entry: unknown): string | null {
  if (!entry || typeof entry !== "object" || Array.isArray(entry)) return null;
  const value = (entry as Record<string, unknown>).path;
  return typeof value === "string" ? value : null;
}

export interface NativeHostAdapter {
  installed(): InstalledPluginEntry[];
  install(names: string[], log: (line: string) => void): void;
  remove(names: string[]): void;
}

export function createNativeHosts(catalog: MarketplaceCatalog): Record<NativePluginHostId, NativeHostAdapter> {
  const NAME = catalog.name;
  const MANAGED_CLONE = getManagedCloneDir(NAME);
  const OPENCODE_DIR = getOpenCodeDir();
  const PI_AGENT_DIR = getPiAgentDir();
  const GEMINI_CONFIG_DIR = getGeminiConfigDir();
  const version = (name: string) => catalog.plugins[name].version;
  const hasHooks = (name: string) => catalog.plugins[name].hasHooks;

  const piSkillRoot = (name: string) => path.join(MANAGED_CLONE, path.relative(catalog.root, catalog.plugins[name].root));
  const legacyPiSkillRoot = (name: string) => path.join(MANAGED_CLONE, "plugins", name);

  const ownsPiSkillPath = (value: unknown, name: string): boolean => {
    if (typeof value !== "string") return false;
    const candidate = path.normalize(expandHome(value));
    return [piSkillRoot(name), legacyPiSkillRoot(name)].some((root) => {
      const normalizedRoot = path.normalize(root);
      return candidate === normalizedRoot || candidate.startsWith(`${normalizedRoot}${path.sep}`);
    });
  };

  const isLegacyPiSkillPath = (value: unknown, name: string): boolean => {
    if (typeof value !== "string") return false;
    const candidate = path.normalize(expandHome(value));
    const currentRoot = path.normalize(piSkillRoot(name));
    const legacyRoot = path.normalize(legacyPiSkillRoot(name));
    if (hasGlob(value)) return ownsPiSkillPath(value, name);
    return legacyRoot !== currentRoot && (candidate === legacyRoot || candidate.startsWith(`${legacyRoot}${path.sep}`));
  };

  const opencodeSkillsDir = path.join(OPENCODE_DIR, "skills", NAME);
  const opencodeAdapter = path.join(OPENCODE_DIR, "plugins", `${NAME}.js`);
  const piSettingsPath = path.join(PI_AGENT_DIR, "settings.json");
  const agySkillsConfigPath = path.join(GEMINI_CONFIG_DIR, "skills.json");
  const agyLegacyPluginsDir = path.join(GEMINI_CONFIG_DIR, "plugins");

  const agyPluginRoot = (name: string): string => {
    const rel = path.relative(catalog.root, catalog.plugins[name].root);
    return fs.existsSync(MANAGED_CLONE)
      ? path.resolve(MANAGED_CLONE, rel)
      : path.resolve(catalog.plugins[name].root);
  };

  // Antigravity scans each skills.json entry one level deep, so nested plugin
  // categories (e.g. tlc/skills/development, knowledgebase/skills/<category>)
  // must each be registered as their own absolute parent directory.
  const agySkillDirs = (name: string): string[] => {
    const plugin = catalog.plugins[name];
    const root = agyPluginRoot(name);
    const dirs = new Set(
      plugin.skills.map((skill) =>
        path.resolve(root, path.relative(plugin.root, path.dirname(skill.path))),
      ),
    );
    return Array.from(dirs).sort();
  };

  const ownsAgySkillEntry = (entry: unknown, name: string): boolean => {
    const raw = agyEntryPath(entry);
    if (!raw) return false;
    const candidate = path.normalize(expandHome(raw));
    const rel = path.relative(catalog.root, catalog.plugins[name].root);
    const roots = [
      path.resolve(MANAGED_CLONE, rel),
      path.resolve(catalog.plugins[name].root),
      path.resolve(MANAGED_CLONE, "plugins", name),
    ];
    return roots.some((root) => {
      const normalizedRoot = path.normalize(root);
      return candidate === normalizedRoot || candidate.startsWith(`${normalizedRoot}${path.sep}`);
    });
  };

  const legacyAgyPluginDir = (name: string): string => path.join(agyLegacyPluginsDir, name);
  const hasLegacyAgyPlugin = (name: string): boolean => fs.existsSync(legacyAgyPluginDir(name));

  const legacyAgyPluginVersion = (name: string): string => {
    const dir = legacyAgyPluginDir(name);
    for (const rel of [path.join(".claude-plugin", "plugin.json"), "plugin.json"]) {
      try {
        const parsed = readJsonFile(path.join(dir, rel)) as { version?: unknown } | null;
        if (parsed && typeof parsed.version === "string" && parsed.version) {
          return parsed.version;
        }
      } catch {}
    }
    return "legacy";
  };

  const uninstallLegacyAgyPlugin = (name: string): void => {
    if (!hasLegacyAgyPlugin(name)) return;
    const env = { ...process.env };
    delete env.GEMINI_HOME;
    runCmd("agy", ["plugin", "uninstall", name], { quiet: true, ok: true, env });
    if (hasLegacyAgyPlugin(name)) {
      fs.rmSync(legacyAgyPluginDir(name), { recursive: true, force: true });
    }
  };

  return {
    claude: {
      installed() {
        const list = (runJson("claude", ["plugin", "list", "--json"]) as Array<{ id: string; version: string }>) || [];
        return list
          .filter((p) => p.id.endsWith(`@${NAME}`))
          .map((p) => ({ name: p.id.split("@")[0], version: p.version }));
      },
      install(names, log) {
        const marketplaces = (runJson("claude", ["plugin", "marketplace", "list", "--json"]) as Array<{ name: string }>) || [];
        const known = marketplaces.some((m) => m.name === NAME);
        runCmd("claude", known ? ["plugin", "marketplace", "update", NAME] : ["plugin", "marketplace", "add", SOURCE]);
        const current = new Map(this.installed().map((p) => [p.name, p.version]));
        for (const name of names) {
          if (!current.has(name)) runCmd("claude", ["plugin", "install", `${name}@${NAME}`]);
          else if (current.get(name) !== version(name)) runCmd("claude", ["plugin", "update", `${name}@${NAME}`]);
          log(`claude: ${name} ${version(name)}`);
        }
      },
      remove(names) {
        for (const name of names) {
          runCmd("claude", ["plugin", "uninstall", `${name}@${NAME}`], { ok: true });
        }
      },
    },

    codex: {
      installed() {
        const data =
          (runJson("codex", ["plugin", "list", "-m", NAME, "--json"]) as {
            installed?: Array<{ marketplaceName: string; name: string; version: string }>;
          }) || {};
        return (data.installed || [])
          .filter((p) => !p.marketplaceName || p.marketplaceName === NAME)
          .map((p) => ({ name: p.name, version: p.version }));
      },
      install(names, log) {
        const data = (runJson("codex", ["plugin", "marketplace", "list", "--json"]) as { marketplaces?: Array<{ name: string }> }) || {};
        const known = (data.marketplaces || []).some((m) => m.name === NAME);
        if (known) runCmd("codex", ["plugin", "marketplace", "upgrade", NAME], { ok: true });
        else runCmd("codex", ["plugin", "marketplace", "add", SOURCE]);
        const current = new Map(this.installed().map((p) => [p.name, p.version]));
        for (const name of names) {
          if (current.get(name) !== version(name)) runCmd("codex", ["plugin", "add", `${name}@${NAME}`]);
          log(`codex: ${name} ${version(name)}`);
        }
        if (names.some(hasHooks)) {
          log("codex: hooks only run once trusted — open codex, run /hooks and trust the henrique-plugins entries (again after any hook change).");
        }
      },
      remove(names) {
        for (const name of names) {
          runCmd("codex", ["plugin", "remove", `${name}@${NAME}`], { ok: true });
        }
      },
    },

    opencode: {
      installed() {
        if (!fs.existsSync(opencodeSkillsDir)) return [];
        return fs
          .readdirSync(opencodeSkillsDir)
          .filter((name) => Boolean(catalog.plugins[name]))
          .flatMap((name) => {
            try {
              return [
                {
                  name,
                  version: version(name),
                  target: fs.realpathSync(path.join(opencodeSkillsDir, name)),
                },
              ];
            } catch {
              return [];
            }
          });
      },
      install(names, log) {
        for (const name of names) {
          createManagedSymlink(catalog.plugins[name].root, path.join(opencodeSkillsDir, name));
          log(`opencode: ${name} → ${catalog.plugins[name].root}`);
        }
        createManagedSymlink(path.join(catalog.root, "opencode", `${NAME}.js`), opencodeAdapter);
        log(`opencode: linked under ${opencodeSkillsDir}; restart it to pick the links up.`);
      },
      remove(names) {
        for (const name of names) {
          fs.rmSync(path.join(opencodeSkillsDir, name), { force: true });
        }
        if (this.installed().length === 0) {
          fs.rmSync(opencodeAdapter, { force: true });
        }
      },
    },

    pi: {
      installed() {
        const settings = readJsonFile(piSettingsPath);
        const skills =
          settings && typeof settings === "object" && !Array.isArray(settings)
            ? settingsSkills(settings as Record<string, unknown>, piSettingsPath)
            : [];
        return Object.keys(catalog.plugins)
          .filter((name) => skills.some((skill) => ownsPiSkillPath(skill, name)))
          .map((name) => ({ name, version: version(name) }));
      },
      install(names, log) {
        updateJsonFile(piSettingsPath, (settings) => {
          const skills = settingsSkills(settings, piSettingsPath);
          const current = skills.filter((skill) => !names.some((name) => isLegacyPiSkillPath(skill, name)));
          for (const name of names) {
            if (!current.some((skill) => ownsPiSkillPath(skill, name))) {
              current.push(piSkillRoot(name));
            }
          }
          settings.skills = current;
          return settings;
        });
        for (const name of names) log(`pi: ${name} ${version(name)}`);
      },
      remove(names) {
        if (!fs.existsSync(piSettingsPath)) return;
        updateJsonFile(piSettingsPath, (settings) => {
          const skills = settingsSkills(settings, piSettingsPath);
          const remaining = skills.filter((skill) => !names.some((name) => ownsPiSkillPath(skill, name)));
          if (remaining.length === skills.length) return undefined;
          settings.skills = remaining;
          return settings;
        });
      },
    },

    agy: {
      installed() {
        const config = readJsonFile(agySkillsConfigPath);
        const entries =
          config && typeof config === "object" && !Array.isArray(config)
            ? agySkillEntries(config as Record<string, unknown>, agySkillsConfigPath)
            : [];
        const out: InstalledPluginEntry[] = [];
        for (const name of Object.keys(catalog.plugins)) {
          const expectedDirs = agySkillDirs(name);
          const ownedPaths = entries
            .filter((entry) => ownsAgySkillEntry(entry, name))
            .map((entry) => agyEntryPath(entry))
            .filter((p): p is string => Boolean(p));
          const legacy = hasLegacyAgyPlugin(name);
          if (ownedPaths.length === 0 && !legacy) continue;

          const hasExactEntries =
            !legacy &&
            expectedDirs.length > 0 &&
            ownedPaths.length === expectedDirs.length &&
            expectedDirs.every((dir) => ownedPaths.includes(dir));

          if (hasExactEntries) {
            out.push({ name, version: version(name) });
          } else {
            const reported = legacy ? legacyAgyPluginVersion(name) : "outdated";
            out.push({
              name,
              version: reported === version(name) ? `${reported}-legacy` : reported,
            });
          }
        }
        return out;
      },
      install(names, log) {
        updateJsonFile(agySkillsConfigPath, (config) => {
          const entries = agySkillEntries(config, agySkillsConfigPath);
          const preserved = entries.filter((entry) => !names.some((name) => ownsAgySkillEntry(entry, name)));
          const next = [...preserved];
          for (const name of names) {
            for (const dir of agySkillDirs(name)) {
              next.push({ path: dir });
            }
          }
          if (next.length === 0 && entries.length === 0 && !fs.existsSync(agySkillsConfigPath)) {
            return undefined;
          }
          config.entries = next;
          return config;
        });
        for (const name of names) {
          uninstallLegacyAgyPlugin(name);
          if (agySkillDirs(name).length === 0) {
            log(`agy: ${name} has no skills (skills.json only loads skills)`);
          } else {
            log(`agy: ${name} ${version(name)}`);
          }
        }
      },
      remove(names) {
        if (fs.existsSync(agySkillsConfigPath)) {
          updateJsonFile(agySkillsConfigPath, (config) => {
            const entries = agySkillEntries(config, agySkillsConfigPath);
            const remaining = entries.filter((entry) => !names.some((name) => ownsAgySkillEntry(entry, name)));
            if (remaining.length === entries.length) return undefined;
            config.entries = remaining;
            return config;
          });
        }
        for (const name of names) {
          uninstallLegacyAgyPlugin(name);
        }
      },
    },
  };
}

export function filterKnownPlugins(
  catalog: MarketplaceCatalog,
  host: string,
  list: InstalledPluginEntry[],
  log: (line: string) => void,
): InstalledPluginEntry[] {
  for (const p of list) {
    if (!catalog.plugins[p.name]) {
      log(`${host}: ${p.name} is no longer in the marketplace — uninstall it with the ${host} CLI`);
    }
  }
  return list.filter((p) => Boolean(catalog.plugins[p.name]));
}

export function installPluginsForHosts(
  catalog: MarketplaceCatalog,
  pluginNames: string[],
  targetHosts: AgentId[],
  log: (line: string) => void,
): void {
  const required = withDependencies(catalog, pluginNames);
  const nativeHosts = createNativeHosts(catalog);

  for (const host of targetHosts) {
    if (isNativePluginHost(host)) {
      nativeHosts[host].install(required, log);
      for (const name of required) {
        appendAudit(catalog.name, {
          action: "install",
          kind: "plugin",
          target: name,
          agents: [host],
          scope: "global",
          success: true,
        });
      }
    } else {
      // Non-native plugin host (e.g. cursor, windsurf, copilot, gemini): install all skills of each plugin globally
      const skills = required.flatMap((name) => catalog.plugins[name].skills);
      if (skills.length === 0) {
        log(`${host}: selected plugins have no skills (hooks/agents require a native plugin host)`);
        continue;
      }
      const results = installSkills(catalog, skills, {
        agents: [host],
        method: "copy",
        global: true,
      });
      const okCount = results.filter((r) => r.success).length;
      const def = AGENT_DEFINITIONS[host];
      log(`${host}: installed ${okCount}/${skills.length} skills from [${required.join(", ")}] into ${def.displayName}`);
      if (host === "cursor") {
        log("cursor: this repo also ships native .cursor-plugin/ manifests for Cursor marketplace (/add-plugin).");
      }
    }
  }
}

export function removePluginsForHosts(
  catalog: MarketplaceCatalog,
  pluginNames: string[],
  targetHosts: AgentId[],
  log: (line: string) => void,
): void {
  const nativeHosts = createNativeHosts(catalog);
  for (const host of targetHosts) {
    if (isNativePluginHost(host)) {
      nativeHosts[host].remove(pluginNames);
      for (const name of pluginNames) {
        appendAudit(catalog.name, {
          action: "remove",
          kind: "plugin",
          target: name,
          agents: [host],
          scope: "global",
          success: true,
        });
      }
    } else {
      const skillNames = pluginNames.flatMap((name) => catalog.plugins[name].skills.map((s) => s.name));
      if (skillNames.length > 0) {
        removeSkills(catalog, skillNames, { agents: [host], global: true, force: true });
        log(`${host}: removed ${skillNames.length} skills from [${pluginNames.join(", ")}]`);
      }
    }
  }
}

export function getPluginStatusReports(
  catalog: MarketplaceCatalog,
  targetHosts: NativePluginHostId[],
): PluginStatusReport[] {
  const nativeHosts = createNativeHosts(catalog);
  const reports: PluginStatusReport[] = [];

  for (const host of targetHosts) {
    const raw = nativeHosts[host].installed();
    const dropped: string[] = [];
    const installed: PluginStatusReport["installed"] = [];
    for (const p of raw) {
      const plugin = catalog.plugins[p.name];
      if (!plugin) {
        dropped.push(p.name);
        continue;
      }
      installed.push({
        name: p.name,
        installedVersion: p.version,
        repoVersion: plugin.version,
        outdated: p.version !== plugin.version,
        target: p.target,
      });
    }
    reports.push({ host, installed, dropped });
  }

  return reports;
}

export function findDuplicateSkills(catalog: MarketplaceCatalog): string[] {
  const ours = new Set(Object.keys(catalog.skills));
  const home = getHomeDir();
  const opencodeDir = getOpenCodeDir();
  const piAgentDir = getPiAgentDir();
  const managedOpencodeDir = path.join(opencodeDir, "skills", catalog.name);

  const roots = [
    path.join(process.env.CODEX_HOME || path.join(home, ".codex"), "skills"),
    path.join(home, ".agents", "skills"),
    path.join(home, ".claude", "skills"),
    path.join(home, ".cursor", "skills"),
    path.join(home, ".opencode", "skills"),
    path.join(opencodeDir, "skills"),
    path.join(piAgentDir, "skills"),
    path.join(home, ".gemini", "config", "skills"),
  ];

  const seen = new Set<string>();
  const out: string[] = [];
  for (const root of roots) {
    for (const dir of findSkillDirs(root)) {
      const name = path.basename(dir);
      if (ours.has(name) && !dir.startsWith(managedOpencodeDir + path.sep) && !seen.has(dir)) {
        seen.add(dir);
        out.push(`duplicate: ${name} also lives at ${dir}`);
      }
    }
  }
  return out;
}
