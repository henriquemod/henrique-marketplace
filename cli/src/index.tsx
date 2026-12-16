import { Command } from "commander";
import { render } from "ink";
import React from "react";

import { runCliAudit, runCliInstall, runCliList, runCliPrefs, runCliRemove, runCliStatus, runCliSync } from "./commands/cli";
import { bootstrapIfNpx } from "./core/bootstrap";
import { loadCatalog } from "./core/catalog";
import { App, type AppInitialScreen } from "./tui/App";

function canUseTui(): boolean {
  return Boolean(process.stdout.isTTY && process.stdin.isTTY && process.env.HP_NON_INTERACTIVE !== "1");
}

function launchTui(initialScreen: AppInitialScreen): void {
  const catalog = loadCatalog();
  render(React.createElement(App, { catalog, initialScreen }));
}

function collectValues(value: string, previous: string[]): string[] {
  return [...previous, value];
}

function main(): void {
  const catalog = loadCatalog();
  if (bootstrapIfNpx(catalog.name, process.argv.slice(2))) return;

  const program = new Command();

  program
    .name("hp")
    .description(
      "Install, sync, and manage henrique-plugins skills and plugins across Claude Code, Codex, Cursor, OpenCode, Pi, Antigravity, and 13+ more harnesses.",
    )
    .version("1.0.0")
    .action(() => {
      if (canUseTui()) {
        launchTui("home");
      } else {
        program.outputHelp();
      }
    });

  program
    .command("install [plugins...]")
    .description("Install skills (--skill/--category/--all-skills) or full plugins (interactive wizard when no arguments in a TTY)")
    .option("-s, --skill <names...>", "Install one or more individual skills")
    .option("-c, --category <categories...>", "Install all skills in one or more categories or plugins (e.g. tlc/development, knowledgebase)")
    .option("--all-skills", "Install all skills across every plugin as individual skills", false)
    .option("-a, --agent <agents...>", "Target specific harnesses/agents (comma or space separated)")
    .option("--host <hosts...>", "Alias for --agent (backward-compatible with hp)", collectValues, [])
    .option("-g, --global", "Install skills globally to user home instead of current project", false)
    .option("--symlink", "Install skills via symlink instead of copy", false)
    .option("-f, --force", "Force reinstall even if already up to date", false)
    .option("--all", "Install all plugins non-interactively", false)
    .option("-i, --interactive", "Force interactive TUI wizard", false)
    .action((plugins: string[], options) => {
      const hasArgs =
        plugins.length > 0 ||
        Boolean(options.skill && options.skill.length > 0) ||
        Boolean(options.category && options.category.length > 0) ||
        Boolean(options.allSkills) ||
        Boolean(options.agent && options.agent.length > 0) ||
        Boolean(options.host && options.host.length > 0) ||
        Boolean(options.global) ||
        Boolean(options.symlink) ||
        Boolean(options.all);

      if (options.interactive || (!hasArgs && canUseTui())) {
        launchTui("home");
        return;
      }
      runCliInstall(catalog, plugins, options);
    });

  program
    .command("sync")
    .alias("update")
    .description("Pull managed clone and update installed plugins and tracked skills")
    .option("-s, --skill <names...>", "Update specific installed skill(s)")
    .option("-a, --agent <agents...>", "Limit to specific harness(es)")
    .option("--host <hosts...>", "Alias for --agent", collectValues, [])
    .option("-g, --global", "Only check global skill installs", false)
    .option("--local", "Only check local project skill installs", false)
    .option("-f, --force", "Reinstall even if content hash matches", false)
    .option("-i, --interactive", "Launch interactive sync & update UI", false)
    .action((options) => {
      if (options.interactive && canUseTui()) {
        launchTui("sync");
        return;
      }
      runCliSync(catalog, options);
    });

  program
    .command("remove [plugins...]")
    .alias("rm")
    .description("Remove installed plugins or skills")
    .option("-s, --skill <names...>", "Remove one or more individual skills")
    .option("-a, --agent <agents...>", "Target specific harness(es)")
    .option("--host <hosts...>", "Alias for --agent", collectValues, [])
    .option("-g, --global", "Remove from global skill scope", false)
    .option("-f, --force", "Force removal even if missing from lockfile", false)
    .option("-i, --interactive", "Launch interactive removal UI", false)
    .action((plugins: string[], options) => {
      const hasArgs =
        plugins.length > 0 ||
        Boolean(options.skill && options.skill.length > 0) ||
        Boolean(options.agent && options.agent.length > 0) ||
        Boolean(options.host && options.host.length > 0) ||
        Boolean(options.global);

      if (options.interactive || (!hasArgs && canUseTui())) {
        launchTui("remove");
        return;
      }
      runCliRemove(catalog, plugins, options);
    });

  program
    .command("list")
    .alias("ls")
    .description("List available plugins, skills, or supported harnesses")
    .option("--plugins", "List plugins only", false)
    .option("--skills", "List skills only", false)
    .option("--agents", "List all supported harnesses and detection status", false)
    .option("--json", "Output machine-readable JSON", false)
    .option("-i, --interactive", "Launch interactive catalog browser", false)
    .action((options) => {
      const nonInteractiveFlag = Boolean(options.json || options.plugins || options.skills || options.agents);
      if ((options.interactive || !nonInteractiveFlag) && canUseTui()) {
        launchTui("list");
        return;
      }
      runCliList(catalog, options);
    });

  program
    .command("status")
    .description("Show installed plugins, tracked skills, version/hash drift, and duplicate warnings")
    .option("-a, --agent <agents...>", "Filter by specific harness(es)")
    .option("--host <hosts...>", "Alias for --agent", collectValues, [])
    .option("--json", "Output machine-readable JSON", false)
    .option("-i, --interactive", "Launch interactive status UI", false)
    .action((options) => {
      if (options.interactive && canUseTui()) {
        launchTui("status");
        return;
      }
      runCliStatus(catalog, options);
    });

  program
    .command("audit")
    .description("View audit log of install, update, and remove operations")
    .option("-n, --limit <number>", "Number of entries to show", "20")
    .option("--path", "Show audit log file path", false)
    .option("--json", "Output JSON", false)
    .action((options) => {
      runCliAudit(catalog, options);
    });

  program
    .command("prefs")
    .alias("preferences")
    .description("View, set, or reset remembered harness and install preferences")
    .option("--skill-agents <agents...>", "Save default target harnesses for skill installs")
    .option("--plugin-agents <agents...>", "Save default target harnesses for plugin installs")
    .option("--reset", "Clear all saved preferences (reverts to auto-detected harnesses)", false)
    .option("--path", "Show preferences file path", false)
    .option("--json", "Output JSON", false)
    .action((options) => {
      runCliPrefs(catalog, options);
    });

  program.parse(process.argv);
}

try {
  main();
} catch (err) {
  console.error(`hp: ${err instanceof Error ? err.message : String(err)}`);
  process.exit(1);
}
