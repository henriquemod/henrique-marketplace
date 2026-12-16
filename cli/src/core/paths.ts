import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";

const MODULE_DIR = path.dirname(fileURLToPath(import.meta.url));

function resolveRepoRoot(): string {
  // When bundled into bin/hp.js -> parent is repo root.
  // When run directly from cli/src/core/paths.ts -> go up 3 levels.
  let dir = MODULE_DIR;
  for (let i = 0; i < 6; i++) {
    if (fs.existsSync(path.join(dir, ".claude-plugin", "marketplace.json"))) {
      return dir;
    }
    const parent = path.dirname(dir);
    if (parent === dir) break;
    dir = parent;
  }
  return path.resolve(MODULE_DIR, "..");
}

export const ROOT = resolveRepoRoot();

export const DEFAULT_SOURCE = "https://github.com/henriquemod/henrique-marketplace.git";
export const SOURCE = process.env.HP_SOURCE || DEFAULT_SOURCE;

export const AGENTS_DIR = ".agents";
export const CANONICAL_SKILLS_DIR = "skills";
export const LOCK_FILE = ".hp-lock.json";
export const LOCK_FILE_BACKUP = ".hp-lock.json.bak";

export function getHomeDir(): string {
  return os.homedir();
}

export function getManagedCloneDir(marketplaceName: string): string {
  return path.join(getHomeDir(), ".local", "share", marketplaceName);
}

// The user's global OpenCode config dir. OPENCODE_CONFIG_DIR is deliberately
// not honoured: wrappers such as Orca export it for their own sessions.
export function getOpenCodeDir(): string {
  return path.join(process.env.XDG_CONFIG_HOME || path.join(getHomeDir(), ".config"), "opencode");
}

export function getPiAgentDir(): string {
  return process.env.PI_CODING_AGENT_DIR || path.join(getHomeDir(), ".pi", "agent");
}

// The user's global Antigravity config dir. GEMINI_HOME is deliberately not
// honoured: wrappers such as T3 Code export an isolated profile GEMINI_HOME
// and symlink ~/.gemini/config/skills.json into it.
export function getGeminiConfigDir(): string {
  return path.join(getHomeDir(), ".gemini", "config");
}

export function getAuditLogPath(marketplaceName: string): string {
  const base = process.env.XDG_STATE_HOME || path.join(getHomeDir(), ".local", "state");
  return path.join(base, marketplaceName, "audit.jsonl");
}

export function getPreferencesPath(marketplaceName: string): string {
  const base = process.env.XDG_CONFIG_HOME || path.join(getHomeDir(), ".config");
  return path.join(base, marketplaceName, "preferences.json");
}

export function findProjectRoot(startDir = process.cwd()): string {
  let dir = path.resolve(startDir);
  const home = path.resolve(getHomeDir());

  while (true) {
    if (dir === home) return path.resolve(startDir);
    if (
      fs.existsSync(path.join(dir, ".git")) ||
      fs.existsSync(path.join(dir, ".agents")) ||
      fs.existsSync(path.join(dir, "package.json"))
    ) {
      return dir;
    }
    const parent = path.dirname(dir);
    if (parent === dir) return path.resolve(startDir);
    dir = parent;
  }
}

export function sanitizeName(name: string): string {
  const clean = name.trim();
  if (!clean || clean.includes("/") || clean.includes("\\") || clean.includes("..") || clean.startsWith(".")) {
    throw new Error(`Invalid skill or plugin name: ${name}`);
  }
  return clean;
}

export function isPathSafe(baseDir: string, targetPath: string): boolean {
  const resolvedBase = path.resolve(baseDir);
  const resolvedTarget = path.resolve(targetPath);
  return resolvedTarget === resolvedBase || resolvedTarget.startsWith(`${resolvedBase}${path.sep}`);
}

export function expandHome(value: string): string {
  const home = getHomeDir();
  if (value === "~") return home;
  if (value.startsWith("~/")) return path.join(home, value.slice(2));
  return value;
}
