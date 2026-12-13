import fs from "node:fs";
import path from "node:path";

import { appendAudit } from "./audit";
import { computeDirContentHash } from "./catalog";
import { AGENT_DEFINITIONS, getTargetSkillsDir } from "./harnesses";
import { readSkillLock, recordSkillInstall, removeAgentFromSkillLock, scanInstalledSkills } from "./lockfile";
import { AGENTS_DIR, CANONICAL_SKILLS_DIR, findProjectRoot, isPathSafe, sanitizeName } from "./paths";
import type {
  AgentId,
  InstallMethod,
  MarketplaceCatalog,
  SkillInfo,
  SkillOperationResult,
} from "./types";

const IGNORED_COPY_NAMES = new Set([".DS_Store", "__pycache__", "node_modules", ".pytest_cache", ".venv"]);

function cleanPath(targetPath: string): void {
  try {
    const stat = fs.lstatSync(targetPath);
    if (stat.isSymbolicLink() || stat.isFile()) {
      fs.unlinkSync(targetPath);
    } else {
      fs.rmSync(targetPath, { recursive: true, force: true });
    }
  } catch (err: unknown) {
    if ((err as NodeJS.ErrnoException)?.code === "ELOOP") {
      fs.rmSync(targetPath, { force: true });
    }
  }
}

function copySkillDir(src: string, dest: string): void {
  cleanPath(dest);
  fs.mkdirSync(path.dirname(dest), { recursive: true });
  fs.cpSync(src, dest, {
    recursive: true,
    filter: (sourcePath) => !IGNORED_COPY_NAMES.has(path.basename(sourcePath)),
  });
}

function createRelativeSymlink(target: string, linkPath: string): boolean {
  try {
    cleanPath(linkPath);
    fs.mkdirSync(path.dirname(linkPath), { recursive: true });
    const rel = path.relative(path.dirname(linkPath), target);
    const type = process.platform === "win32" ? "junction" : "dir";
    fs.symlinkSync(rel, linkPath, type);
    return true;
  } catch {
    return false;
  }
}

export interface InstallSkillsOptions {
  agents: AgentId[];
  method: InstallMethod;
  global: boolean;
  force?: boolean;
  projectRoot?: string;
  onProgress?: (info: { skill: string; agent: AgentId; current: number; total: number }) => void;
}

export function installSkills(
  catalog: MarketplaceCatalog,
  skills: SkillInfo[],
  options: InstallSkillsOptions,
): SkillOperationResult[] {
  const projectRoot = options.projectRoot || findProjectRoot();
  const lock = readSkillLock(options.global, projectRoot);
  const results: SkillOperationResult[] = [];
  const total = skills.length * options.agents.length;
  let current = 0;

  for (const skill of skills) {
    const safeName = sanitizeName(skill.name);
    const lockEntry = lock.skills[skill.name];

    // For local symlink installs, copy once to canonical .agents/skills/<name>
    let canonicalLocalPath: string | null = null;
    if (options.method === "symlink" && !options.global) {
      canonicalLocalPath = path.join(projectRoot, AGENTS_DIR, CANONICAL_SKILLS_DIR, safeName);
      copySkillDir(skill.path, canonicalLocalPath);
    }

    for (const agent of options.agents) {
      current++;
      options.onProgress?.({ skill: skill.name, agent, current, total });

      const def = AGENT_DEFINITIONS[agent];
      const targetDir = getTargetSkillsDir(agent, options.global, projectRoot);
      const destPath = path.join(targetDir, safeName);

      if (!options.global && !isPathSafe(targetDir, destPath) && !isPathSafe(projectRoot, destPath)) {
        results.push({
          skill: skill.name,
          agent,
          agentDisplayName: def.displayName,
          path: destPath,
          method: options.method,
          global: options.global,
          success: false,
          error: "Security: destination path escaped project boundary",
        });
        continue;
      }

      // Skip unchanged installs unless forced
      if (
        !options.force &&
        lockEntry &&
        lockEntry.contentHash === skill.contentHash &&
        lockEntry.method === options.method &&
        lockEntry.agents.includes(agent) &&
        fs.existsSync(path.join(destPath, "SKILL.md"))
      ) {
        results.push({
          skill: skill.name,
          agent,
          agentDisplayName: def.displayName,
          path: destPath,
          method: options.method,
          global: options.global,
          success: true,
          skipped: true,
        });
        continue;
      }

      try {
        let actualMethod: InstallMethod = options.method;
        let symlinkFailed = false;

        if (options.method === "symlink") {
          if (canonicalLocalPath && path.resolve(destPath) === path.resolve(canonicalLocalPath)) {
            // Agent IS .agents/skills itself; already copied to canonical path
            actualMethod = "copy";
          } else {
            const linkTarget = options.global ? skill.path : (canonicalLocalPath as string);
            const ok = createRelativeSymlink(linkTarget, destPath);
            if (!ok) {
              copySkillDir(skill.path, destPath);
              actualMethod = "copy";
              symlinkFailed = true;
            }
          }
        } else {
          copySkillDir(skill.path, destPath);
        }

        recordSkillInstall(
          {
            name: skill.name,
            plugin: skill.plugin,
            version: skill.version,
            contentHash: skill.contentHash,
            agent,
            method: actualMethod,
            global: options.global,
          },
          projectRoot,
        );

        results.push({
          skill: skill.name,
          agent,
          agentDisplayName: def.displayName,
          path: destPath,
          method: actualMethod,
          global: options.global,
          success: true,
          symlinkFailed,
        });
      } catch (err) {
        results.push({
          skill: skill.name,
          agent,
          agentDisplayName: def.displayName,
          path: destPath,
          method: options.method,
          global: options.global,
          success: false,
          error: err instanceof Error ? err.message : String(err),
        });
      }
    }

    appendAudit(catalog.name, {
      action: "install",
      kind: "skill",
      target: skill.name,
      agents: options.agents,
      scope: options.global ? "global" : "local",
      method: options.method,
      success: results.filter((r) => r.skill === skill.name).every((r) => r.success),
    });
  }

  return results;
}

export interface RemoveSkillsOptions {
  agents?: AgentId[];
  global: boolean;
  force?: boolean;
  projectRoot?: string;
}

export function removeSkills(
  catalog: MarketplaceCatalog,
  skillNames: string[],
  options: RemoveSkillsOptions,
): SkillOperationResult[] {
  const projectRoot = options.projectRoot || findProjectRoot();
  const known = new Set(Object.keys(catalog.skills));
  const discovered = scanInstalledSkills(known, options.global, projectRoot);
  const results: SkillOperationResult[] = [];

  for (const rawName of skillNames) {
    const safeName = sanitizeName(rawName);
    const info = discovered[safeName];
    const targetAgents = options.agents && options.agents.length > 0 ? options.agents : info?.agents || [];

    if (targetAgents.length === 0) {
      results.push({
        skill: safeName,
        agent: "agents",
        agentDisplayName: "none",
        path: "",
        method: "copy",
        global: options.global,
        success: false,
        error: options.force ? "Not installed in any target harness" : "Not found in lockfile or harness directories",
      });
      continue;
    }

    for (const agent of targetAgents) {
      const def = AGENT_DEFINITIONS[agent];
      const targetDir = getTargetSkillsDir(agent, options.global, projectRoot);
      const destPath = path.join(targetDir, safeName);

      if (!options.global && !isPathSafe(targetDir, destPath) && !isPathSafe(projectRoot, destPath)) {
        results.push({
          skill: safeName,
          agent,
          agentDisplayName: def.displayName,
          path: destPath,
          method: info?.lockEntry?.method || "copy",
          global: options.global,
          success: false,
          error: "Security: path escaped project boundary",
        });
        continue;
      }

      try {
        const existed = fs.existsSync(destPath) || (() => { try { fs.lstatSync(destPath); return true; } catch { return false; } })();
        if (existed) cleanPath(destPath);
        const { remainingAgents } = removeAgentFromSkillLock(safeName, agent, options.global, projectRoot);

        // Clean canonical .agents/skills/<name> if no local agents remain
        if (!options.global && remainingAgents.length === 0) {
          const canonical = path.join(projectRoot, AGENTS_DIR, CANONICAL_SKILLS_DIR, safeName);
          if (fs.existsSync(canonical)) cleanPath(canonical);
        }

        results.push({
          skill: safeName,
          agent,
          agentDisplayName: def.displayName,
          path: destPath,
          method: info?.lockEntry?.method || "copy",
          global: options.global,
          success: true,
          skipped: !existed,
        });
      } catch (err) {
        results.push({
          skill: safeName,
          agent,
          agentDisplayName: def.displayName,
          path: destPath,
          method: info?.lockEntry?.method || "copy",
          global: options.global,
          success: false,
          error: err instanceof Error ? err.message : String(err),
        });
      }
    }

    appendAudit(catalog.name, {
      action: "remove",
      kind: "skill",
      target: safeName,
      agents: targetAgents,
      scope: options.global ? "global" : "local",
      success: results.filter((r) => r.skill === safeName).every((r) => r.success),
    });
  }

  return results;
}

export interface SkillUpdateCandidate {
  name: string;
  skill: SkillInfo;
  agents: AgentId[];
  method: InstallMethod;
  global: boolean;
  installedHash: string;
  currentHash: string;
  installedVersion: string;
  currentVersion: string;
  outdated: boolean;
}

export function checkSkillUpdates(
  catalog: MarketplaceCatalog,
  options: { global: boolean; projectRoot?: string; filterSkills?: string[]; filterAgents?: AgentId[] },
): SkillUpdateCandidate[] {
  const projectRoot = options.projectRoot || findProjectRoot();
  const known = new Set(Object.keys(catalog.skills));
  const discovered = scanInstalledSkills(known, options.global, projectRoot);
  const candidates: SkillUpdateCandidate[] = [];

  for (const [name, entry] of Object.entries(discovered)) {
    if (options.filterSkills && options.filterSkills.length > 0 && !options.filterSkills.includes(name)) continue;
    const skill = catalog.skills[name];
    if (!skill) continue;

    const agents =
      options.filterAgents && options.filterAgents.length > 0
        ? entry.agents.filter((a) => options.filterAgents!.includes(a))
        : entry.agents;
    if (agents.length === 0) continue;

    let installedHash = entry.lockEntry?.contentHash || "";
    if (!installedHash && agents.length > 0) {
      const sampleDir = path.join(getTargetSkillsDir(agents[0], options.global, projectRoot), name);
      if (fs.existsSync(sampleDir)) {
        try {
          installedHash = computeDirContentHash(fs.realpathSync(sampleDir));
        } catch {
          installedHash = "";
        }
      }
    }

    const method: InstallMethod = entry.lockEntry?.method || "copy";
    const installedVersion = entry.lockEntry?.version || "unknown";
    const outdated = installedHash !== skill.contentHash;

    candidates.push({
      name,
      skill,
      agents,
      method,
      global: options.global,
      installedHash,
      currentHash: skill.contentHash,
      installedVersion,
      currentVersion: skill.version,
      outdated,
    });
  }

  candidates.sort((a, b) => a.name.localeCompare(b.name));
  return candidates;
}

export function updateInstalledSkills(
  catalog: MarketplaceCatalog,
  candidates: SkillUpdateCandidate[],
  options: { projectRoot?: string; force?: boolean; onProgress?: InstallSkillsOptions["onProgress"] } = {},
): SkillOperationResult[] {
  const projectRoot = options.projectRoot || findProjectRoot();
  const toRun = options.force ? candidates : candidates.filter((c) => c.outdated);
  const allResults: SkillOperationResult[] = [];

  for (const candidate of toRun) {
    const res = installSkills(catalog, [candidate.skill], {
      agents: candidate.agents,
      method: candidate.method,
      global: candidate.global,
      force: true,
      projectRoot,
      onProgress: options.onProgress,
    });
    allResults.push(...res);
  }

  return allResults;
}
