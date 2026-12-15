import { spawnSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";

import { findProjectRoot, getHomeDir, getOpenCodeDir, getPiAgentDir } from "./paths";
import {
  AGENT_IDS,
  NATIVE_PLUGIN_HOSTS,
  type AgentDefinition,
  type AgentDetectContext,
  type AgentId,
  type NativePluginHostId,
} from "./types";

export function isCliAvailable(cmd: string): boolean {
  return spawnSync(cmd, ["--version"], { stdio: "ignore" }).status === 0;
}

function hasAnyDir(paths: string[]): boolean {
  return paths.some((p) => fs.existsSync(p));
}

export const AGENT_DEFINITIONS: Record<AgentId, AgentDefinition> = {
  claude: {
    id: "claude",
    aliases: ["claude-code", "claudecode"],
    displayName: "Claude Code",
    description: "Anthropic's agentic coding CLI (native marketplace + skills)",
    tier: "core",
    cliBinary: "claude",
    supportsNativePlugins: true,
    skillsDir: ".claude/skills",
    globalSkillsDir: ({ home }) => path.join(home, ".claude", "skills"),
    detectInstalled: ({ home, projectRoot }) =>
      isCliAvailable("claude") || hasAnyDir([path.join(home, ".claude"), path.join(projectRoot, ".claude")]),
  },
  codex: {
    id: "codex",
    aliases: ["openai-codex"],
    displayName: "OpenAI Codex",
    description: "OpenAI's coding agent CLI (native marketplace + skills)",
    tier: "core",
    cliBinary: "codex",
    supportsNativePlugins: true,
    skillsDir: ".codex/skills",
    globalSkillsDir: ({ home }) => path.join(process.env.CODEX_HOME || path.join(home, ".codex"), "skills"),
    detectInstalled: ({ home, projectRoot }) =>
      isCliAvailable("codex") ||
      hasAnyDir([process.env.CODEX_HOME || path.join(home, ".codex"), path.join(projectRoot, ".codex")]),
  },
  cursor: {
    id: "cursor",
    aliases: ["cursor-ide"],
    displayName: "Cursor",
    description: "AI-first code editor (.cursor-plugin + .cursor/skills)",
    tier: "core",
    supportsNativePlugins: false,
    skillsDir: ".cursor/skills",
    globalSkillsDir: ({ home }) => path.join(home, ".cursor", "skills"),
    detectInstalled: ({ home, projectRoot }) =>
      isCliAvailable("cursor") || hasAnyDir([path.join(home, ".cursor"), path.join(projectRoot, ".cursor")]),
  },
  opencode: {
    id: "opencode",
    aliases: ["open-code"],
    displayName: "OpenCode",
    description: "Open-source AI coding terminal (plugin symlinks + hooks adapter)",
    tier: "core",
    cliBinary: "opencode",
    supportsNativePlugins: true,
    skillsDir: ".opencode/skills",
    globalSkillsDir: ({ opencodeDir }) => path.join(opencodeDir, "skills"),
    detectInstalled: ({ home, projectRoot, opencodeDir }) =>
      isCliAvailable("opencode") ||
      hasAnyDir([opencodeDir, path.join(home, ".opencode"), path.join(projectRoot, ".opencode")]),
  },
  pi: {
    id: "pi",
    aliases: ["pi-agent"],
    displayName: "Pi",
    description: "Pi coding agent (managed clone entries in settings.json)",
    tier: "core",
    cliBinary: "pi",
    supportsNativePlugins: true,
    skillsDir: ".pi/skills",
    globalSkillsDir: ({ piAgentDir }) => path.join(piAgentDir, "skills"),
    detectInstalled: ({ piAgentDir, projectRoot }) =>
      isCliAvailable("pi") || hasAnyDir([piAgentDir, path.join(projectRoot, ".pi")]),
  },
  agy: {
    id: "agy",
    aliases: ["antigravity"],
    displayName: "Antigravity (agy)",
    description: "Google Antigravity CLI/IDE (managed entries in ~/.gemini/config/skills.json)",
    tier: "core",
    cliBinary: "agy",
    supportsNativePlugins: true,
    skillsDir: ".agent/skills",
    globalSkillsDir: ({ home }) => path.join(home, ".gemini", "config", "skills"),
    detectInstalled: ({ home, projectRoot }) =>
      isCliAvailable("agy") ||
      hasAnyDir([
        path.join(home, ".gemini", "antigravity-cli"),
        path.join(home, ".gemini", "antigravity"),
        path.join(projectRoot, ".agent"),
      ]),
  },
  "github-copilot": {
    id: "github-copilot",
    aliases: ["copilot", "gh-copilot"],
    displayName: "GitHub Copilot",
    description: "AI pair programmer by GitHub/Microsoft",
    tier: "popular",
    supportsNativePlugins: false,
    skillsDir: ".github/skills",
    globalSkillsDir: ({ home }) => path.join(home, ".copilot", "skills"),
    detectInstalled: ({ home, projectRoot }) =>
      hasAnyDir([path.join(home, ".copilot"), path.join(projectRoot, ".github", "skills")]),
  },
  gemini: {
    id: "gemini",
    aliases: ["gemini-cli"],
    displayName: "Gemini CLI",
    description: "Google's terminal coding assistant",
    tier: "popular",
    cliBinary: "gemini",
    supportsNativePlugins: false,
    skillsDir: ".gemini/skills",
    globalSkillsDir: ({ home }) => path.join(home, ".gemini", "skills"),
    detectInstalled: ({ home, projectRoot }) =>
      isCliAvailable("gemini") || hasAnyDir([path.join(home, ".gemini"), path.join(projectRoot, ".gemini")]),
  },
  windsurf: {
    id: "windsurf",
    aliases: ["codeium"],
    displayName: "Windsurf",
    description: "AI IDE with Cascade flow (Codeium)",
    tier: "popular",
    supportsNativePlugins: false,
    skillsDir: ".windsurf/skills",
    globalSkillsDir: ({ home }) => path.join(home, ".codeium", "windsurf", "skills"),
    detectInstalled: ({ home, projectRoot }) =>
      hasAnyDir([path.join(home, ".codeium", "windsurf"), path.join(projectRoot, ".windsurf")]),
  },
  cline: {
    id: "cline",
    aliases: [],
    displayName: "Cline",
    description: "Autonomous AI coding agent for VS Code",
    tier: "popular",
    supportsNativePlugins: false,
    skillsDir: ".cline/skills",
    globalSkillsDir: ({ home }) => path.join(home, ".cline", "skills"),
    detectInstalled: ({ home, projectRoot }) =>
      hasAnyDir([path.join(home, ".cline"), path.join(projectRoot, ".cline")]),
  },
  roo: {
    id: "roo",
    aliases: ["roo-code", "roocode"],
    displayName: "Roo Code",
    description: "AI coding assistant for VS Code",
    tier: "popular",
    supportsNativePlugins: false,
    skillsDir: ".roo/skills",
    globalSkillsDir: ({ home }) => path.join(home, ".roo", "skills"),
    detectInstalled: ({ home, projectRoot }) =>
      hasAnyDir([path.join(home, ".roo"), path.join(projectRoot, ".roo")]),
  },
  hermes: {
    id: "hermes",
    aliases: ["hermes-agent"],
    displayName: "Hermes Agent",
    description: "Hermes autonomous coding agent",
    tier: "popular",
    cliBinary: "hermes",
    supportsNativePlugins: false,
    skillsDir: ".hermes/skills",
    globalSkillsDir: ({ home }) => path.join(home, ".hermes", "skills"),
    detectInstalled: ({ home, projectRoot }) =>
      isCliAvailable("hermes") || hasAnyDir([path.join(home, ".hermes"), path.join(projectRoot, ".hermes")]),
  },
  agents: {
    id: "agents",
    aliases: ["shared", "dot-agents"],
    displayName: "Shared (.agents/skills)",
    description: "Cross-harness standard directory read by multiple agents",
    tier: "popular",
    supportsNativePlugins: false,
    skillsDir: ".agents/skills",
    globalSkillsDir: ({ home }) => path.join(home, ".agents", "skills"),
    detectInstalled: ({ home, projectRoot }) =>
      hasAnyDir([path.join(home, ".agents", "skills"), path.join(projectRoot, ".agents", "skills")]),
  },
  aider: {
    id: "aider",
    aliases: [],
    displayName: "Aider",
    description: "AI pair programming in terminal",
    tier: "other",
    cliBinary: "aider",
    supportsNativePlugins: false,
    skillsDir: ".aider/skills",
    globalSkillsDir: ({ home }) => path.join(home, ".aider", "skills"),
    detectInstalled: ({ home, projectRoot }) =>
      isCliAvailable("aider") || hasAnyDir([path.join(home, ".aider"), path.join(projectRoot, ".aider")]),
  },
  kiro: {
    id: "kiro",
    aliases: [],
    displayName: "Kiro",
    description: "AWS AI IDE with workspace and global skill scopes",
    tier: "other",
    supportsNativePlugins: false,
    skillsDir: ".kiro/skills",
    globalSkillsDir: ({ home }) => path.join(home, ".kiro", "skills"),
    detectInstalled: ({ home, projectRoot }) =>
      hasAnyDir([path.join(home, ".kiro"), path.join(projectRoot, ".kiro")]),
  },
  kilocode: {
    id: "kilocode",
    aliases: ["kilo-code", "kilo"],
    displayName: "Kilo Code",
    description: "AI coding agent for VS Code",
    tier: "other",
    supportsNativePlugins: false,
    skillsDir: ".kilocode/skills",
    globalSkillsDir: ({ home }) => path.join(home, ".kilocode", "skills"),
    detectInstalled: ({ home, projectRoot }) =>
      hasAnyDir([path.join(home, ".kilocode"), path.join(projectRoot, ".kilocode")]),
  },
  trae: {
    id: "trae",
    aliases: [],
    displayName: "TRAE",
    description: "AI IDE with SOLO mode and custom agents",
    tier: "other",
    supportsNativePlugins: false,
    skillsDir: ".trae/skills",
    globalSkillsDir: ({ home }) => path.join(home, ".trae", "skills"),
    detectInstalled: ({ home, projectRoot }) =>
      hasAnyDir([path.join(home, ".trae"), path.join(projectRoot, ".trae")]),
  },
  "amazon-q": {
    id: "amazon-q",
    aliases: ["amazonq", "q"],
    displayName: "Amazon Q",
    description: "AWS AI coding assistant",
    tier: "other",
    supportsNativePlugins: false,
    skillsDir: ".amazonq/skills",
    globalSkillsDir: ({ home }) => path.join(home, ".amazonq", "skills"),
    detectInstalled: ({ home, projectRoot }) =>
      hasAnyDir([path.join(home, ".amazonq"), path.join(projectRoot, ".amazonq")]),
  },
  augment: {
    id: "augment",
    aliases: [],
    displayName: "Augment",
    description: "AI code assistant with context engine",
    tier: "other",
    supportsNativePlugins: false,
    skillsDir: ".augment/skills",
    globalSkillsDir: ({ home }) => path.join(home, ".augment", "skills"),
    detectInstalled: ({ home, projectRoot }) =>
      hasAnyDir([path.join(home, ".augment"), path.join(projectRoot, ".augment")]),
  },
};

const ALIAS_MAP = new Map<string, AgentId>();
for (const id of AGENT_IDS) {
  ALIAS_MAP.set(id, id);
  for (const alias of AGENT_DEFINITIONS[id].aliases) {
    ALIAS_MAP.set(alias, id);
  }
}

export function getDetectContext(projectRoot = findProjectRoot()): AgentDetectContext {
  return {
    home: getHomeDir(),
    projectRoot,
    opencodeDir: getOpenCodeDir(),
    piAgentDir: getPiAgentDir(),
  };
}

export function resolveAgentId(input: string): AgentId {
  const normalized = input.trim().toLowerCase();
  const match = ALIAS_MAP.get(normalized);
  if (!match) {
    throw new Error(`unknown host/agent ${input}; known: ${AGENT_IDS.join(", ")}`);
  }
  return match;
}

export function parseAgentList(inputs: string[]): AgentId[] {
  const flat = inputs.flatMap((v) => v.split(",")).map((v) => v.trim()).filter(Boolean);
  const seen = new Set<AgentId>();
  const out: AgentId[] = [];
  for (const raw of flat) {
    const id = resolveAgentId(raw);
    if (!seen.has(id)) {
      seen.add(id);
      out.push(id);
    }
  }
  return out;
}

export function isNativePluginHost(id: AgentId): id is NativePluginHostId {
  return (NATIVE_PLUGIN_HOSTS as readonly string[]).includes(id);
}

export function detectNativePluginHosts(): NativePluginHostId[] {
  return NATIVE_PLUGIN_HOSTS.filter((id) => {
    const bin = AGENT_DEFINITIONS[id].cliBinary || id;
    return isCliAvailable(bin);
  });
}

export function detectInstalledAgents(projectRoot = findProjectRoot()): AgentId[] {
  const ctx = getDetectContext(projectRoot);
  return AGENT_IDS.filter((id) => AGENT_DEFINITIONS[id].detectInstalled(ctx));
}

export function getTargetSkillsDir(agentId: AgentId, global: boolean, projectRoot = findProjectRoot()): string {
  const def = AGENT_DEFINITIONS[agentId];
  const ctx = getDetectContext(projectRoot);
  return global ? def.globalSkillsDir(ctx) : path.join(projectRoot, def.skillsDir);
}
