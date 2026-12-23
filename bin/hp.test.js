// Run: npm run test:cli
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import {
  copyFileSync,
  existsSync,
  lstatSync,
  mkdirSync,
  mkdtempSync,
  readFileSync,
  realpathSync,
  rmSync,
  symlinkSync,
  writeFileSync,
} from "node:fs";
import os from "node:os";
import path from "node:path";
import { test } from "node:test";

const ROOT = path.resolve(import.meta.dirname, "..");
const ENGINEER = JSON.parse(readFileSync(path.join(ROOT, "plugins", "engineer", ".claude-plugin", "plugin.json"), "utf8")).version;

const makeFixture = () => {
  const tmp = mkdtempSync(path.join(os.tmpdir(), "hp-"));
  const bin = path.join(tmp, "bin");
  const project = path.join(tmp, "project");
  const calls = path.join(tmp, "calls.log");
  const managedClone = path.join(tmp, "home", ".local", "share", "henrique-plugins");
  mkdirSync(bin);
  mkdirSync(project);
  mkdirSync(path.join(project, ".git"));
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
  stub("codex", `*"plugin list"*--json*) echo '{"installed":[]}' ;; *"marketplace list --json"*) echo '{"marketplaces":[]}' ;;`);
  stub("opencode", "*) ;;");
  stub("pi", "*) ;;");
  stub("agy", `*"plugin list --json"*) echo '[]' ;;`);

  const env = {
    ...process.env,
    HOME: path.join(tmp, "home"),
    XDG_CONFIG_HOME: path.join(tmp, "config"),
    XDG_STATE_HOME: path.join(tmp, "state"),
    PATH: `${bin}:${process.env.PATH}`,
  };
  delete env.OPENCODE_CONFIG_DIR;
  delete env.PI_CODING_AGENT_DIR;
  delete env.CODEX_HOME;
  delete env.GEMINI_HOME;

  const hp = (...args) =>
    spawnSync(process.execPath, [path.join(ROOT, "bin", "hp.js"), ...args], {
      cwd: project,
      env,
      encoding: "utf8",
    });

  return {
    hp,
    env,
    tmp,
    project,
    home: path.join(tmp, "home"),
    calls,
    skills: path.join(tmp, "config", "opencode", "skills", "henrique-plugins"),
    piSettings: path.join(tmp, "home", ".pi", "agent", "settings.json"),
    agySkillsConfig: path.join(tmp, "home", ".gemini", "config", "skills.json"),
    agyLegacyPlugins: path.join(tmp, "home", ".gemini", "config", "plugins"),
  };
};

test("install links opencode, configures Pi and Agy, and drives the Claude and Codex CLIs over HTTPS", () => {
  const { hp, tmp, calls, skills, piSettings, agySkillsConfig } = makeFixture();
  const r = hp("install", "engineer", "utils");
  assert.equal(r.status, 0, r.stderr);
  assert.equal(realpathSync(path.join(skills, "engineer")), path.join(ROOT, "plugins", "engineer"));
  assert.equal(
    realpathSync(path.join(tmp, "config", "opencode", "plugins", "henrique-plugins.js")),
    path.join(ROOT, "opencode", "henrique-plugins.js"),
  );
  assert.deepEqual(JSON.parse(readFileSync(piSettings, "utf8")).skills, [
    path.join(tmp, "home", ".local", "share", "henrique-plugins", "plugins", "engineer"),
    path.join(tmp, "home", ".local", "share", "henrique-plugins", "plugins", "utils"),
  ]);
  assert.deepEqual(JSON.parse(readFileSync(agySkillsConfig, "utf8")).entries, [
    { path: path.join(tmp, "home", ".local", "share", "henrique-plugins", "plugins", "engineer", "skills") },
    { path: path.join(tmp, "home", ".local", "share", "henrique-plugins", "plugins", "utils", "skills") },
  ]);
  assert.equal(existsSync(path.join(tmp, "home", ".local", "share", "henrique-plugins", "plugins", "engineer")), true);
  const made = readFileSync(calls, "utf8");
  assert.match(made, /^claude plugin marketplace add https:\/\/github\.com\/henriquemod\/henrique-marketplace\.git$/m);
  assert.match(made, /^claude plugin install engineer@henrique-plugins$/m);
  assert.match(made, /^claude plugin install utils@henrique-plugins$/m);
  assert.match(made, /^codex plugin marketplace add https:\/\/github\.com\/henriquemod\/henrique-marketplace\.git$/m);
  assert.match(made, /^codex plugin list -m henrique-plugins --json$/m);
  assert.match(made, /^codex plugin add engineer@henrique-plugins$/m);
  assert.doesNotMatch(made, /^agy plugin install /m);
  assert.match(r.stdout, /trust the henrique-plugins entries/);
  assert.ok(r.stdout.split("\n").includes(`pi: engineer ${ENGINEER}`), r.stdout);
  assert.ok(r.stdout.split("\n").includes(`agy: engineer ${ENGINEER}`), r.stdout);
});

function makeDependencyRepo(tmp) {
  const fakeRepo = path.join(tmp, "dep-repo");
  const basePlugin = path.join(fakeRepo, "plugins", "base");
  const appPlugin = path.join(fakeRepo, "plugins", "app");
  const currentPlugin = path.join(fakeRepo, "plugins", "current");
  mkdirSync(path.join(fakeRepo, ".claude-plugin"), { recursive: true });
  mkdirSync(path.join(fakeRepo, "bin"), { recursive: true });
  mkdirSync(path.join(basePlugin, ".claude-plugin"), { recursive: true });
  mkdirSync(path.join(basePlugin, "skills", "base-skill"), { recursive: true });
  mkdirSync(path.join(appPlugin, ".claude-plugin"), { recursive: true });
  mkdirSync(path.join(appPlugin, "skills", "app-skill"), { recursive: true });
  mkdirSync(path.join(currentPlugin, ".claude-plugin"), { recursive: true });
  copyFileSync(path.join(ROOT, "bin", "hp.js"), path.join(fakeRepo, "bin", "hp.js"));
  writeFileSync(
    path.join(fakeRepo, ".claude-plugin", "marketplace.json"),
    JSON.stringify({
      name: "henrique-plugins",
      plugins: [
        { name: "base", source: "./plugins/base" },
        { name: "app", source: "./plugins/app" },
        { name: "current", source: "./plugins/current" },
      ],
    }),
  );
  writeFileSync(
    path.join(basePlugin, ".claude-plugin", "plugin.json"),
    JSON.stringify({ name: "base", version: "1.0.0", skills: ["./skills"] }),
  );
  writeFileSync(
    path.join(basePlugin, "skills", "base-skill", "SKILL.md"),
    "---\nname: base-skill\ndescription: Base skill\n---\n",
  );
  writeFileSync(
    path.join(appPlugin, ".claude-plugin", "plugin.json"),
    JSON.stringify({ name: "app", version: "1.2.0", skills: ["./skills"], dependencies: ["base"] }),
  );
  writeFileSync(
    path.join(appPlugin, "skills", "app-skill", "SKILL.md"),
    "---\nname: app-skill\ndescription: App skill\n---\n",
  );
  writeFileSync(
    path.join(currentPlugin, ".claude-plugin", "plugin.json"),
    JSON.stringify({ name: "current", version: "2.0.0" }),
  );
  const managedClone = path.join(tmp, "home", ".local", "share", "henrique-plugins");
  rmSync(managedClone, { force: true });
  symlinkSync(fakeRepo, managedClone);
  return realpathSync(fakeRepo);
}

test("install includes transitive plugin dependencies", () => {
  const { env, tmp, project, skills, piSettings } = makeFixture();
  const fakeRepo = makeDependencyRepo(tmp);

  const r = spawnSync(process.execPath, [path.join(fakeRepo, "bin", "hp.js"), "install", "app", "--host", "opencode,pi"], {
    cwd: project,
    env,
    encoding: "utf8",
  });

  assert.equal(r.status, 0, r.stderr);
  assert.deepEqual(
    ["base", "app"].map((name) => realpathSync(path.join(skills, name))),
    ["base", "app"].map((name) => realpathSync(path.join(fakeRepo, "plugins", name))),
  );
  assert.deepEqual(
    JSON.parse(readFileSync(piSettings, "utf8")).skills.map((skill) => path.basename(skill)),
    ["base", "app"],
  );
});

test("sync installs dependencies missing from a configured host", () => {
  const { env, project, piSettings, tmp } = makeFixture();
  const fakeRepo = makeDependencyRepo(tmp);
  mkdirSync(path.dirname(piSettings), { recursive: true });
  writeFileSync(
    piSettings,
    JSON.stringify({
      skills: [path.join(tmp, "home", ".local", "share", "henrique-plugins", "plugins", "app")],
    }),
  );

  const r = spawnSync(process.execPath, [path.join(fakeRepo, "bin", "hp.js"), "sync", "--host", "pi"], {
    cwd: project,
    env,
    encoding: "utf8",
  });

  assert.equal(r.status, 0, r.stderr);
  assert.deepEqual(
    JSON.parse(readFileSync(piSettings, "utf8")).skills.map((skill) => path.basename(skill)).sort(),
    ["app", "base"],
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
      path.join(tmp, "home", ".local", "share", "henrique-plugins", "plugins", "engineer"),
    ],
  });
});

test("install maps nested marketplace plugins to their managed Pi directories", () => {
  const { env, tmp, project, piSettings } = makeFixture();
  const fakeRepo = path.join(tmp, "nested-repo");
  const nestedPlugin = path.join(fakeRepo, "plugins", "group", "nested-plug");
  mkdirSync(path.join(fakeRepo, ".claude-plugin"), { recursive: true });
  mkdirSync(path.join(fakeRepo, "bin"), { recursive: true });
  mkdirSync(path.join(nestedPlugin, ".claude-plugin"), { recursive: true });
  copyFileSync(path.join(ROOT, "bin", "hp.js"), path.join(fakeRepo, "bin", "hp.js"));
  writeFileSync(
    path.join(fakeRepo, ".claude-plugin", "marketplace.json"),
    JSON.stringify({
      name: "henrique-plugins",
      plugins: [{ name: "nested-plug", source: "./plugins/group/nested-plug" }],
    }),
  );
  writeFileSync(
    path.join(nestedPlugin, ".claude-plugin", "plugin.json"),
    JSON.stringify({ name: "nested-plug", version: "1.0.0" }),
  );

  const managedClone = path.join(tmp, "home", ".local", "share", "henrique-plugins");
  rmSync(managedClone, { force: true });
  symlinkSync(fakeRepo, managedClone);

  const legacy = path.join(managedClone, "plugins", "nested-plug");
  const current = path.join(managedClone, "plugins", "group", "nested-plug");
  mkdirSync(path.dirname(piSettings), { recursive: true });
  writeFileSync(piSettings, JSON.stringify({ skills: [legacy] }));

  const r = spawnSync(process.execPath, [path.join(fakeRepo, "bin", "hp.js"), "install", "nested-plug", "--host", "pi"], {
    cwd: project,
    env,
    encoding: "utf8",
  });
  assert.equal(r.status, 0, r.stderr);
  assert.deepEqual(JSON.parse(readFileSync(piSettings, "utf8")).skills, [current]);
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
  assert.ok(r.stdout.split("\n").includes(`pi: engineer ${ENGINEER}`), r.stdout);
});

test("status reports when Pi has no marketplace plugins", () => {
  const { hp } = makeFixture();
  const r = hp("status", "--host", "pi");
  assert.equal(r.status, 0, r.stderr);
  assert.equal(r.stdout, "pi: nothing installed\n");
});

test("agy install writes absolute nested skill directories to skills.json, preserves existing config, and ignores GEMINI_HOME", () => {
  const { env, project, tmp, agySkillsConfig } = makeFixture();
  mkdirSync(path.dirname(agySkillsConfig), { recursive: true });
  writeFileSync(
    agySkillsConfig,
    JSON.stringify({
      inherits: [{ path: "/shared/skills.json" }],
      entries: [{ path: "/custom/skills", exclude: ["wip"] }],
    }),
  );

  const isolatedProfile = path.join(tmp, "t3-profile");
  const run = (...args) =>
    spawnSync(process.execPath, [path.join(ROOT, "bin", "hp.js"), ...args], {
      cwd: project,
      env: { ...env, GEMINI_HOME: isolatedProfile },
      encoding: "utf8",
    });

  const first = run("install", "tlc", "knowledgebase", "--host", "agy");
  assert.equal(first.status, 0, first.stderr);
  const second = run("install", "tlc", "knowledgebase", "--host", "agy");
  assert.equal(second.status, 0, second.stderr);

  assert.equal(existsSync(path.join(isolatedProfile, "config", "skills.json")), false);
  const clone = path.join(tmp, "home", ".local", "share", "henrique-plugins");
  const written = JSON.parse(readFileSync(agySkillsConfig, "utf8"));
  assert.deepEqual(written, {
    inherits: [{ path: "/shared/skills.json" }],
    entries: [
      { path: "/custom/skills", exclude: ["wip"] },
      { path: path.join(clone, "plugins", "tlc", "skills", "development") },
      { path: path.join(clone, "plugins", "knowledgebase", "skills") },
      { path: path.join(clone, "plugins", "knowledgebase", "skills", "mental-models") },
      { path: path.join(clone, "plugins", "knowledgebase", "skills", "people-process") },
      { path: path.join(clone, "plugins", "knowledgebase", "skills", "product-design") },
      { path: path.join(clone, "plugins", "knowledgebase", "skills", "software-design") },
      { path: path.join(clone, "plugins", "knowledgebase", "skills", "systems-architecture") },
      { path: path.join(clone, "plugins", "knowledgebase", "skills", "technical-writing") },
    ],
  });
  for (const entry of written.entries) {
    assert.equal(path.isAbsolute(entry.path), true, `expected absolute path, got ${entry.path}`);
    assert.equal(entry.path.startsWith("~"), false);
  }

  const status = run("status", "--host", "agy");
  assert.equal(status.status, 0, status.stderr);
  assert.match(status.stdout, /^agy: tlc \d+\.\d+\.\d+$/m);
  assert.match(status.stdout, /^agy: knowledgebase \d+\.\d+\.\d+$/m);
  assert.doesNotMatch(status.stdout, /^duplicate:/m);
});

test("agy sync migrates legacy plugin installs, installs missing dependencies, strips GEMINI_HOME, and ignores non-marketplace plugins", () => {
  const { env, project, tmp, calls, agySkillsConfig, agyLegacyPlugins } = makeFixture();
  const fakeRepo = makeDependencyRepo(tmp);
  const isolatedProfile = path.join(tmp, "t3-profile");

  // Seed legacy agy plugin install dirs: one marketplace plugin (app) and one third-party plugin.
  mkdirSync(path.join(agyLegacyPlugins, "app", ".claude-plugin"), { recursive: true });
  writeFileSync(
    path.join(agyLegacyPlugins, "app", ".claude-plugin", "plugin.json"),
    JSON.stringify({ name: "app", version: "1.2.0" }),
  );
  mkdirSync(path.join(agyLegacyPlugins, "openviking-memory"), { recursive: true });
  writeFileSync(
    path.join(agyLegacyPlugins, "openviking-memory", "plugin.json"),
    JSON.stringify({ name: "openviking-memory", version: "1.0.0" }),
  );

  // Record GEMINI_HOME when agy is invoked to confirm legacy uninstall unsets it.
  writeFileSync(
    path.join(tmp, "bin", "agy"),
    `#!/bin/sh\necho "agy $* GEMINI_HOME=\${GEMINI_HOME:-}" >> "${calls}"\nexit 0\n`,
    { mode: 0o755 },
  );

  const runFakeHp = (...args) =>
    spawnSync(process.execPath, [path.join(fakeRepo, "bin", "hp.js"), ...args], {
      cwd: project,
      env: { ...env, GEMINI_HOME: isolatedProfile },
      encoding: "utf8",
    });

  const statusBefore = runFakeHp("status", "--host", "agy");
  assert.equal(statusBefore.status, 0, statusBefore.stderr);
  assert.doesNotMatch(statusBefore.stdout, /openviking-memory/);
  assert.match(statusBefore.stdout, /^agy: app 1\.2\.0-legacy \(repo has 1\.2\.0 — hp sync\)$/m);

  const sync = runFakeHp("sync", "--host", "agy");
  assert.equal(sync.status, 0, sync.stderr);
  const clone = path.join(tmp, "home", ".local", "share", "henrique-plugins");
  assert.deepEqual(JSON.parse(readFileSync(agySkillsConfig, "utf8")).entries, [
    { path: path.join(clone, "plugins", "base", "skills") },
    { path: path.join(clone, "plugins", "app", "skills") },
  ]);
  assert.equal(existsSync(path.join(agyLegacyPlugins, "app")), false);
  assert.equal(existsSync(path.join(agyLegacyPlugins, "openviking-memory")), true);
  const made = readFileSync(calls, "utf8");
  assert.match(made, /^agy plugin uninstall app GEMINI_HOME=$/m);
  assert.doesNotMatch(made, /openviking-memory/);

  const statusAfter = runFakeHp("status", "--host", "agy");
  assert.equal(statusAfter.status, 0, statusAfter.stderr);
  assert.match(statusAfter.stdout, /^agy: base 1\.0\.0$/m);
  assert.match(statusAfter.stdout, /^agy: app 1\.2\.0$/m);
  assert.doesNotMatch(statusAfter.stdout, /hp sync/);
});

test("agy sync rewrites tilde entries and reconciles changed skill directories", () => {
  const { hp, tmp, agySkillsConfig } = makeFixture();
  const clone = path.join(tmp, "home", ".local", "share", "henrique-plugins");
  mkdirSync(path.dirname(agySkillsConfig), { recursive: true });
  writeFileSync(
    agySkillsConfig,
    JSON.stringify({
      entries: [
        { path: "~/.local/share/henrique-plugins/plugins/engineer/skills" },
        { path: path.join(clone, "plugins", "engineer", "skills", "removed-category") },
        { path: "/keep/me" },
      ],
    }),
  );

  const statusBefore = hp("status", "--host", "agy");
  assert.equal(statusBefore.status, 0, statusBefore.stderr);
  assert.match(statusBefore.stdout, new RegExp(`^agy: engineer outdated \\(repo has ${ENGINEER} — hp sync\\)$`, "m"));

  const sync = hp("sync", "--host", "agy");
  assert.equal(sync.status, 0, sync.stderr);
  assert.deepEqual(JSON.parse(readFileSync(agySkillsConfig, "utf8")).entries, [
    { path: "/keep/me" },
    { path: path.join(clone, "plugins", "engineer", "skills") },
  ]);
});

test("agy remove deletes only requested plugin entries and cleans up legacy installs", () => {
  const { hp, tmp, calls, agySkillsConfig, agyLegacyPlugins } = makeFixture();
  const clone = path.join(tmp, "home", ".local", "share", "henrique-plugins");
  mkdirSync(path.dirname(agySkillsConfig), { recursive: true });
  writeFileSync(
    agySkillsConfig,
    JSON.stringify({
      inherits: [{ path: "/shared/skills.json" }],
      entries: [
        { path: path.join(clone, "plugins", "engineer", "skills") },
        { path: path.join(clone, "plugins", "utils", "skills") },
        { path: "/some/other/skills" },
      ],
    }),
  );
  mkdirSync(path.join(agyLegacyPlugins, "engineer"), { recursive: true });

  const r = hp("remove", "engineer", "--host", "agy");
  assert.equal(r.status, 0, r.stderr);
  assert.deepEqual(JSON.parse(readFileSync(agySkillsConfig, "utf8")), {
    inherits: [{ path: "/shared/skills.json" }],
    entries: [
      { path: path.join(clone, "plugins", "utils", "skills") },
      { path: "/some/other/skills" },
    ],
  });
  assert.equal(existsSync(path.join(agyLegacyPlugins, "engineer")), false);
  const made = readFileSync(calls, "utf8");
  assert.match(made, /^agy plugin uninstall engineer$/m);

  const empty = hp("remove", "utils", "--host", "agy");
  assert.equal(empty.status, 0, empty.stderr);
  const status = hp("status", "--host", "agy");
  assert.equal(status.status, 0, status.stderr);
  assert.equal(status.stdout, "agy: nothing installed\n");
});

test("install --skill installs individual skills into multiple harnesses with lockfile and skips when unchanged", () => {
  const { hp, project } = makeFixture();

  const first = hp("install", "--skill", "tlc-spec-lean", "--agent", "cursor,claude-code");
  assert.equal(first.status, 0, first.stderr);
  assert.equal(existsSync(path.join(project, ".cursor", "skills", "tlc-spec-lean", "SKILL.md")), true);
  assert.equal(existsSync(path.join(project, ".claude", "skills", "tlc-spec-lean", "SKILL.md")), true);

  const lockPath = path.join(project, ".agents", ".hp-lock.json");
  assert.equal(existsSync(lockPath), true);
  const lock = JSON.parse(readFileSync(lockPath, "utf8"));
  assert.deepEqual(lock.skills["tlc-spec-lean"].agents.sort(), ["claude", "cursor"]);
  assert.equal(lock.skills["tlc-spec-lean"].method, "copy");
  assert.equal(lock.skills["tlc-spec-lean"].global, false);
  assert.equal(lock.skills["tlc-spec-lean"].plugin, "tlc");

  // Re-running without --force skips because contentHash matches
  const second = hp("install", "--skill", "tlc-spec-lean", "--agent", "cursor");
  assert.equal(second.status, 0, second.stderr);
  assert.match(second.stdout, /up to date/);
});

test("install --skill --symlink creates canonical .agents/skills copy and relative symlinks, and remove cleans up", () => {
  const { hp, project } = makeFixture();

  const inst = hp("install", "-s", "pr-principles", "-a", "cursor", "windsurf", "--symlink");
  assert.equal(inst.status, 0, inst.stderr);

  const canonical = path.join(project, ".agents", "skills", "pr-principles");
  const cursorLink = path.join(project, ".cursor", "skills", "pr-principles");
  const windsurfLink = path.join(project, ".windsurf", "skills", "pr-principles");

  assert.equal(existsSync(path.join(canonical, "SKILL.md")), true);
  assert.equal(lstatSync(cursorLink).isSymbolicLink(), true);
  assert.equal(lstatSync(windsurfLink).isSymbolicLink(), true);
  assert.equal(realpathSync(cursorLink), realpathSync(canonical));

  // Remove only cursor -> canonical & windsurf stay intact
  const rmCursor = hp("remove", "-s", "pr-principles", "-a", "cursor");
  assert.equal(rmCursor.status, 0, rmCursor.stderr);
  assert.equal(existsSync(cursorLink), false);
  assert.equal(existsSync(windsurfLink), true);
  assert.equal(existsSync(canonical), true);

  // Remove remaining windsurf -> canonical cleaned up too
  const rmWindsurf = hp("remove", "-s", "pr-principles", "-a", "windsurf");
  assert.equal(rmWindsurf.status, 0, rmWindsurf.stderr);
  assert.equal(existsSync(windsurfLink), false);
  assert.equal(existsSync(canonical), false);
});

test("a corrupt lockfile is recovered from its backup instead of dropping recorded skills", () => {
  const { hp, project } = makeFixture();
  const lockPath = path.join(project, ".agents", ".hp-lock.json");
  const recorded = (file) => Object.keys(JSON.parse(readFileSync(file, "utf8")).skills).sort();

  for (const skill of ["unslop", "council"]) {
    const r = hp("install", "-s", skill, "-a", "cursor");
    assert.equal(r.status, 0, r.stderr);
  }
  assert.deepEqual(recorded(`${lockPath}.bak`), ["unslop"]);

  writeFileSync(lockPath, '{"version": 1, "skills": {"uns');
  const r = hp("install", "-s", "verify-this", "-a", "cursor");
  assert.equal(r.status, 0, r.stderr);

  assert.deepEqual(recorded(lockPath), ["unslop", "verify-this"]);
  assert.deepEqual(recorded(`${lockPath}.bak`), ["unslop"]);
});

test("sync detects skill content-hash drift in lockfile and updates installed harnesses", () => {
  const { hp, project } = makeFixture();

  const inst = hp("install", "-s", "unslop", "-a", "cursor");
  assert.equal(inst.status, 0, inst.stderr);

  // Simulate older content hash in lockfile + modified installed file
  const lockPath = path.join(project, ".agents", ".hp-lock.json");
  const lock = JSON.parse(readFileSync(lockPath, "utf8"));
  const realHash = lock.skills.unslop.contentHash;
  lock.skills.unslop.contentHash = "0000000000000000";
  writeFileSync(lockPath, JSON.stringify(lock, null, 2));
  writeFileSync(path.join(project, ".cursor", "skills", "unslop", "SKILL.md"), "stale");

  const statusJson = JSON.parse(hp("status", "--agent", "cursor", "--json").stdout);
  assert.equal(statusJson.skills.local[0].name, "unslop");
  assert.equal(statusJson.skills.local[0].outdated, true);

  const synced = hp("sync", "-s", "unslop");
  assert.equal(synced.status, 0, synced.stderr);
  assert.match(synced.stdout, /cursor: updated unslop/);

  const updatedLock = JSON.parse(readFileSync(lockPath, "utf8"));
  assert.equal(updatedLock.skills.unslop.contentHash, realHash);
  assert.notEqual(readFileSync(path.join(project, ".cursor", "skills", "unslop", "SKILL.md"), "utf8"), "stale");
});

test("install plugin targeting cursor installs plugin + dependency skills globally into ~/.cursor/skills", () => {
  const { env, project, tmp, home } = makeFixture();
  const fakeRepo = makeDependencyRepo(tmp);
  const r = spawnSync(process.execPath, [path.join(fakeRepo, "bin", "hp.js"), "install", "app", "--host", "cursor"], {
    cwd: project,
    env,
    encoding: "utf8",
  });
  assert.equal(r.status, 0, r.stderr);
  assert.equal(existsSync(path.join(home, ".cursor", "skills", "app-skill", "SKILL.md")), true);
  assert.equal(existsSync(path.join(home, ".cursor", "skills", "base-skill", "SKILL.md")), true);
  assert.match(r.stdout, /\.cursor-plugin\//);
});

test("list --json and audit --json expose catalog metadata and recorded operations", () => {
  const { hp } = makeFixture();
  const listed = JSON.parse(hp("list", "--json").stdout);
  assert.equal(listed.name, "henrique-plugins");
  assert.ok(listed.plugins.length >= 4);
  assert.ok(listed.skills.some((s) => s.name === "tlc-spec-lean"));

  hp("install", "-s", "tlc-spec-lean", "-a", "cursor");
  const audit = JSON.parse(hp("audit", "--json").stdout);
  assert.equal(audit[0].action, "install");
  assert.equal(audit[0].target, "tlc-spec-lean");
  assert.deepEqual(audit[0].agents, ["cursor"]);
});

test("install --category installs every skill in a category or plugin, and --all-skills installs the entire catalog", () => {
  const { hp, project } = makeFixture();

  const catRun = hp("install", "--category", "tlc/development", "--agent", "cursor");
  assert.equal(catRun.status, 0, catRun.stderr);
  assert.equal(existsSync(path.join(project, ".cursor", "skills", "tlc-spec-lean", "SKILL.md")), true);
  assert.equal(existsSync(path.join(project, ".cursor", "skills", "unslop", "SKILL.md")), false);

  const kbCat = hp("install", "--category", "systems-architecture", "--agent", "cursor");
  assert.equal(kbCat.status, 0, kbCat.stderr);
  assert.equal(existsSync(path.join(project, ".cursor", "skills", "designing-data-intensive-applications", "SKILL.md")), true);
  assert.equal(existsSync(path.join(project, ".cursor", "skills", "release-it", "SKILL.md")), true);

  const allRun = hp("install", "--all-skills", "--agent", "windsurf");
  assert.equal(allRun.status, 0, allRun.stderr);
  const catalog = JSON.parse(hp("list", "--json").stdout);
  for (const skill of catalog.skills) {
    assert.equal(
      existsSync(path.join(project, ".windsurf", "skills", skill.name, "SKILL.md")),
      true,
      `expected ${skill.name} (${skill.category}) to be installed`,
    );
  }
});

test("unknown plugin, skill, category, or host fails before touching anything", () => {
  const { hp } = makeFixture();
  assert.equal(hp("install", "nope").status, 1);
  assert.equal(hp("install", "--skill", "does-not-exist", "--agent", "cursor").status, 1);
  assert.equal(hp("install", "--category", "no-such-category", "--agent", "cursor").status, 1);
  assert.equal(hp("install", "--host", "nonexistent-host").status, 1);
});

test("npx bootstrap and hp sync self-heal a dirty managed clone when upstream deletes modified files", () => {
  const tmp = mkdtempSync(path.join(os.tmpdir(), "hp-bootstrap-"));
  const origin = path.join(tmp, "origin.git");
  const work = path.join(tmp, "work");
  const home = path.join(tmp, "home");
  const managedClone = path.join(home, ".local", "share", "henrique-plugins");
  const npxPkg = path.join(tmp, "node_modules", "henrique-plugins");

  const git = (cwd, ...args) => {
    const r = spawnSync("git", args, {
      cwd,
      encoding: "utf8",
      env: {
        ...process.env,
        GIT_AUTHOR_NAME: "Test",
        GIT_AUTHOR_EMAIL: "test@example.com",
        GIT_COMMITTER_NAME: "Test",
        GIT_COMMITTER_EMAIL: "test@example.com",
      },
    });
    assert.equal(r.status, 0, `git ${args.join(" ")} failed: ${r.stderr}`);
  };

  git(tmp, "init", "--bare", "-b", "main", origin);
  git(tmp, "clone", origin, work);

  // Initial commit in origin with an old hp.js and a skill that will later be removed.
  mkdirSync(path.join(work, ".claude-plugin"), { recursive: true });
  mkdirSync(path.join(work, "plugins", "debloat", "skills", "php-speed"), { recursive: true });
  mkdirSync(path.join(work, "bin"), { recursive: true });
  writeFileSync(
    path.join(work, ".claude-plugin", "marketplace.json"),
    JSON.stringify({ name: "henrique-plugins", owner: { name: "Test" }, plugins: [] }, null, 2),
  );
  writeFileSync(path.join(work, "plugins", "debloat", "skills", "php-speed", "SKILL.md"), "original\n");
  writeFileSync(path.join(work, "bin", "hp.js"), 'console.log("STALE_HP_BIN");\n', { mode: 0o755 });
  git(work, "add", "-A");
  git(work, "commit", "-m", "initial");
  git(work, "push", "-u", "origin", "main");

  // Clone into the managed clone location and dirty the soon-to-be-deleted file + add an untracked file.
  mkdirSync(path.dirname(managedClone), { recursive: true });
  git(tmp, "clone", origin, managedClone);
  writeFileSync(path.join(managedClone, "plugins", "debloat", "skills", "php-speed", "SKILL.md"), "local edit\n");
  writeFileSync(path.join(managedClone, "plugins", "debloat", "skills", "php-speed", "stray.txt"), "untracked\n");

  // Advance origin: remove debloat and replace bin/hp.js with the current build.
  rmSync(path.join(work, "plugins", "debloat"), { recursive: true, force: true });
  writeFileSync(path.join(work, "bin", "hp.js"), 'console.log("FRESH_HP_BIN");\n', { mode: 0o755 });
  git(work, "add", "-A");
  git(work, "commit", "-m", "remove debloat and update hp");
  git(work, "push", "origin", "main");

  // Simulate npx running the current bin/hp.js from inside node_modules/.
  mkdirSync(path.join(npxPkg, ".claude-plugin"), { recursive: true });
  mkdirSync(path.join(npxPkg, "bin"), { recursive: true });
  copyFileSync(path.join(work, ".claude-plugin", "marketplace.json"), path.join(npxPkg, ".claude-plugin", "marketplace.json"));
  copyFileSync(path.join(ROOT, "bin", "hp.js"), path.join(npxPkg, "bin", "hp.js"));

  const env = { ...process.env, HOME: home, HP_NON_INTERACTIVE: "1" };
  const npxRun = spawnSync(process.execPath, [path.join(npxPkg, "bin", "hp.js")], {
    cwd: tmp,
    env,
    encoding: "utf8",
  });
  assert.equal(npxRun.status, 0, npxRun.stderr);
  assert.match(npxRun.stdout, /FRESH_HP_BIN/);
  assert.doesNotMatch(npxRun.stderr, /overwritten by merge|Aborting/);
  assert.equal(existsSync(path.join(managedClone, "plugins", "debloat")), false);

  // Now put our real bin/hp.js in origin, dirty the managed clone again, and verify `hp sync` also self-heals.
  copyFileSync(path.join(ROOT, "bin", "hp.js"), path.join(work, "bin", "hp.js"));
  writeFileSync(path.join(work, "marker.txt"), "v2\n");
  git(work, "add", "-A");
  git(work, "commit", "-m", "ship real hp bin and v2 marker");
  git(work, "push", "origin", "main");

  // Pull once via npx so managedClone runs the real hp.js, then dirty marker.txt and advance origin to v3.
  const prep = spawnSync(process.execPath, [path.join(npxPkg, "bin", "hp.js"), "list", "--json"], {
    cwd: tmp,
    env,
    encoding: "utf8",
  });
  assert.equal(prep.status, 0, prep.stderr);

  writeFileSync(path.join(managedClone, "marker.txt"), "dirty local edit\n");
  writeFileSync(path.join(managedClone, "stray-root.txt"), "untracked\n");
  writeFileSync(path.join(work, "marker.txt"), "v3\n");
  git(work, "add", "marker.txt");
  git(work, "commit", "-m", "bump marker to v3");
  git(work, "push", "origin", "main");

  const syncRun = spawnSync(process.execPath, [path.join(managedClone, "bin", "hp.js"), "sync", "--host", "opencode"], {
    cwd: tmp,
    env: { ...env, XDG_CONFIG_HOME: path.join(tmp, "config"), XDG_STATE_HOME: path.join(tmp, "state") },
    encoding: "utf8",
  });
  assert.equal(syncRun.status, 0, syncRun.stderr);
  assert.equal(readFileSync(path.join(managedClone, "marker.txt"), "utf8"), "v3\n");
  assert.equal(existsSync(path.join(managedClone, "stray-root.txt")), false);
});

test("saved harness preferences persist across runs, scope CLI installs, survive one-off --agent overrides, and reset cleanly", () => {
  const { hp, project, tmp, calls, skills, piSettings } = makeFixture();

  // Preferences file lives under XDG_CONFIG_HOME/henrique-plugins/preferences.json
  const pathRes = hp("prefs", "--path");
  assert.equal(pathRes.status, 0, pathRes.stderr);
  const prefsPath = pathRes.stdout.trim();
  assert.equal(prefsPath, path.join(tmp, "config", "henrique-plugins", "preferences.json"));

  // Save skill harness preferences (cursor + claude-code alias) and plugin harness preferences (pi + opencode)
  const setSkill = hp("prefs", "--skill-agents", "cursor,claude-code");
  assert.equal(setSkill.status, 0, setSkill.stderr);
  const setPlugin = hp("prefs", "--plugin-agents", "pi,opencode");
  assert.equal(setPlugin.status, 0, setPlugin.stderr);

  // Verify persisted on disk and readable in a fresh process
  const saved = JSON.parse(hp("prefs", "--json").stdout);
  assert.deepEqual(saved.skillAgents, ["cursor", "claude"]);
  assert.deepEqual(saved.pluginAgents, ["pi", "opencode"]);

  // Skill install without --agent uses ONLY saved skillAgents, NOT all detected harnesses (codex/opencode/pi/agy are stubbed on PATH)
  const skillInstall = hp("install", "--skill", "tlc-spec-lean");
  assert.equal(skillInstall.status, 0, skillInstall.stderr);
  assert.equal(existsSync(path.join(project, ".cursor", "skills", "tlc-spec-lean", "SKILL.md")), true);
  assert.equal(existsSync(path.join(project, ".claude", "skills", "tlc-spec-lean", "SKILL.md")), true);
  assert.equal(existsSync(path.join(project, ".codex", "skills", "tlc-spec-lean", "SKILL.md")), false);
  assert.equal(existsSync(path.join(project, ".opencode", "skills", "tlc-spec-lean", "SKILL.md")), false);

  // Explicit --agent override targets only windsurf and does NOT overwrite saved skillAgents
  const overrideInstall = hp("install", "--skill", "unslop", "--agent", "windsurf");
  assert.equal(overrideInstall.status, 0, overrideInstall.stderr);
  assert.equal(existsSync(path.join(project, ".windsurf", "skills", "unslop", "SKILL.md")), true);
  assert.equal(existsSync(path.join(project, ".cursor", "skills", "unslop", "SKILL.md")), false);
  assert.deepEqual(JSON.parse(hp("prefs", "--json").stdout).skillAgents, ["cursor", "claude"]);

  // Plugin install without --host uses ONLY saved pluginAgents (pi + opencode), NOT claude/codex/agy
  const pluginInstall = hp("install", "engineer");
  assert.equal(pluginInstall.status, 0, pluginInstall.stderr);
  assert.equal(realpathSync(path.join(skills, "engineer")), path.join(ROOT, "plugins", "engineer"));
  assert.deepEqual(JSON.parse(readFileSync(piSettings, "utf8")).skills, [
    path.join(tmp, "home", ".local", "share", "henrique-plugins", "plugins", "engineer"),
  ]);
  const externalCalls = existsSync(calls) ? readFileSync(calls, "utf8") : "";
  assert.doesNotMatch(externalCalls, /^claude plugin install /m);
  assert.doesNotMatch(externalCalls, /^codex plugin add /m);

  // Corrupt or unknown agent entries degrade gracefully without crashing
  writeFileSync(
    prefsPath,
    JSON.stringify({ version: 1, skillAgents: ["unknown-harness", "cursor", "cursor"] }),
    "utf8",
  );
  assert.deepEqual(JSON.parse(hp("prefs", "--json").stdout).skillAgents, ["cursor"]);

  writeFileSync(prefsPath, "{not valid json", "utf8");
  const corruptRes = hp("prefs", "--json");
  assert.equal(corruptRes.status, 0, corruptRes.stderr);
  assert.equal(JSON.parse(corruptRes.stdout).skillAgents, undefined);

  // Invalid --reset + --skill-agents fails before wiping existing preferences
  hp("prefs", "--skill-agents", "cursor", "--plugin-agents", "pi");
  const badReset = hp("prefs", "--reset", "--skill-agents", "cursor,bogus-harness");
  assert.notEqual(badReset.status, 0);
  assert.match(badReset.stderr, /unknown host\/agent bogus-harness/);
  const intactAfterBadReset = JSON.parse(hp("prefs", "--json").stdout);
  assert.deepEqual(intactAfterBadReset.skillAgents, ["cursor"]);
  assert.deepEqual(intactAfterBadReset.pluginAgents, ["pi"]);

  // Empty flag values fail instead of silently succeeding as a no-op
  const emptySkill = hp("prefs", "--skill-agents", "");
  assert.notEqual(emptySkill.status, 0);
  assert.match(emptySkill.stderr, /--skill-agents requires at least one harness name/);
  const emptyPlugin = hp("prefs", "--plugin-agents", ",");
  assert.notEqual(emptyPlugin.status, 0);
  assert.match(emptyPlugin.stderr, /--plugin-agents requires at least one harness name/);

  // Valid --reset + --skill-agents atomically replaces prior keys
  const atomicReplace = hp("prefs", "--reset", "--skill-agents", "windsurf", "--json");
  assert.equal(atomicReplace.status, 0, atomicReplace.stderr);
  const replaced = JSON.parse(atomicReplace.stdout);
  assert.deepEqual(replaced.skillAgents, ["windsurf"]);
  assert.equal(replaced.pluginAgents, undefined);

  // Reset clears saved preferences
  const resetRes = hp("prefs", "--reset");
  assert.equal(resetRes.status, 0, resetRes.stderr);
  assert.equal(existsSync(prefsPath), false);
  assert.equal(JSON.parse(hp("prefs", "--json").stdout).skillAgents, undefined);
});
