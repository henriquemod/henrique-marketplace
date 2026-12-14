// Run: node --test scripts/setup-local-hosts.test.mjs
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { existsSync, mkdirSync, mkdtempSync, readFileSync, realpathSync, writeFileSync } from "node:fs";
import os from "node:os";
import path from "node:path";
import { test } from "node:test";

const ROOT = path.resolve(import.meta.dirname, "..");
const SCRIPT = path.join(ROOT, "scripts", "setup-local-hosts.mjs");

function makeFixture() {
  const tmp = mkdtempSync(path.join(os.tmpdir(), "setup-local-hosts-"));
  const home = path.join(tmp, "home");
  const config = path.join(tmp, "config");
  mkdirSync(home, { recursive: true });
  mkdirSync(config, { recursive: true });

  const env = { ...process.env, HOME: home, XDG_CONFIG_HOME: config };
  delete env.OPENCODE_CONFIG_DIR;
  delete env.PI_CODING_AGENT_DIR;

  const run = (...args) => spawnSync(process.execPath, [SCRIPT, ...args], { env, encoding: "utf8" });

  return {
    run,
    home,
    opencodeSkills: path.join(config, "opencode", "skills", "henrique-plugins"),
    opencodeAdapter: path.join(config, "opencode", "plugins", "henrique-plugins.js"),
    piSettings: path.join(home, ".pi", "agent", "settings.json"),
  };
}

test("links plugins with transitive dependencies into OpenCode and Pi, and removes cleanly", () => {
  const { run, opencodeSkills, opencodeAdapter, piSettings } = makeFixture();

  const install = run("engineer");
  assert.equal(install.status, 0, install.stderr);
  assert.equal(realpathSync(path.join(opencodeSkills, "utils")), path.join(ROOT, "plugins", "utils"));
  assert.equal(realpathSync(path.join(opencodeSkills, "engineer")), path.join(ROOT, "plugins", "engineer"));
  assert.equal(realpathSync(opencodeAdapter), path.join(ROOT, "opencode", "henrique-plugins.js"));
  assert.deepEqual(JSON.parse(readFileSync(piSettings, "utf8")).skills, [
    path.join(ROOT, "plugins", "utils"),
    path.join(ROOT, "plugins", "engineer"),
  ]);

  const removeOne = run("--remove", "engineer");
  assert.equal(removeOne.status, 0, removeOne.stderr);
  assert.equal(existsSync(path.join(opencodeSkills, "engineer")), false);
  assert.equal(existsSync(path.join(opencodeSkills, "utils")), true);
  assert.equal(existsSync(opencodeAdapter), true);
  assert.deepEqual(JSON.parse(readFileSync(piSettings, "utf8")).skills, [path.join(ROOT, "plugins", "utils")]);

  const removeLast = run("--remove", "utils");
  assert.equal(removeLast.status, 0, removeLast.stderr);
  assert.equal(existsSync(opencodeAdapter), false);
  assert.deepEqual(JSON.parse(readFileSync(piSettings, "utf8")).skills, []);
});

test("replaces legacy managed-clone Pi entries while preserving unrelated settings", () => {
  const { run, home, piSettings } = makeFixture();
  mkdirSync(path.dirname(piSettings), { recursive: true });
  writeFileSync(
    piSettings,
    JSON.stringify({
      theme: "dark",
      skills: [
        path.join(home, ".local", "share", "henrique-plugins", "plugins", "engineer"),
        "/custom/skills",
      ],
    }),
  );

  const r = run("--host", "pi", "engineer");
  assert.equal(r.status, 0, r.stderr);
  assert.deepEqual(JSON.parse(readFileSync(piSettings, "utf8")), {
    theme: "dark",
    skills: [
      "/custom/skills",
      path.join(ROOT, "plugins", "utils"),
      path.join(ROOT, "plugins", "engineer"),
    ],
  });
});

test("rejects unknown hosts and plugins without modifying anything", () => {
  const { run, opencodeSkills, piSettings } = makeFixture();
  assert.equal(run("--host", "claude").status, 1);
  assert.equal(run("nonexistent").status, 1);
  assert.equal(existsSync(opencodeSkills), false);
  assert.equal(existsSync(piSettings), false);
});
