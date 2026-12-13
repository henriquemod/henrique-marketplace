#!/usr/bin/env node
// Generate .cursor-plugin/marketplace.json and each plugin's .cursor-plugin/plugin.json
// from the canonical .claude-plugin/ manifests so both marketplaces stay strictly in sync.

import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const REPO_URL = "https://github.com/henriquemod/henrique-marketplace";

function readJson(p) {
  return JSON.parse(fs.readFileSync(p, "utf8"));
}

function writeJson(p, obj) {
  fs.mkdirSync(path.dirname(p), { recursive: true });
  fs.writeFileSync(p, `${JSON.stringify(obj, null, 2)}\n`, "utf8");
}

const claudeMarketplace = readJson(path.join(ROOT, ".claude-plugin", "marketplace.json"));

const cursorMarketplace = {
  name: claudeMarketplace.name,
  owner: {
    name: claudeMarketplace.owner?.name || "Henrique Souza",
  },
  metadata: {
    description: claudeMarketplace.description,
  },
  plugins: claudeMarketplace.plugins.map((entry) => ({
    name: entry.name,
    source: entry.source.replace(/^\.\//, ""),
    description: entry.description,
  })),
};

writeJson(path.join(ROOT, ".cursor-plugin", "marketplace.json"), cursorMarketplace);

for (const entry of claudeMarketplace.plugins) {
  const pluginDir = path.resolve(ROOT, entry.source);
  const claudePlugin = readJson(path.join(pluginDir, ".claude-plugin", "plugin.json"));

  const cursorPlugin = {
    name: claudePlugin.name,
    description: claudePlugin.description,
    version: claudePlugin.version,
    author: {
      name: claudePlugin.author?.name || "Henrique Souza",
    },
    repository: REPO_URL,
  };

  if (claudePlugin.license) {
    cursorPlugin.license = claudePlugin.license;
  }

  if (claudePlugin.skills) {
    cursorPlugin.skills = claudePlugin.skills;
  }

  if (fs.existsSync(path.join(pluginDir, "agents"))) {
    cursorPlugin.agents = "./agents";
  }

  writeJson(path.join(pluginDir, ".cursor-plugin", "plugin.json"), cursorPlugin);
}

console.log(`Synced .cursor-plugin/ manifests for ${claudeMarketplace.plugins.length} plugins.`);
