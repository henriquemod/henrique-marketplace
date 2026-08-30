// Self-check for hp: stub claude/codex/opencode on PATH, install into a
// throwaway HOME, and assert the links and the CLI calls that came out.
// Run: node --test bin/
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { existsSync, lstatSync, mkdirSync, mkdtempSync, readFileSync, realpathSync, writeFileSync } from "node:fs";
import os from "node:os";
import path from "node:path";
import { test } from "node:test";

const ROOT = path.resolve(import.meta.dirname, "..");
const tmp = mkdtempSync(path.join(os.tmpdir(), "hp-"));
const bin = path.join(tmp, "bin");
const calls = path.join(tmp, "calls.log");
mkdirSync(bin);
mkdirSync(path.join(tmp, "home"));
const stub = (name, answers) =>
  writeFileSync(
    path.join(bin, name),
    `#!/bin/sh\necho "${name} $*" >> "${calls}"\ncase "$*" in\n${answers}\nesac\nexit 0\n`,
    { mode: 0o755 },
  );
stub("claude", `*"list --json"*) echo '[]' ;;`);
stub("codex", `*"plugin list --json"*) echo '{"installed":[]}' ;; *"marketplace list --json"*) echo '{"marketplaces":[]}' ;;`);
stub("opencode", "*) ;;");

const env = { ...process.env, HOME: path.join(tmp, "home"), XDG_CONFIG_HOME: path.join(tmp, "config"), PATH: `${bin}:${process.env.PATH}` };
delete env.OPENCODE_CONFIG_DIR;
const hp = (...args) => spawnSync(process.execPath, [path.join(ROOT, "bin", "hp.js"), ...args], { env, encoding: "utf8" });
const skills = path.join(tmp, "config", "opencode", "skills", "henrique-plugins");

test("install links opencode and drives the claude and codex CLIs", () => {
  const r = hp("install", "engineer", "utils");
  assert.equal(r.status, 0, r.stderr);
  assert.equal(realpathSync(path.join(skills, "engineer")), path.join(ROOT, "plugins", "engineer"));
  assert.equal(realpathSync(path.join(tmp, "config", "opencode", "plugins", "henrique-plugins.js")), path.join(ROOT, "opencode", "henrique-plugins.js"));
  const made = readFileSync(calls, "utf8");
  for (const line of [
    "claude plugin marketplace add git@github.com:henriquemod/henrique-marketplace.git",
    "claude plugin install engineer@henrique-plugins",
    "claude plugin install utils@henrique-plugins",
    "codex plugin marketplace add git@github.com:henriquemod/henrique-marketplace.git",
    "codex plugin add engineer@henrique-plugins",
  ]) assert.match(made, new RegExp(`^${line}$`, "m"));
  assert.match(r.stdout, /trust the henrique-plugins entries/);
});

test("remove drops one opencode link and keeps the rest", () => {
  const r = hp("remove", "engineer", "--host", "opencode");
  assert.equal(r.status, 0, r.stderr);
  assert.equal(existsSync(path.join(skills, "engineer")), false);
  assert.ok(lstatSync(path.join(skills, "utils")).isSymbolicLink());
  assert.match(hp("status", "--host", "opencode").stdout, /^opencode: utils \d+\.\d+\.\d+ → /m);
});

test("unknown plugin or host fails before touching anything", () => {
  assert.equal(hp("install", "nope").status, 1);
  assert.equal(hp("install", "--host", "cursor").status, 1);
});
