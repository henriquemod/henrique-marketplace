import { spawnSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";

import { ROOT, SOURCE, getHomeDir, getManagedCloneDir } from "./paths";
import { createManagedSymlink } from "./plugin-installer";

function runGit(args: string[]): void {
  const r = spawnSync("git", args, { encoding: "utf8", stdio: ["ignore", "pipe", "inherit"] });
  if (r.status !== 0) {
    throw new Error(`git ${args.join(" ")} failed${r.stderr ? `: ${r.stderr.trim()}` : ""}`);
  }
}

export function linkSelf(): void {
  const at = path.join(getHomeDir(), ".local", "bin", "hp");
  if (!fs.existsSync(path.dirname(at))) return;
  try {
    createManagedSymlink(path.join(ROOT, "bin", "hp.js"), at);
  } catch {}
}

export function pullManagedClone(marketplaceName: string): boolean {
  const managedClone = getManagedCloneDir(marketplaceName);
  if (path.resolve(ROOT) !== path.resolve(managedClone)) return false;
  if (!fs.existsSync(path.join(managedClone, ".git"))) return false;
  runGit(["-C", managedClone, "pull", "--ff-only"]);
  return true;
}

// Under npx or a global npm install ROOT sits inside a node_modules that npm
// prunes at will, so symlinks would dangle. Clone (or pull) the managed copy
// and run from there instead, preserving interactive TTY stdio.
export function bootstrapIfNpx(marketplaceName: string, argv: string[]): boolean {
  if (path.basename(path.dirname(ROOT)) !== "node_modules") return false;
  const managedClone = getManagedCloneDir(marketplaceName);
  if (fs.existsSync(managedClone)) {
    runGit(["-C", managedClone, "pull", "--ff-only", "--quiet"]);
  } else {
    runGit(["clone", "--quiet", SOURCE, managedClone]);
  }
  const r = spawnSync(process.execPath, [path.join(managedClone, "bin", "hp.js"), ...argv], {
    stdio: "inherit",
  });
  process.exit(r.status ?? 1);
}
