// Run: node --test bin/
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { existsSync, lstatSync, mkdirSync, mkdtempSync, readFileSync, realpathSync, symlinkSync, writeFileSync } from "node:fs";
import os from "node:os";
import path from "node:path";
import { test } from "node:test";

const ROOT = path.resolve(import.meta.dirname, "..");
const makeFixture = () => {
  const tmp = mkdtempSync(path.join(os.tmpdir(), "hp-"));
  const bin = path.join(tmp, "bin");
  const calls = path.join(tmp, "calls.log");
  const managedClone = path.join(tmp, "home", ".local", "share", "henrique-plugins");
  mkdirSync(bin);
  mkdirSync(path.join(tmp, "home"));
  mkdirSync(path.dirname(managedClone), { recursive: true });
  symlinkSync(ROOT, managedClone);
  const stub = (name, answers) =>
    writeFileSync(
      path.join(bin, name),
      `#!/bin/sh\necho "${name} $*" >> "${calls}"\ncase "$*" in\n${answers}\nesac\nexit 0\n`,
      { mode: 0o755 },
    );
  stub("claude", `*"list --json"*) echo '[]' ;;`);
  stub("codex", `*"plugin list --json"*) echo '{"installed":[]}' ;; *"marketplace list --json"*) echo '{"marketplaces":[]}' ;;`);
  stub("opencode", "*) ;;");
  stub("pi", "*) ;;");

  const env = {
    ...process.env,
    HOME: path.join(tmp, "home"),
    XDG_CONFIG_HOME: path.join(tmp, "config"),
    PATH: `${bin}:${process.env.PATH}`,
  };
  delete env.OPENCODE_CONFIG_DIR;
  delete env.PI_CODING_AGENT_DIR;
  const hp = (...args) => spawnSync(process.execPath, [path.join(ROOT, "bin", "hp.js"), ...args], { env, encoding: "utf8" });
  return {
    hp,
    tmp,
    calls,
    skills: path.join(tmp, "config", "opencode", "skills", "henrique-plugins"),
    piSettings: path.join(tmp, "home", ".pi", "agent", "settings.json"),
  };
};

test("install links opencode, configures Pi, and drives the Claude and Codex CLIs", () => {
  const { hp, tmp, calls, skills, piSettings } = makeFixture();
  const r = hp("install", "engineer", "utils");
  assert.equal(r.status, 0, r.stderr);
  assert.equal(realpathSync(path.join(skills, "engineer")), path.join(ROOT, "plugins", "engineer"));
  assert.equal(
    realpathSync(path.join(tmp, "config", "opencode", "plugins", "henrique-plugins.js")),
    path.join(ROOT, "opencode", "henrique-plugins.js"),
  );
  assert.deepEqual(JSON.parse(readFileSync(piSettings, "utf8")).skills, [
    path.join(tmp, "home", ".local", "share", "henrique-plugins", "plugins", "knowledgebase"),
    path.join(tmp, "home", ".local", "share", "henrique-plugins", "plugins", "utils"),
    path.join(tmp, "home", ".local", "share", "henrique-plugins", "plugins", "engineer"),
  ]);
  assert.equal(existsSync(path.join(tmp, "home", ".local", "share", "henrique-plugins", "plugins", "engineer")), true);
  const made = readFileSync(calls, "utf8");
  assert.match(made, /^claude plugin marketplace add git@github.com:henriquemod\/henrique-marketplace.git$/m);
  assert.match(made, /^claude plugin install engineer@henrique-plugins$/m);
  assert.match(made, /^claude plugin install utils@henrique-plugins$/m);
  assert.match(made, /^codex plugin marketplace add git@github.com:henriquemod\/henrique-marketplace.git$/m);
  assert.match(made, /^codex plugin add engineer@henrique-plugins$/m);
  assert.match(r.stdout, /trust the henrique-plugins entries/);
  assert.match(r.stdout, /^pi: engineer 0\.7\.2$/m);
});

test("install includes transitive plugin dependencies", () => {
  const { hp, skills, piSettings } = makeFixture();

  const r = hp("install", "engineer", "--host", "opencode,pi");

  assert.equal(r.status, 0, r.stderr);
  assert.deepEqual(
    ["knowledgebase", "utils", "engineer"].map((name) => realpathSync(path.join(skills, name))),
    ["knowledgebase", "utils", "engineer"].map((name) => path.join(ROOT, "plugins", name)),
  );
  assert.deepEqual(
    JSON.parse(readFileSync(piSettings, "utf8")).skills.map((skill) => path.basename(skill)),
    ["knowledgebase", "utils", "engineer"],
  );
});

test("sync installs dependencies missing from a configured host", () => {
  const { hp, piSettings, tmp } = makeFixture();
  mkdirSync(path.dirname(piSettings), { recursive: true });
  writeFileSync(piSettings, JSON.stringify({
    skills: [path.join(tmp, "home", ".local", "share", "henrique-plugins", "plugins", "engineer")],
  }));

  const r = hp("sync", "--host", "pi");

  assert.equal(r.status, 0, r.stderr);
  assert.deepEqual(
    JSON.parse(readFileSync(piSettings, "utf8")).skills.map((skill) => path.basename(skill)).sort(),
    ["engineer", "knowledgebase", "utils"],
  );
});

test("sync and status skip a plugin the marketplace has dropped instead of crashing", () => {
  const { hp, tmp } = makeFixture();
  writeFileSync(
    path.join(tmp, "bin", "claude"),
    `#!/bin/sh\ncase "$*" in\n*"plugin list --json"*) echo '[{"id":"productivity@henrique-plugins","version":"0.2.0"},{"id":"utils@henrique-plugins","version":"0.8.1"}]' ;;\n*"marketplace list --json"*) echo '[{"name":"henrique-plugins"}]' ;;\nesac\nexit 0\n`,
    { mode: 0o755 },
  );

  const sync = hp("sync", "--host", "claude");
  const status = hp("status", "--host", "claude");

  assert.equal(sync.status, 0, sync.stderr);
  assert.match(sync.stdout, /claude: productivity is no longer in the marketplace/);
  assert.match(sync.stdout, /claude: utils /);
  assert.equal(status.status, 0, status.stderr);
  assert.match(status.stdout, /claude: productivity is no longer in the marketplace/);
  assert.doesNotMatch(status.stdout, /productivity 0\.2\.0/);
});

test("remove drops one opencode link and keeps the rest", () => {
  const { hp, skills } = makeFixture();
  mkdirSync(skills, { recursive: true });
  symlinkSync(path.join(ROOT, "plugins", "engineer"), path.join(skills, "engineer"));
  symlinkSync(path.join(ROOT, "plugins", "utils"), path.join(skills, "utils"));
  const r = hp("remove", "engineer", "--host", "opencode");
  assert.equal(r.status, 0, r.stderr);
  assert.equal(existsSync(path.join(skills, "engineer")), false);
  assert.equal(lstatSync(path.join(skills, "utils")).isSymbolicLink(), true);
  assert.match(hp("status", "--host", "opencode").stdout, /^opencode: utils \d+\.\d+\.\d+ → /m);
});

test("install replaces legacy Pi globs with each real plugin directory once", () => {
  const { hp, piSettings, tmp } = makeFixture();
  mkdirSync(path.dirname(piSettings), { recursive: true });
  writeFileSync(
    piSettings,
    JSON.stringify({
      theme: "dark",
      skills: [
        path.join(tmp, "home", ".local", "share", "henrique-plugins", "plugins", "engineer", "**", "skills"),
        "/some/other/skills",
      ],
    }),
  );

  const r = hp("install", "engineer", "--host", "pi");
  assert.equal(r.status, 0, r.stderr);
  const again = hp("install", "engineer", "--host", "pi");
  assert.equal(again.status, 0, again.stderr);
  assert.deepEqual(JSON.parse(readFileSync(piSettings, "utf8")), {
    theme: "dark",
    skills: [
      "/some/other/skills",
      path.join(tmp, "home", ".local", "share", "henrique-plugins", "plugins", "knowledgebase"),
      path.join(tmp, "home", ".local", "share", "henrique-plugins", "plugins", "utils"),
      path.join(tmp, "home", ".local", "share", "henrique-plugins", "plugins", "engineer"),
    ],
  });
});

test("install maps nested marketplace plugins to their managed Pi directories", () => {
  const { hp, piSettings, tmp } = makeFixture();
  const legacy = path.join(tmp, "home", ".local", "share", "henrique-plugins", "plugins", "px-torre-core");
  const current = path.join(tmp, "home", ".local", "share", "henrique-plugins", "plugins", "px", "px-torre-core");
  mkdirSync(path.dirname(piSettings), { recursive: true });
  writeFileSync(piSettings, JSON.stringify({ skills: [legacy] }));

  const r = hp("install", "px-torre-core", "--host", "pi");
  assert.equal(r.status, 0, r.stderr);
  assert.deepEqual(JSON.parse(readFileSync(piSettings, "utf8")).skills, [
    path.join(tmp, "home", ".local", "share", "henrique-plugins", "plugins", "knowledgebase"),
    path.join(tmp, "home", ".local", "share", "henrique-plugins", "plugins", "utils"),
    path.join(tmp, "home", ".local", "share", "henrique-plugins", "plugins", "engineer"),
    current,
  ]);
  assert.equal(existsSync(current), true);
});

test("remove deletes only the selected Pi skill entry", () => {
  const { hp, piSettings, tmp } = makeFixture();
  const engineer = path.join(tmp, "home", ".local", "share", "henrique-plugins", "plugins", "engineer");
  const utils = path.join(tmp, "home", ".local", "share", "henrique-plugins", "plugins", "utils");
  mkdirSync(path.dirname(piSettings), { recursive: true });
  writeFileSync(piSettings, JSON.stringify({ theme: "dark", skills: [engineer, utils, "/some/other/skills"] }));

  const r = hp("remove", "engineer", "--host", "pi");
  assert.equal(r.status, 0, r.stderr);
  assert.deepEqual(JSON.parse(readFileSync(piSettings, "utf8")), {
    theme: "dark",
    skills: [utils, "/some/other/skills"],
  });
});

test("status reports Pi plugins from its settings", () => {
  const { hp, piSettings, tmp } = makeFixture();
  mkdirSync(path.dirname(piSettings), { recursive: true });
  writeFileSync(
    piSettings,
    JSON.stringify({
      skills: [path.join(tmp, "home", ".local", "share", "henrique-plugins", "plugins", "engineer")],
    }),
  );

  const r = hp("status", "--host", "pi");
  assert.equal(r.status, 0, r.stderr);
  assert.match(r.stdout, /^pi: engineer 0\.7\.2$/m);
});

test("status reports when Pi has no marketplace plugins", () => {
  const { hp } = makeFixture();
  const r = hp("status", "--host", "pi");
  assert.equal(r.status, 0, r.stderr);
  assert.equal(r.stdout, "pi: nothing installed\n");
});

test("unknown plugin or host fails before touching anything", () => {
  const { hp } = makeFixture();
  assert.equal(hp("install", "nope").status, 1);
  assert.equal(hp("install", "--host", "cursor").status, 1);
});
