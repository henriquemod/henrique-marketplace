import fs from "node:fs";
import path from "node:path";

import { getTargetSkillsDir } from "./harnesses";
import { AGENTS_DIR, LOCK_FILE, LOCK_FILE_BACKUP, findProjectRoot, getHomeDir } from "./paths";
import { AGENT_IDS, type AgentId, type InstallMethod, type SkillLockEntry, type SkillLockFile } from "./types";

const LOCK_VERSION = 1;

export function getLockFilePath(global: boolean, projectRoot = findProjectRoot()): string {
  const base = global ? getHomeDir() : projectRoot;
  return path.join(base, AGENTS_DIR, LOCK_FILE);
}

function getBackupPath(global: boolean, projectRoot = findProjectRoot()): string {
  const base = global ? getHomeDir() : projectRoot;
  return path.join(base, AGENTS_DIR, LOCK_FILE_BACKUP);
}

export function createEmptyLockFile(): SkillLockFile {
  return { version: LOCK_VERSION, skills: {} };
}

function parseSkillLock(filePath: string): SkillLockFile | null {
  try {
    const parsed = JSON.parse(fs.readFileSync(filePath, "utf8")) as Partial<SkillLockFile>;
    if (!parsed || typeof parsed !== "object" || typeof parsed.skills !== "object" || !parsed.skills) {
      return null;
    }
    return {
      version: typeof parsed.version === "number" ? parsed.version : LOCK_VERSION,
      skills: parsed.skills as Record<string, SkillLockEntry>,
    };
  } catch {
    return null;
  }
}

export function readSkillLock(global: boolean, projectRoot = findProjectRoot()): SkillLockFile {
  const lockPath = getLockFilePath(global, projectRoot);
  if (!fs.existsSync(lockPath)) return createEmptyLockFile();
  return parseSkillLock(lockPath) ?? parseSkillLock(getBackupPath(global, projectRoot)) ?? createEmptyLockFile();
}

export function writeSkillLock(lock: SkillLockFile, global: boolean, projectRoot = findProjectRoot()): void {
  const lockPath = getLockFilePath(global, projectRoot);
  const backupPath = getBackupPath(global, projectRoot);
  const tempPath = `${lockPath}.${process.pid}.tmp`;

  try {
    // Only back up a readable lockfile, so a corrupt one never replaces the last good backup.
    if (parseSkillLock(lockPath)) {
      fs.copyFileSync(lockPath, backupPath);
    }
    fs.mkdirSync(path.dirname(lockPath), { recursive: true });
    fs.writeFileSync(tempPath, `${JSON.stringify(lock, null, 2)}\n`, "utf8");
    fs.renameSync(tempPath, lockPath);
  } catch (err) {
    try {
      fs.rmSync(tempPath, { force: true });
    } catch {}
    throw err;
  }
}

export function recordSkillInstall(
  entry: {
    name: string;
    plugin: string;
    version: string;
    contentHash: string;
    agent: AgentId;
    method: InstallMethod;
    global: boolean;
  },
  projectRoot = findProjectRoot(),
): void {
  const lock = readSkillLock(entry.global, projectRoot);
  const now = new Date().toISOString();
  const existing = lock.skills[entry.name];
  const agents = new Set<AgentId>(existing?.agents || []);
  agents.add(entry.agent);

  lock.skills[entry.name] = {
    name: entry.name,
    plugin: entry.plugin,
    version: entry.version,
    contentHash: entry.contentHash,
    agents: Array.from(agents),
    method: entry.method,
    global: entry.global,
    installedAt: existing?.installedAt || now,
    updatedAt: now,
  };

  writeSkillLock(lock, entry.global, projectRoot);
}

export function removeAgentFromSkillLock(
  skillName: string,
  agent: AgentId,
  global: boolean,
  projectRoot = findProjectRoot(),
): { remainingAgents: AgentId[] } {
  const lock = readSkillLock(global, projectRoot);
  const existing = lock.skills[skillName];
  if (!existing) return { remainingAgents: [] };

  const remaining = existing.agents.filter((a) => a !== agent);
  if (remaining.length === 0) {
    delete lock.skills[skillName];
  } else {
    lock.skills[skillName] = {
      ...existing,
      agents: remaining,
      updatedAt: new Date().toISOString(),
    };
  }
  writeSkillLock(lock, global, projectRoot);
  return { remainingAgents: remaining };
}

export interface DiscoveredSkillInstall {
  name: string;
  agents: AgentId[];
  global: boolean;
  lockEntry?: SkillLockEntry;
}

export function scanInstalledSkills(
  knownSkillNames: Set<string>,
  global: boolean,
  projectRoot = findProjectRoot(),
): Record<string, DiscoveredSkillInstall> {
  const lock = readSkillLock(global, projectRoot);
  const found: Record<string, Set<AgentId>> = {};

  for (const agentId of AGENT_IDS) {
    const dir = getTargetSkillsDir(agentId, global, projectRoot);
    let entries: fs.Dirent[];
    try {
      entries = fs.readdirSync(dir, { withFileTypes: true });
    } catch {
      continue;
    }
    for (const entry of entries) {
      if (!knownSkillNames.has(entry.name)) continue;
      if (entry.isDirectory() || entry.isSymbolicLink()) {
        const skillMd = path.join(dir, entry.name, "SKILL.md");
        if (fs.existsSync(skillMd)) {
          if (!found[entry.name]) found[entry.name] = new Set();
          found[entry.name].add(agentId);
        }
      }
    }
  }

  for (const [name, entry] of Object.entries(lock.skills)) {
    if (!found[name]) found[name] = new Set();
    for (const agentId of entry.agents) {
      const target = path.join(getTargetSkillsDir(agentId, global, projectRoot), name);
      if (fs.existsSync(target)) {
        found[name].add(agentId);
      }
    }
  }

  const result: Record<string, DiscoveredSkillInstall> = {};
  for (const [name, agentSet] of Object.entries(found)) {
    if (agentSet.size === 0) continue;
    result[name] = {
      name,
      agents: Array.from(agentSet),
      global,
      lockEntry: lock.skills[name],
    };
  }
  return result;
}
