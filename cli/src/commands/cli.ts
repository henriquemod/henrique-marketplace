import { readAuditLog } from "../core/audit";
import { linkSelf, pullManagedClone } from "../core/bootstrap";
import { clearCatalogCache, loadCatalog, withDependencies } from "../core/catalog";
import {
  AGENT_DEFINITIONS,
  detectInstalledAgents,
  detectNativePluginHosts,
  isNativePluginHost,
  parseAgentList,
} from "../core/harnesses";
import { getAuditLogPath, getPreferencesPath } from "../core/paths";
import {
  readPreferences,
  replacePreferences,
  resetPreferences,
  updatePreferences,
  type PreferencesPatch,
} from "../core/preferences";
import {
  createNativeHosts,
  filterKnownPlugins,
  findDuplicateSkills,
  installPluginsForHosts,
  removePluginsForHosts,
} from "../core/plugin-installer";
import {
  checkSkillUpdates,
  installSkills,
  removeSkills,
  updateInstalledSkills,
} from "../core/skill-installer";
import type {
  AgentId,
  InstallMethod,
  MarketplaceCatalog,
  NativePluginHostId,
  SkillInfo,
  UserPreferences,
} from "../core/types";

const log = (line: string) => console.log(line);

function splitList(values?: string[]): string[] {
  if (!values) return [];
  return values.flatMap((v) => v.split(",")).map((v) => v.trim()).filter(Boolean);
}

function resolveSkills(catalog: MarketplaceCatalog, names: string[]): SkillInfo[] {
  const out: SkillInfo[] = [];
  const seen = new Set<string>();
  for (const name of names) {
    const skill = catalog.skills[name];
    if (!skill) {
      throw new Error(
        `unknown skill ${name}; run "hp list" to see all ${catalog.skillList.length} available skills`,
      );
    }
    if (!seen.has(name)) {
      seen.add(name);
      out.push(skill);
    }
  }
  return out;
}

function resolvePlugins(catalog: MarketplaceCatalog, names: string[]): string[] {
  for (const name of names) {
    if (!catalog.plugins[name]) {
      throw new Error(`unknown plugin ${name}; known: ${Object.keys(catalog.plugins).join(", ")}`);
    }
  }
  return names;
}

function resolveCategories(catalog: MarketplaceCatalog, categories: string[]): SkillInfo[] {
  const out: SkillInfo[] = [];
  const seen = new Set<string>();
  const knownCategories = Array.from(new Set(catalog.skillList.map((s) => s.category))).sort();
  const knownPlugins = Object.keys(catalog.plugins);

  for (const raw of categories) {
    const query = raw.toLowerCase();
    const matched = catalog.skillList.filter(
      (s) =>
        s.category.toLowerCase() === query ||
        s.plugin.toLowerCase() === query ||
        (s.category.includes("/") && s.category.split("/")[1].toLowerCase() === query),
    );
    if (matched.length === 0) {
      throw new Error(
        `unknown category "${raw}"; known plugins: ${knownPlugins.join(", ")}; categories: ${knownCategories.join(", ")}`,
      );
    }
    for (const s of matched) {
      if (!seen.has(s.name)) {
        seen.add(s.name);
        out.push(s);
      }
    }
  }
  return out;
}

function resolveTargetAgents(marketplaceName: string, mode: "skill" | "plugin", rawAgents: string[]): AgentId[] {
  if (rawAgents.length > 0) return parseAgentList(rawAgents);
  const prefs = readPreferences(marketplaceName);
  const saved = mode === "plugin" ? prefs.pluginAgents : prefs.skillAgents;
  if (saved && saved.length > 0) return saved;
  return mode === "plugin" ? detectNativePluginHosts() : detectInstalledAgents();
}

export interface CliInstallOptions {
  skill?: string[];
  category?: string[];
  allSkills?: boolean;
  agent?: string[];
  host?: string[];
  global?: boolean;
  symlink?: boolean;
  force?: boolean;
}

export function runCliInstall(catalog: MarketplaceCatalog, plugins: string[], opts: CliInstallOptions): void {
  const skillNames = splitList(opts.skill);
  const categoryNames = splitList(opts.category);
  const rawAgents = [...splitList(opts.agent), ...splitList(opts.host)];

  // Skill install mode (--skill, --category, or --all-skills)
  if (opts.allSkills || skillNames.length > 0 || categoryNames.length > 0) {
    const collected = new Map<string, SkillInfo>();
    if (opts.allSkills) {
      for (const s of catalog.skillList) collected.set(s.name, s);
    }
    for (const s of resolveSkills(catalog, skillNames)) collected.set(s.name, s);
    for (const s of resolveCategories(catalog, categoryNames)) collected.set(s.name, s);
    const skills = Array.from(collected.values());
    const agents = resolveTargetAgents(catalog.name, "skill", rawAgents);
    if (agents.length === 0) {
      throw new Error("no harnesses detected; specify target harnesses with --agent <name> (e.g. --agent cursor,claude)");
    }
    const method: InstallMethod = opts.symlink ? "symlink" : "copy";
    const global = Boolean(opts.global);
    const results = installSkills(catalog, skills, {
      agents,
      method,
      global,
      force: Boolean(opts.force),
    });

    let failed = 0;
    for (const r of results) {
      if (r.success) {
        const status = r.skipped ? "up to date" : `${r.method}${r.symlinkFailed ? " (symlink fallback)" : ""}`;
        log(`${r.agent}: ${r.skill} (${r.global ? "global" : "local"}, ${status}) → ${r.path}`);
      } else {
        failed++;
        console.error(`${r.agent}: ${r.skill} failed: ${r.error}`);
      }
    }
    linkSelf();
    if (failed > 0) process.exitCode = 1;
    return;
  }

  // Plugin install mode
  const pluginNames = plugins.length > 0 ? resolvePlugins(catalog, plugins) : Object.keys(catalog.plugins);
  const targetHosts = resolveTargetAgents(catalog.name, "plugin", rawAgents);
  if (targetHosts.length === 0) {
    throw new Error("no plugin hosts found on PATH; pass --host <claude,codex,opencode,pi,agy,cursor,...>");
  }

  installPluginsForHosts(catalog, pluginNames, targetHosts, log);
  linkSelf();
}

export interface CliSyncOptions {
  skill?: string[];
  agent?: string[];
  host?: string[];
  global?: boolean;
  local?: boolean;
  force?: boolean;
}

export function runCliSync(catalog: MarketplaceCatalog, opts: CliSyncOptions): void {
  if (pullManagedClone(catalog.name)) {
    clearCatalogCache();
    catalog = loadCatalog();
  }

  const skillNames = splitList(opts.skill);
  const rawAgents = [...splitList(opts.agent), ...splitList(opts.host)];
  const parsedAgents = rawAgents.length > 0 ? parseAgentList(rawAgents) : undefined;

  // Skill-only update if --skill was given
  if (skillNames.length > 0) {
    resolveSkills(catalog, skillNames);
    const scopes = opts.global ? [true] : opts.local ? [false] : [true, false];
    const candidates = scopes.flatMap((global) =>
      checkSkillUpdates(catalog, {
        global,
        filterSkills: skillNames,
        filterAgents: parsedAgents,
      }),
    );

    if (candidates.length === 0) {
      log(`no installed skills matched [${skillNames.join(", ")}]`);
      return;
    }

    const toUpdate = opts.force ? candidates : candidates.filter((c) => c.outdated);
    if (toUpdate.length === 0) {
      for (const c of candidates) {
        log(`${c.name} (${c.global ? "global" : "local"}): already up to date (${c.currentHash.slice(0, 7)})`);
      }
      return;
    }

    const results = updateInstalledSkills(catalog, toUpdate, { force: true });
    for (const r of results) {
      if (r.success) {
        log(`${r.agent}: updated ${r.skill} (${r.global ? "global" : "local"}, ${r.method}) → ${r.path}`);
      } else {
        console.error(`${r.agent}: failed updating ${r.skill}: ${r.error}`);
        process.exitCode = 1;
      }
    }
    return;
  }

  // Sync native plugin hosts
  const targetHosts: NativePluginHostId[] = parsedAgents
    ? parsedAgents.filter(isNativePluginHost)
    : detectNativePluginHosts();

  const nativeHosts = createNativeHosts(catalog);
  for (const host of targetHosts) {
    const current = filterKnownPlugins(catalog, host, nativeHosts[host].installed(), log).map((p) => p.name);
    if (current.length > 0) {
      nativeHosts[host].install(withDependencies(catalog, current), log);
    } else {
      log(`${host}: nothing installed yet — hp install`);
    }
  }

  // Also sync any outdated tracked standalone skills (if any exist)
  const scopes = opts.global ? [true] : opts.local ? [false] : [true, false];
  const skillCandidates = scopes
    .flatMap((global) => checkSkillUpdates(catalog, { global, filterAgents: parsedAgents }))
    .filter((c) => opts.force || c.outdated);

  if (skillCandidates.length > 0) {
    const results = updateInstalledSkills(catalog, skillCandidates, { force: true });
    for (const r of results) {
      if (r.success) {
        log(`${r.agent}: updated skill ${r.skill} (${r.global ? "global" : "local"}) → ${r.path}`);
      } else {
        console.error(`${r.agent}: failed updating skill ${r.skill}: ${r.error}`);
        process.exitCode = 1;
      }
    }
  }
}

export interface CliRemoveOptions {
  skill?: string[];
  agent?: string[];
  host?: string[];
  global?: boolean;
  force?: boolean;
}

export function runCliRemove(catalog: MarketplaceCatalog, plugins: string[], opts: CliRemoveOptions): void {
  const skillNames = splitList(opts.skill);
  const rawAgents = [...splitList(opts.agent), ...splitList(opts.host)];
  const parsedAgents = rawAgents.length > 0 ? parseAgentList(rawAgents) : undefined;

  if (skillNames.length > 0) {
    const results = removeSkills(catalog, skillNames, {
      agents: parsedAgents,
      global: Boolean(opts.global),
      force: Boolean(opts.force),
    });
    let failed = 0;
    for (const r of results) {
      if (r.success) {
        log(`${r.agent}: removed ${r.skill}${r.skipped ? " (already absent)" : ""}`);
      } else {
        failed++;
        console.error(`${r.agent}: failed removing ${r.skill}: ${r.error}`);
      }
    }
    if (failed > 0) process.exitCode = 1;
    return;
  }

  const pluginNames = plugins.length > 0 ? resolvePlugins(catalog, plugins) : Object.keys(catalog.plugins);
  const targetHosts: AgentId[] = parsedAgents && parsedAgents.length > 0 ? parsedAgents : detectNativePluginHosts();
  removePluginsForHosts(catalog, pluginNames, targetHosts, log);
}

export interface CliStatusOptions {
  host?: string[];
  agent?: string[];
  json?: boolean;
}

export function runCliStatus(catalog: MarketplaceCatalog, opts: CliStatusOptions): void {
  const rawAgents = [...splitList(opts.agent), ...splitList(opts.host)];
  const parsedAgents = rawAgents.length > 0 ? parseAgentList(rawAgents) : undefined;
  const nativeTargets: NativePluginHostId[] = parsedAgents
    ? parsedAgents.filter(isNativePluginHost)
    : detectNativePluginHosts();

  const nativeHosts = createNativeHosts(catalog);
  const globalSkills = checkSkillUpdates(catalog, { global: true, filterAgents: parsedAgents });
  const localSkills = checkSkillUpdates(catalog, { global: false, filterAgents: parsedAgents });
  const duplicates = findDuplicateSkills(catalog);

  if (opts.json) {
    const pluginStatus = Object.fromEntries(
      nativeTargets.map((host) => [
        host,
        nativeHosts[host].installed().map((p) => ({
          ...p,
          repoVersion: catalog.plugins[p.name]?.version || null,
          outdated: Boolean(catalog.plugins[p.name] && catalog.plugins[p.name].version !== p.version),
          dropped: !catalog.plugins[p.name],
        })),
      ]),
    );
    log(
      JSON.stringify(
        {
          marketplace: catalog.name,
          plugins: pluginStatus,
          skills: {
            global: globalSkills.map((s) => ({
              name: s.name,
              plugin: s.skill.plugin,
              agents: s.agents,
              method: s.method,
              outdated: s.outdated,
              installedHash: s.installedHash,
              currentHash: s.currentHash,
            })),
            local: localSkills.map((s) => ({
              name: s.name,
              plugin: s.skill.plugin,
              agents: s.agents,
              method: s.method,
              outdated: s.outdated,
              installedHash: s.installedHash,
              currentHash: s.currentHash,
            })),
          },
          duplicates,
        },
        null,
        2,
      ),
    );
    return;
  }

  for (const host of nativeTargets) {
    const list = nativeHosts[host].installed();
    if (list.length === 0) {
      log(`${host}: nothing installed`);
    }
    for (const p of filterKnownPlugins(catalog, host, list, log)) {
      const repoVer = catalog.plugins[p.name].version;
      const stale = p.version !== repoVer ? ` (repo has ${repoVer} — hp sync)` : "";
      log(`${host}: ${p.name} ${p.version}${stale}${p.target ? ` → ${p.target}` : ""}`);
    }
  }

  for (const s of [...globalSkills, ...localSkills]) {
    const stale = s.outdated ? " (update available — hp sync)" : "";
    log(
      `skill[${s.global ? "global" : "local"}]: ${s.name} (${s.method}) [${s.agents.join(", ")}]${stale}`,
    );
  }

  for (const dup of duplicates) {
    log(dup);
  }
}

export interface CliListOptions {
  json?: boolean;
  plugins?: boolean;
  skills?: boolean;
  agents?: boolean;
}

export function runCliList(catalog: MarketplaceCatalog, opts: CliListOptions): void {
  if (opts.agents) {
    const detected = new Set(detectInstalledAgents());
    const entries = Object.values(AGENT_DEFINITIONS).map((def) => ({
      id: def.id,
      displayName: def.displayName,
      aliases: def.aliases,
      tier: def.tier,
      nativePlugins: def.supportsNativePlugins,
      skillsDir: def.skillsDir,
      detected: detected.has(def.id),
    }));
    if (opts.json) {
      log(JSON.stringify(entries, null, 2));
      return;
    }
    for (const e of entries) {
      const badge = e.detected ? " [detected]" : "";
      const native = e.nativePlugins ? " (native plugins)" : "";
      log(`${e.id.padEnd(16)} ${e.displayName.padEnd(24)} ${e.skillsDir.padEnd(20)}${native}${badge}`);
    }
    return;
  }

  if (opts.json) {
    log(
      JSON.stringify(
        {
          name: catalog.name,
          plugins: catalog.pluginList.map((p) => ({
            name: p.name,
            version: p.version,
            description: p.description,
            dependencies: p.dependencies,
            hasHooks: p.hasHooks,
            hasAgents: p.hasAgents,
            skills: p.skills.map((s) => s.name),
          })),
          skills: catalog.skillList.map((s) => ({
            name: s.name,
            plugin: s.plugin,
            category: s.category,
            version: s.version,
            contentHash: s.contentHash,
            description: s.description,
          })),
        },
        null,
        2,
      ),
    );
    return;
  }

  const showPlugins = opts.plugins || !opts.skills;
  const showSkills = opts.skills || !opts.plugins;

  if (showPlugins) {
    log(`Plugins (${catalog.pluginList.length}):`);
    for (const p of catalog.pluginList) {
      const deps = p.dependencies.length > 0 ? ` (deps: ${p.dependencies.join(", ")})` : "";
      log(`  ${p.name.padEnd(20)} v${p.version.padEnd(8)} ${String(p.skills.length).padStart(2)} skills${deps}`);
    }
  }

  if (showSkills) {
    if (showPlugins) log("");
    log(`Skills (${catalog.skillList.length}):`);
    const byCategory = new Map<string, SkillInfo[]>();
    for (const s of catalog.skillList) {
      const list = byCategory.get(s.category) || [];
      list.push(s);
      byCategory.set(s.category, list);
    }
    const pluginOrder = new Map(catalog.pluginList.map((p, idx) => [p.name, idx]));
    const sortedCategories = Array.from(byCategory.entries()).sort(([catA, listA], [catB, listB]) => {
      const pa = pluginOrder.get(listA[0].plugin) ?? 999;
      const pb = pluginOrder.get(listB[0].plugin) ?? 999;
      if (pa !== pb) return pa - pb;
      const aRoot = catA === listA[0].plugin ? 0 : 1;
      const bRoot = catB === listB[0].plugin ? 0 : 1;
      if (aRoot !== bRoot) return aRoot - bRoot;
      return catA.localeCompare(catB);
    });
    for (const [category, list] of sortedCategories) {
      log(`  ${category} (${list.length}):`);
      for (const s of list) {
        log(`    ${s.name.padEnd(38)} [${s.category}]`);
      }
    }
  }
}

export function runCliAudit(catalog: MarketplaceCatalog, opts: { limit?: string; path?: boolean; json?: boolean }): void {
  if (opts.path) {
    log(getAuditLogPath(catalog.name));
    return;
  }
  const limit = Math.max(1, Number.parseInt(opts.limit || "20", 10) || 20);
  const entries = readAuditLog(catalog.name, limit);
  if (opts.json) {
    log(JSON.stringify(entries, null, 2));
    return;
  }
  if (entries.length === 0) {
    log("No audit entries recorded yet.");
    return;
  }
  for (const e of entries) {
    const ok = e.success ? "ok" : "FAIL";
    log(`${e.timestamp}  ${ok.padEnd(4)}  ${e.action.padEnd(6)}  ${e.kind.padEnd(6)}  ${e.target}  [${e.agents.join(", ")}] (${e.scope})`);
  }
}

export interface CliPrefsOptions {
  skillAgents?: string[];
  pluginAgents?: string[];
  reset?: boolean;
  path?: boolean;
  json?: boolean;
}

export function runCliPrefs(catalog: MarketplaceCatalog, opts: CliPrefsOptions): void {
  const prefsPath = getPreferencesPath(catalog.name);
  if (opts.path) {
    log(prefsPath);
    return;
  }

  const patch: PreferencesPatch = {};
  if (opts.skillAgents !== undefined) {
    const raw = splitList(opts.skillAgents);
    if (raw.length === 0) {
      throw new Error("--skill-agents requires at least one harness name");
    }
    patch.skillAgents = parseAgentList(raw);
  }
  if (opts.pluginAgents !== undefined) {
    const raw = splitList(opts.pluginAgents);
    if (raw.length === 0) {
      throw new Error("--plugin-agents requires at least one harness name");
    }
    patch.pluginAgents = parseAgentList(raw);
  }
  const hasUpdates = patch.skillAgents !== undefined || patch.pluginAgents !== undefined;

  let prefs: UserPreferences;
  if (opts.reset && hasUpdates) {
    prefs = replacePreferences(catalog.name, patch);
  } else if (opts.reset) {
    resetPreferences(catalog.name);
    if (!opts.json) {
      log("Cleared saved preferences (back to auto-detected harnesses).");
      return;
    }
    prefs = readPreferences(catalog.name);
  } else if (hasUpdates) {
    prefs = updatePreferences(catalog.name, patch);
  } else {
    prefs = readPreferences(catalog.name);
  }
  if (opts.json) {
    log(JSON.stringify(prefs, null, 2));
    return;
  }

  const hasAny = Boolean(prefs.skillAgents || prefs.pluginAgents || prefs.installScope || prefs.installMethod);
  if (!hasAny) {
    log("No saved preferences yet (using auto-detected harnesses).");
    log(`Path: ${prefsPath}`);
    return;
  }

  if (prefs.skillAgents) log(`skill harnesses:  ${prefs.skillAgents.join(", ")}`);
  if (prefs.pluginAgents) log(`plugin harnesses: ${prefs.pluginAgents.join(", ")}`);
  if (prefs.installScope) log(`install scope:    ${prefs.installScope}`);
  if (prefs.installMethod) log(`install method:   ${prefs.installMethod}`);
  log(`path:             ${prefsPath}`);
}
