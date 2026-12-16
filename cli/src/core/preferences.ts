import fs from "node:fs";
import path from "node:path";

import { getPreferencesPath } from "./paths";
import { AGENT_IDS, type AgentId, type InstallMethod, type InstallScope, type UserPreferences } from "./types";

const PREFERENCES_VERSION = 1;
const VALID_AGENT_IDS = new Set<string>(AGENT_IDS);

function sanitizeAgentList(value: unknown): AgentId[] | undefined {
  if (!Array.isArray(value)) return undefined;
  const seen = new Set<AgentId>();
  const out: AgentId[] = [];
  for (const item of value) {
    if (typeof item === "string" && VALID_AGENT_IDS.has(item)) {
      const id = item as AgentId;
      if (!seen.has(id)) {
        seen.add(id);
        out.push(id);
      }
    }
  }
  return out.length > 0 ? out : undefined;
}

function sanitizeInstallScope(value: unknown): InstallScope | undefined {
  return value === "global" || value === "local" ? value : undefined;
}

function sanitizeInstallMethod(value: unknown): InstallMethod | undefined {
  return value === "copy" || value === "symlink" ? value : undefined;
}

function createEmptyPreferences(): UserPreferences {
  return { version: PREFERENCES_VERSION };
}

function normalizePreferences(raw: unknown): UserPreferences {
  if (!raw || typeof raw !== "object" || Array.isArray(raw)) {
    return createEmptyPreferences();
  }
  const data = raw as Record<string, unknown>;
  const prefs: UserPreferences = { version: PREFERENCES_VERSION };
  const skillAgents = sanitizeAgentList(data.skillAgents);
  if (skillAgents) prefs.skillAgents = skillAgents;
  const pluginAgents = sanitizeAgentList(data.pluginAgents);
  if (pluginAgents) prefs.pluginAgents = pluginAgents;
  const installScope = sanitizeInstallScope(data.installScope);
  if (installScope) prefs.installScope = installScope;
  const installMethod = sanitizeInstallMethod(data.installMethod);
  if (installMethod) prefs.installMethod = installMethod;
  if (typeof data.updatedAt === "string" && data.updatedAt) {
    prefs.updatedAt = data.updatedAt;
  }
  return prefs;
}

function writeNormalizedPreferences(marketplaceName: string, raw: Record<string, unknown>): UserPreferences {
  const prefsPath = getPreferencesPath(marketplaceName);
  const tempPath = `${prefsPath}.${process.pid}.tmp`;
  const normalized = normalizePreferences({
    ...raw,
    version: PREFERENCES_VERSION,
    updatedAt: new Date().toISOString(),
  });

  try {
    fs.mkdirSync(path.dirname(prefsPath), { recursive: true });
    fs.writeFileSync(tempPath, `${JSON.stringify(normalized, null, 2)}\n`, "utf8");
    fs.renameSync(tempPath, prefsPath);
    return normalized;
  } catch (err) {
    try {
      fs.rmSync(tempPath, { force: true });
    } catch {}
    throw err;
  }
}

export function readPreferences(marketplaceName: string): UserPreferences {
  const prefsPath = getPreferencesPath(marketplaceName);
  try {
    const raw = fs.readFileSync(prefsPath, "utf8");
    return normalizePreferences(JSON.parse(raw));
  } catch {
    return createEmptyPreferences();
  }
}

export type PreferencesPatch = Partial<Omit<UserPreferences, "version" | "updatedAt">>;

export function updatePreferences(marketplaceName: string, patch: PreferencesPatch): UserPreferences {
  const current = readPreferences(marketplaceName);
  return writeNormalizedPreferences(marketplaceName, { ...current, ...patch });
}

export function replacePreferences(marketplaceName: string, patch: PreferencesPatch): UserPreferences {
  return writeNormalizedPreferences(marketplaceName, { ...patch });
}

export function tryUpdatePreferences(marketplaceName: string, patch: PreferencesPatch): UserPreferences | null {
  try {
    return updatePreferences(marketplaceName, patch);
  } catch {
    // Never fail an interactive install because preferences could not be persisted.
    return null;
  }
}

export function resetPreferences(marketplaceName: string): void {
  const prefsPath = getPreferencesPath(marketplaceName);
  fs.rmSync(prefsPath, { force: true });
}
