export const NATIVE_PLUGIN_HOSTS = ["claude", "codex", "opencode", "pi", "agy"] as const;
export type NativePluginHostId = (typeof NATIVE_PLUGIN_HOSTS)[number];

export const AGENT_IDS = [
  "claude",
  "codex",
  "cursor",
  "opencode",
  "pi",
  "agy",
  "github-copilot",
  "gemini",
  "windsurf",
  "cline",
  "roo",
  "aider",
  "kiro",
  "kilocode",
  "trae",
  "amazon-q",
  "augment",
  "hermes",
  "agents",
] as const;

export type AgentId = (typeof AGENT_IDS)[number];

export type AgentTier = "core" | "popular" | "other";

export interface AgentDetectContext {
  home: string;
  projectRoot: string;
  opencodeDir: string;
  piAgentDir: string;
}

export interface AgentDefinition {
  id: AgentId;
  aliases: string[];
  displayName: string;
  description: string;
  tier: AgentTier;
  cliBinary?: string;
  supportsNativePlugins: boolean;
  skillsDir: string;
  globalSkillsDir: (ctx: AgentDetectContext) => string;
  detectInstalled: (ctx: AgentDetectContext) => boolean;
}

export interface SkillInfo {
  name: string;
  plugin: string;
  category: string;
  description: string;
  version: string;
  path: string;
  relativePath: string;
  disableModelInvocation: boolean;
  contentHash: string;
  preview: string;
  files: string[];
}

export interface PluginInfo {
  name: string;
  version: string;
  description: string;
  root: string;
  relativePath: string;
  dependencies: string[];
  hasHooks: boolean;
  hasAgents: boolean;
  hasOutputStyles: boolean;
  skills: SkillInfo[];
}

export interface MarketplaceCatalog {
  name: string;
  description: string;
  ownerName: string;
  root: string;
  plugins: Record<string, PluginInfo>;
  pluginList: PluginInfo[];
  skills: Record<string, SkillInfo>;
  skillList: SkillInfo[];
}

export type InstallMethod = "copy" | "symlink";
export type InstallScope = "global" | "local";

export interface UserPreferences {
  version: number;
  skillAgents?: AgentId[];
  pluginAgents?: AgentId[];
  installScope?: InstallScope;
  installMethod?: InstallMethod;
  updatedAt?: string;
}

export interface SkillLockEntry {
  name: string;
  plugin: string;
  version: string;
  contentHash: string;
  agents: AgentId[];
  method: InstallMethod;
  global: boolean;
  installedAt: string;
  updatedAt: string;
}

export interface SkillLockFile {
  version: number;
  skills: Record<string, SkillLockEntry>;
}

export interface SkillOperationResult {
  skill: string;
  agent: AgentId;
  agentDisplayName: string;
  path: string;
  method: InstallMethod;
  global: boolean;
  success: boolean;
  skipped?: boolean;
  symlinkFailed?: boolean;
  error?: string;
}

export interface InstalledPluginEntry {
  name: string;
  version: string;
  target?: string;
}

export interface PluginStatusReport {
  host: NativePluginHostId;
  installed: Array<{
    name: string;
    installedVersion: string;
    repoVersion: string;
    outdated: boolean;
    target?: string;
  }>;
  dropped: string[];
}

export interface AuditEntry {
  timestamp: string;
  action: "install" | "update" | "remove" | "sync";
  kind: "skill" | "plugin";
  target: string;
  agents: string[];
  scope: "global" | "local";
  method?: InstallMethod;
  success: boolean;
  detail?: string;
}
