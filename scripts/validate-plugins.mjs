#!/usr/bin/env node
// Validate .cursor-plugin/ and .claude-plugin/ manifests against Cursor's official schemas,
// verify cross-marketplace parity, and validate every SKILL.md frontmatter in the repository.

import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import Ajv from "ajv";
import addFormats from "ajv-formats";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const SKILL_NAME_RE = /^[a-z0-9]+(?:-[a-z0-9]+)*$/;

function readJson(p) {
  return JSON.parse(fs.readFileSync(p, "utf8"));
}

const marketplaceSchema = readJson(path.join(ROOT, "schemas", "marketplace.schema.json"));
const pluginSchema = readJson(path.join(ROOT, "schemas", "plugin.schema.json"));

const ajv = new Ajv({ allErrors: true });
addFormats(ajv);
const validateMarketplace = ajv.compile(marketplaceSchema);
const validatePlugin = ajv.compile(pluginSchema);

let errors = 0;
function fail(msg) {
  console.error(`ERROR: ${msg}`);
  errors++;
}

function findSkillDirs(dir, depth = 6) {
  const out = [];
  const walk = (d, left) => {
    let entries;
    try {
      entries = fs.readdirSync(d, { withFileTypes: true });
    } catch {
      return;
    }
    if (entries.some((e) => e.name === "SKILL.md")) {
      out.push(d);
      return;
    }
    if (left === 0) return;
    for (const e of entries) {
      if (!e.name.startsWith(".") && e.name !== "node_modules" && e.name !== "__pycache__" && e.isDirectory()) {
        walk(path.join(d, e.name), left - 1);
      }
    }
  };
  walk(dir, depth);
  return out;
}

function parseFrontmatter(raw) {
  const m = raw.match(/^---\r?\n([\s\S]*?)\r?\n---/);
  if (!m) return null;
  const fm = m[1];
  const nameMatch = fm.match(/^name:\s*(.+)$/m);
  const descMatch = fm.match(/^description:\s*(.*)$/m);
  const clean = (v) => (v ? v.trim().replace(/^(["'])(.*)\1$/, "$2") : "");
  return {
    name: nameMatch ? clean(nameMatch[1]) : "",
    hasDescription: Boolean(descMatch),
  };
}

// 1. Validate .cursor-plugin/marketplace.json
const cursorMarketplacePath = path.join(ROOT, ".cursor-plugin", "marketplace.json");
if (!fs.existsSync(cursorMarketplacePath)) {
  fail("Missing .cursor-plugin/marketplace.json");
} else {
  const cursorMarketplace = readJson(cursorMarketplacePath);
  if (!validateMarketplace(cursorMarketplace)) {
    fail(".cursor-plugin/marketplace.json failed schema validation:");
    for (const err of validateMarketplace.errors) {
      console.error(`  ${err.instancePath || "/"}: ${err.message}`);
    }
  }

  // 2. Validate .claude-plugin/marketplace.json and cross-check parity
  const claudeMarketplacePath = path.join(ROOT, ".claude-plugin", "marketplace.json");
  const claudeMarketplace = readJson(claudeMarketplacePath);

  const cursorByName = new Map(cursorMarketplace.plugins.map((p) => [p.name, p]));
  const claudeByName = new Map(claudeMarketplace.plugins.map((p) => [p.name, p]));

  for (const name of claudeByName.keys()) {
    if (!cursorByName.has(name)) fail(`Plugin "${name}" exists in .claude-plugin/marketplace.json but is missing from .cursor-plugin/marketplace.json`);
  }
  for (const name of cursorByName.keys()) {
    if (!claudeByName.has(name)) fail(`Plugin "${name}" exists in .cursor-plugin/marketplace.json but is missing from .claude-plugin/marketplace.json`);
  }

  let totalSkills = 0;
  const seenSkills = new Map();
  for (const entry of cursorMarketplace.plugins) {
    const pluginDir = path.resolve(ROOT, entry.source);
    if (!fs.existsSync(pluginDir)) {
      fail(`Plugin "${entry.name}": source directory "${entry.source}" does not exist`);
      continue;
    }

    const cursorPluginPath = path.join(pluginDir, ".cursor-plugin", "plugin.json");
    const claudePluginPath = path.join(pluginDir, ".claude-plugin", "plugin.json");

    if (!fs.existsSync(cursorPluginPath)) {
      fail(`Plugin "${entry.name}": missing .cursor-plugin/plugin.json`);
      continue;
    }
    if (!fs.existsSync(claudePluginPath)) {
      fail(`Plugin "${entry.name}": missing .claude-plugin/plugin.json`);
      continue;
    }

    const cursorPlugin = readJson(cursorPluginPath);
    const claudePlugin = readJson(claudePluginPath);

    if (!validatePlugin(cursorPlugin)) {
      fail(`Plugin "${entry.name}": .cursor-plugin/plugin.json failed schema validation:`);
      for (const err of validatePlugin.errors) {
        console.error(`  ${err.instancePath || "/"}: ${err.message}`);
      }
    }

    if (cursorPlugin.name !== entry.name) {
      fail(`Plugin "${entry.name}": .cursor-plugin/plugin.json name "${cursorPlugin.name}" does not match marketplace entry`);
    }
    if (claudePlugin.name !== entry.name) {
      fail(`Plugin "${entry.name}": .claude-plugin/plugin.json name "${claudePlugin.name}" does not match marketplace entry`);
    }
    if (cursorPlugin.version !== claudePlugin.version) {
      fail(
        `Plugin "${entry.name}": version drift between .claude-plugin/plugin.json (${claudePlugin.version}) and .cursor-plugin/plugin.json (${cursorPlugin.version}) — run node scripts/sync-cursor-manifests.mjs`,
      );
    }

    const declaredSkills = Array.isArray(cursorPlugin.skills)
      ? cursorPlugin.skills
      : cursorPlugin.skills
        ? [cursorPlugin.skills]
        : [];
    for (const relSkillPath of declaredSkills) {
      const resolved = path.resolve(pluginDir, relSkillPath);
      if (!fs.existsSync(resolved)) {
        fail(`Plugin "${entry.name}": declared skills path "${relSkillPath}" does not exist`);
      }
    }

    const skillDirs = findSkillDirs(path.join(pluginDir, "skills"));
    totalSkills += skillDirs.length;
    for (const skillDir of skillDirs) {
      const folder = path.basename(skillDir);
      const raw = fs.readFileSync(path.join(skillDir, "SKILL.md"), "utf8");
      const fm = parseFrontmatter(raw);
      if (!fm) {
        fail(`Skill "${folder}" (${path.relative(ROOT, skillDir)}): missing YAML frontmatter`);
        continue;
      }
      if (!fm.name) {
        fail(`Skill "${folder}" (${path.relative(ROOT, skillDir)}): missing frontmatter name`);
      } else if (!SKILL_NAME_RE.test(fm.name)) {
        fail(`Skill "${folder}": frontmatter name "${fm.name}" is not lowercase kebab-case`);
      } else if (fm.name !== folder) {
        fail(`Skill "${folder}" (${path.relative(ROOT, skillDir)}): frontmatter name "${fm.name}" does not match folder name`);
      }
      if (seenSkills.has(folder)) {
        fail(`Duplicate skill "${folder}" in "${path.relative(ROOT, skillDir)}" and "${seenSkills.get(folder)}"`);
      } else {
        seenSkills.set(folder, path.relative(ROOT, skillDir));
      }
      if (!fm.hasDescription) {
        fail(`Skill "${folder}" (${path.relative(ROOT, skillDir)}): missing frontmatter description`);
      }
    }
  }

  if (errors === 0) {
    console.log(
      `Validated ${cursorMarketplace.plugins.length} plugins (.claude-plugin + .cursor-plugin) and ${totalSkills} skills with 0 errors.`,
    );
  }
}

if (errors > 0) {
  console.error(`\nValidation failed with ${errors} error(s).`);
  process.exit(1);
}
