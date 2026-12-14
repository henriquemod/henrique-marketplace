import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";

import { ROOT } from "./paths";
import type { MarketplaceCatalog, PluginInfo, SkillInfo } from "./types";

const IGNORED_ENTRIES = new Set([".DS_Store", "__pycache__", "node_modules", ".pytest_cache", ".venv"]);

interface MarketplaceManifest {
  name: string;
  description?: string;
  owner?: { name?: string };
  plugins: Array<{
    name: string;
    source: string;
    description?: string;
  }>;
}

interface PluginManifest {
  name: string;
  version: string;
  description?: string;
  dependencies?: unknown;
  skills?: string | string[];
}

export interface ParsedFrontmatter {
  name?: string;
  description?: string;
  disableModelInvocation: boolean;
  body: string;
}

export function parseSkillMarkdown(raw: string): ParsedFrontmatter {
  const match = raw.match(/^---\r?\n([\s\S]*?)\r?\n---\r?\n?([\s\S]*)$/);
  if (!match) {
    return { disableModelInvocation: false, body: raw.trim() };
  }

  const frontmatter = match[1];
  const body = match[2].trim();
  const lines = frontmatter.split(/\r?\n/);
  const fields: Record<string, string> = {};

  let i = 0;
  while (i < lines.length) {
    const line = lines[i];
    const keyMatch = line.match(/^([a-zA-Z0-9_-]+):\s*(.*)$/);
    if (!keyMatch) {
      i++;
      continue;
    }

    const key = keyMatch[1];
    let val = keyMatch[2].trim();

    if (val === ">" || val === "|" || val === ">-" || val === "|-") {
      const blockLines: string[] = [];
      i++;
      while (i < lines.length && (/^\s+/.test(lines[i]) || lines[i].trim() === "")) {
        blockLines.push(lines[i].trim());
        i++;
      }
      fields[key] = blockLines.filter(Boolean).join(" ").trim();
      continue;
    }

    if (val === "") {
      const blockLines: string[] = [];
      i++;
      while (i < lines.length && /^\s+/.test(lines[i])) {
        blockLines.push(lines[i].trim());
        i++;
      }
      fields[key] = blockLines.join(" ").trim();
      continue;
    }

    // Continuation lines for plain unquoted scalars (like YAML folded strings)
    const parts = [val];
    i++;
    while (i < lines.length && /^\s+\S/.test(lines[i])) {
      parts.push(lines[i].trim());
      i++;
    }
    val = parts.join(" ").trim();
    if ((val.startsWith('"') && val.endsWith('"')) || (val.startsWith("'") && val.endsWith("'"))) {
      val = val.slice(1, -1);
    }
    fields[key] = val;
  }

  return {
    name: fields.name || undefined,
    description: fields.description || undefined,
    disableModelInvocation: fields["disable-model-invocation"] === "true",
    body,
  };
}

export function listSkillFiles(skillDir: string): string[] {
  const out: string[] = [];
  const walk = (dir: string) => {
    let entries: fs.Dirent[];
    try {
      entries = fs.readdirSync(dir, { withFileTypes: true });
    } catch {
      return;
    }
    entries.sort((a, b) => a.name.localeCompare(b.name));
    for (const entry of entries) {
      if (IGNORED_ENTRIES.has(entry.name) || entry.name.startsWith(".")) continue;
      const full = path.join(dir, entry.name);
      if (entry.isDirectory()) {
        walk(full);
      } else if (entry.isFile()) {
        out.push(path.relative(skillDir, full).split(path.sep).join("/"));
      }
    }
  };
  walk(skillDir);
  return out;
}

export function computeDirContentHash(skillDir: string): string {
  const files = listSkillFiles(skillDir);
  const hash = crypto.createHash("sha256");
  for (const rel of files) {
    hash.update(rel);
    hash.update("\0");
    hash.update(fs.readFileSync(path.join(skillDir, rel)));
    hash.update("\0");
  }
  return hash.digest("hex").slice(0, 16);
}

export function findSkillDirs(root: string, depth = 6): string[] {
  const out: string[] = [];
  const walk = (dir: string, left: number) => {
    let entries: fs.Dirent[];
    try {
      entries = fs.readdirSync(dir, { withFileTypes: true });
    } catch {
      return;
    }
    if (entries.some((e) => e.name === "SKILL.md")) {
      out.push(dir);
      return;
    }
    if (left === 0) return;
    entries.sort((a, b) => a.name.localeCompare(b.name));
    for (const entry of entries) {
      if (IGNORED_ENTRIES.has(entry.name) || entry.name.startsWith(".")) continue;
      if (entry.isDirectory() || entry.isSymbolicLink()) {
        walk(path.join(dir, entry.name), left - 1);
      }
    }
  };
  walk(root, depth);
  return out;
}

function deriveCategory(pluginName: string, pluginRoot: string, skillDir: string): string {
  const skillsRoot = path.join(pluginRoot, "skills");
  const rel = path.relative(skillsRoot, skillDir).split(path.sep);
  // e.g. plugins/tlc/skills/development/tlc-spec-lean -> "tlc / development"
  if (rel.length >= 2 && !rel[0].startsWith("..")) {
    return `${pluginName}/${rel[0]}`;
  }
  return pluginName;
}

function buildPreview(body: string): string {
  const lines = body
    .split(/\r?\n/)
    .map((l) => l.trimEnd())
    .filter((l, idx, arr) => !(l === "" && arr[idx - 1] === ""));
  return lines.slice(0, 14).join("\n");
}

let cachedCatalog: MarketplaceCatalog | null = null;
let cachedRoot: string | null = null;

export function loadCatalog(repoRoot = ROOT): MarketplaceCatalog {
  if (cachedCatalog && cachedRoot === repoRoot) return cachedCatalog;

  const marketplacePath = path.join(repoRoot, ".claude-plugin", "marketplace.json");
  const marketplace = JSON.parse(fs.readFileSync(marketplacePath, "utf8")) as MarketplaceManifest;

  const plugins: Record<string, PluginInfo> = {};
  const skills: Record<string, SkillInfo> = {};

  for (const entry of marketplace.plugins) {
    const pluginRoot = path.resolve(repoRoot, entry.source);
    const manifestPath = path.join(pluginRoot, ".claude-plugin", "plugin.json");
    const manifest = JSON.parse(fs.readFileSync(manifestPath, "utf8")) as PluginManifest;

    const rawDeps = manifest.dependencies ?? [];
    if (!Array.isArray(rawDeps)) {
      throw new Error(`${entry.name} dependencies must be an array`);
    }

    const pluginSkills: SkillInfo[] = [];
    const skillsDirRoot = path.join(pluginRoot, "skills");
    if (fs.existsSync(skillsDirRoot)) {
      for (const skillDir of findSkillDirs(skillsDirRoot)) {
        const skillMdPath = path.join(skillDir, "SKILL.md");
        const raw = fs.readFileSync(skillMdPath, "utf8");
        const parsed = parseSkillMarkdown(raw);
        const name = path.basename(skillDir);
        const files = listSkillFiles(skillDir);
        const info: SkillInfo = {
          name,
          plugin: entry.name,
          category: deriveCategory(entry.name, pluginRoot, skillDir),
          description: parsed.description || manifest.description || "",
          version: manifest.version,
          path: skillDir,
          relativePath: path.relative(repoRoot, skillDir).split(path.sep).join("/"),
          disableModelInvocation: parsed.disableModelInvocation,
          contentHash: computeDirContentHash(skillDir),
          preview: buildPreview(parsed.body),
          files,
        };
        pluginSkills.push(info);
        skills[name] = info;
      }
    }

    pluginSkills.sort((a, b) => a.name.localeCompare(b.name));

    const pluginInfo: PluginInfo = {
      name: entry.name,
      version: manifest.version,
      description: manifest.description || entry.description || "",
      root: pluginRoot,
      relativePath: path.relative(repoRoot, pluginRoot).split(path.sep).join("/"),
      dependencies: rawDeps.map(String),
      hasHooks: fs.existsSync(path.join(pluginRoot, "hooks", "hooks.json")),
      hasAgents: fs.existsSync(path.join(pluginRoot, "agents")),
      hasOutputStyles: fs.existsSync(path.join(pluginRoot, "output-styles")),
      skills: pluginSkills,
    };

    plugins[entry.name] = pluginInfo;
  }

  const pluginList = marketplace.plugins.map((p) => plugins[p.name]);
  const skillList = Object.values(skills).sort((a, b) => a.name.localeCompare(b.name));

  cachedCatalog = {
    name: marketplace.name,
    description: marketplace.description || "",
    ownerName: marketplace.owner?.name || "",
    root: repoRoot,
    plugins,
    pluginList,
    skills,
    skillList,
  };
  cachedRoot = repoRoot;
  return cachedCatalog;
}

export function clearCatalogCache(): void {
  cachedCatalog = null;
  cachedRoot = null;
}

export function withDependencies(catalog: MarketplaceCatalog, names: string[]): string[] {
  const ordered: string[] = [];
  const included = new Set<string>();
  const visiting = new Set<string>();

  const add = (name: string) => {
    if (included.has(name)) return;
    if (visiting.has(name)) throw new Error(`circular plugin dependency involving ${name}`);
    const plugin = catalog.plugins[name];
    if (!plugin) throw new Error(`unknown plugin ${name}; known: ${Object.keys(catalog.plugins).join(", ")}`);
    visiting.add(name);
    for (const dependency of plugin.dependencies) {
      if (!catalog.plugins[dependency]) {
        throw new Error(`${name} depends on unknown plugin ${dependency}`);
      }
      add(dependency);
    }
    visiting.delete(name);
    included.add(name);
    ordered.push(name);
  };

  for (const name of names) add(name);
  return ordered;
}
