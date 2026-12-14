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
  const parentName = path.basename(path.dirname(ROOT));
  const grandParentName = path.basename(path.dirname(path.dirname(ROOT)));
  if (parentName !== "node_modules" && grandParentName !== "node_modules") return false;

  const managedClone = getManagedCloneDir(marketplaceName);
  const managedBin = path.join(managedClone, "bin", "hp.js");

  if (fs.existsSync(path.join(managedClone, ".git"))) {
    try {
      runGit(["-C", managedClone, "pull", "--ff-only", "--quiet"]);
    } catch {
      // Keep running even if offline or clone has local state.
    }
  } else if (!fs.existsSync(managedClone)) {
    fs.mkdirSync(path.dirname(managedClone), { recursive: true });
    runGit(["clone", "--quiet", SOURCE, managedClone]);
  }

  if (!fs.existsSync(managedBin)) {
    return false;
  }

  const r = spawnSync(process.execPath, [managedBin, ...argv], {
    stdio: "inherit",
  });
  process.exit(r.status ?? 1);
}
