import { spawnSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";

import { ROOT, SOURCE, getHomeDir, getManagedCloneDir } from "./paths";
import { createManagedSymlink } from "./plugin-installer";

function runGit(args: string[], quiet = false): void {
  const r = spawnSync("git", args, {
    encoding: "utf8",
    stdio: ["ignore", "pipe", quiet ? "pipe" : "inherit"],
  });
  if (r.status !== 0) {
    throw new Error(`git ${args.join(" ")} failed${r.stderr ? `: ${r.stderr.trim()}` : ""}`);
  }
}

function runGitCapture(args: string[]): string | null {
  const r = spawnSync("git", args, { encoding: "utf8", stdio: ["ignore", "pipe", "pipe"] });
  if (r.status !== 0) return null;
  const out = r.stdout.trim();
  return out || null;
}

function isSymlink(target: string): boolean {
  try {
    return fs.lstatSync(target).isSymbolicLink();
  } catch {
    return false;
  }
}

function resolveUpstreamRef(managedClone: string): string {
  const candidates = [
    runGitCapture(["-C", managedClone, "symbolic-ref", "--quiet", "refs/remotes/origin/HEAD"]),
    runGitCapture(["-C", managedClone, "rev-parse", "--abbrev-ref", "--symbolic-full-name", "@{u}"]),
    "origin/main",
    "origin/master",
  ];
  for (const ref of candidates) {
    if (ref && runGitCapture(["-C", managedClone, "rev-parse", "--verify", "--quiet", `${ref}^{commit}`])) {
      return ref;
    }
  }
  throw new Error(`Could not resolve upstream branch in ${managedClone}`);
}

// The managed clone is a read-only mirror of origin, not a user working tree.
// Fetch first so offline runs leave the existing mirror untouched, then hard-reset
// and clean so local edits, stray artifacts, or force-pushes never strand the user.
function syncManagedClone(managedClone: string, quiet: boolean): void {
  const q = quiet ? ["--quiet"] : [];
  runGit(["-C", managedClone, "fetch", "--prune", ...q, "origin"], quiet);
  const upstream = resolveUpstreamRef(managedClone);
  runGit(["-C", managedClone, "reset", "--hard", ...q, upstream], quiet);
  runGit(["-C", managedClone, "clean", "-fd", ...q], quiet);
}

export function linkSelf(): void {
  const at = path.join(getHomeDir(), ".local", "bin", "hp");
  if (!fs.existsSync(path.dirname(at))) return;
  try {
    createManagedSymlink(path.join(ROOT, "bin", "hp.js"), at);
  } catch {}
}

function safeRealpath(target: string): string {
  try {
    return fs.realpathSync(target);
  } catch {
    return path.resolve(target);
  }
}

export function pullManagedClone(marketplaceName: string): boolean {
  const managedClone = getManagedCloneDir(marketplaceName);
  if (isSymlink(managedClone)) return false;
  if (safeRealpath(ROOT) !== safeRealpath(managedClone)) return false;
  if (!fs.existsSync(path.join(managedClone, ".git"))) return false;
  syncManagedClone(managedClone, false);
  return true;
}

// Under npx or a global npm install ROOT sits inside a node_modules that npm
// prunes at will, so symlinks would dangle. Clone (or refresh) the managed copy
// and run from there instead, preserving interactive TTY stdio.
export function bootstrapIfNpx(marketplaceName: string, argv: string[]): boolean {
  const parentName = path.basename(path.dirname(ROOT));
  const grandParentName = path.basename(path.dirname(path.dirname(ROOT)));
  if (parentName !== "node_modules" && grandParentName !== "node_modules") return false;

  const managedClone = getManagedCloneDir(marketplaceName);
  const managedBin = path.join(managedClone, "bin", "hp.js");

  if (fs.existsSync(path.join(managedClone, ".git")) && !isSymlink(managedClone)) {
    try {
      syncManagedClone(managedClone, true);
    } catch {
      // Offline or unreachable remote: keep running from the existing managed clone.
    }
  } else if (!fs.existsSync(managedClone)) {
    fs.mkdirSync(path.dirname(managedClone), { recursive: true });
    runGit(["clone", "--quiet", SOURCE, managedClone], true);
  }

  if (!fs.existsSync(managedBin)) {
    return false;
  }

  const r = spawnSync(process.execPath, [managedBin, ...argv], {
    stdio: "inherit",
  });
  process.exit(r.status ?? 1);
}
